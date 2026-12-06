-- The champion point extractors (src/ESOExporter/Extractors/ChampionPoints.lua), run through the
-- add-on as the game loads it, against the stand-in champion tree in eso_stubs.lua (ids made up).

local CHARACTER = "4500000000000001"

local function save(topic, values, adjust)
    local game = ESO.Game(values)
    if adjust then
        adjust()
    end
    ESO.LoadAddOn("src/LibExportStore")
    ESO.LoadAddOn("src/ESOExporterData")
    ESO.LoadAddOn("src/ESOExporter")
    game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
    SLASH_COMMANDS["/eox"]("save character.champion_points." .. topic)
    local character = ((ESOExporterData or {}).characters or {})[CHARACTER]
    local entry = character and character.topics["character.champion_points." .. topic]
    return entry and entry.data
end

local TREE = {
    unlocked = true,
    xp = 12345,
    disciplines = {
        {
            id = 1,
            type = 1,
            spent = 300,
            unspent = 5,
            stars = {
                { id = 11, type = 2, abilityId = 9001, points = 50, max = 100 },
                { id = 12, type = 0, abilityId = 9002, points = 0, max = 100 },
            },
        },
        { id = 2, type = 2, spent = 0, unspent = 0, stars = { { id = 21, type = 1, abilityId = 9003, max = 1 } } },
    },
}

describe("champion point extractors", function()
    before_each(function()
        ESOExporter = nil
        ESOExporterData = nil
        LibAsync = nil
    end)

    it("records every discipline and every star, those without points too", function()
        local data = save("assigned", { champion = TREE, identity = { championPoints = 1234 } })
        eq(data.unlocked, true)
        eq(data.pointsEarned, 1234)
        eq(data.xp, 12345)
        eq(#data.disciplines, 2)
        eq(data.disciplines[1], {
            index = 1,
            id = 1,
            type = 1,
            spentPoints = 300,
            unspentPoints = 5,
            stars = {
                { index = 1, id = 11, type = 2, abilityId = 9001, points = 50, maxPoints = 100 },
                { index = 2, id = 12, type = 0, abilityId = 9002, points = 0, maxPoints = 100 },
            },
        })
        eq(data.disciplines[2].stars[1], { index = 1, id = 21, type = 1, abilityId = 9003, points = 0, maxPoints = 1 })
    end)

    it("answers with no disciplines when the game lists none", function()
        local data = save("assigned", {})
        eq(data.unlocked, false)
        eq(#data.disciplines, 0)
    end)

    it("records the filled champion bar slots with the discipline each requires", function()
        local champion = {
            bar = { first = 1, last = 4, slots = { [1] = { id = 11, discipline = 1 }, [3] = { id = 21 } } },
        }
        local data = save("slotted", { champion = champion })
        eq(data.slots, { { index = 1, id = 11, disciplineId = 1 }, { index = 3, id = 21 } })
    end)

    it("answers with no slots when the bar is empty", function()
        local data = save("slotted", { champion = { bar = { first = 1, last = 4, slots = {} } } })
        eq(#data.slots, 0)
    end)

    it("records no slots when the game does not define the champion bar's category", function()
        local champion = { bar = { first = 1, last = 4, slots = { [1] = { id = 11 } } } }
        local data = save("slotted", { champion = champion }, function()
            HOTBAR_CATEGORY_CHAMPION = nil
        end)
        eq(#data.slots, 0)
    end)
end)
