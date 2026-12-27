-- Helpers for loading project source into a test, and stand-ins for the parts of the ESO
-- environment that code touches at load time. Add a stub here when a module needs one, and
-- keep each stub as small as the module's use of it. Pure code (such as the export library)
-- needs none.

local Stubs = {}

-- Directory of the repository root, set by the runner.
Stubs.root = "."

-- Load one source file (path relative to the repository root) into the current globals and
-- return whatever the chunk returns.
function Stubs.Load(relativePath)
    local chunk, err = loadfile(Stubs.root .. "/" .. relativePath)
    if not chunk then
        error("cannot load " .. relativePath .. ": " .. tostring(err), 2)
    end
    return chunk()
end

-- Load every file an add-on's manifest lists, in manifest order, the way the game does.
-- `folder` is the add-on folder relative to the repository root, e.g. "src/ESOExporter".
function Stubs.LoadAddOn(folder)
    local name = folder:match("([^/]+)$")
    local manifest = assert(io.open(Stubs.root .. "/" .. folder .. "/" .. name .. ".txt", "r"))
    local text = manifest:read("*a")
    manifest:close()
    for line in text:gmatch("[^\r\n]+") do
        local file = line:match("^%s*(.-)%s*$")
        if file ~= "" and not file:match("^[#;]") then
            Stubs.Load(folder .. "/" .. file)
        end
    end
    return text
end

-- Every DerivedStats constant in the API 101050 documentation except STAT_NONE, STAT_DEPRECATED_*
-- and STAT_DAMAGE_RESIST_START; the stats spec checks that the extractor exports each exactly once.
Stubs.STAT_NAMES = {
    "STAT_HEALTH_MAX",
    "STAT_HEALTH_REGEN_COMBAT",
    "STAT_HEALTH_REGEN_IDLE",
    "STAT_MAGICKA_MAX",
    "STAT_MAGICKA_REGEN_COMBAT",
    "STAT_MAGICKA_REGEN_IDLE",
    "STAT_STAMINA_MAX",
    "STAT_STAMINA_REGEN_COMBAT",
    "STAT_STAMINA_REGEN_IDLE",
    "STAT_POWER",
    "STAT_SPELL_POWER",
    "STAT_WEAPON_AND_SPELL_DAMAGE",
    "STAT_CRITICAL_STRIKE",
    "STAT_SPELL_CRITICAL",
    "STAT_CRITICAL_CHANCE",
    "STAT_PHYSICAL_PENETRATION",
    "STAT_SPELL_PENETRATION",
    "STAT_OFFENSIVE_PENETRATION",
    "STAT_HEALING_DONE",
    "STAT_PHYSICAL_RESIST",
    "STAT_SPELL_RESIST",
    "STAT_CRITICAL_RESISTANCE",
    "STAT_ARMOR_RATING",
    "STAT_MITIGATION",
    "STAT_SPELL_MITIGATION",
    "STAT_BLOCK",
    "STAT_DODGE",
    "STAT_HEALING_TAKEN",
    "STAT_DAMAGE_RESIST_BLEED",
    "STAT_DAMAGE_RESIST_COLD",
    "STAT_DAMAGE_RESIST_DISEASE",
    "STAT_DAMAGE_RESIST_EARTH",
    "STAT_DAMAGE_RESIST_FIRE",
    "STAT_DAMAGE_RESIST_GENERIC",
    "STAT_DAMAGE_RESIST_MAGIC",
    "STAT_DAMAGE_RESIST_OBLIVION",
    "STAT_DAMAGE_RESIST_PHYSICAL",
    "STAT_DAMAGE_RESIST_POISON",
    "STAT_DAMAGE_RESIST_SHOCK",
    "STAT_DAMAGE_RESIST_DROWN",
    "STAT_MISS",
    "STAT_ATTACK_POWER",
    "STAT_MOUNT_STAMINA_MAX",
    "STAT_MOUNT_STAMINA_REGEN_COMBAT",
    "STAT_MOUNT_STAMINA_REGEN_MOVING",
}

