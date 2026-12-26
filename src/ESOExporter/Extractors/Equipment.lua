-- character.equipment.worn and .quickslots: what is equipped, as raw ids and item links.
--
-- worn: one record per occupied equipment slot,
--   { slot, link, armorType, weaponType, trait, setId, appliedEnchantId, finalEnchantId,
--     count, condition, charges, maxCharges, requiredLevel, requiredChampionPoints, displayQuality }.
-- The set, trait, type and enchant ids could be worked out from the link with the game's data;
-- they are stored so that a post-processor needs no reference data (the ESO-Hub link takes them,
-- see docs/BUILD_SITE_FORMATS.md). setId is absent for an item of no set, condition for an item
-- without durability, charges and maxCharges for an item that cannot be charged. An empty slot has
-- no record. Names are not stored.
--
-- quickslots: one record per filled slot of the quickslot wheel,
--   { index, type, id, link, count, categoryType }, plus `current`, GetCurrentQuickslot() as the game answers it.
--
-- requiredLevel, requiredChampionPoints and displayQuality (with the `qualities` names) are from the
-- API 101051 documentation. Checked in game on API 101051 (12.1.7): 13 worn items answered 160
-- champion points and qualities 4 and 5, named "Epic" and "Legendary". Not seen: an item below CP.
--
-- The functions and constants are from the API 101050 documentation. Checked in game on API 101051
-- (12.1.7): 13 worn items came out (slot ids 0 to 20, both weapon bars), nothing dropped. One
-- consumable on the quickslot wheel came out at index 1 with `current` 1; its `id` (GetSlotBoundId)
-- is not the item id in its link. Not seen in that run: poisons, a collectible on the wheel.
-- Only the quickslot wheel is read, not the ally, memento, emote or tool wheels.

-- Every EquipSlot constant except EQUIP_SLOT_NONE, looked up by name when a save runs.
local SLOTS = {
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

local function wornRecord(slot, link)
    local hasSet, _, _, _, _, setId = GetItemLinkSetInfo(link, false)
    local record = {
        slot = slot,
        link = link,
        armorType = GetItemLinkArmorType(link),
        weaponType = GetItemLinkWeaponType(link),
        trait = GetItemLinkTraitType(link),
        appliedEnchantId = GetItemLinkAppliedEnchantId(link),
        finalEnchantId = GetItemLinkFinalEnchantId(link),
        count = GetSlotStackSize(BAG_WORN, slot),
        requiredLevel = GetItemLinkRequiredLevel(link),
        requiredChampionPoints = GetItemLinkRequiredChampionPoints(link),
        displayQuality = GetItemLinkDisplayQuality(link),
    }
    if hasSet then
        record.setId = setId
    end
    if DoesItemHaveDurability(BAG_WORN, slot) then
        record.condition = GetItemCondition(BAG_WORN, slot)
    end
    if IsItemChargeable(BAG_WORN, slot) then
        record.charges, record.maxCharges = GetChargeInfoForItem(BAG_WORN, slot)
    end
    return record
end

ESOExporter.Register("character.equipment.worn", function()
    local slots = {}
    for _, name in ipairs(SLOTS) do
        if _G[name] ~= nil then
            slots[#slots + 1] = _G[name]
        end
    end
    table.sort(slots)
    local items = {}
    for _, slot in ipairs(slots) do
        local link = GetItemLink(BAG_WORN, slot, LINK_STYLE_DEFAULT)
        if link ~= nil and link ~= "" then
            items[#items + 1] = wornRecord(slot, link)
        end
    end
    return { items = items }
end)

ESOExporter.Register("character.equipment.quickslots", function()
    -- Without the category the game would answer for the active skill bar instead.
    local wheel = HOTBAR_CATEGORY_QUICKSLOT_WHEEL
    if wheel == nil then
        error("HOTBAR_CATEGORY_QUICKSLOT_WHEEL is not defined")
    end
    local slots = {}
    for index = 1, ACTION_BAR_UTILITY_BAR_SIZE or 8 do
        local actionType = GetSlotType(index, wheel)
        if actionType ~= ACTION_TYPE_NOTHING then
            local link = GetSlotItemLink(index, wheel)
            if link == "" then
                link = nil
            end
            local record = {
                index = index,
                type = actionType,
                id = GetSlotBoundId(index, wheel),
                link = link,
                count = GetSlotItemCount(index, wheel),
            }
            if actionType == ACTION_TYPE_COLLECTIBLE then
                record.categoryType = GetCollectibleCategoryType(record.id)
            end
            slots[#slots + 1] = record
        end
    end
    return { current = GetCurrentQuickslot(), slots = slots }
end)
