-- ESOExporter.Runner
-- Runs extractors and stores their results in the export container (the ESOExporterData global,
-- laid out as in schema/v1/export.schema.json). Pure Lua 5.1: the caller gathers everything that
-- comes from the game (meta, the character, the time) and passes it in, so this is tested offline.
--
--   local container, result = ESOExporter.Runner.Run({
--       index = index,                 -- TopicTree.Index
--       registry = registry,           -- Registry.New
--       ids = { "character.identity" },-- topic ids to run, in order
--       remove = { "character.stats.offense" }, -- optional: topic ids whose stored entry goes
--       container = ESOExporterData,   -- may be nil; a new table is made
--       meta = { schema = 1, addon = "ESOExporter", ... },
--       character = { id = "8800000000000001", name = "..." }, -- needed for character topics
--       timestamp = 1795000000,
--   })
--   ESOExporterData = container
--
-- Each extractor runs under pcall. One that raises, or returns something other than a table, is
-- listed in result.failed and stores nothing; it never stops the others. A topic with no extractor
-- is listed in result.missing. A topic that runs replaces its earlier entry; topics that do not run
-- keep theirs unless they are in `remove` (for a character topic, only this character's entry
-- goes). A stored export from another server (meta.server: NA, EU or the test server) is dropped
-- whole, so one file never mixes them; result.discarded then names that server. An export written
-- by another game account (job.previousAccount differs from job.account) is dropped the same way,
-- and result.otherAccount is true. Run is
-- synchronous; RunAsync does the same work one topic per scheduled step (see below), which the
-- game glue backs with LibAsync when it is installed.
-- An extractor that returns Runner.KEEP stores nothing and is listed in result.kept.
--
-- result = { stored = { ids }, removed = { ids }, kept = { ids }, missing = { ids },
--            failed = { { id = ..., message = ... } },
--            nodes = n, stringBytes = n, dropped = n,    -- these three summed over stored entries
--            discarded = "EU Megaserver",                -- only when another server's export was dropped
--            otherAccount = true }                       -- only when another account's export was dropped

local Runner = {}

--- What an extractor returns when the game cannot answer for its topic right now (house storage
-- away from home, a companion not summoned). Nothing is stored, so an earlier entry stays; the
-- topic is listed in result.kept. It is not a failure.
Runner.KEEP = {}

local function storePath(node, id, character)
    if node.scope == "account" then
        return { "account", "topics", id }
    end
    return { "characters", character.id, "topics", id }
end

-- The server the stored export came from, when it is not the one being saved. Account topics and
-- meta are one per file, so keeping it would relabel and mix its data.
local function otherServer(container, meta)
    local stored = type(container.meta) == "table" and container.meta.server
    if stored and stored ~= meta.server then
        return stored
    end
    return nil
end

-- Whether the stored export was written by another game account. The account is not in the export
-- (see ARCHITECTURE.md 4.1); the caller remembers it. Unknown (nil) counts as the same.
local function fromOtherAccount(container, job)
    local previous = job.previousAccount
    return previous ~= nil and previous ~= job.account and (container.account or container.characters) ~= nil
end

-- Check the job and make the state one run works on.
local function begin(job)
    local index, registry, store = job.index, job.registry, job.store or LibExportStore
    if type(index) ~= "table" or type(registry) ~= "table" or type(job.ids) ~= "table" then
        error("Runner: a job needs index, registry and ids", 3)
    end
    if type(job.meta) ~= "table" then
        error("Runner: a job needs meta", 3)
    end
    if type(store) ~= "table" then
        error("Runner: LibExportStore is not loaded", 3)
    end
    local container = type(job.container) == "table" and job.container or {}
    local result =
        { stored = {}, removed = {}, kept = {}, missing = {}, failed = {}, nodes = 0, stringBytes = 0, dropped = 0 }
    result.discarded = otherServer(container, job.meta)
    if result.discarded then
        container = {}
    elseif fromOtherAccount(container, job) then
        result.otherAccount = true
        container = {}
    end
    container.meta = job.meta
    for _, id in ipairs(job.remove or {}) do
        local node = index.nodes[id]
        local character = job.character
        if node and node.type == "topic" and (node.scope == "account" or (character and character.id)) then
            if store.Remove(container, storePath(node, id, character)) then
                result.removed[#result.removed + 1] = id
            end
        end
    end
    return { job = job, store = store, container = container, result = result }
end

-- Run the extractor for one topic id and store its entry, or record why it did not.
local function runTopic(state, id)
    local job, store, result = state.job, state.store, state.result
    local node = job.index.nodes[id]
    local extractor = job.registry:Get(id)
    local function fail(message)
        result.failed[#result.failed + 1] = { id = id, message = message }
    end
    if not node or node.type ~= "topic" then
        fail("not a topic in the tree")
    elseif node.scope == "character" and (type(job.character) ~= "table" or not job.character.id) then
        fail("no character to store it under")
    elseif not extractor then
        result.missing[#result.missing + 1] = id
    else
        local ok, data = pcall(extractor, id, job.task)
        if not ok then
            fail(tostring(data))
        elseif data == Runner.KEEP then
            result.kept[#result.kept + 1] = id
        elseif type(data) ~= "table" then
            fail("the extractor returned a " .. type(data) .. ", not a table")
        else
            local entry = store.NewEntry(data, { timestamp = job.timestamp })
            local container = state.container
            if node.scope == "character" then
                local characters = container.characters or {}
                container.characters = characters
                local character = characters[job.character.id] or { topics = {} }
                characters[job.character.id] = character
                character.name = job.character.name
            end
            state.container = store.Put(container, storePath(node, id, job.character), entry)
            result.stored[#result.stored + 1] = id
            result.nodes = result.nodes + entry.report.nodes
            result.stringBytes = result.stringBytes + entry.report.stringBytes
            result.dropped = result.dropped + entry.report.dropped
        end
    end
end

--- Run the extractors for `job.ids` and store their entries. Returns the container and a result.
-- Raises only for a malformed job (a programming error), never because an extractor failed.
function Runner.Run(job)
    local state = begin(job)
    for _, id in ipairs(job.ids) do
        runTopic(state, id)
    end
    return state.container, state.result
end

--- Run the same job one topic per scheduled step, so the game can draw frames in between.
-- `scheduler(step)` must call `step()` later, exactly once per call (a LibAsync task's `Call`, for
-- example; `function(step) step() end` runs everything at once). `onDone(container, result)` is
-- called after the last topic, from the last step. An extractor is called as `extractor(id,
-- job.task)`; `job.task` is whatever handle the caller supplies (nil when there is none), for
-- extractors that need to yield inside their own work. Returns nothing; raises for a malformed job
-- before scheduling anything.
function Runner.RunAsync(job, scheduler, onDone)
    if type(scheduler) ~= "function" or type(onDone) ~= "function" then
        error("Runner: RunAsync needs a scheduler and an onDone function", 2)
    end
    local state = begin(job)
    local ids, nextIndex = job.ids, 1
    local function step()
        if nextIndex > #ids then
            onDone(state.container, state.result)
            return
        end
        local id = ids[nextIndex]
        nextIndex = nextIndex + 1
        runTopic(state, id)
        scheduler(step)
    end
    scheduler(step)
end

ESOExporter = ESOExporter or {}
ESOExporter.Runner = Runner
return Runner
