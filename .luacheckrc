-- Luacheck configuration. ESO runs Lua 5.1.
std = "lua51"
max_line_length = 120

-- Local tooling directories are not part of the project.
-- Fixtures are data files, not code.
exclude_files = { ".claude/", "schema/fixtures/" }

-- The export library publishes one global, as ESO libraries do.
files["src/LibExportStore/"] = {
    globals = { "LibExportStore" },
}

-- The add-on publishes one global namespace, as ESO add-ons do, and writes the export global
-- (owned by the ESOExporterData add-on) and its slash commands. The rest are game globals it reads.
files["src/ESOExporter/"] = {
    globals = { "ESOExporter", "ESOExporterData", "SLASH_COMMANDS" },
    read_globals = {
        "LibExportStore",
        "LibAsync",
        "EVENT_MANAGER",
        "EVENT_ADD_ON_LOADED",
        "CHAT_ROUTER",
        "d",
        "GetAPIVersion",
        "GetESOVersionString",
        "GetWorldName",
        "GetCurrentCharacterId",
        "GetUnitName",
        "GetTimeStamp",
        "GetUnitRaceId",
        "GetUnitClassId",
        "GetUnitGender",
        "GetUnitAlliance",
        "GetUnitLevel",
        "GetPlayerChampionPointsEarned",
        "GetPlayerStat",
        "GetAttributeSpentPoints",
        "GetAttributeUnspentPoints",
        "GetNumAdvancedStatCategories",
        "GetAdvancedStatsCategoryId",
        "GetAdvancedStatCategoryInfo",
        "GetAdvancedStatInfo",
        "GetAdvancedStatValue",
        "BAG_WORN",
        "LINK_STYLE_DEFAULT",
        "GetItemLink",
        "GetItemLinkSetInfo",
        "GetItemLinkArmorType",
        "GetItemLinkWeaponType",
        "GetItemLinkTraitType",
        "GetItemLinkAppliedEnchantId",
        "GetItemLinkFinalEnchantId",
        "GetSlotStackSize",
        "DoesItemHaveDurability",
        "GetItemCondition",
        "IsItemChargeable",
        "GetChargeInfoForItem",
        "HOTBAR_CATEGORY_QUICKSLOT_WHEEL",
        "ACTION_BAR_UTILITY_BAR_SIZE",
        "ACTION_TYPE_NOTHING",
        "GetSlotType",
        "GetSlotBoundId",
        "GetSlotItemLink",
        "GetSlotItemCount",
        "GetCurrentQuickslot",
        "GetNumSkillTypes",
        "GetNumSkillLines",
        "GetSkillLineId",
        "GetSkillLineClassId",
        "GetSkillLineDynamicInfo",
        "GetSkillLineXPInfo",
        "GetNumSkillAbilities",
        "GetSkillAbilityInfo",
        "GetSkillAbilityId",
        "GetAbilityProgressionInfo",
        "GetProgressionSkillProgressionId",
        "GetProgressionSkillMorphSlotAbilityId",
        "MORPH_SLOT_BASE",
        "GetSkillAbilityUpgradeInfo",
        "IsCraftedAbilitySkill",
        "GetCraftedAbilitySkillCraftedAbilityId",
        "GetCraftedAbilityActiveScriptIds",
        "GetAbilityIdForCraftedAbilityId",
        "GetAvailableSkillPoints",
        "GetNumSkyShards",
        "ACTION_TYPE_ABILITY",
        "ACTION_TYPE_CRAFTED_ABILITY",
        "ACTION_BAR_FIRST_NORMAL_SLOT_INDEX",
        "ACTION_BAR_ULTIMATE_SLOT_INDEX",
        "GetActiveHotbarCategory",
        "HOTBAR_CATEGORY_PRIMARY",
        "HOTBAR_CATEGORY_BACKUP",
        "HOTBAR_CATEGORY_OVERLOAD",
        "HOTBAR_CATEGORY_WEREWOLF",
    },
}

-- Offline tests: the runner (tests/lua/run.lua) provides these globals to every spec. The add-on
-- spec resets the add-on's globals and reads the game stand-ins from eso_stubs.lua.
files["tests/"] = {
    globals = { "ESOExporter", "ESOExporterData", "LibAsync", "ADVANCED_STAT_DISPLAY_TYPE_ARMOR", "EQUIP_SLOT_HEAD", "HOTBAR_CATEGORY_QUICKSLOT_WHEEL", "HOTBAR_CATEGORY_OVERLOAD" },
    read_globals = {
        "SLASH_COMMANDS",
        "EVENT_ADD_ON_LOADED",
        "describe",
        "it",
        "before_each",
        "eq",
        "truthy",
        "falsy",
        "raises",
        "ESO",
    },
    ignore = {
        "212", -- unused argument
    },
}
