-- character.stats.resources, .offense, .defense: the player's derived stats as raw numbers.
--
-- Every stat is a record { stat = <DerivedStats id>, value = <with bonuses>, base = <without> },
-- read with GetPlayerStat under STAT_BONUS_OPTION_APPLY_BONUS and _DONT_APPLY_BONUS. Stat and
-- attribute ids are the game's enum values; names are resolved in post-processing. Records are in
-- a list, not a map keyed by id: a Lua table whose keys happen to be 1..n reads back as a list.
--
-- The lists below hold every DerivedStats constant in the API 101050 documentation (the 101051
-- file was not at hand), whether or not the character sheet shows it: add-ons read the same API
-- and may show any of them. Only STAT_NONE, STAT_DEPRECATED_0 to _3 and STAT_DAMAGE_RESIST_START
-- (a range marker) are left out. A stat that reads 0 is kept, because gear and buffs change it.
-- Constants are looked up by name when a save runs, so one the game no longer defines is skipped
-- instead of failing the topic. A test checks that every known constant lands in one list.
--
-- Checked in game on API 101051 (12.1.7): every constant exists. For the resources, the value with
-- and without bonuses came out the same; for offense and defense `base` is mostly 0.
--
-- Spot-checked against the character sheet: max resources, combat recovery, weapon and spell
-- damage, penetration and the resistances match. The critical stats are ratings: the sheet shows
-- rating / 219.12 as a percentage (10008 -> 45.7%), which post-processing works out. The sheet does
-- not show idle recovery. Unconfirmed: STAT_SPELL_MITIGATION (51) is near the Advanced Stats panel's
-- block mitigation (52, under Core Abilities), but that panel reads a different API
-- (GetAdvancedStatValue), so they may not be the same value. Nothing on the sheet matches
-- STAT_WEAPON_AND_SPELL_DAMAGE (3504 against 4584
-- weapon and spell damage) or STAT_CRITICAL_CHANCE (7039 against a 10008 rating); both are stored
-- raw until their meaning is known. STAT_ATTACK_POWER read the same 3504 as
-- STAT_WEAPON_AND_SPELL_DAMAGE. Mount stamina read 7000 max, 100 in combat and 200 while moving.

local APPLY = "STAT_BONUS_OPTION_APPLY_BONUS"
local DONT_APPLY = "STAT_BONUS_OPTION_DONT_APPLY_BONUS"

-- Health, magicka and stamina in the game's attribute order, each with the stats that belong to it.
local RESOURCES = {
    {
        attribute = "ATTRIBUTE_HEALTH",
        stats = { "STAT_HEALTH_MAX", "STAT_HEALTH_REGEN_COMBAT", "STAT_HEALTH_REGEN_IDLE" },
    },
    {
        attribute = "ATTRIBUTE_MAGICKA",
        stats = { "STAT_MAGICKA_MAX", "STAT_MAGICKA_REGEN_COMBAT", "STAT_MAGICKA_REGEN_IDLE" },
    },
    {
        attribute = "ATTRIBUTE_STAMINA",
        stats = { "STAT_STAMINA_MAX", "STAT_STAMINA_REGEN_COMBAT", "STAT_STAMINA_REGEN_IDLE" },
    },
}

-- Resource stats that belong to no attribute.
local OTHER_RESOURCES = {
    "STAT_MOUNT_STAMINA_MAX",
    "STAT_MOUNT_STAMINA_REGEN_COMBAT",
    "STAT_MOUNT_STAMINA_REGEN_MOVING",
}

local OFFENSE = {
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
    "STAT_ATTACK_POWER",
}

local DEFENSE = {
    "STAT_PHYSICAL_RESIST",
    "STAT_SPELL_RESIST",
    "STAT_CRITICAL_RESISTANCE",
    "STAT_ARMOR_RATING",
    "STAT_MITIGATION",
    "STAT_SPELL_MITIGATION",
    "STAT_BLOCK",
    "STAT_DODGE",
    "STAT_MISS",
    "STAT_HEALING_TAKEN",
    "STAT_DAMAGE_RESIST_BLEED",
    "STAT_DAMAGE_RESIST_COLD",
    "STAT_DAMAGE_RESIST_DISEASE",
    "STAT_DAMAGE_RESIST_DROWN",
    "STAT_DAMAGE_RESIST_EARTH",
    "STAT_DAMAGE_RESIST_FIRE",
    "STAT_DAMAGE_RESIST_GENERIC",
    "STAT_DAMAGE_RESIST_MAGIC",
    "STAT_DAMAGE_RESIST_OBLIVION",
    "STAT_DAMAGE_RESIST_PHYSICAL",
    "STAT_DAMAGE_RESIST_POISON",
    "STAT_DAMAGE_RESIST_SHOCK",
}

-- The records for the named stats, in order, skipping any constant the game does not define.
local function statRecords(names)
    local apply, dontApply = _G[APPLY], _G[DONT_APPLY]
    local records = {}
    for _, name in ipairs(names) do
        local stat = _G[name]
        if stat ~= nil then
            records[#records + 1] = {
                stat = stat,
                value = GetPlayerStat(stat, apply),
                base = GetPlayerStat(stat, dontApply),
            }
        end
    end
    return records
end

ESOExporter.Register("character.stats.resources", function()
    local resources = {}
    for _, resource in ipairs(RESOURCES) do
        local attribute = _G[resource.attribute]
        if attribute ~= nil then
            resources[#resources + 1] = {
                attribute = attribute,
                points = GetAttributeSpentPoints(attribute),
                stats = statRecords(resource.stats),
            }
        end
    end
    return {
        unspentPoints = GetAttributeUnspentPoints(),
        resources = resources,
        otherStats = statRecords(OTHER_RESOURCES),
    }
end)

ESOExporter.Register("character.stats.offense", function()
    return { stats = statRecords(OFFENSE) }
end)

ESOExporter.Register("character.stats.defense", function()
    return { stats = statRecords(DEFENSE) }
end)
