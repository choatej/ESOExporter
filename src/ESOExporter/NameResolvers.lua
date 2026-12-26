-- ESOExporter.NameResolvers
-- Asks the game what each kind of id is called (see Names.lua). Every lookup works from the stored
-- id alone, so another character's ids can be named too. Each runs under pcall, so a function the
-- game no longer has leaves those ids unnamed and nothing else.
--
-- The functions are from the API 101051 documentation. The SI_* string prefixes are the game's
-- usual names for enum values; the documentation does not list them (verify in game).

local function fromString(prefix)
    return function(id)
        return GetString(prefix, id)
    end
end

-- Each advanced stat's and category's name, read from the panel once per use.
local advancedStats

local function advancedStatName(statType)
    if not advancedStats then
        advancedStats = {}
        for categoryIndex = 1, GetNumAdvancedStatCategories() do
            local category = GetAdvancedStatsCategoryId(categoryIndex)
            local _, numStats = GetAdvancedStatCategoryInfo(category)
            for statIndex = 1, numStats do
                local found, name = GetAdvancedStatInfo(category, statIndex)
                if found then
                    advancedStats[found] = name
                end
            end
        end
    end
    return advancedStats[statType] or GetString("SI_ADVANCEDSTATDISPLAYTYPE", statType)
end

local resolvers = {
    abilities = function(id)
        return GetAbilityName(id)
    end,
    achievements = function(id)
        return (GetAchievementInfo(id))
    end,
    advanced_categories = function(id)
        return (GetAdvancedStatCategoryInfo(id))
    end,
    advanced_stats = advancedStatName,
    alliances = function(id)
        return GetAllianceName(id)
    end,
    antiquities = function(id)
        return GetAntiquityName(id)
    end,
    armor_types = fromString("SI_ARMORTYPE"),
    attributes = fromString("SI_ATTRIBUTES"),
    campaigns = function(id)
        return GetCampaignName(id)
    end,
    champion_disciplines = function(id)
        return GetChampionDisciplineName(id)
    end,
    champion_stars = function(id)
        return GetChampionSkillName(id)
    end,
    classes = function(id, gender)
        return GetClassName(gender or GetUnitGender("player"), id)
    end,
    collectible_categories = fromString("SI_COLLECTIBLECATEGORYTYPE"),
    collectibles = function(id)
        return GetCollectibleName(id)
    end,
    companion_skill_lines = function(id)
        return GetCompanionSkillLineNameById(id)
    end,
    companions = function(id)
        return GetCompanionName(id)
    end,
    crafted_abilities = function(id)
        return GetCraftedAbilityDisplayName(id)
    end,
    crafting_types = fromString("SI_TRADESKILLTYPE"),
    currencies = function(id)
        return GetCurrencyName(id, false, false)
    end,
    emotes = function(id)
        local index = GetEmoteIndex(id)
        if index then
            return GetEmoteSlashNameByIndex(index)
        end
    end,
    enchants = function(_, link)
        local _, header = GetItemLinkEnchantInfo(link)
        return header
    end,
    equip_slots = fromString("SI_EQUIPSLOT"),
    genders = fromString("SI_GENDER"),
    items = function(_, link)
        return GetItemLinkName(link)
    end,
    lore_books = function(id)
        local category, collection, book = GetLoreBookIndicesFromBookId(id)
        if category then
            return (GetLoreBookInfo(category, collection, book))
        end
    end,
    lore_categories = function(_, collectionId)
        local category = GetLoreBookCollectionIndicesFromCollectionId(collectionId)
        if category then
            return (GetLoreCategoryInfo(category))
        end
    end,
    lore_collections = function(id)
        local category, collection = GetLoreBookCollectionIndicesFromCollectionId(id)
        if category then
            return (GetLoreCollectionInfo(category, collection))
        end
    end,
    qualities = fromString("SI_ITEMDISPLAYQUALITY"),
    quest_types = fromString("SI_QUESTTYPE"),
    quests = function(id)
        local name = GetQuestName(id)
        if name == "" then
            name = GetCompletedQuestInfo(id)
        end
        return name
    end,
    races = function(id, gender)
        return GetRaceName(gender or GetUnitGender("player"), id)
    end,
    recipe_lists = function(list)
        return (GetRecipeListInfo(list))
    end,
    recipes = function(_, at)
        local _, name = GetRecipeInfo(at[1], at[2])
        return name
    end,
    research_lines = function(_, at)
        return (GetSmithingResearchLineInfo(at[1], at[2]))
    end,
    roles = fromString("SI_LFGROLE"),
    scripts = function(id)
        return GetCraftedAbilityScriptDisplayName(id)
    end,
    sets = function(id)
        return GetItemSetName(id)
    end,
    skill_lines = function(id)
        return GetSkillLineNameById(id)
    end,
    skill_types = fromString("SI_SKILLTYPE"),
    stats = fromString("SI_DERIVEDSTATS"),
    traits = fromString("SI_ITEMTRAITTYPE"),
    weapon_types = fromString("SI_WEAPONTYPE"),
}

ESOExporter = ESOExporter or {}
ESOExporter.NameResolvers = resolvers
--- Forget what was read from the panel, so that a rebuild reads it again.
ESOExporter.ForgetNameCaches = function()
    advancedStats = nil
end
return resolvers
