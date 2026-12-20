-- The id-to-name tables: what is collected from stored data, when a table is made again, and the
-- add-on filling them on a save and on `/eox names`.

ESO.Load("src/ESOExporter/Names.lua")
local Names = ESOExporter.Names

local INFO = { apiVersion = 101051, gameVersion = "12.1.7", language = "en" }

local function entry(data)
    return { kind = "data", data = data, report = {} }
end

local function container()
    return {
        meta = {},
        characters = {
            ["1"] = {
                name = "One",
                topics = {
                    ["character.identity"] = entry({ raceId = 7, classId = 2, gender = 1, alliance = 3, lfgRole = 1 }),
                    ["character.equipment.worn"] = entry({
                        items = { { slot = 0, link = "|H0:item:45:1|h|h", setId = 19, finalEnchantId = 5 } },
                    }),
                },
            },
        },
    }
end

local resolvers = setmetatable({}, {
    __index = function(_, kind)
        return function(id)
            return kind .. " " .. tostring(id)
        end
    end,
})

local function fill(target, info, options)
    local pending = Names.Plan(target, info, options)
    Names.Resolve(target, pending, resolvers)
    return pending
end

describe("Names", function()
    it("names the ids in the stored data, under string keys", function()
        local target = container()
        fill(target, INFO)
        local kinds = target.names.kinds
        eq(kinds.races["7"], "races 7")
        eq(kinds.sets["19"], "sets 19")
        eq(kinds.items["45"], "items 45")
        eq(kinds.enchants["5"], "enchants 5")
        eq(kinds.equip_slots["0"], "equip_slots 0")
        eq(target.names.meta.language, "en")
    end)

    it("does not name id 0, except as an equipment slot", function()
        local target = container()
        target.characters["1"].topics["character.equipment.worn"].data.items[1].weaponType = 0
        fill(target, INFO)
        eq(target.names.kinds.weapon_types, nil)
        eq(target.names.kinds.equip_slots["0"], "equip_slots 0")
    end)

    it("asks only for what is missing on a later save", function()
        local target = container()
        fill(target, INFO)
        eq(#fill(target, INFO), 0)
        target.characters["1"].topics["character.identity"].data.raceId = 8
        local pending = fill(target, INFO)
        eq(#pending, 1)
        eq(target.names.kinds.races["7"], "races 7", "the old name stays")
        eq(target.names.kinds.races["8"], "races 8")
    end)

    it("makes the tables again when the API, game version or language changes", function()
        for _, change in ipairs({ { apiVersion = 101052 }, { gameVersion = "12.2.0" }, { language = "de" } }) do
            local target = container()
            fill(target, INFO)
            target.names.kinds.races["99"] = "gone"
            local info = {}
            for key, value in pairs(INFO) do
                info[key] = change[key] or value
            end
            fill(target, info)
            eq(target.names.kinds.races["99"], nil)
            eq(target.names.kinds.races["7"], "races 7")
        end
    end)

    it("rebuilds only the tables named", function()
        local target = container()
        fill(target, INFO)
        target.names.kinds.races["7"] = "old"
        target.names.kinds.sets["19"] = "old"
        fill(target, INFO, { rebuild = { "sets" } })
        eq(target.names.kinds.sets["19"], "sets 19")
        eq(target.names.kinds.races["7"], "old")
    end)

    it("looks at one topic when asked, unless the tables are stale", function()
        local target = container()
        eq(#Names.Plan(target, INFO, { topic = "character.identity" }) > 5, true, "stale: everything")
        fill(target, INFO)
        target.names.kinds.sets = nil
        eq(#Names.Plan(target, INFO, { topic = "character.identity" }), 0)
    end)

    it("leaves out an empty name and counts a lookup that raises", function()
        local target = container()
        local pending = Names.Plan(target, INFO)
        local failed = Names.Resolve(target, pending, {
            races = function()
                return ""
            end,
            classes = function()
                error("no such function")
            end,
        })
        eq(failed, 1)
        eq(target.names.kinds.races, nil)
    end)

    it("accepts only the table names it knows", function()
        eq(#Names.ParseKinds({ "sets", "races" }), 2)
        local kinds, word = Names.ParseKinds({ "sets", "nonsense" })
        eq(kinds, nil)
        eq(word, "nonsense")
    end)
end)

describe("ESOExporter names", function()
    before_each(function()
        ESOExporter = nil
        ESOExporterData = nil
        ESOExporterSettings = nil
        LibAsync = nil
        LibAddonMenu2 = nil
    end)

    local function start(values)
        local game = ESO.Game(values)
        ESO.LoadAddOn("src/LibExportStore")
        ESO.LoadAddOn("src/ESOExporterData")
        ESO.LoadAddOn("src/ESOExporter")
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        return game
    end

    local function lastLine(game)
        return game.printed[#game.printed]
    end

    it("stores names with a save", function()
        start()
        SLASH_COMMANDS["/eox"]("save character.identity")
        eq(ESOExporterData.names.kinds.races["1"], "race 1")
        eq(ESOExporterData.names.meta.apiVersion, 101051)
    end)

    it("finds an emote's name by its place in the list, not its id", function()
        start()
        ESOExporterData = {
            meta = {},
            characters = {
                ["1"] = {
                    name = "One",
                    topics = { ["character.wheels.emote"] = entry({ slots = { { index = 1, id = 7 } } }) },
                },
            },
        }
        SLASH_COMMANDS["/eox"]("names emotes")
        eq(ESOExporterData.names.kinds.emotes["7"], "emote 1007")
    end)

    it("reads names again on request, all of them or one table", function()
        local game = start()
        SLASH_COMMANDS["/eox"]("save character.identity")
        ESOExporterData.names.kinds.races["1"] = "old"
        ESOExporterData.names.kinds.classes["2"] = "old"
        SLASH_COMMANDS["/eox"]("names races")
        eq(ESOExporterData.names.kinds.races["1"], "race 1")
        eq(ESOExporterData.names.kinds.classes["2"], "old")
        SLASH_COMMANDS["/eox"]("names")
        eq(ESOExporterData.names.kinds.classes["2"], "class 2")
        truthy(lastLine(game):find("read 5 names again", 1, true))
    end)

    it("says when there is nothing to name, or no such table", function()
        local game = start()
        SLASH_COMMANDS["/eox"]("names")
        truthy(lastLine(game):find("nothing is stored", 1, true))
        SLASH_COMMANDS["/eox"]("names nonsense")
        truthy(lastLine(game):find("no 'nonsense' table", 1, true))
    end)

    it("drops the names with a clear", function()
        start()
        SLASH_COMMANDS["/eox"]("save character.identity")
        SLASH_COMMANDS["/eox"]("clear all")
        eq(ESOExporterData.names, nil)
    end)
end)
