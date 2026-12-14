-- account.achievements, account.collectibles, character.titles and character.antiquities: what has
-- been earned and unlocked. The two account catalogs and antiquities list every entry, locked ones
-- included, as small records of ids. Names are not stored, except titles, which have no id.
--
-- achievements: { earnedPoints, achievements = { { id, completed, timestamp, criteria }, ... } }.
-- The game's categories name only one achievement of each line, so every line is walked from its
-- first. timestamp is only for a completed one, criteria only for one that is not: a list of
-- { numCompleted, numRequired } pairs.
-- collectibles: { collectibles = { { id, categoryType, unlocked, nickname }, ... } }; nickname
-- only when the player gave one.
-- titles: { current, titles = { "...", ... } }: the titles this character can wear, and which of
-- them (by position) is worn, if any.
-- antiquities: { antiquities = { { id, recovered, hasLead, leadSeconds, loreEntries,
-- loreAcquired }, ... } }; hasLead and leadSeconds only while there is a lead.
--
-- The functions are from the API 101051 documentation.

-- The id at each position of a category (subcategory nil) or of one of its subcategories.
local function eachListed(numCategories, info, subInfo, idAt, visit)
    for top = 1, numCategories do
        local _, numSubCategories, count = info(top)
        for index = 1, count do
            visit(idAt(top, nil, index))
        end
        for sub = 1, numSubCategories do
            local _, subCount = subInfo(top, sub)
            for index = 1, subCount do
                visit(idAt(top, sub, index))
            end
        end
    end
end

--- The nickname the player gave a collectible, or nil. The game answers with a default one (a
-- house's own name, say) when none was given.
function ESOExporter.Nickname(id)
    local nickname = GetCollectibleNickname(id)
    if nickname == "" or nickname == GetCollectibleDefaultNickname(id) then
        return nil
    end
    return nickname
end

local function achievementRecord(id)
    local _, _, _, _, completed = GetAchievementInfo(id)
    local record = { id = id, completed = completed }
    if completed then
        record.timestamp = GetAchievementTimestamp(id)
    else
        local criteria = {}
        for index = 1, GetAchievementNumCriteria(id) do
            local _, numCompleted, numRequired = GetAchievementCriterion(id, index)
            criteria[index] = { numCompleted, numRequired }
        end
        record.criteria = criteria
    end
    return record
end

ESOExporter.Register("account.achievements", function()
    local achievements, seen = {}, {}
    local function add(id)
        if id and id ~= 0 and not seen[id] then
            seen[id] = true
            achievements[#achievements + 1] = achievementRecord(id)
        end
    end
    eachListed(
        GetNumAchievementCategories(),
        GetAchievementCategoryInfo,
        GetAchievementSubCategoryInfo,
        GetAchievementId,
        function(listed)
            local id = GetFirstAchievementInLine(listed)
            if id == 0 then
                add(listed)
                return
            end
            while id ~= 0 and not seen[id] do
                add(id)
                id = GetNextAchievementInLine(id)
            end
        end
    )
    return { earnedPoints = GetEarnedAchievementPoints(), achievements = achievements }
end)

ESOExporter.Register("account.collectibles", function()
    local collectibles, seen = {}, {}
    eachListed(
        GetNumCollectibleCategories(),
        GetCollectibleCategoryInfo,
        GetCollectibleSubCategoryInfo,
        GetCollectibleId,
        function(id)
            if id == 0 or seen[id] then
                return
            end
            seen[id] = true
            collectibles[#collectibles + 1] = {
                id = id,
                categoryType = GetCollectibleCategoryType(id),
                unlocked = IsCollectibleUnlocked(id),
                nickname = ESOExporter.Nickname(id),
            }
        end
    )
    return { collectibles = collectibles }
end)

ESOExporter.Register("character.titles", function()
    local titles = {}
    for index = 1, GetNumTitles() do
        titles[index] = GetTitle(index)
    end
    return { current = GetCurrentTitleIndex(), titles = titles }
end)

ESOExporter.Register("character.antiquities", function()
    local antiquities = {}
    local id = GetNextAntiquityId(nil)
    while id do
        local record = {
            id = id,
            recovered = GetNumAntiquitiesRecovered(id),
            loreEntries = GetNumAntiquityLoreEntries(id),
            loreAcquired = GetNumAntiquityLoreEntriesAcquired(id),
        }
        if DoesAntiquityHaveLead(id) then
            record.hasLead = true
            record.leadSeconds = GetAntiquityLeadTimeRemainingSeconds(id)
        end
        antiquities[#antiquities + 1] = record
        id = GetNextAntiquityId(id)
    end
    return { antiquities = antiquities }
end)
