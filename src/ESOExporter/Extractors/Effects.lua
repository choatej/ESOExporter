-- character.effects: the buffs and debuffs active on the player when the save runs, as raw ids.
--
-- The topic is { savedAt, effects }, one record per entry of GetUnitBuffInfo("player", index):
--   { index, abilityId, slot, stacks, timeStarted, timeEnding, effectType, abilityType,
--     statusEffectType, canClickOff, castByPlayer, mundus? }
-- Everything is as the API answered. `timeStarted` and `timeEnding` are on the game clock in
-- seconds, so `savedAt` (GetGameTimeSeconds at the save) is stored to work out the time left; an
-- effect with no end has `timeEnding` equal to or before `timeStarted`. `mundus` is true only on the
-- buffs GetUnitActiveMundusStoneBuffIndices names, and is left out otherwise. Names and icons are
-- not stored. Food, drink, the vampire and werewolf curses and the rest are found in
-- post-processing from `abilityId` (and `statusEffectType`), not decided here.
--
-- The functions are from the API 101051 documentation.

local function mundusIndices()
    local indices = {}
    for _, index in ipairs({ GetUnitActiveMundusStoneBuffIndices("player") }) do
        indices[index] = true
    end
    return indices
end

ESOExporter.Register("character.effects", function()
    local mundus = mundusIndices()
    local effects = {}
    for index = 1, GetNumBuffs("player") do
        -- Returns: name, timeStarted, timeEnding, slot, stacks, icon, deprecated type, effectType,
        -- abilityType, statusEffectType, abilityId, canClickOff, castByPlayer.
        local info = { GetUnitBuffInfo("player", index) }
        local record = {
            index = index,
            abilityId = info[11],
            slot = info[4],
            stacks = info[5],
            timeStarted = info[2],
            timeEnding = info[3],
            effectType = info[8],
            abilityType = info[9],
            statusEffectType = info[10],
            canClickOff = info[12],
            castByPlayer = info[13],
        }
        if mundus[index] then
            record.mundus = true
        end
        effects[#effects + 1] = record
    end
    return { savedAt = GetGameTimeSeconds(), effects = effects }
end)
