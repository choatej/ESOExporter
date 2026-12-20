-- ESOExporter.Commands
-- The pure half of the slash commands: parse the text, choose the topics, word the replies.
-- ESOExporter.lua registers /esoexport and its alias /eox and does the game calls.
-- Commands are added as they are needed; so far `save`, `status`, `names`, `clear` and `help`.
--
--   /esoexport help                   lists the commands, as does /esoexport on its own
--   /esoexport save                   every effective topic (the tree's defaults plus the settings screen's choices)
--   /esoexport save character.stats   every topic under a group, or one topic, whatever its setting
--   /esoexport status                 says how much is stored, how big and how old
--   /esoexport names                  reads every id's name again for what is stored
--   /esoexport names sets quests      only those tables
--   /esoexport clear                  removes nothing; says what the two commands below remove
--   /esoexport clear all              removes every stored export, for all characters and the account
--   /esoexport clear character        removes only the current character's stored export

local Commands = {}

-- A slash command inside a chat line, colored to set it apart without quotes that might get typed.
local COMMAND_COLOR = "|cE6C35C"
function Commands.Command(text)
    return COMMAND_COLOR .. text .. "|r"
end
local command = Commands.Command

--- The reply to `help`, and to the command on its own: one chat line each.
Commands.HELP = {
    "ESOExporter commands (" .. command("/esoexport") .. " works too):",
    command("/eox save") .. " - save the topics switched on in settings",
    command("/eox save <id>") .. " - save one topic or group, e.g. character.stats",
    command("/eox status") .. " - how much is stored",
    command("/eox clear character") .. " - remove this character's export",
    command("/eox clear all") .. " - remove every export",
    command("/eox names") .. " - read the id names again",
    command("/eox help") .. " - this list",
}

Commands.UNKNOWN_COMMAND = "ESOExporter: unknown command. " .. command("/eox help") .. " lists them."

local RELOAD = command("/reloadui") .. " to write the file."

--- Split the command text into lower-case words.
function Commands.Parse(text)
    local words = {}
    for word in tostring(text or ""):gmatch("%S+") do
        words[#words + 1] = word:lower()
    end
    return words
end

--- The topic ids a `save` runs, in tree order.
-- With no ids: the effective topics. With ids: every topic at or below each one, whether it is
-- switched on or not, because naming it is asking for it. Returns nil and a message when an id
-- is not in the tree.
function Commands.SelectTopics(index, effective, ids)
    local TopicTree = ESOExporter.TopicTree
    if not ids or #ids == 0 then
        return TopicTree.Topics(index, effective)
    end
    local wanted = {}
    for _, id in ipairs(ids) do
        local under = TopicTree.TopicsUnder(index, id)
        if not under then
            return nil, "ESOExporter: '" .. id .. "' is not a topic or group."
        end
        for _, topicId in ipairs(under) do
            wanted[topicId] = true
        end
    end
    local selected = {}
    for _, topicId in ipairs(index.topics) do
        if wanted[topicId] then
            selected[#selected + 1] = topicId
        end
    end
    return selected
end

--- The topic ids whose stored entries a `save` removes: with no ids, every topic that is switched
-- off, so the saved data matches the choices. A save that names ids removes nothing.
function Commands.SwitchedOff(index, effective, ids)
    local off = {}
    if ids and #ids > 0 then
        return off
    end
    for _, topicId in ipairs(index.topics) do
        if not effective[topicId] then
            off[#off + 1] = topicId
        end
    end
    return off
end

local function plural(count, one, many)
    return count .. " " .. (count == 1 and one or many)
end

--- The one line printed when a save that runs across frames starts.
function Commands.StartLine(count)
    return "ESOExporter: saving " .. plural(count, "topic", "topics") .. "..."
end

local function cleared(count, what)
    return "ESOExporter: cleared " .. plural(count, "topic", "topics") .. what .. "."
end

--- The reply to a `clear` that does not say how much, which removes nothing.
Commands.CLEAR_HELP = "ESOExporter: nothing was removed. "
    .. command("/eox clear character")
    .. " removes this character's stored topics; "
    .. command("/eox clear all")
    .. " removes those of every character and the account. Settings and downloaded files are kept."

--- The line printed after every stored export is removed.
function Commands.ClearedLine(count)
    return cleared(count, " (all characters and the account)")
end

--- The line printed after the current character's export is removed.
function Commands.ClearedCharacterLine(count)
    return cleared(count, " for this character")
end

--- The line printed after auto-clear removes the topics saved more than `days` days ago.
function Commands.AutoClearedLine(count, days)
    return cleared(count, " older than " .. plural(days, "day", "days"))
end

--- The line printed after the house storage is saved by itself.
Commands.HOUSE_SAVED = "ESOExporter: saved the house storage. " .. RELOAD

--- The line printed after `names` has read the names again.
function Commands.NamesLine(count)
    return "ESOExporter: read " .. plural(count, "name", "names") .. ". " .. RELOAD
end

--- The line printed when some ids could not be looked up.
function Commands.NamesFailedLine(count)
    return "ESOExporter: " .. plural(count, "name", "names") .. " could not be read; the ids are kept."
end

--- The line printed for a `names` table that does not exist.
function Commands.UnknownKindLine(word, kinds)
    return "ESOExporter: there is no '" .. word .. "' table. Tables: " .. table.concat(kinds, ", ")
end

--- Chat lines reporting a run: a summary, then one line per failed topic. `written` says the UI has
-- reloaded since, so the file is on disk.
function Commands.Summary(result, written)
    local parts = { "ESOExporter: saved " .. plural(#result.stored, "topic", "topics") }
    if #result.removed > 0 then
        parts[#parts + 1] = "removed " .. plural(#result.removed, "switched-off topic", "switched-off topics")
    end
    if result.kept and #result.kept > 0 then
        parts[#parts + 1] = plural(#result.kept, "topic", "topics") .. " not readable now, any earlier data kept"
    end
    if #result.missing > 0 then
        parts[#parts + 1] = plural(#result.missing, "topic has", "topics have") .. " no extractor yet"
    end
    if #result.failed > 0 then
        parts[#parts + 1] = plural(#result.failed, "topic", "topics") .. " failed"
    end
    if result.dropped > 0 then
        parts[#parts + 1] = plural(result.dropped, "value", "values") .. " dropped"
    end
    local line = table.concat(parts, "; ")
    if written then
        line = line .. "; the file is written."
    else
        line = line .. ". " .. RELOAD
    end
    local lines = { line }
    if result.discarded then
        table.insert(
            lines,
            1,
            "ESOExporter: dropped the stored export from " .. result.discarded .. "; a file holds one server's data."
        )
    end
    if result.otherAccount then
        table.insert(
            lines,
            1,
            "ESOExporter: dropped the stored export from another game account; a file holds one account's data."
        )
    end
    for _, failure in ipairs(result.failed) do
        lines[#lines + 1] = "ESOExporter: " .. failure.id .. " failed: " .. failure.message
    end
    return lines
end

-- A saved string of 2000 characters or more is dropped by the game, and a failure's message can be long.
local NOTE_LINE_BYTES = 500

--- The summary to keep over a reload and print after it.
function Commands.ReloadNote(result)
    local lines = Commands.Summary(result, true)
    for i, line in ipairs(lines) do
        lines[i] = line:sub(1, NOTE_LINE_BYTES)
    end
    return lines
end

ESOExporter = ESOExporter or {}
ESOExporter.Commands = Commands
return Commands
