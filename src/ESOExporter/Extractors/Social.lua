-- account.guilds, .housing and .companions, and character.pvp and .companion.
--
-- guilds: { guilds = { { id, name, alliance, rankIndex, rankId, memberCount }, ... } }: the
-- account's own memberships only. No rosters, notes or mail, so no other player is named.
-- housing: { primaryHouseId, houses = { { collectibleId, houseId, unlocked, nickname } } }, every
-- house; nickname only when the player gave one.
-- companions: { companions = { { collectibleId, unlocked, nickname } } }, every companion.
-- pvp: { rank, subRank, rankPoints, campaignId, rewardTier, tierProgress, tierTotal }; the last
-- four only with a campaign assigned.
-- companion: the summoned companion, as the game only answers for that one: { active,
-- companionId, collectibleId, level, experience, rapport, rapportLevel, gear, skillLines, bar }.
-- Only `active` (false) when none is summoned. gear is the companion's worn bag (see
-- Inventory.lua); skillLines = { { type, id, rank, isActive, isDiscovered, lastRankXP,
-- nextRankXP, currentXP, abilities = { { abilityId, unlocked, rankRequired } } } }; bar = { { index, id } }.
--
-- The functions and constants are from the API 101051 documentation.

ESOExporter.Register("account.guilds", function()
    local guilds = {}
    for index = 1, GetNumGuilds() do
        local id = GetGuildId(index)
        local _, _, rankIndex = GetGuildMemberInfo(id, GetPlayerGuildMemberIndex(id))
        guilds[index] = {
            id = id,
            name = GetGuildName(id),
            alliance = GetGuildAlliance(id),
            rankIndex = rankIndex,
            rankId = GetGuildRankId(id, rankIndex),
            memberCount = (GetGuildInfo(id)),
        }
    end
    return { guilds = guilds }
end)

-- Every collectible of one category, unlocked or not.
local function collectiblesOf(categoryName, visit)
    local category = _G[categoryName]
    if category == nil then
        error(categoryName .. " is not defined")
    end
    local records = {}
    for index = 1, GetTotalCollectiblesByCategoryType(category) do
        local id = GetCollectibleIdFromType(category, index)
        local nickname = GetCollectibleNickname(id)
        local record = {
            collectibleId = id,
            unlocked = IsCollectibleUnlocked(id),
            nickname = nickname ~= "" and nickname or nil,
        }
        if visit then
            visit(record)
        end
        records[index] = record
    end
    return records
end

ESOExporter.Register("account.housing", function()
    local houses = collectiblesOf("COLLECTIBLE_CATEGORY_TYPE_HOUSE", function(record)
        record.houseId = GetCollectibleReferenceId(record.collectibleId)
    end)
    local primary = GetHousingPrimaryHouse()
    return { primaryHouseId = primary ~= 0 and primary or nil, houses = houses }
end)

ESOExporter.Register("account.companions", function()
    return { companions = collectiblesOf("COLLECTIBLE_CATEGORY_TYPE_COMPANION") }
end)

ESOExporter.Register("character.pvp", function()
    local rank, subRank = GetUnitAvARank("player")
    local record = { rank = rank, subRank = subRank, rankPoints = GetUnitAvARankPoints("player") }
    local campaign = GetAssignedCampaignId()
    if campaign ~= 0 then
        record.campaignId = campaign
        record.rewardTier, record.tierProgress, record.tierTotal = GetPlayerCampaignRewardTierInfo(campaign)
    end
    return record
end)

local function companionSkillLines()
    local lines = {}
    for skillType = 1, GetNumSkillTypes() do
        for index = 1, GetNumCompanionSkillLines(skillType) do
            local id = GetCompanionSkillLineId(skillType, index)
            local rank, isActive, isDiscovered = GetCompanionSkillLineDynamicInfo(id)
            local lastRankXP, nextRankXP, currentXP = GetCompanionSkillLineXPInfo(id)
            local abilities = {}
            for slot = 1, GetNumAbilitiesInCompanionSkillLine(id) do
                local abilityId = GetCompanionAbilityId(id, slot)
                abilities[slot] = {
                    abilityId = abilityId,
                    unlocked = IsCompanionAbilityUnlocked(abilityId),
                    rankRequired = GetCompanionAbilityRankRequired(abilityId),
                }
            end
            lines[#lines + 1] = {
                type = skillType,
                id = id,
                rank = rank,
                isActive = isActive,
                isDiscovered = isDiscovered,
                lastRankXP = lastRankXP,
                nextRankXP = nextRankXP,
                currentXP = currentXP,
                abilities = abilities,
            }
        end
    end
    return lines
end

local function companionBar()
    local category = HOTBAR_CATEGORY_COMPANION
    if category == nil then
        error("HOTBAR_CATEGORY_COMPANION is not defined")
    end
    local slots = {}
    local first = (ACTION_BAR_FIRST_NORMAL_SLOT_INDEX or 2) + 1
    local last = (ACTION_BAR_ULTIMATE_SLOT_INDEX or 7) + 1
    for index = first, last do
        if GetSlotType(index, category) ~= ACTION_TYPE_NOTHING then
            slots[#slots + 1] = { index = index, id = GetSlotBoundId(index, category) }
        end
    end
    return slots
end

ESOExporter.Register("character.companion", function()
    if not HasActiveCompanion() then
        return { active = false }
    end
    local id = GetActiveCompanionDefId()
    local level, experience = GetActiveCompanionLevelInfo()
    return {
        active = true,
        companionId = id,
        collectibleId = GetCompanionCollectibleId(id),
        level = level,
        experience = experience,
        rapport = GetActiveCompanionRapport(),
        rapportLevel = GetActiveCompanionRapportLevel(),
        gear = ESOExporter.ReadBag(BAG_COMPANION_WORN).items,
        skillLines = companionSkillLines(),
        bar = companionBar(),
    }
end)
