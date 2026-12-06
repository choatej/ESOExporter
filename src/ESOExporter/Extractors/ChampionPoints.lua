-- character.champion_points.assigned and .slotted: the champion tree and the champion bar, as raw ids.
--
-- assigned: { unlocked, pointsEarned, xp, disciplines }, one record per discipline:
--   { index, id, type, spentPoints, unspentPoints, stars }
-- and one star record per champion star the API lists, with or without points:
--   { index, id, type, abilityId, points, maxPoints }.
-- `type` is the ChampionDisciplineType or ChampionSkillType constant as answered. Names, positions
-- and descriptions are not stored; ids are resolved in post-processing.
--
-- slotted: { slots }, one record per filled champion bar slot: { index, id, disciplineId }. `id` is
-- the champion star id (GetSlotBoundId on the champion hotbar), `disciplineId` the discipline the
-- slot requires (GetRequiredChampionDisciplineIdForSlot), absent when the game answers none.
--
-- The functions and constants are from the API 101051 documentation. Checked in game on API 101051
-- (12.1.7): 3 disciplines (their ids are not their indexes), 118 stars, 852 nodes (about 4 KB of
-- strings) and nothing dropped. Each discipline's spent points equal the sum of its stars' points.
-- The champion bar answered 12 filled slots, indexes 1 to 12, four per discipline; GetSlotType gave
-- ACTION_TYPE_CHAMPION_SKILL and GetSlotBoundId a star id found in `assigned` every time, with the
-- required discipline matching that star's. Stars have types 0, 1 and 2 (ChampionSkillType).

local function starRecord(disciplineIndex, index)
    local id = GetChampionSkillId(disciplineIndex, index)
    return {
        index = index,
        id = id,
        type = GetChampionSkillType(id),
        abilityId = GetChampionAbilityId(id),
        points = GetNumPointsSpentOnChampionSkill(id),
        maxPoints = GetChampionSkillMaxPoints(id),
    }
end

local function disciplineRecord(index)
    local id = GetChampionDisciplineId(index)
    local stars = {}
    for star = 1, GetNumChampionDisciplineSkills(index) do
        stars[#stars + 1] = starRecord(index, star)
    end
    return {
        index = index,
        id = id,
        type = GetChampionDisciplineType(id),
        spentPoints = GetNumSpentChampionPoints(id),
        unspentPoints = GetNumUnspentChampionPoints(id),
        stars = stars,
    }
end

ESOExporter.Register("character.champion_points.assigned", function()
    local disciplines = {}
    for index = 1, GetNumChampionDisciplines() do
        disciplines[#disciplines + 1] = disciplineRecord(index)
    end
    return {
        unlocked = IsChampionSystemUnlocked(),
        pointsEarned = GetPlayerChampionPointsEarned(),
        xp = GetPlayerChampionXP(),
        disciplines = disciplines,
    }
end)

ESOExporter.Register("character.champion_points.slotted", function()
    local slots = {}
    local first, last = GetAssignableChampionBarStartAndEndSlots()
    -- A nil category would make the game answer for the active bar instead.
    local category = HOTBAR_CATEGORY_CHAMPION
    if category ~= nil and first and last then
        for index = first, last do
            if GetSlotType(index, category) == ACTION_TYPE_CHAMPION_SKILL then
                local disciplineId = GetRequiredChampionDisciplineIdForSlot(index, category)
                slots[#slots + 1] = {
                    index = index,
                    id = GetSlotBoundId(index, category),
                    disciplineId = disciplineId ~= 0 and disciplineId or nil,
                }
            end
        end
    end
    return { slots = slots }
end)
