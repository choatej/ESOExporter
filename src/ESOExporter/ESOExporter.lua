-- ESOExporter
-- The game-facing core: builds the topic index and the registry when the file loads (so extractor
-- files listed after this one in the manifest can register), registers the slash commands once
-- the add-on has loaded, and gathers what the runner needs from the game. Everything that can be
-- pure lives in TopicTree, Registry, Runner, Names, Commands, Presets, Cleanup and Settings.
--
-- Extractor files call ESOExporter.Register("character.identity", function(id) ... end).

local ADDON_NAME = "ESOExporter"

ESOExporter = ESOExporter or {}
local Exporter = ESOExporter

-- Keep in step with ## Version in ESOExporter.txt (a test checks it).
Exporter.NAME = ADDON_NAME
Exporter.VERSION = "0.1.0" -- x-release-please-version
Exporter.SCHEMA = 1

Exporter.index = Exporter.TopicTree.Index(Exporter.TopicTreeData)
Exporter.registry = Exporter.Registry.New(Exporter.index)

--- Register the extractor for a topic id. Raises on a bad id, so a typo fails at load.
function Exporter.Register(id, extractor)
    Exporter.registry:Register(id, extractor)
end

local function Print(line)
    if CHAT_ROUTER then
        CHAT_ROUTER:AddSystemMessage(line)
    else
        d(line)
    end
end

-- The user's topic choices, changed by the settings screen. Replaced by the saved table once the
-- add-on has loaded.
Exporter.overrides = {}

local function Meta()
    return {
        schema = Exporter.SCHEMA,
        addon = ADDON_NAME,
        addonVersion = Exporter.VERSION,
        apiVersion = GetAPIVersion(),
        gameVersion = GetESOVersionString(),
        server = GetWorldName(),
    }
end

--- A scheduler backed by LibAsync, and its task handle, or nil when LibAsync is not installed.
-- LibAsync is an optional dependency; without it a save runs in one go. A task:Call(fn) made from
-- inside the task's running call puts fn on the task's stack, and LibAsync's scheduler runs it as
-- a later step within its per-frame budget (LibAsync 3.1.6; checked in game, see ARCHITECTURE.md).
-- A step that raises outside an extractor's pcall (the store, or the summary) would otherwise
-- leave the task suspended and `saving` set until /reloadui; LibAsync calls OnError with the task,
-- the message in task.Error, and drops the rest of the task's stack.
local function AsyncScheduler()
    if not LibAsync then
        return nil
    end
    local task = LibAsync:Create(ADDON_NAME)
    task:OnError(function(failed)
        Exporter.saving = false
        Print("ESOExporter: the save stopped: " .. tostring(failed.Error))
    end)
    return function(step)
        task:Call(step)
    end, task
end

-- How many names are looked up in one step of a save that runs across frames.
local NAMES_PER_STEP = 500

