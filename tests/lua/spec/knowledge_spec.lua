-- The crafting, progression and quest extractors, run through the add-on as the game loads it. The
-- game functions they use are stubbed here; all ids are made up.
-- luacheck: ignore 111 113 (it defines the game functions it stubs)

local CHARACTER = "4500000000000001"

local function stub()
    GetNumRecipeLists = function()
        return 1
    end
    GetRecipeListInfo = function()
        return "List", 2
    end
    GetRecipeInfo = function(_, index)
        return index == 1, "Name", 2, 1, 1, 0, 1, 100 + index
    end

    GetNumSmithingResearchLines = function(craft)
        return craft == CRAFTING_TYPE_CLOTHIER and 1 or 0
    end
    GetMaxSimultaneousSmithingResearch = function()
        return 3
    end
    GetSmithingResearchLineInfo = function()
        return "Line", "icon", 2, 0
    end
    GetSmithingResearchLineTraitInfo = function(_, _, index)
        return 10 + index, "Description", index == 1
    end
    GetSmithingResearchLineTraitTimes = function(_, _, index)
        if index == 2 then
            return 600, 300
        end
    end

    GetNumLoreCategories = function()
        return 1
    end
    GetLoreCategoryInfo = function()
        return "Category", 1, 7
    end
    GetLoreCollectionInfo = function()
        return "Collection", "Description", 1, 2, false, "icon", 70
    end
    GetLoreBookInfo = function(_, _, book)
        return "Title", "icon", book == 1, 700 + book
    end

    GetUnitXP = function()
        return 100
    end
    GetUnitXPMax = function()
        return 1000
    end
    GetPlayerChampionXP = function()
        return 2000
    end
    GetEnlightenedPool = function()
        return 50
    end
    IsEnlightenedAvailableForAccount = function()
        return true
    end

    IsValidQuestIndex = function(index)
        return index == 3
    end
    GetJournalQuestInfo = function()
        return "Name", "Background", "Step", 1, "", false, true, 50, false, 0, 0
    end
    GetJournalQuestId = function()
        return 900
    end
    GetJournalQuestType = function()
        return 2
    end
    GetJournalQuestRepeatType = function()
        return 0
    end
    GetNextCompletedQuestId = function(last)
        if not last then
            return 800
        end
    end
    GetCompletedQuestInfo = function()
        return "Name", 1
    end
end

local function save(topic)
    ESOExporter, ESOExporterData, ESOExporterSettings, LibAsync = nil, nil, nil, nil
    local game = ESO.Game({})
    stub()
    ESO.LoadAddOn("src/LibExportStore")
    ESO.LoadAddOn("src/ESOExporterData")
    ESO.LoadAddOn("src/ESOExporter")
    game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
    SLASH_COMMANDS["/eox"]("save " .. topic)
    local character = (ESOExporterData.characters or {})[CHARACTER]
    local entry = character and character.topics[topic]
    return entry and entry.data
end

describe("knowledge extractors", function()
    it("lists every recipe, known or not", function()
        eq(save("character.crafting.recipes").recipes, {
            { list = 1, index = 1, known = true, itemId = 101 },
            { list = 1, index = 2, known = false, itemId = 102 },
        })
    end)

    it("records trait research, with times only for a trait being researched", function()
        local crafts = save("character.crafting.research").crafts
        eq(#crafts, 4)
        eq(crafts[2].maxResearch, 3)
        eq(crafts[2].lines, {
            {
                index = 1,
                traits = {
                    { trait = 11, known = true },
                    { trait = 12, known = false, duration = 600, remaining = 300 },
                },
            },
        })
    end)

    it("records every lore book by collection", function()
        eq(save("character.crafting.motifs").collections, {
            {
                categoryId = 7,
                collectionId = 70,
                books = { { bookId = 701, known = true }, { bookId = 702, known = false } },
            },
        })
    end)

    it("records experience and enlightenment", function()
        eq(save("character.progression"), {
            xp = 100,
            xpMax = 1000,
            championXP = 2000,
            enlightenedPool = 50,
            enlightenedAvailable = true,
        })
    end)

    it("records the journal's quests", function()
        eq(save("character.quests.journal").quests, {
            {
                index = 3,
                id = 900,
                type = 2,
                repeatType = 0,
                level = 50,
                stepType = 1,
                completed = false,
                tracked = true,
            },
        })
    end)

    it("walks the completed quests", function()
        eq(save("character.quests.completed").quests, { { id = 800, type = 1 } })
    end)
end)
