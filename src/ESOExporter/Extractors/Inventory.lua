-- character.inventory.backpack and account.inventory.bank, .house_storage and .craft_bag: what is
-- held, as item links.
--
-- One item record:
--   { slot, link, count, setId, trait, condition, charges, maxCharges, locked, junk, stolen }
-- setId is absent for an item of no set, trait for an item with none, condition for an item
-- without durability, charges and maxCharges for an item that cannot be charged, and the three
-- flags unless true. Empty slots have no record. Names are not stored.
--
-- backpack: { size, used, items }.
-- bank: { bags = { { bag, size, used, items }, ... } }, for the bank and the ESO Plus bank. A bag
-- of size 0 is left out.
-- house_storage and furnishing_vault: the same shape for the house storage chests and the
-- furnishing vault. The game reports both only in a house the player owns (outside, the vault
-- answers a size of 500 and no slots used), so elsewhere the earlier entry is kept. Both also save
-- themselves there (ESOExporter.lua).
-- craft_bag: { hasAccess, items }, where an item is { slot, link, count }.
--
-- The functions and constants are from the API 101051 documentation.

local BANK_BAGS = { "BAG_BANK", "BAG_SUBSCRIBER_BANK" }
local VAULT_BAGS = { "BAG_FURNITURE_VAULT" }
local HOUSE_BAGS = {
    "BAG_HOUSE_BANK_ONE",
    "BAG_HOUSE_BANK_TWO",
    "BAG_HOUSE_BANK_THREE",
    "BAG_HOUSE_BANK_FOUR",
    "BAG_HOUSE_BANK_FIVE",
    "BAG_HOUSE_BANK_SIX",
    "BAG_HOUSE_BANK_SEVEN",
    "BAG_HOUSE_BANK_EIGHT",
    "BAG_HOUSE_BANK_NINE",
    "BAG_HOUSE_BANK_TEN",
}

local function itemRecord(bag, slot, link)
    local record = { slot = slot, link = link, count = GetSlotStackSize(bag, slot) }
    local hasSet, _, _, _, _, setId = GetItemLinkSetInfo(link, false)
    if hasSet then
        record.setId = setId
    end
    local trait = GetItemLinkTraitType(link)
    if trait ~= 0 then
        record.trait = trait
    end
    if DoesItemHaveDurability(bag, slot) then
        record.condition = GetItemCondition(bag, slot)
    end
    if IsItemChargeable(bag, slot) then
        record.charges, record.maxCharges = GetChargeInfoForItem(bag, slot)
    end
    record.locked = IsItemPlayerLocked(bag, slot) or nil
    record.junk = IsItemJunk(bag, slot) or nil
    record.stolen = IsItemStolen(bag, slot) or nil
    return record
end

local function readBag(bag)
    local items = {}
    local size = GetBagSize(bag)
    for slot = 0, size - 1 do
        local link = GetItemLink(bag, slot, LINK_STYLE_DEFAULT)
        if link ~= nil and link ~= "" then
            items[#items + 1] = itemRecord(bag, slot, link)
        end
    end
    return { size = size, used = GetNumBagUsedSlots(bag), items = items }
end

-- For the companion's worn bag (Social.lua).
ESOExporter.ReadBag = readBag

local function bagConstant(name)
    local bag = _G[name]
    if bag == nil then
        error(name .. " is not defined")
    end
    return bag
end

ESOExporter.Register("character.inventory.backpack", function()
    return readBag(bagConstant("BAG_BACKPACK"))
end)

local function readBags(names)
    local bags = {}
    for _, name in ipairs(names) do
        local bag = bagConstant(name)
        if GetBagSize(bag) > 0 then
            local record = readBag(bag)
            record.bag = bag
            bags[#bags + 1] = record
        end
    end
    return { bags = bags }
end

ESOExporter.Register("account.inventory.bank", function()
    return readBags(BANK_BAGS)
end)

ESOExporter.Register("account.inventory.house_storage", function()
    if not IsOwnerOfCurrentHouse() then
        return ESOExporter.Runner.KEEP
    end
    local storage = readBags(HOUSE_BAGS)
    -- No chest at all can also mean the game has not loaded them yet; do not lose what is stored.
    if #storage.bags == 0 then
        return ESOExporter.Runner.KEEP
    end
    return storage
end)

ESOExporter.Register("account.inventory.furnishing_vault", function()
    if not IsOwnerOfCurrentHouse() then
        return ESOExporter.Runner.KEEP
    end
    local vault = readBags(VAULT_BAGS)
    if #vault.bags == 0 then
        return ESOExporter.Runner.KEEP
    end
    return vault
end)

-- The craft bag has no fixed size; its slots are walked from the game's own cursor.
ESOExporter.Register("account.inventory.craft_bag", function()
    local bag = bagConstant("BAG_VIRTUAL")
    local items = {}
    local slot = GetNextVirtualBagSlotId(nil)
    while slot do
        local link = GetItemLink(bag, slot, LINK_STYLE_DEFAULT)
        if link ~= nil and link ~= "" then
            items[#items + 1] = { slot = slot, link = link, count = GetSlotStackSize(bag, slot) }
        end
        slot = GetNextVirtualBagSlotId(slot)
    end
    return { hasAccess = HasCraftBagAccess(), items = items }
end)
