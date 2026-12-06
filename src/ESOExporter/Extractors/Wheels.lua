-- character.wheels.ally, .memento, .emote and .tool: what is assigned to each radial wheel, as raw ids.
--
-- Each topic is { slots = { { index, type, id, categoryType }, ... } }, one record per filled slot,
-- read with the wheel's hotbar category (without it the game answers for the active skill bar, so a
-- category the game does not define fails the topic). `type` is the ActionBarSlotType and `id` is
-- GetSlotBoundId: a collectible id for the ally, memento and tool wheels, an emote index for the
-- emote wheel. `categoryType` is GetCollectibleCategoryType and is only present for a collectible
-- slot. Empty slots have no record. Names are not stored.
--
-- The hotbar categories are from the API 101051 documentation. Checked in game on API 101051
-- (12.1.7) with every wheel full of everything the character owns: the ally, memento and emote
-- wheels each filled all 8 slots, the tool wheel had 4 (indexes 2 to 5, index 1 empty). Collectible
-- slots are type 7 and emote slots type 8. Memento and tool wheel slots all have categoryType 5;
-- the ally wheel has 8 and 27, and a companion read on the quickslot wheel (same id as an ally slot)
-- is 27. On the quickslot wheel a costume is 3, a memento and a tool 5, a non-combat pet 10. Nothing
-- dropped. The quickslot wheel is in Equipment.lua.

local WHEELS = {
    ["character.wheels.ally"] = "HOTBAR_CATEGORY_ALLY_WHEEL",
    ["character.wheels.memento"] = "HOTBAR_CATEGORY_MEMENTO_WHEEL",
    ["character.wheels.emote"] = "HOTBAR_CATEGORY_EMOTE_WHEEL",
    ["character.wheels.tool"] = "HOTBAR_CATEGORY_TOOL_WHEEL",
}

local function readWheel(categoryName)
    local category = _G[categoryName]
    if category == nil then
        error(categoryName .. " is not defined")
    end
    local slots = {}
    for index = 1, ACTION_BAR_UTILITY_BAR_SIZE or 8 do
        local actionType = GetSlotType(index, category)
        if actionType ~= ACTION_TYPE_NOTHING then
            local id = GetSlotBoundId(index, category)
            local record = { index = index, type = actionType, id = id }
            if actionType == ACTION_TYPE_COLLECTIBLE then
                record.categoryType = GetCollectibleCategoryType(id)
            end
            slots[#slots + 1] = record
        end
    end
    return { slots = slots }
end

for topic, categoryName in pairs(WHEELS) do
    ESOExporter.Register(topic, function()
        return readWheel(categoryName)
    end)
end
