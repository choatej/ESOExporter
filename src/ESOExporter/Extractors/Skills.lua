-- character.skills.lines and .bars: skill lines, abilities and what is slotted, as raw ids.
--
-- lines: every line of every skill type, discovered or not, and every ability in it, bought or not,
-- plus availableSkillPoints and skyShards. One line record:
--   { type, index, id, classId, rank, isActive, isDiscovered, isAccountSkill, isAdvised,
--     isInTraining, isClassMastery, lastRankXP, nextRankXP, currentXP, abilities }
-- and one ability record:
--   { index, abilityId, earnedRank, passive, ultimate, purchased, progressionIndex, progressionId,
--     baseAbilityId, morph, rank, upgradeLevel, maxUpgradeLevel, craftedAbilityId, scriptIds }.
-- classId is absent outside class lines; the progression fields are absent for an ability without
-- a progression, the upgrade levels when the game returns none, craftedAbilityId and scriptIds
-- unless the ability is a scribed (crafted) one. Names and textures are not stored.
--
-- bars: the primary, backup, overload and werewolf bars, each { category, slots }, a bar with
-- nothing on it left out, plus activeCategory. One slot record per filled slot (3 to 7 abilities,
-- 8 ultimate): { index, type, id, abilityId, progressionIndex, craftedAbilityId, scriptIds }. `id` is
-- GetSlotBoundId as answered; for a scribed skill it is read as the crafted ability id.
-- progressionIndex ties a slot to its ability in `lines`, whose abilityId can differ: a destruction
-- staff skill is slotted as its element's version (seen in game).
--
-- The functions and constants are from the API 101050 documentation. Checked in game on API 101051
-- (12.1.7): 105 lines, 756 abilities and 7612 nodes (about 58 KB of strings) came out, nothing
-- dropped; a scribed skill on a bar has type ACTION_TYPE_CRAFTED_ABILITY (3) with the crafted
-- ability id as `id`, and its three script ids read correctly. Ability ids are 0 and script ids
-- 0,0,0 for a scribed skill that is not purchased. Not seen: the overload and werewolf bars (the
-- character was in neither form, so both came out empty and were left out).

local BARS = {
    "HOTBAR_CATEGORY_PRIMARY",
    "HOTBAR_CATEGORY_BACKUP",
    "HOTBAR_CATEGORY_OVERLOAD",
    "HOTBAR_CATEGORY_WEREWOLF",
}

local function scriptIds(craftedAbilityId)
    local primary, secondary, tertiary = GetCraftedAbilityActiveScriptIds(craftedAbilityId)
    return { primary, secondary, tertiary }
end

local function abilityRecord(skillType, line, index)
    local _, _, earnedRank, passive, ultimate, purchased, progressionIndex = GetSkillAbilityInfo(skillType, line, index)
    local record = {
        index = index,
        abilityId = GetSkillAbilityId(skillType, line, index, false),
        earnedRank = earnedRank,
        passive = passive,
        ultimate = ultimate,
        purchased = purchased,
    }
    if progressionIndex then
        local _, morph, rank = GetAbilityProgressionInfo(progressionIndex)
        local progressionId = GetProgressionSkillProgressionId(skillType, line, index)
        record.progressionIndex = progressionIndex
        record.progressionId = progressionId
        record.baseAbilityId = GetProgressionSkillMorphSlotAbilityId(progressionId, MORPH_SLOT_BASE)
        record.morph = morph
        record.rank = rank
    end
    record.upgradeLevel, record.maxUpgradeLevel = GetSkillAbilityUpgradeInfo(skillType, line, index)
    if IsCraftedAbilitySkill(skillType, line, index) then
        record.craftedAbilityId = GetCraftedAbilitySkillCraftedAbilityId(skillType, line, index)
        record.scriptIds = scriptIds(record.craftedAbilityId)
    end
    return record
end

local function lineRecord(skillType, line)
    local rank, isAdvised, isActive, isDiscovered, isAccountSkill, isInTraining, isClassMastery =
        GetSkillLineDynamicInfo(skillType, line)
    local lastRankXP, nextRankXP, currentXP = GetSkillLineXPInfo(skillType, line)
    local classId = GetSkillLineClassId(skillType, line)
    local abilities = {}
    for index = 1, GetNumSkillAbilities(skillType, line) do
        abilities[#abilities + 1] = abilityRecord(skillType, line, index)
    end
    return {
        type = skillType,
        index = line,
        id = GetSkillLineId(skillType, line),
        classId = classId ~= 0 and classId or nil,
        rank = rank,
        isActive = isActive,
        isDiscovered = isDiscovered,
        isAccountSkill = isAccountSkill,
        isAdvised = isAdvised,
        isInTraining = isInTraining,
        isClassMastery = isClassMastery,
        lastRankXP = lastRankXP,
        nextRankXP = nextRankXP,
        currentXP = currentXP,
        abilities = abilities,
    }
end

ESOExporter.Register("character.skills.lines", function()
    local lines = {}
    for skillType = 1, GetNumSkillTypes() do
        for line = 1, GetNumSkillLines(skillType) do
            lines[#lines + 1] = lineRecord(skillType, line)
        end
    end
    return { availableSkillPoints = GetAvailableSkillPoints(), skyShards = GetNumSkyShards(), lines = lines }
end)

local function slotRecord(index, category)
    local actionType = GetSlotType(index, category)
    if actionType == ACTION_TYPE_NOTHING then
        return nil
    end
    local id = GetSlotBoundId(index, category)
    local record = { index = index, type = actionType, id = id }
    if actionType == ACTION_TYPE_CRAFTED_ABILITY then
        record.craftedAbilityId = id
        record.abilityId = GetAbilityIdForCraftedAbilityId(id)
        record.scriptIds = scriptIds(id)
    elseif actionType == ACTION_TYPE_ABILITY then
        record.abilityId = id
        local hasProgression, progressionIndex = GetAbilityProgressionXPInfoFromAbilityId(id)
        if hasProgression then
            record.progressionIndex = progressionIndex
        end
    end
    return record
end

ESOExporter.Register("character.skills.bars", function()
    -- The game's slot constants count from 0; the slot functions count from 1.
    local first = (ACTION_BAR_FIRST_NORMAL_SLOT_INDEX or 2) + 1
    local last = (ACTION_BAR_ULTIMATE_SLOT_INDEX or 7) + 1
    local bars = {}
    for _, name in ipairs(BARS) do
        local category = _G[name]
        -- A nil category would make the game answer for the active bar instead.
        if category ~= nil then
            local slots = {}
            for index = first, last do
                slots[#slots + 1] = slotRecord(index, category)
            end
            if #slots > 0 then
                bars[#bars + 1] = { category = category, slots = slots }
            end
        end
    end
    return { activeCategory = GetActiveHotbarCategory(), bars = bars }
end)
