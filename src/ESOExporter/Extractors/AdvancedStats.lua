-- character.stats.advanced: what the Advanced Stats panel's API answers, as raw numbers.
--
-- Every record is { category, type, format, flat, percent }: the panel's category id, the
-- AdvancedStatDisplayType, and GetAdvancedStatValue's display format, flat value and percent
-- value (each nil when the game returns none). Names and descriptions are not stored.
--
-- The panel is walked from the API, so entries the game adds appear by themselves. Then every
-- ADVANCED_STAT_DISPLAY_TYPE_* constant (the list is from the API 101050 documentation) that the
-- walk did not reach is read too and stored without a category. NONE is not a stat. Constants are
-- looked up by name when a save runs, so one the game no longer defines is skipped.
--
-- Checked in game on API 101051 (12.1.7): the five functions answer, every listed constant exists
-- (62 records, ids 1 to 62), the walk reaches 36 of them and the sweep the other 26, and nothing is
-- dropped. The panel's category holding the core abilities has a 52 percent record, while
-- STAT_SPELL_MITIGATION in character.stats.defense reads 51, so the two are not the same value.

local TYPES = {
    "ADVANCED_STAT_DISPLAY_TYPE_ALLIANCE_POINTS_BONUS",
    "ADVANCED_STAT_DISPLAY_TYPE_ALL_XP",
    "ADVANCED_STAT_DISPLAY_TYPE_ARMOR",
    "ADVANCED_STAT_DISPLAY_TYPE_ARMOR_CAP",
    "ADVANCED_STAT_DISPLAY_TYPE_BASH_COST",
    "ADVANCED_STAT_DISPLAY_TYPE_BASH_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_BLEED_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_BLEED_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_BLOCK_COST",
    "ADVANCED_STAT_DISPLAY_TYPE_BLOCK_MITIGATION",
    "ADVANCED_STAT_DISPLAY_TYPE_BLOCK_SPEED",
    "ADVANCED_STAT_DISPLAY_TYPE_CC_BREAK_COST",
    "ADVANCED_STAT_DISPLAY_TYPE_COIN_BONUS",
    "ADVANCED_STAT_DISPLAY_TYPE_COLD_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_COLD_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_CRITICAL_CHANCE",
    "ADVANCED_STAT_DISPLAY_TYPE_CRITICAL_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_CRITICAL_HEALING",
    "ADVANCED_STAT_DISPLAY_TYPE_CRITICAL_PERCENT",
    "ADVANCED_STAT_DISPLAY_TYPE_CRITICAL_PERCENT_CAP",
    "ADVANCED_STAT_DISPLAY_TYPE_CRITICAL_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_DISEASE_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_DISEASE_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_DODGE_COST",
    "ADVANCED_STAT_DISPLAY_TYPE_EARTH_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_EARTH_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_FIRE_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_FIRE_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_FROST_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_GENERIC_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_GENERIC_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_HEALING_DONE",
    "ADVANCED_STAT_DISPLAY_TYPE_HEALING_DONE_BONUSES",
    "ADVANCED_STAT_DISPLAY_TYPE_HEALING_TAKEN",
    "ADVANCED_STAT_DISPLAY_TYPE_HEALING_TAKEN_BONUSES",
    "ADVANCED_STAT_DISPLAY_TYPE_INSPIRATION_BONUS",
    "ADVANCED_STAT_DISPLAY_TYPE_MAGIC_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_MAGIC_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_MONSTER_KILL_XP",
    "ADVANCED_STAT_DISPLAY_TYPE_OBLIVION_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_OBLIVION_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_PHYSICAL_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_PHYSICAL_PENETRATION",
    "ADVANCED_STAT_DISPLAY_TYPE_PHYSICAL_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_PLAYER_KILL_XP",
    "ADVANCED_STAT_DISPLAY_TYPE_POISON_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_POISON_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_SHOCK_DAMAGE",
    "ADVANCED_STAT_DISPLAY_TYPE_SHOCK_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_SNEAK_COST",
    "ADVANCED_STAT_DISPLAY_TYPE_SNEAK_SPEED_REDUCTION",
    "ADVANCED_STAT_DISPLAY_TYPE_SPELL_PENETRATION",
    "ADVANCED_STAT_DISPLAY_TYPE_SPELL_RESIST",
    "ADVANCED_STAT_DISPLAY_TYPE_SPRINT_COST",
    "ADVANCED_STAT_DISPLAY_TYPE_SPRINT_SPEED",
    "ADVANCED_STAT_DISPLAY_TYPE_SUBSCRIBER_ALLIANCE_POINTS_BONUS",
    "ADVANCED_STAT_DISPLAY_TYPE_SUBSCRIBER_ALL_XP",
    "ADVANCED_STAT_DISPLAY_TYPE_SUBSCRIBER_COIN_BONUS",
    "ADVANCED_STAT_DISPLAY_TYPE_SUBSCRIBER_INSPIRATION_BONUS",
    "ADVANCED_STAT_DISPLAY_TYPE_SUBSCRIBER_TELVAR_BONUS",
    "ADVANCED_STAT_DISPLAY_TYPE_TELVAR_BONUS",
    "ADVANCED_STAT_DISPLAY_TYPE_ULTIMATE_REGEN_COMBAT",
}

local function record(category, statType)
    local format, flat, percent = GetAdvancedStatValue(statType)
    return { category = category, type = statType, format = format, flat = flat, percent = percent }
end

ESOExporter.Register("character.stats.advanced", function()
    local none = _G.ADVANCED_STAT_DISPLAY_TYPE_NONE
    local records, walked = {}, {}
    for categoryIndex = 1, GetNumAdvancedStatCategories() do
        local category = GetAdvancedStatsCategoryId(categoryIndex)
        local _, numStats = GetAdvancedStatCategoryInfo(category)
        for statIndex = 1, numStats do
            local statType = GetAdvancedStatInfo(category, statIndex)
            if statType ~= nil and statType ~= none then
                walked[statType] = true
                records[#records + 1] = record(category, statType)
            end
        end
    end
    for _, name in ipairs(TYPES) do
        local statType = _G[name]
        if statType ~= nil and not walked[statType] then
            records[#records + 1] = record(nil, statType)
        end
    end
    return { stats = records }
end)
