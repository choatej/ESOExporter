-- ESOExporter.Cleanup
-- Stored exports stay in memory until they are cleared. This is the pure half of managing them:
-- how much is stored, the login reminder's wording, and removing old entries. Uses
-- LibExportStore; no game calls.

local Cleanup = {}

local DAY = 24 * 60 * 60

-- Roughly what one stored value costs in the SavedVariables file, beside its string bytes
-- (measured on a real export of about 650 KB).
local BYTES_PER_NODE = 60

local function plural(count, one, many)
    return count .. " " .. (count == 1 and one or many)
end

--- What is stored: LibExportStore's summary, with the name tables added to its size.
function Cleanup.Summary(container)
    local summary = LibExportStore.Summarize(container)
    local count, bytes = ESOExporter.Names.Count(container)
    summary.nodes = summary.nodes + count
    summary.stringBytes = summary.stringBytes + bytes
    return summary
end

--- The estimated size in the file, as "about 640 KB" or "about 1.2 MB".
function Cleanup.Size(summary)
    local bytes = summary.stringBytes + summary.nodes * BYTES_PER_NODE
    if bytes < 1024 * 1024 then
        return "about " .. math.max(1, math.floor(bytes / 1024 + 0.5)) .. " KB"
    end
    return string.format("about %.1f MB", bytes / (1024 * 1024))
end

--- The login reminder line, or nil when nothing is stored.
function Cleanup.Reminder(summary)
    if summary.entries == 0 then
        return nil
    end
    return "ESOExporter: "
        .. plural(summary.entries, "topic", "topics")
        .. " stored ("
        .. Cleanup.Size(summary)
        .. "). "
        .. ESOExporter.Commands.Command("/eox clear character")
        .. " or "
        .. ESOExporter.Commands.Command("/eox clear all")
        .. " to remove."
end

--- The reply to `status`: what is stored, for whom, how big and how old.
function Cleanup.Status(container, characterId, now)
    local summary = Cleanup.Summary(container)
    if summary.entries == 0 then
        return "ESOExporter: nothing is stored."
    end
    local characters = type(container.characters) == "table" and container.characters or {}
    local mine = LibExportStore.Summarize(characters[characterId]).entries
    local account = LibExportStore.Summarize(container.account).entries
    local line = "ESOExporter: "
        .. plural(summary.entries, "topic", "topics")
        .. " stored, "
        .. Cleanup.Size(summary)
        .. " (this character "
        .. mine
        .. ", other characters "
        .. (summary.entries - mine - account)
        .. ", account "
        .. account
        .. ")."
    if summary.newest then
        local days = math.floor((now - summary.newest) / DAY)
        line = line .. " Last saved " .. (days < 1 and "today." or plural(days, "day", "days") .. " ago.")
    end
    return line
end

-- Remove the old entries of one owner (the account, or a character). Returns how many, and
-- whether anything is left.
local function prune(owner, cutoff)
    local removed, left = 0, false
    local topics = type(owner) == "table" and owner.topics
    if type(topics) ~= "table" then
        return 0, false
    end
    for id, entry in pairs(topics) do
        -- An entry with no time is kept: its age cannot be known.
        if type(entry) == "table" and type(entry.timestamp) == "number" and entry.timestamp < cutoff then
            topics[id] = nil
            removed = removed + 1
        else
            left = true
        end
    end
    return removed, left
end

--- Remove, in place, the entries saved more than `days` days before `now`, and the account or
-- character tables that leaves empty. Returns the container, which keeps its `meta` and is never
-- nil here (the game does not write a SavedVariables file whose global is nil), and how many
-- entries went. `days` of 0 or nil removes nothing.
function Cleanup.RemoveOlderThan(container, days, now)
    if type(container) ~= "table" or type(days) ~= "number" or days <= 0 then
        return container, 0
    end
    local cutoff = now - days * DAY
    local removed = 0
    if container.account then
        local count, some = prune(container.account, cutoff)
        removed = removed + count
        if not some then
            container.account = nil
        end
    end
    for characterId, character in pairs(container.characters or {}) do
        local count, some = prune(character, cutoff)
        removed = removed + count
        if not some then
            container.characters[characterId] = nil
        end
    end
    if type(container.characters) == "table" and next(container.characters) == nil then
        container.characters = nil
    end
    -- With nothing left there is nothing for the names to name.
    if removed > 0 and not (container.account or container.characters) then
        container.names = nil
    end
    return container, removed
end

--- Remove, in place, one character's stored topics. The account's and other characters' stay, and so
-- does `meta`, which says whose server the rest is from. Returns the container and how many topics
-- went.
function Cleanup.RemoveCharacter(container, characterId)
    local characters = type(container) == "table" and container.characters
    if not characters or not characters[characterId] then
        return container, 0
    end
    local removed = LibExportStore.Summarize(characters[characterId]).entries
    characters[characterId] = nil
    if next(characters) == nil then
        container.characters = nil
    end
    -- With nothing left there is nothing for the names to name.
    if LibExportStore.Summarize(container).entries == 0 then
        container.names = nil
    end
    return container, removed
end

ESOExporter = ESOExporter or {}
ESOExporter.Cleanup = Cleanup
return Cleanup
