-- Helpers for loading project source into a test, and stand-ins for the parts of the ESO
-- environment that code touches at load time. Add a stub here when a module needs one, and
-- keep each stub as small as the module's use of it. Pure code (such as the export library)
-- needs none.

local Stubs = {}

-- Directory of the repository root, set by the runner.
Stubs.root = "."

-- Load one source file (path relative to the repository root) into the current globals and
-- return whatever the chunk returns.
function Stubs.Load(relativePath)
    local chunk, err = loadfile(Stubs.root .. "/" .. relativePath)
    if not chunk then
        error("cannot load " .. relativePath .. ": " .. tostring(err), 2)
    end
    return chunk()
end

-- Load every file an add-on's manifest lists, in manifest order, the way the game does.
-- `folder` is the add-on folder relative to the repository root, e.g. "src/ESOExporter".
function Stubs.LoadAddOn(folder)
    local name = folder:match("([^/]+)$")
    local manifest = assert(io.open(Stubs.root .. "/" .. folder .. "/" .. name .. ".txt", "r"))
    local text = manifest:read("*a")
    manifest:close()
    for line in text:gmatch("[^\r\n]+") do
        local file = line:match("^%s*(.-)%s*$")
        if file ~= "" and not file:match("^[#;]") then
            Stubs.Load(folder .. "/" .. file)
        end
    end
    return text
end

-- Every DerivedStats constant in the API 101050 documentation except STAT_NONE, STAT_DEPRECATED_*
-- and STAT_DAMAGE_RESIST_START; the stats spec checks that the extractor exports each exactly once.
Stubs.STAT_NAMES = {
    "STAT_HEALTH_MAX",
    "STAT_HEALTH_REGEN_COMBAT",
    "STAT_HEALTH_REGEN_IDLE",
    "STAT_MAGICKA_MAX",
    "STAT_MAGICKA_REGEN_COMBAT",
    "STAT_MAGICKA_REGEN_IDLE",
    "STAT_STAMINA_MAX",
    "STAT_STAMINA_REGEN_COMBAT",
    "STAT_STAMINA_REGEN_IDLE",
    "STAT_POWER",
    "STAT_SPELL_POWER",
    "STAT_WEAPON_AND_SPELL_DAMAGE",
    "STAT_CRITICAL_STRIKE",
    "STAT_SPELL_CRITICAL",
    "STAT_CRITICAL_CHANCE",
    "STAT_PHYSICAL_PENETRATION",
    "STAT_SPELL_PENETRATION",
    "STAT_OFFENSIVE_PENETRATION",
    "STAT_HEALING_DONE",
    "STAT_PHYSICAL_RESIST",
    "STAT_SPELL_RESIST",
    "STAT_CRITICAL_RESISTANCE",
    "STAT_ARMOR_RATING",
    "STAT_MITIGATION",
    "STAT_SPELL_MITIGATION",
    "STAT_BLOCK",
    "STAT_DODGE",
    "STAT_HEALING_TAKEN",
    "STAT_DAMAGE_RESIST_BLEED",
    "STAT_DAMAGE_RESIST_COLD",
    "STAT_DAMAGE_RESIST_DISEASE",
    "STAT_DAMAGE_RESIST_EARTH",
    "STAT_DAMAGE_RESIST_FIRE",
    "STAT_DAMAGE_RESIST_GENERIC",
    "STAT_DAMAGE_RESIST_MAGIC",
    "STAT_DAMAGE_RESIST_OBLIVION",
    "STAT_DAMAGE_RESIST_PHYSICAL",
    "STAT_DAMAGE_RESIST_POISON",
    "STAT_DAMAGE_RESIST_SHOCK",
    "STAT_DAMAGE_RESIST_DROWN",
    "STAT_MISS",
    "STAT_ATTACK_POWER",
    "STAT_MOUNT_STAMINA_MAX",
    "STAT_MOUNT_STAMINA_REGEN_COMBAT",
    "STAT_MOUNT_STAMINA_REGEN_MOVING",
}

-- Install the game globals ESOExporter.lua uses. Returns a handle: `fire(event, ...)` calls the
-- handlers registered for an event, and `printed` collects chat lines. `values` overrides the
-- answers the game functions give.
function Stubs.Game(values)
    values = values or {}
    local game = { handlers = {}, printed = {} }
    function game.fire(event, ...)
        for _, handler in pairs(game.handlers[event] or {}) do
            handler(event, ...)
        end
    end

    _G.EVENT_ADD_ON_LOADED = 65536
    _G.EVENT_MANAGER = {
        RegisterForEvent = function(_, namespace, event, handler)
            game.handlers[event] = game.handlers[event] or {}
            game.handlers[event][namespace] = handler
        end,
        UnregisterForEvent = function(_, namespace, event)
            if game.handlers[event] then
                game.handlers[event][namespace] = nil
            end
        end,
    }
    _G.SLASH_COMMANDS = {}
    _G.CHAT_ROUTER = {
        AddSystemMessage = function(_, line)
            game.printed[#game.printed + 1] = line
        end,
    }
    _G.GetAPIVersion = function()
        return values.apiVersion or 101051
    end
    _G.GetESOVersionString = function()
        return values.gameVersion or "eso.live.12.1.7.3318083"
    end
    _G.GetWorldName = function()
        return values.server or "NA Megaserver"
    end
    _G.GetCurrentCharacterId = function()
        return values.characterId or "4500000000000001"
    end
    _G.GetUnitName = function()
        return values.characterName or "Test Character One"
    end
    _G.GetTimeStamp = function()
        return values.timestamp or 1795000000
    end
    local identity = values.identity or {}
    _G.GetUnitRaceId = function()
        return identity.raceId or 1
    end
    _G.GetUnitClassId = function()
        return identity.classId or 2
    end
    _G.GetUnitGender = function()
        return identity.gender or 2
    end
    _G.GetUnitAlliance = function()
        return identity.alliance or 1
    end
    _G.GetUnitLevel = function()
        return identity.level or 50
    end
    _G.GetPlayerChampionPointsEarned = function()
        return identity.championPoints or 810
    end

    -- Stats. The ids are stand-ins (the API documentation names the constants but not their
    -- values): each constant gets its position in STAT_NAMES, and a stat reads `id * 100` without
    -- bonuses and `id * 100 + 50` with them, unless values.stats[id] = { value = v, base = b }.
    for i, name in ipairs(Stubs.STAT_NAMES) do
        _G[name] = i
    end
    _G.STAT_BONUS_OPTION_DONT_APPLY_BONUS = 0
    _G.STAT_BONUS_OPTION_APPLY_BONUS = 1
    _G.ATTRIBUTE_HEALTH = 1
    _G.ATTRIBUTE_MAGICKA = 2
    _G.ATTRIBUTE_STAMINA = 3
    local stats = values.stats or {}
    _G.GetPlayerStat = function(stat, option)
        local given = stats[stat]
        local applied = option == _G.STAT_BONUS_OPTION_APPLY_BONUS
        if given then
            return applied and given.value or given.base
        end
        return stat * 100 + (applied and 50 or 0)
    end
    local spent = values.attributePoints or { 10, 44, 10 }
    _G.GetAttributeSpentPoints = function(attribute)
        return spent[attribute] or 0
    end
    _G.GetAttributeUnspentPoints = function()
        return values.unspentPoints or 0
    end
    return game
end

return Stubs