-- Give the ids in `container` their names (Names.lua): only the missing ones, unless the game or
-- its language changed or `options.rebuild` names tables to read again. With a `scheduler` the
-- lookups run a batch per step. `onDone(stored)`, the number of names read, is called when they are done.
local function UpdateNames(container, options, scheduler, onDone)
    local info = { apiVersion = GetAPIVersion(), gameVersion = GetESOVersionString(), language = GetCVar("language.2") }
    Exporter.ForgetNameCaches()
    local pending = Exporter.Names.Plan(container, info, options)
    local failed, stored, first = 0, 0, 1
    local size = scheduler and NAMES_PER_STEP or math.max(#pending, 1)
    local function step()
        local raised, read = Exporter.Names.Resolve(container, pending, Exporter.NameResolvers, first, first + size - 1)
        failed, stored = failed + raised, stored + read
        first = first + size
        if first <= #pending then
            scheduler(step)
            return
        end
        if failed > 0 then
            Print(Exporter.Commands.NamesFailedLine(failed))
        end
        if onDone then
            onDone(stored)
        end
    end
    if scheduler then
        scheduler(step)
    else
        step()
    end
end

-- The account that wrote the export is remembered in the settings file, outside the export. It is a
-- key of its own because ZO_SavedVars keeps what it manages per account.
local function Finish(container, result)
    ESOExporterData = container
    ESOExporterSettings.exportAccount = GetDisplayName()
    Exporter.saving = false
    for _, line in ipairs(Exporter.Commands.Summary(result)) do
        Print(line)
    end
end

--- Save the topics named in `ids`, or every effective one. `onDone(result)`, if given, is called once
-- the save has finished; not when it could not start or stopped with an error.
function Exporter.Save(ids, onDone)
    if Exporter.saving then
        Print("ESOExporter: a save is already running.")
        return
    end
    local index = Exporter.index
    local effective = Exporter.TopicTree.Resolve(index, Exporter.overrides)
    local selected, problem = Exporter.Commands.SelectTopics(index, effective, ids)
    if not selected then
        Print(problem)
        return
    end
    local job = {
        index = index,
        registry = Exporter.registry,
        ids = selected,
        remove = Exporter.Commands.SwitchedOff(index, effective, ids),
        container = ESOExporterData,
        meta = Meta(),
        account = GetDisplayName(),
        previousAccount = ESOExporterSettings.exportAccount,
        character = { id = GetCurrentCharacterId(), name = GetUnitName("player") },
        timestamp = GetTimeStamp(),
    }
    local function finish(container, result)
        Finish(container, result)
        if onDone then
            onDone(result)
        end
    end
    local scheduler, task = AsyncScheduler()
    if not scheduler then
        local container, result = Exporter.Runner.Run(job)
        UpdateNames(container, nil, nil, function()
            finish(container, result)
        end)
        return
    end
    job.task = task
    Exporter.saving = true
    Print(Exporter.Commands.StartLine(#selected))
    local started, err = pcall(Exporter.Runner.RunAsync, job, scheduler, function(container, result)
        UpdateNames(container, nil, scheduler, function()
            finish(container, result)
        end)
    end)
    if not started then
        Exporter.saving = false
        Print("ESOExporter: could not start the save: " .. tostring(err))
    end
end

--- Save, then reload the UI, which is when the game writes the export file. What was saved is said
-- again after the reload, which empties the chat.
function Exporter.SaveAndReload()
    Exporter.Save({}, function(result)
        Exporter.settings.reloadNote = Exporter.Commands.ReloadNote(result)
        ReloadUI("ingame")
    end)
end

local function CanClear()
    if Exporter.saving then
        Print("ESOExporter: a save is still running; clear when it has finished.")
        return false
    end
    return true
end

--- Remove every stored export, for all characters and the account. Settings are kept.
function Exporter.Clear()
    if not CanClear() then
        return
    end
    local count = Exporter.Cleanup.Summary(ESOExporterData).entries
    -- Not nil: the game does not write a SavedVariables file whose global is nil, so the old file
    -- would stay on disk and load again. An export with only `meta` is valid and empty.
    ESOExporterData = { meta = Meta() }
    if count == 0 then
        Print("ESOExporter: nothing to clear.")
    else
        Print(Exporter.Commands.ClearedLine(count))
    end
end

--- Remove the current character's stored export only.
function Exporter.ClearCharacter()
    if not CanClear() then
        return
    end
    local removed
    ESOExporterData, removed = Exporter.Cleanup.RemoveCharacter(ESOExporterData, GetCurrentCharacterId())
    if removed == 0 then
        Print("ESOExporter: nothing to clear for this character.")
    else
        Print(Exporter.Commands.ClearedCharacterLine(removed))
    end
end

--- Read the names again for the stored export: every kind, or those in `words`.
function Exporter.RebuildNames(words)
    if Exporter.saving then
        Print("ESOExporter: a save is still running; try again when it has finished.")
        return
    end
    local kinds, unknown = Exporter.Names.ParseKinds(words)
    if not kinds then
        Print(Exporter.Commands.UnknownKindLine(unknown, Exporter.Names.KINDS))
        return
    end
    if Exporter.Cleanup.Summary(ESOExporterData).entries == 0 then
        Print("ESOExporter: nothing is stored, so there is nothing to name. Save first.")
        return
    end
    if #kinds == 0 then
        kinds = Exporter.Names.KINDS
    end
    local function done(stored)
        Exporter.saving = false
        Print(Exporter.Commands.NamesLine(stored))
    end
    local scheduler = AsyncScheduler()
    Exporter.saving = scheduler ~= nil
    UpdateNames(ESOExporterData, { rebuild = kinds }, scheduler, done)
end

function Exporter.HandleCommand(text)
    local words = Exporter.Commands.Parse(text)
    if #words == 0 or (words[1] == "help" and #words == 1) then
        for _, line in ipairs(Exporter.Commands.HELP) do
            Print(line)
        end
    elseif words[1] == "save" then
        local ids = {}
        for i = 2, #words do
            ids[#ids + 1] = words[i]
        end
        Exporter.Save(ids)
    elseif words[1] == "status" and #words == 1 then
        Print(Exporter.Cleanup.Status(ESOExporterData, GetCurrentCharacterId(), GetTimeStamp()))
    elseif words[1] == "names" then
        Exporter.RebuildNames({ unpack(words, 2) })
    elseif words[1] == "clear" and #words == 1 then
        Print(Exporter.Commands.CLEAR_HELP)
    elseif words[1] == "clear" and words[2] == "all" and #words == 2 then
        Exporter.Clear()
    elseif words[1] == "clear" and words[2] == "character" and #words == 2 then
        Exporter.ClearCharacter()
    else
        Print(Exporter.Commands.UNKNOWN_COMMAND)
    end
end

-- Settings live in this add-on's own SavedVariables, shared by every character on the account.
local function LoadSettings()
    local defaults = { overrides = {}, reminder = true, autoClearDays = 0 }
    local saved = ZO_SavedVars:NewAccountWide("ESOExporterSettings", 1, nil, defaults)
    -- Drops anything that is not a choice for a node of this version's tree.
    local overrides = type(saved.overrides) == "table" and saved.overrides or {}
    saved.overrides = Exporter.TopicTree.Compact(Exporter.index, overrides)
    Exporter.settings = saved
    Exporter.overrides = saved.overrides
end

-- The settings screen. LibAddonMenu-2.0 is an optional dependency; without it there is no screen
-- and the slash commands work as before. Called after every extractor file has registered.
local function RegisterSettingsPanel()
    if not LibAddonMenu2 then
        return
    end
    -- LibAddonMenu makes a global control with this name, so it must not be the name of the
    -- SavedVariables table ("ESOExporterSettings"), which it would replace.
    local panelName = ADDON_NAME .. "OptionsPanel"
    LibAddonMenu2:RegisterAddonPanel(panelName, {
        type = "panel",
        name = ADDON_NAME,
        author = "choatej",
        version = Exporter.VERSION,
        registerForRefresh = true, -- greys and un-greys children when a parent changes
        registerForDefaults = true,
    })
    local function isAvailable(id)
        return Exporter.registry:Get(id) ~= nil
    end
    local controls = Exporter.Settings.Controls(Exporter.index, Exporter.overrides, isAvailable, {
        saveAndReload = Exporter.SaveAndReload,
        clear = Exporter.Clear,
        -- The game asks the player to confirm before it opens the browser.
        openURL = RequestOpenUnsafeURL,
    }, Exporter.settings)
    LibAddonMenu2:RegisterOptionControls(panelName, controls)
end

-- House storage and the furnishing vault can only be read in a house the player owns, so while
-- their topics are switched on they are saved by themselves there: on arriving, and after items
-- move in or out of a chest or the vault.
local HOUSE_TOPICS = { "account.inventory.house_storage", "account.inventory.furnishing_vault" }
local HOUSE_TIMER = ADDON_NAME .. "HouseStorage"
local HOUSE_WAIT_MS = 2000 -- the last of a burst of item moves is the one that saves
local announceHouseSave = false

-- Whether the stored export, if any, is this server's and account's. An automatic save must not
-- drop one, as a save the player asks for would.
local function StoredExportIsOurs()
    local stored = ESOExporterData
    if type(stored) ~= "table" or not (stored.account or stored.characters) then
        return true
    end
    local server = type(stored.meta) == "table" and stored.meta.server
    local account = ESOExporterSettings.exportAccount
    return (not server or server == GetWorldName()) and (account == nil or account == GetDisplayName())
end

local function SaveHouseStorage()
    if not IsOwnerOfCurrentHouse() or not StoredExportIsOurs() then
        return
    end
    local effective = Exporter.TopicTree.Resolve(Exporter.index, Exporter.overrides)
    local ids = {}
    for _, id in ipairs(HOUSE_TOPICS) do
        if effective[id] then
            ids[#ids + 1] = id
        end
    end
    if #ids == 0 then
        return
    end
    local container, result = Exporter.Runner.Run({
        index = Exporter.index,
        registry = Exporter.registry,
        ids = ids,
        container = ESOExporterData,
        meta = Meta(),
        timestamp = GetTimeStamp(),
    })
    if #result.failed > 0 then
        Print("ESOExporter: could not save the house storage: " .. result.failed[1].message)
    elseif #result.stored > 0 then
        ESOExporterData = container
        ESOExporterSettings.exportAccount = GetDisplayName()
        for _, id in ipairs(ids) do
            UpdateNames(container, { topic = id })
        end
        if announceHouseSave then
            announceHouseSave = false
            Print(Exporter.Commands.HOUSE_SAVED)
        end
    end
end

local function OnHouseTimer()
    -- A save that is running would overwrite this one; the timer fires again after it.
    if Exporter.saving then
        return
    end
    EVENT_MANAGER:UnregisterForUpdate(HOUSE_TIMER)
    SaveHouseStorage()
end

local function ScheduleHouseSave()
    EVENT_MANAGER:UnregisterForUpdate(HOUSE_TIMER)
    EVENT_MANAGER:RegisterForUpdate(HOUSE_TIMER, HOUSE_WAIT_MS, OnHouseTimer)
end

local function OnSlotUpdate(_, bag)
    if (IsHouseBankBag(bag) or IsFurnitureVault(bag)) and IsOwnerOfCurrentHouse() then
        ScheduleHouseSave()
    end
end

-- Once per UI load, when chat can be seen: clear what is old, if asked to, then say what is left.
local function Greet()
    local now = GetTimeStamp()
    local removed
    ESOExporterData, removed = Exporter.Cleanup.RemoveOlderThan(ESOExporterData, Exporter.settings.autoClearDays, now)
    if removed > 0 then
        Print(Exporter.Commands.AutoClearedLine(removed, Exporter.settings.autoClearDays))
    end
    for _, line in ipairs(Exporter.settings.reloadNote or {}) do
        Print(line)
    end
    Exporter.settings.reloadNote = nil
    if not LibAddonMenu2 and not Exporter.settings.libraryHintShown then
        Exporter.settings.libraryHintShown = true
        Print(Exporter.Settings.MISSING_LIBRARY_HINT)
    end
    if Exporter.settings.reminder then
        local line = Exporter.Cleanup.Reminder(Exporter.Cleanup.Summary(ESOExporterData))
        if line then
            Print(line)
        end
    end
end

local greeted = false

-- After every loading screen, which is also how the player arrives in a house.
local function OnPlayerActivated()
    if not greeted then
        greeted = true
        Greet()
    end
    if IsOwnerOfCurrentHouse() then
        announceHouseSave = true
        ScheduleHouseSave()
    end
end

local function OnAddOnLoaded(_, name)
    if name ~= ADDON_NAME then
        return
    end
    EVENT_MANAGER:UnregisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED)
    LoadSettings()
    SLASH_COMMANDS["/esoexport"] = Exporter.HandleCommand
    SLASH_COMMANDS["/eox"] = Exporter.HandleCommand
    RegisterSettingsPanel()
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_PLAYER_ACTIVATED, OnPlayerActivated)
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_INVENTORY_SINGLE_SLOT_UPDATE, OnSlotUpdate)
end

EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED, OnAddOnLoaded)
