-- The equipment extractors (src/ESOExporter/Extractors/Equipment.lua), run through the add-on as
-- the game loads it, against the stand-in gear in eso_stubs.lua (whose ids are made up).

local CHARACTER = "4500000000000001"

local function save(topic, values, adjust)
    local game = ESO.Game(values)
    if adjust then
        adjust()
    end
    ESO.LoadAddOn("src/LibExportStore")
    ESO.LoadAddOn("src/ESOExporterData")
    ESO.LoadAddOn("src/ESOExporter")
    game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
    SLASH_COMMANDS["/eox"]("save character.equipment." .. topic)
    local character = ((ESOExporterData or {}).characters or {})[CHARACTER]
    local entry = character and character.topics["character.equipment." .. topic]
    return entry and entry.data
end

describe("equipment extractors", function()
    before_each(function()
        ESOExporter = nil
        ESOExporterData = nil
        LibAsync = nil
    end)

    it("records occupied slots in slot order with raw ids, leaving absent values out", function()
        local data = save("worn", {
            worn = {
                [4] = { link = "|H0:item:2|h|h", weaponType = 12, applied = 7, final = 7, charges = { 3, 9 } },
                [0] = {
                    link = "|H0:item:1|h|h",
                    set = 500,
                    armorType = 3,
                    trait = 18,
                    condition = 96,
                    level = 50,
                    championPoints = 160,
                    quality = 5,
                },
            },
        })
        eq(data.items[1], {
            slot = 0,
            link = "|H0:item:1|h|h",
            armorType = 3,
            weaponType = 0,
            trait = 18,
            setId = 500,
            appliedEnchantId = 0,
            finalEnchantId = 0,
            count = 1,
            condition = 96,
            requiredLevel = 50,
            requiredChampionPoints = 160,
            displayQuality = 5,
        })
        eq(data.items[2], {
            slot = 4,
            link = "|H0:item:2|h|h",
            armorType = 0,
            weaponType = 12,
            trait = 0,
            appliedEnchantId = 7,
            finalEnchantId = 7,
            count = 1,
            charges = 3,
            maxCharges = 9,
            requiredLevel = 0,
            requiredChampionPoints = 0,
            displayQuality = 0,
        })
        eq(#data.items, 2)
    end)

    it("skips a slot constant the game does not define", function()
        local data = save("worn", { worn = { [0] = { link = "|H0:item:1|h|h" } } }, function()
            EQUIP_SLOT_HEAD = nil
        end)
        eq(#data.items, 0)
    end)

    it("records filled quickslots and the current one", function()
        local data = save("quickslots", {
            currentQuickslot = 4,
            quickslots = {
                [4] = { type = 2, id = 30, link = "|H0:item:30|h|h", count = 87 },
                [6] = { type = 4, id = 9448, link = "|H1:collectible:9448|h|h", categoryType = 5 },
                [8] = { type = 3, id = 9000 },
            },
        })
        eq(data.current, 4)
        eq(data.slots, {
            { index = 4, type = 2, id = 30, link = "|H0:item:30|h|h", count = 87 },
            { index = 6, type = 4, id = 9448, link = "|H1:collectible:9448|h|h", categoryType = 5 },
            { index = 8, type = 3, id = 9000 },
        })
    end)

    it("fails the topic rather than read a skill bar when the wheel is unknown", function()
        local data = save("quickslots", {}, function()
            HOTBAR_CATEGORY_QUICKSLOT_WHEEL = nil
        end)
        falsy(data)
    end)
end)