-- Every AdvancedStatDisplayType constant in the API 101050 documentation except NONE.
Stubs.ADVANCED_STAT_NAMES = {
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

-- Every EquipSlot constant in the API 101050 documentation except NONE.
Stubs.EQUIP_SLOT_NAMES = {
    "EQUIP_SLOT_HEAD",
    "EQUIP_SLOT_NECK",
    "EQUIP_SLOT_CHEST",
    "EQUIP_SLOT_SHOULDERS",
    "EQUIP_SLOT_MAIN_HAND",
    "EQUIP_SLOT_OFF_HAND",
    "EQUIP_SLOT_POISON",
    "EQUIP_SLOT_WAIST",
    "EQUIP_SLOT_LEGS",
    "EQUIP_SLOT_FEET",
    "EQUIP_SLOT_COSTUME",
    "EQUIP_SLOT_RING1",
    "EQUIP_SLOT_RING2",
    "EQUIP_SLOT_HAND",
    "EQUIP_SLOT_BACKUP_MAIN",
    "EQUIP_SLOT_BACKUP_OFF",
    "EQUIP_SLOT_BACKUP_POISON",
    "EQUIP_SLOT_WRIST",
    "EQUIP_SLOT_RANGED",
    "EQUIP_SLOT_CLASS1",
    "EQUIP_SLOT_CLASS2",
    "EQUIP_SLOT_CLASS3",
}

-- Install the game globals ESOExporter.lua uses. Returns a handle: `fire(event, ...)` calls the
-- handlers registered for an event, and `printed` collects chat lines. `values` overrides the
-- answers the game functions give.
function Stubs.Game(values)
    values = values or {}
    local game = { handlers = {}, printed = {} }
    function game.fire(event, ...)
        for _, handler in pairs(game.handlers[event] or {}) do
            handler(event, ...)
        end
    end

    _G.EVENT_ADD_ON_LOADED = 65536
    _G.EVENT_PLAYER_ACTIVATED = 589824
    _G.EVENT_MANAGER = {
        RegisterForEvent = function(_, namespace, event, handler)
            game.handlers[event] = game.handlers[event] or {}
            game.handlers[event][namespace] = handler
        end,
        UnregisterForEvent = function(_, namespace, event)
            if game.handlers[event] then
                game.handlers[event][namespace] = nil
            end
        end,
    }
    _G.SLASH_COMMANDS = {}
    -- Like ZO_SavedVars: the named global holds the table, and missing keys get the defaults.
    _G.ZO_SavedVars = {
        NewAccountWide = function(_, name, _, _, defaults)
            local saved = _G[name] or {}
            _G[name] = saved
            for key, value in pairs(defaults) do
                if saved[key] == nil then
                    saved[key] = value
                end
            end
            return saved
        end,
    }
    -- LibAsync, which the manifest requires. This one runs each step at once; a spec that needs to
    -- step through a save installs its own.
    local task = {
        Call = function(self, fn)
            fn(self)
            return self
        end,
        OnError = function(self)
            return self
        end,
    }
    _G.LibAsync = {
        Create = function()
            return task
        end,
    }
    game.reloads = 0
    _G.ReloadUI = function()
        game.reloads = game.reloads + 1
    end
    game.urls = {}
    _G.RequestOpenUnsafeURL = function(url)
        game.urls[#game.urls + 1] = url
    end
    _G.CHAT_ROUTER = {
        AddSystemMessage = function(_, line)
            game.printed[#game.printed + 1] = line
        end,
    }
    _G.GetAPIVersion = function()
        return values.apiVersion or 101051
    end
    _G.GetESOVersionString = function()
        return values.gameVersion or "eso.live.12.1.7.3318083"
    end
    -- Names: every lookup answers "<what> <id>", unless values.names[what][id] says otherwise.
    -- `game.lookups` counts them, to show which ids were asked for.
    game.lookups = {}
    _G.GetCVar = function()
        return values.language or "en"
    end
    local function named(what)
        return function(id)
            game.lookups[what] = (game.lookups[what] or 0) + 1
            local given = values.names and values.names[what]
            return given and given[id] or (what .. " " .. tostring(id))
        end
    end
    _G.GetString = function(prefix, id)
        return named(prefix)(id)
    end
    _G.GetRaceName = function(_, id)
        return named("race")(id)
    end
    _G.GetClassName = function(_, id)
        return named("class")(id)
    end
    for global, what in pairs({
        GetAbilityName = "ability",
        GetAllianceName = "alliance",
        GetAntiquityName = "antiquity",
        GetCampaignName = "campaign",
        GetChampionDisciplineName = "discipline",
        GetChampionSkillName = "star",
        GetCollectibleName = "collectible",
        GetCompanionName = "companion",
        GetCompanionSkillLineNameById = "companion line",
        GetCraftedAbilityDisplayName = "crafted ability",
        GetCraftedAbilityScriptDisplayName = "script",
        GetCurrencyName = "currency",
        GetEmoteSlashNameByIndex = "emote",
        GetItemLinkName = "item",
        GetItemSetName = "set",
        GetQuestName = "quest",
        GetSkillLineNameById = "skill line",
    }) do
        _G[global] = named(what)
    end
    -- An emote's place in the list is not its id.
    _G.GetEmoteIndex = function(id)
        return id + 1000
    end
    _G.GetItemLinkEnchantInfo = function(link)
        return true, named("enchant")(link), ""
    end
    _G.GetLoreBookIndicesFromBookId = function()
        return nil
    end
    _G.GetLoreBookCollectionIndicesFromCollectionId = function()
        return nil
    end
    _G.GetWorldName = function()
        return values.server or "NA Megaserver"
    end
    _G.GetCurrentCharacterId = function()
        return values.characterId or "4500000000000001"
    end
    _G.GetUnitName = function()
        return values.characterName or "Test Character One"
    end
    _G.GetTimeStamp = function()
        return values.timestamp or 1795000000
    end
    local identity = values.identity or {}
    _G.GetUnitRaceId = function()
        return identity.raceId or 1
    end
    _G.GetUnitClassId = function()
        return identity.classId or 2
    end
    _G.GetUnitGender = function()
        return identity.gender or 2
    end
    _G.GetUnitAlliance = function()
        return identity.alliance or 1
    end
    _G.GetUnitLevel = function()
        return identity.level or 50
    end
    _G.GetPlayerChampionPointsEarned = function()
        return identity.championPoints or 810
    end
    -- The enum values are stand-ins; the test only needs a number that comes back unchanged.
    _G.GetPlayerCurseType = function()
        return identity.curseType or 0
    end
    _G.GetSelectedLFGRole = function()
        return identity.lfgRole or 3
    end

    -- Stats. The ids are stand-ins (the API documentation names the constants but not their
    -- values): each constant gets its position in STAT_NAMES, and a stat reads `id * 100` without
    -- bonuses and `id * 100 + 50` with them, unless values.stats[id] = { value = v, base = b }.
    for i, name in ipairs(Stubs.STAT_NAMES) do
        _G[name] = i
    end
    _G.STAT_BONUS_OPTION_DONT_APPLY_BONUS = 0
    _G.STAT_BONUS_OPTION_APPLY_BONUS = 1
    _G.ATTRIBUTE_HEALTH = 1
    _G.ATTRIBUTE_MAGICKA = 2
    _G.ATTRIBUTE_STAMINA = 3
    local stats = values.stats or {}
    _G.GetPlayerStat = function(stat, option)
        local given = stats[stat]
        local applied = option == _G.STAT_BONUS_OPTION_APPLY_BONUS
        if given then
            return applied and given.value or given.base
        end
        return stat * 100 + (applied and 50 or 0)
    end
    local spent = values.attributePoints or { 10, 44, 10 }
    _G.GetAttributeSpentPoints = function(attribute)
        return spent[attribute] or 0
    end
    _G.GetAttributeUnspentPoints = function()
        return values.unspentPoints or 0
    end

    -- Advanced stats. Stand-in ids again: NONE is 0 and each constant gets its position in
    -- ADVANCED_STAT_NAMES. The panel is values.advancedCategories, a list of { id = categoryId,
    -- types = { statType, ... } }, and values.advancedValues[type] = { format, flat, percent }.
    -- A stat without an entry reads format 1, flat `type * 10` and no percent.
    _G.ADVANCED_STAT_DISPLAY_TYPE_NONE = 0
    for i, name in ipairs(Stubs.ADVANCED_STAT_NAMES) do
        _G[name] = i
    end
    local categories = values.advancedCategories or { { id = 1, types = { 1, 2 } } }
    local byId = {}
    for _, category in ipairs(categories) do
        byId[category.id] = category
    end
    _G.GetNumAdvancedStatCategories = function()
        return #categories
    end
    _G.GetAdvancedStatsCategoryId = function(index)
        return categories[index].id
    end
    _G.GetAdvancedStatCategoryInfo = function(id)
        return "Category " .. id, #byId[id].types
    end
    _G.GetAdvancedStatInfo = function(id, index)
        return byId[id].types[index], "Name", "Description", "Flat", "Percent"
    end
    local advanced = values.advancedValues or {}
    _G.GetAdvancedStatValue = function(statType)
        local given = advanced[statType]
        if given then
            return given[1], given[2], given[3]
        end
        return 1, statType * 10, nil
    end
    -- Equipment. values.worn[slot] = { link, set, armorType, weaponType, trait, applied, final,
    -- count, condition, charges = { current, max } }; values.quickslots[index] = { type, id, link,
    -- count }. The slot ids are stand-ins: each is its position in EQUIP_SLOT_NAMES, from 0.
    _G.BAG_WORN = 0
    _G.LINK_STYLE_DEFAULT = 0
    for i, name in ipairs(Stubs.EQUIP_SLOT_NAMES) do
        _G[name] = i - 1
    end
    local worn = values.worn or {}
    local byLink = {}
    for _, item in pairs(worn) do
        byLink[item.link] = item
    end
    _G.GetItemLink = function(_, slot)
        return worn[slot] and worn[slot].link or ""
    end
    _G.GetItemLinkSetInfo = function(link)
        local set = byLink[link].set
        return set ~= nil, "Set name", 5, 0, 5, set or 0, 0
    end
    local function field(name)
        return function(link)
            return byLink[link][name] or 0
        end
    end
    _G.GetItemLinkArmorType = field("armorType")
    _G.GetItemLinkWeaponType = field("weaponType")
    _G.GetItemLinkTraitType = field("trait")
    _G.GetItemLinkAppliedEnchantId = field("applied")
    _G.GetItemLinkFinalEnchantId = field("final")
    _G.GetItemLinkRequiredLevel = field("level")
    _G.GetItemLinkRequiredChampionPoints = field("championPoints")
    _G.GetItemLinkDisplayQuality = field("quality")
    _G.GetSlotStackSize = function(_, slot)
        return worn[slot].count or 1, 200
    end
    _G.DoesItemHaveDurability = function(_, slot)
        return worn[slot].condition ~= nil
    end
    _G.GetItemCondition = function(_, slot)
        return worn[slot].condition
    end
    _G.IsItemChargeable = function(_, slot)
        return worn[slot].charges ~= nil
    end
    _G.GetChargeInfoForItem = function(_, slot)
        return worn[slot].charges[1], worn[slot].charges[2]
    end
    local wheel = values.quickslots or {}
    _G.HOTBAR_CATEGORY_QUICKSLOT_WHEEL = 10
    _G.ACTION_BAR_UTILITY_BAR_SIZE = 8
    _G.ACTION_TYPE_NOTHING = 0
    _G.GetSlotType = function(index)
        return wheel[index] and wheel[index].type or 0
    end
    _G.GetSlotBoundId = function(index)
        return wheel[index].id
    end
    _G.GetSlotItemLink = function(index)
        return wheel[index].link or ""
    end
    _G.GetSlotItemCount = function(index)
        return wheel[index].count
    end
    _G.GetCurrentQuickslot = function()
        return values.currentQuickslot or 1
    end
    -- Skills. values.skills[type][line] = { id, classId, rank, abilities = { { id, passive,
    -- purchased, progression = { index, id, base, morph, rank }, upgrade = { current, max },
    -- crafted } } }; values.bars[category][slot] = { type, id }. Ids are stand-ins.
    local skills = values.skills or {}
    local function skillLine(skillType, line)
        return skills[skillType][line]
    end
    local function ability(skillType, line, index)
        return skills[skillType][line].abilities[index]
    end
    local progressions, progressionsById = {}, {}
    for _, lines in ipairs(skills) do
        for _, line in ipairs(lines) do
            for _, a in ipairs(line.abilities) do
                if a.progression then
                    progressions[a.progression.index] = a.progression
                    progressionsById[a.progression.id] = a.progression
                end
            end
        end
    end
    _G.GetNumSkillTypes = function()
        return #skills
    end
    _G.GetNumSkillLines = function(skillType)
        return #skills[skillType]
    end
    _G.GetSkillLineId = function(skillType, line)
        return skillLine(skillType, line).id
    end
    _G.GetSkillLineClassId = function(skillType, line)
        return skillLine(skillType, line).classId or 0
    end
    _G.GetSkillLineDynamicInfo = function(skillType, line)
        return skillLine(skillType, line).rank or 1, false, true, true, false, false, false
    end
    _G.GetSkillLineXPInfo = function()
        return 100, 200, 150
    end
    _G.GetNumSkillAbilities = function(skillType, line)
        return #skillLine(skillType, line).abilities
    end
    _G.GetSkillAbilityInfo = function(skillType, line, index)
        local a = ability(skillType, line, index)
        local progression = a.progression and a.progression.index
        return "Name", "icon", 1, a.passive or false, false, a.purchased or false, progression, 1
    end
    _G.GetSkillAbilityId = function(skillType, line, index)
        return ability(skillType, line, index).id
    end
    _G.GetProgressionSkillProgressionId = function(skillType, line, index)
        return ability(skillType, line, index).progression.id
    end
    _G.GetAbilityProgressionInfo = function(index)
        return "Name", progressions[index].morph, progressions[index].rank
    end
    -- values.progressionOf = { [abilityId] = progressionIndex }, for the ids that have one.
    _G.GetAbilityProgressionXPInfoFromAbilityId = function(abilityId)
        local found = (values.progressionOf or {})[abilityId]
        return found ~= nil, found or 0
    end
    _G.MORPH_SLOT_BASE = 0
    _G.GetProgressionSkillMorphSlotAbilityId = function(id)
        return progressionsById[id].base
    end
    _G.GetSkillAbilityUpgradeInfo = function(skillType, line, index)
        local upgrade = ability(skillType, line, index).upgrade
        if upgrade then
            return upgrade[1], upgrade[2]
        end
    end
    _G.IsCraftedAbilitySkill = function(skillType, line, index)
        return ability(skillType, line, index).crafted ~= nil
    end
    _G.GetCraftedAbilitySkillCraftedAbilityId = function(skillType, line, index)
        return ability(skillType, line, index).crafted
    end
    _G.GetCraftedAbilityActiveScriptIds = function(id)
        return id + 1, id + 2, 0
    end
    _G.GetAbilityIdForCraftedAbilityId = function(id)
        return id + 1000
    end
    _G.GetAvailableSkillPoints = function()
        return values.skillPoints or 0
    end
    _G.GetNumSkyShards = function()
        return values.skyShards or 0
    end
    _G.ACTION_TYPE_ABILITY = 1
    _G.ACTION_TYPE_CRAFTED_ABILITY = 9
    _G.ACTION_BAR_FIRST_NORMAL_SLOT_INDEX = 2
    _G.ACTION_BAR_ULTIMATE_SLOT_INDEX = 7
    _G.HOTBAR_CATEGORY_PRIMARY = 0
    _G.HOTBAR_CATEGORY_BACKUP = 1
    _G.HOTBAR_CATEGORY_OVERLOAD = 11
    _G.HOTBAR_CATEGORY_WEREWOLF = 8
    _G.GetActiveHotbarCategory = function()
        return values.activeCategory or 0
    end
    local bars = values.bars
    if bars then
        -- A skill bar test: the slot functions answer by category instead of for the wheel.
        _G.GetSlotType = function(index, category)
            local slot = bars[category] and bars[category][index]
            return slot and slot.type or 0
        end
        _G.GetSlotBoundId = function(index, category)
            return bars[category][index].id
        end
    end
    -- Champion points (points earned is the identity stub's championPoints). values.champion = {
    -- unlocked, xp, disciplines = { { id, type, spent,
    -- unspent, stars = { { id, type, abilityId, points, max } } } }, bar = { first, last, slots = {
    -- [slot] = { id, discipline } } } }. The constants' values and all ids are stand-ins.
    local champion = values.champion or {}
    local disciplines = champion.disciplines or {}
    local disciplineById = {}
    local starById = {}
    for _, discipline in ipairs(disciplines) do
        disciplineById[discipline.id] = discipline
        for _, star in ipairs(discipline.stars) do
            starById[star.id] = star
        end
    end
    local bar = champion.bar or { first = 1, last = 12, slots = {} }
    _G.HOTBAR_CATEGORY_CHAMPION = 20
    _G.ACTION_TYPE_CHAMPION_SKILL = 21
    _G.IsChampionSystemUnlocked = function()
        return champion.unlocked or false
    end
    _G.GetPlayerChampionXP = function()
        return champion.xp or 0
    end
    _G.GetNumChampionDisciplines = function()
        return #disciplines
    end
    _G.GetChampionDisciplineId = function(index)
        return disciplines[index].id
    end
    _G.GetChampionDisciplineType = function(id)
        return disciplineById[id].type
    end
    _G.GetNumSpentChampionPoints = function(id)
        return disciplineById[id].spent or 0
    end
    _G.GetNumUnspentChampionPoints = function(id)
        return disciplineById[id].unspent or 0
    end
    _G.GetNumChampionDisciplineSkills = function(index)
        return #disciplines[index].stars
    end
    _G.GetChampionSkillId = function(disciplineIndex, index)
        return disciplines[disciplineIndex].stars[index].id
    end
    _G.GetChampionSkillType = function(id)
        return starById[id].type or 0
    end
    _G.GetChampionAbilityId = function(id)
        return starById[id].abilityId
    end
    _G.GetNumPointsSpentOnChampionSkill = function(id)
        return starById[id].points or 0
    end
    _G.GetChampionSkillMaxPoints = function(id)
        return starById[id].max or 0
    end
    _G.GetAssignableChampionBarStartAndEndSlots = function()
        return bar.first, bar.last
    end
    _G.GetRequiredChampionDisciplineIdForSlot = function(index)
        return bar.slots[index] and bar.slots[index].discipline or 0
    end
    local previousSlotType, previousBoundId = _G.GetSlotType, _G.GetSlotBoundId
    _G.GetSlotType = function(index, category)
        if category == HOTBAR_CATEGORY_CHAMPION then
            return bar.slots[index] and ACTION_TYPE_CHAMPION_SKILL or ACTION_TYPE_NOTHING
        end
        return previousSlotType(index, category)
    end
    _G.GetSlotBoundId = function(index, category)
        if category == HOTBAR_CATEGORY_CHAMPION then
            return bar.slots[index].id
        end
        return previousBoundId(index, category)
    end
    -- The other wheels. values.wheels[name] = { [index] = { type, id, categoryType } }, name being
    -- "ally", "memento", "emote" or "tool". The constants' values and all ids are stand-ins
    -- (the game answered collectible type 7 and emote type 8; the stand-ins use 4 and 5).
    local wheelCategories = { ally = 30, memento = 31, emote = 32, tool = 33 }
    local wheelValues = values.wheels or {}
    local wheelByCategory = {}
    for name, category in pairs(wheelCategories) do
        _G["HOTBAR_CATEGORY_" .. string.upper(name) .. "_WHEEL"] = category
        wheelByCategory[category] = wheelValues[name] or {}
    end
    _G.ACTION_TYPE_COLLECTIBLE = 4
    _G.GetCollectibleCategoryType = function(id)
        for _, slot in pairs(values.quickslots or {}) do
            if slot.id == id and slot.categoryType then
                return slot.categoryType
            end
        end
        for _, slots in pairs(wheelByCategory) do
            for _, slot in pairs(slots) do
                if slot.id == id and slot.categoryType then
                    return slot.categoryType
                end
            end
        end
        return 0
    end
    local beforeWheelsType, beforeWheelsBoundId = _G.GetSlotType, _G.GetSlotBoundId
    _G.GetSlotType = function(index, category)
        local slots = wheelByCategory[category]
        if slots then
            return slots[index] and slots[index].type or ACTION_TYPE_NOTHING
        end
        return beforeWheelsType(index, category)
    end
    _G.GetSlotBoundId = function(index, category)
        local slots = wheelByCategory[category]
        if slots then
            return slots[index].id
        end
        return beforeWheelsBoundId(index, category)
    end
    -- Active effects. values.effects = list of { abilityId, slot, stacks, timeStarted, timeEnding,
    -- effectType, abilityType, statusEffectType, canClickOff, castByPlayer, mundus }; values.gameTime.
    local effectValues = values.effects or {}
    _G.GetGameTimeSeconds = function()
        return values.gameTime or 1000
    end
    _G.GetNumBuffs = function()
        return #effectValues
    end
    _G.GetUnitBuffInfo = function(_, index)
        local e = effectValues[index]
        return "Name " .. index,
            e.timeStarted or 0,
            e.timeEnding or 0,
            e.slot or index,
            e.stacks or 0,
            "icon",
            "",
            e.effectType or 1,
            e.abilityType or 1,
            e.statusEffectType or 0,
            e.abilityId,
            e.canClickOff or false,
            e.castByPlayer or false
    end
    _G.GetUnitActiveMundusStoneBuffIndices = function()
        local indices = {}
        for index, e in ipairs(effectValues) do
            if e.mundus then
                indices[#indices + 1] = index
            end
        end
        return unpack(indices)
    end
    -- Currencies: nothing can be stored anywhere unless a spec says otherwise.
    _G.CURRENCY_LOCATION_CHARACTER, _G.CURRENCY_LOCATION_BANK, _G.CURRENCY_LOCATION_ACCOUNT = 0, 1, 3
    _G.CanCurrencyBeStoredInLocation = function()
        return false
    end
    _G.GetNumTitles = function()
        return 0
    end
    _G.GetCurrentTitleIndex = function() end
    for i, name in ipairs({ "BLACKSMITHING", "CLOTHIER", "WOODWORKING", "JEWELRYCRAFTING" }) do
        _G["CRAFTING_TYPE_" .. name] = i
    end
    _G.GetNumSmithingResearchLines = function()
        return 0
    end
    _G.GetMaxSimultaneousSmithingResearch = function()
        return 0
    end
    local function zero()
        return 0
    end
    _G.GetUnitXP, _G.GetUnitXPMax, _G.GetEnlightenedPool = zero, zero, zero
    _G.IsEnlightenedAvailableForAccount = function()
        return false
    end
    _G.MAX_JOURNAL_QUESTS = 25
    _G.IsValidQuestIndex = function()
        return false
    end
    _G.GetNumGuilds = zero
    _G.COLLECTIBLE_CATEGORY_TYPE_HOUSE, _G.COLLECTIBLE_CATEGORY_TYPE_COMPANION = 1, 2
    _G.GetTotalCollectiblesByCategoryType = zero
    _G.GetHousingPrimaryHouse, _G.GetAssignedCampaignId = zero, zero
    _G.GetUnitAvARankPoints = zero
    _G.GetUnitAvARank = function()
        return 0, 0
    end
    _G.HasActiveCompanion = function()
        return false
    end
    _G.EVENT_INVENTORY_SINGLE_SLOT_UPDATE = 131072
    _G.IsOwnerOfCurrentHouse = function()
        return values.inOwnHouse or false
    end
    -- Timers: `game.tick()` runs each one that is registered.
    local timers = {}
    _G.EVENT_MANAGER.RegisterForUpdate = function(_, name, _, fn)
        timers[name] = fn
    end
    _G.EVENT_MANAGER.UnregisterForUpdate = function(_, name)
        timers[name] = nil
    end
    function game.tick()
        for _, fn in pairs(timers) do
            fn()
        end
    end
    _G.GetDisplayName = function()
        return values.account or "@Test"
    end
    return game
end

return Stubs
