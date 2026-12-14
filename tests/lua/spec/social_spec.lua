-- The guild, house, companion and Alliance War extractors, run through the add-on as the game loads
-- it. The game functions they use are stubbed here; all ids and names are made up.
-- luacheck: ignore 111 113 (it defines the game functions it stubs)

local CHARACTER = "4500000000000001"

local function stub(values)
    GetNumGuilds = function()
        return 1
    end
    GetGuildId = function()
        return 555
    end
    GetPlayerGuildMemberIndex = function()
        return 4
    end
    GetGuildMemberInfo = function(_, member)
        return "@Member", "note", member == 4 and 3 or 1, 1, 0
    end
    GetGuildName = function()
        return "Test Guild One"
    end
    GetGuildAlliance = function()
        return 2
    end
    GetGuildRankId = function(_, rankIndex)
        return rankIndex * 10
    end
    GetGuildInfo = function()
        return 120, 8, "@Leader", 0
    end

    local collectibles = { [1] = { 61, 62 }, [2] = { 71 } }
    GetTotalCollectiblesByCategoryType = function(category)
        return #collectibles[category]
    end
    GetCollectibleIdFromType = function(category, index)
        return collectibles[category][index]
    end
    GetCollectibleNickname = function(id)
        return id == 61 and "Home" or id == 62 and "Default Name" or ""
    end
    GetCollectibleDefaultNickname = function(id)
        return id == 62 and "Default Name" or ""
    end
    IsCollectibleUnlocked = function(id)
        return id ~= 62
    end
    GetCollectibleReferenceId = function(id)
        return id - 57
    end
    GetHousingPrimaryHouse = function()
        return 4
    end

    GetUnitAvARank = function()
        return 10, 1
    end
    GetUnitAvARankPoints = function()
        return 5000
    end
    GetAssignedCampaignId = function()
        return values.campaign or 0
    end
    GetPlayerCampaignRewardTierInfo = function()
        return 1, 10, 100
    end

    HasActiveCompanion = function()
        return values.companion or false
    end
    GetActiveCompanionDefId = function()
        return 1
    end
    GetActiveCompanionLevelInfo = function()
        return 12, 300
    end
    GetCompanionCollectibleId = function()
        return 71
    end
    GetActiveCompanionRapport = function()
        return -5
    end
    GetActiveCompanionRapportLevel = function()
        return 2
    end
    BAG_COMPANION_WORN = 9
    GetBagSize = function()
        return 0
    end
    GetNumBagUsedSlots = function()
        return 0
    end
    GetNumSkillTypes = function()
        return 1
    end
    GetNumCompanionSkillLines = function()
        return 1
    end
    GetCompanionSkillLineId = function()
        return 80
    end
    GetCompanionSkillLineDynamicInfo = function()
        return 3, true, true
    end
    GetCompanionSkillLineXPInfo = function()
        return 100, 200, 150
    end
    GetNumAbilitiesInCompanionSkillLine = function()
        return 1
    end
    GetCompanionAbilityId = function()
        return 9001
    end
    IsCompanionAbilityUnlocked = function()
        return true
    end
    GetCompanionAbilityRankRequired = function()
        return 2
    end
    HOTBAR_CATEGORY_COMPANION = 12
    GetSlotType = function(index)
        return index == 3 and 1 or 0
    end
    GetSlotBoundId = function()
        return 9001
    end
end

local function save(topic, values)
    ESOExporter, ESOExporterData, ESOExporterSettings, LibAsync = nil, nil, nil, nil
    local game = ESO.Game({})
    stub(values or {})
    ESO.LoadAddOn("src/LibExportStore")
    ESO.LoadAddOn("src/ESOExporterData")
    ESO.LoadAddOn("src/ESOExporter")
    game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
    SLASH_COMMANDS["/eox"]("save " .. topic)
    local owner = topic:match("^account%.") and ESOExporterData.account or (ESOExporterData.characters or {})[CHARACTER]
    local entry = owner and owner.topics[topic]
    return entry and entry.data
end

describe("world and social extractors", function()
    it("records the account's own membership, and nothing about other members", function()
        eq(save("account.guilds").guilds, {
            { id = 555, name = "Test Guild One", alliance = 2, rankIndex = 3, rankId = 30, memberCount = 120 },
        })
    end)

    it("lists every house with its id, and the primary one", function()
        eq(save("account.housing"), {
            primaryHouseId = 4,
            houses = {
                { collectibleId = 61, houseId = 4, unlocked = true, nickname = "Home" },
                { collectibleId = 62, houseId = 5, unlocked = false },
            },
        })
    end)

    it("lists the companions", function()
        eq(save("account.companions").companions, { { collectibleId = 71, unlocked = true } })
    end)

    it("records the Alliance War rank, with rewards only when a campaign is assigned", function()
        eq(save("character.pvp"), { rank = 10, subRank = 1, rankPoints = 5000 })
        eq(save("character.pvp", { campaign = 95 }).campaignId, 95)
    end)

    it("stores nothing when no companion is summoned", function()
        falsy(save("character.companion"))
    end)

    it("records the summoned companion", function()
        local data = save("character.companion", { companion = true })
        eq(data.companionId, 1)
        eq(data.rapport, -5)
        eq(data.gear, {})
        eq(data.bar, { { index = 3, id = 9001 } })
        eq(data.skillLines[1].abilities, { { abilityId = 9001, unlocked = true, rankRequired = 2 } })
    end)
end)
