-- The stats extractors (src/ESOExporter/Extractors/Stats.lua), run through the add-on as the game
-- loads it, against the stand-in stats in eso_stubs.lua (whose ids are made up).

local CHARACTER = "4500000000000001"
local G = _G -- the stand-in game constants are globals the stubs install

-- The stand-in id of a stat constant, usable before the stubs are installed.
local function idOf(name)
    for i, known in ipairs(ESO.STAT_NAMES) do
        if known == name then
            return i
        end
    end
    error("no stand-in for " .. name)
end

local function loadGame(values)
    local game = ESO.Game(values)
    ESO.LoadAddOn("src/LibExportStore")
    ESO.LoadAddOn("src/ESOExporterData")
    ESO.LoadAddOn("src/ESOExporter")
    game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
    return game
end

local function data(id)
    return ESOExporterData.characters[CHARACTER].topics[id].data
end

local function record(name)
    local stat = G[name]
    return { stat = stat, value = stat * 100 + 50, base = stat * 100 }
end

local function statIds(records)
    local ids = {}
    for i, r in ipairs(records) do
        ids[i] = r.stat
    end
    return ids
end

describe("stats extractors", function()
    before_each(function()
        ESOExporter = nil
        ESOExporterData = nil
        LibAsync = nil
    end)

    it("store resources grouped by attribute: points, then each stat with and without bonuses", function()
        loadGame({ attributePoints = { 10, 44, 10 }, unspentPoints = 2 })
        SLASH_COMMANDS["/eox"]("save character.stats.resources")
        local resources = data("character.stats.resources")
        eq(resources.unspentPoints, 2)
        eq(#resources.resources, 3)
        eq(resources.resources[2], {
            attribute = G.ATTRIBUTE_MAGICKA,
            points = 44,
            stats = {
                record("STAT_MAGICKA_MAX"),
                record("STAT_MAGICKA_REGEN_COMBAT"),
                record("STAT_MAGICKA_REGEN_IDLE"),
            },
        })
        eq(resources.resources[1].attribute, G.ATTRIBUTE_HEALTH)
        eq(resources.resources[1].points, 10)
        eq(
            statIds(resources.resources[1].stats),
            { G.STAT_HEALTH_MAX, G.STAT_HEALTH_REGEN_COMBAT, G.STAT_HEALTH_REGEN_IDLE }
        )
        eq(resources.resources[3].attribute, G.ATTRIBUTE_STAMINA)
        eq(
            statIds(resources.resources[3].stats),
            { G.STAT_STAMINA_MAX, G.STAT_STAMINA_REGEN_COMBAT, G.STAT_STAMINA_REGEN_IDLE }
        )
    end)

    it("store offense and defense as lists of raw stat records in a fixed order", function()
        loadGame({ stats = { [idOf("STAT_POWER")] = { value = 5000, base = 3000 } } })
        SLASH_COMMANDS["/eox"]("save character.stats.offense character.stats.defense")
        local offense = data("character.stats.offense").stats
        eq(#offense, 11)
        eq(offense[1], { stat = G.STAT_POWER, value = 5000, base = 3000 })
        eq(offense[2], record("STAT_SPELL_POWER"))
        eq(offense[10].stat, G.STAT_HEALING_DONE)
        eq(offense[11].stat, G.STAT_ATTACK_POWER)
        local defense = data("character.stats.defense").stats
        eq(#defense, 22)
        eq(defense[1], record("STAT_PHYSICAL_RESIST"))
        eq(defense[22].stat, G.STAT_DAMAGE_RESIST_SHOCK)
    end)

    it("skip a constant the game does not define, and keep the rest", function()
        local game = loadGame()
        G.STAT_CRITICAL_CHANCE = nil
        G.ATTRIBUTE_STAMINA = nil
        SLASH_COMMANDS["/eox"]("save character.stats")
        local offense = data("character.stats.offense").stats
        eq(#offense, 10)
        falsy(statIds(offense)[6] == idOf("STAT_CRITICAL_CHANCE"))
        eq(#data("character.stats.resources").resources, 2)
        truthy(game.printed[1]:find("saved 3 topics", 1, true), game.printed[1])
    end)

    it("keep the mount's stamina stats beside the attribute groups", function()
        loadGame()
        SLASH_COMMANDS["/eox"]("save character.stats.resources")
        eq(data("character.stats.resources").otherStats, {
            record("STAT_MOUNT_STAMINA_MAX"),
            record("STAT_MOUNT_STAMINA_REGEN_COMBAT"),
            record("STAT_MOUNT_STAMINA_REGEN_MOVING"),
        })
    end)

    it("export every known stat constant exactly once across the three topics", function()
        loadGame()
        SLASH_COMMANDS["/eox"]("save character.stats")
        local resources = data("character.stats.resources")
        local count = {}
        local function tally(records)
            for _, r in ipairs(records) do
                count[r.stat] = (count[r.stat] or 0) + 1
            end
        end
        for _, group in ipairs(resources.resources) do
            tally(group.stats)
        end
        tally(resources.otherStats)
        tally(data("character.stats.offense").stats)
        tally(data("character.stats.defense").stats)
        for _, name in ipairs(ESO.STAT_NAMES) do
            eq(count[G[name]], 1, name)
        end
    end)

    it("are part of a plain save", function()
        loadGame()
        SLASH_COMMANDS["/eox"]("save")
        local topics = ESOExporterData.characters[CHARACTER].topics
        truthy(topics["character.stats.resources"])
        truthy(topics["character.stats.offense"])
        truthy(topics["character.stats.defense"])
    end)
end)
