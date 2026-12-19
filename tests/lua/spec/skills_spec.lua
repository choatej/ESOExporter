-- The skills extractors (src/ESOExporter/Extractors/Skills.lua), run through the add-on as the game
-- loads it, against the stand-in skills in eso_stubs.lua (whose ids are made up).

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
    SLASH_COMMANDS["/eox"]("save character.skills." .. topic)
    local character = ((ESOExporterData or {}).characters or {})[CHARACTER]
    local entry = character and character.topics["character.skills." .. topic]
    return entry and entry.data
end

describe("skills extractors", function()
    before_each(function()
        ESOExporter = nil
        ESOExporterData = nil
        LibAsync = nil
    end)

    it("records every line and ability, bought or not", function()
        local data = save("lines", {
            skillPoints = 3,
            skyShards = 12,
            skills = {
                {
                    {
                        id = 35,
                        classId = 6,
                        abilities = {
                            {
                                id = 101,
                                purchased = true,
                                progression = { index = 7, id = 70, base = 100, morph = 1, rank = 4 },
                            },
                            { id = 102, passive = true, upgrade = { 1, 2 } },
                        },
                    },
                },
                { { id = 40, abilities = { { id = 201, crafted = 5 } } } },
            },
        })
        eq(data.availableSkillPoints, 3)
        eq(data.skyShards, 12)
        eq(#data.lines, 2)
        eq(data.lines[1].classId, 6)
        eq(data.lines[2].classId, nil)
        eq(data.lines[2].type, 2)
        eq(data.lines[1].abilities[1], {
            index = 1,
            abilityId = 101,
            earnedRank = 1,
            passive = false,
            ultimate = false,
            purchased = true,
            progressionIndex = 7,
            progressionId = 70,
            baseAbilityId = 100,
            morph = 1,
            rank = 4,
        })
        eq(data.lines[1].abilities[2], {
            index = 2,
            abilityId = 102,
            earnedRank = 1,
            passive = true,
            ultimate = false,
            purchased = false,
            upgradeLevel = 1,
            maxUpgradeLevel = 2,
        })
        eq(data.lines[2].abilities[1].craftedAbilityId, 5)
        eq(data.lines[2].abilities[1].scriptIds, { 6, 7, 0 })
    end)

    it("records filled bar slots with scribing scripts and leaves empty bars out", function()
        local data = save("bars", {
            activeCategory = 1,
            progressionOf = { [101] = 7 },
            bars = {
                [0] = { [3] = { type = 1, id = 101 }, [8] = { type = 9, id = 5 } },
                [8] = { [4] = { type = 1, id = 300 } },
            },
        })
        eq(data.activeCategory, 1)
        eq(data.bars, {
            {
                category = 0,
                slots = {
                    { index = 3, type = 1, id = 101, abilityId = 101, progressionIndex = 7 },
                    { index = 8, type = 9, id = 5, abilityId = 1005, craftedAbilityId = 5, scriptIds = { 6, 7, 0 } },
                },
            },
            { category = 8, slots = { { index = 4, type = 1, id = 300, abilityId = 300 } } },
        })
    end)

    it("skips a bar whose category the game does not define", function()
        local data = save("bars", { bars = { [0] = { [3] = { type = 1, id = 101 } } } }, function()
            HOTBAR_CATEGORY_OVERLOAD = nil
        end)
        eq(#data.bars, 1)
    end)
end)
