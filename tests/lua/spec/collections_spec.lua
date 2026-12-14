-- The achievement, collectible, title and antiquity extractors, run through the add-on as the game
-- loads it. The game functions they use are stubbed here; all ids are made up.
-- luacheck: ignore 111 113 (it defines the game functions it stubs)

local CHARACTER = "4500000000000001"

-- One top category with one listed achievement and collectible of its own and one in a
-- subcategory. Achievement 1 starts the line 1 -> 2; achievement 3 has no line.
local function stub()
    GetNumAchievementCategories = function()
        return 1
    end
    GetAchievementCategoryInfo = function()
        return "Category", 1, 1
    end
    GetAchievementSubCategoryInfo = function()
        return "Sub", 1
    end
    GetAchievementId = function(_, sub)
        return sub and 3 or 2
    end
    GetFirstAchievementInLine = function(id)
        return id == 2 and 1 or 0
    end
    GetNextAchievementInLine = function(id)
        return id == 1 and 2 or 0
    end
    GetAchievementInfo = function(id)
        return "Name", "Description", 5, "icon", id == 1
    end
    GetAchievementTimestamp = function()
        return 1790000000
    end
    GetAchievementNumCriteria = function(id)
        return id == 2 and 2 or 0
    end
    GetAchievementCriterion = function(_, index)
        return "Criterion", index, 10
    end
    GetEarnedAchievementPoints = function()
        return 5
    end

    GetNumCollectibleCategories = function()
        return 1
    end
    GetCollectibleCategoryInfo = function()
        return "Category", 1, 1
    end
    GetCollectibleSubCategoryInfo = function()
        return "Sub", 1
    end
    GetCollectibleId = function(_, sub)
        return sub and 8 or 7
    end
    GetCollectibleNickname = function(id)
        return id == 7 and "Biscuit" or ""
    end
    GetCollectibleDefaultNickname = function()
        return ""
    end
    GetCollectibleCategoryType = function()
        return 2
    end
    IsCollectibleUnlocked = function(id)
        return id == 7
    end

    GetNumTitles = function()
        return 2
    end
    GetTitle = function(index)
        return "Title " .. index
    end
    GetCurrentTitleIndex = function()
        return 2
    end

    GetNextAntiquityId = function(last)
        if not last then
            return 41
        end
        return last == 41 and 42 or nil
    end
    GetNumAntiquitiesRecovered = function(id)
        return id == 41 and 2 or 0
    end
    GetNumAntiquityLoreEntries = function()
        return 3
    end
    GetNumAntiquityLoreEntriesAcquired = function()
        return 1
    end
    DoesAntiquityHaveLead = function(id)
        return id == 42
    end
    GetAntiquityLeadTimeRemainingSeconds = function()
        return 3600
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
    local owner = topic:match("^account%.") and ESOExporterData.account or (ESOExporterData.characters or {})[CHARACTER]
    local entry = owner and owner.topics[topic]
    return entry and entry.data
end

describe("collection extractors", function()
    it("walks every achievement line once, with progress only for the unfinished", function()
        local data = save("account.achievements")
        eq(data.earnedPoints, 5)
        eq(data.achievements, {
            { id = 1, completed = true, timestamp = 1790000000 },
            { id = 2, completed = false, criteria = { { 1, 10 }, { 2, 10 } } },
            { id = 3, completed = false, criteria = {} },
        })
    end)

    it("lists locked collectibles too, with a nickname only when given", function()
        eq(save("account.collectibles").collectibles, {
            { id = 7, categoryType = 2, unlocked = true, nickname = "Biscuit" },
            { id = 8, categoryType = 2, unlocked = false },
        })
    end)

    it("records the titles and which one is worn", function()
        eq(save("character.titles"), { current = 2, titles = { "Title 1", "Title 2" } })
    end)

    it("records every antiquity, with the lead of one that has a lead", function()
        eq(save("character.antiquities").antiquities, {
            { id = 41, recovered = 2, loreEntries = 3, loreAcquired = 1 },
            { id = 42, recovered = 0, loreEntries = 3, loreAcquired = 1, hasLead = true, leadSeconds = 3600 },
        })
    end)
end)
