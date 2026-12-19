-- The currency and inventory extractors, run through the add-on as the game loads it. The game
-- functions they use are stubbed here; all ids and links are made up.
-- luacheck: ignore 111 113 (it defines the game functions it stubs)

local CHARACTER = "4500000000000001"

-- values.bags[name] = { size = n, [slot] = { link, count, set, trait, condition, charges, locked,
-- junk, stolen } }; values.money[location][currency] = amount; values.inOwnHouse.
local function stub(values)
    local bagNames = {
        "BAG_BACKPACK",
        "BAG_BANK",
        "BAG_SUBSCRIBER_BANK",
        "BAG_FURNITURE_VAULT",
        "BAG_VIRTUAL",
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
    local bags, links = {}, {}
    for i, name in ipairs(bagNames) do
        _G[name] = i
        bags[i] = (values.bags or {})[name] or { size = 0 }
        for slot, item in pairs(bags[i]) do
            if slot ~= "size" then
                links[item.link] = item
            end
        end
    end
    local function item(bag, slot)
        return bags[bag][slot] or {}
    end
    GetBagSize = function(bag)
        return bags[bag].size
    end
    GetNumBagUsedSlots = function(bag)
        local used = 0
        for slot in pairs(bags[bag]) do
            used = used + (slot ~= "size" and 1 or 0)
        end
        return used
    end
    GetItemLink = function(bag, slot)
        return item(bag, slot).link or ""
    end
    GetSlotStackSize = function(bag, slot)
        return item(bag, slot).count or 1, 200
    end
    GetItemLinkSetInfo = function(link)
        local set = links[link].set
        return set ~= nil, "Set name", 5, 0, 5, set or 0, 0
    end
    GetItemLinkTraitType = function(link)
        return links[link].trait or 0
    end
    DoesItemHaveDurability = function(bag, slot)
        return item(bag, slot).condition ~= nil
    end
    GetItemCondition = function(bag, slot)
        return item(bag, slot).condition
    end
    IsItemChargeable = function(bag, slot)
        return item(bag, slot).charges ~= nil
    end
    GetChargeInfoForItem = function(bag, slot)
        return item(bag, slot).charges[1], item(bag, slot).charges[2]
    end
    IsItemPlayerLocked = function(bag, slot)
        return item(bag, slot).locked or false
    end
    IsItemJunk = function(bag, slot)
        return item(bag, slot).junk or false
    end
    IsItemStolen = function(bag, slot)
        return item(bag, slot).stolen or false
    end
    IsOwnerOfCurrentHouse = function()
        return values.inOwnHouse or false
    end
    HasCraftBagAccess = function()
        return true
    end
    GetNextVirtualBagSlotId = function(last)
        local best
        for slot in pairs(bags[BAG_VIRTUAL]) do
            if slot ~= "size" and slot > (last or -1) and (not best or slot < best) then
                best = slot
            end
        end
        return best
    end
    CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = 0, 1, 3
    CURT_MONEY, CURT_CROWNS = 1, 8
    CanCurrencyBeStoredInLocation = function(currency, location)
        -- Gold can be carried or banked; crowns belong to the account.
        return (currency == CURT_MONEY and location ~= CURRENCY_LOCATION_ACCOUNT)
            or (currency == CURT_CROWNS and location == CURRENCY_LOCATION_ACCOUNT)
    end
    GetCurrencyAmount = function(currency, location)
        return ((values.money or {})[location] or {})[currency] or 0
    end
end

local function save(topic, values)
    ESOExporter, ESOExporterData = nil, nil
    local game = ESO.Game(values)
    stub(values)
    ESO.LoadAddOn("src/LibExportStore")
    ESO.LoadAddOn("src/ESOExporterData")
    ESO.LoadAddOn("src/ESOExporter")
    game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
    SLASH_COMMANDS["/eox"]("save " .. topic)
    local owner = topic:match("^account%.") and ESOExporterData.account or (ESOExporterData.characters or {})[CHARACTER]
    local entry = owner and owner.topics[topic]
    return entry and entry.data
end

describe("currency extractors", function()
    before_each(function()
        LibAsync, ESOExporterSettings = nil, nil
    end)

    it("records what the character carries, zeros included", function()
        eq(save("character.currency", {}).currencies, { { type = 1, location = 0, amount = 0 } })
    end)

    it("records the bank and the account's currencies", function()
        local data = save("account.currency", { money = { [1] = { [1] = 500 }, [3] = { [8] = 20 } } })
        eq(data.currencies, {
            { type = 1, location = 1, amount = 500 },
            { type = 8, location = 3, amount = 20 },
        })
    end)
end)

describe("house storage saved by itself", function()
    local TOPIC = "account.inventory.house_storage"
    local chest = { BAG_HOUSE_BANK_ONE = { size = 1, [0] = { link = "|H1:item:4|h|h" } } }

    local function arrive(values, overrides)
        ESOExporter, ESOExporterData, LibAsync = nil, nil, nil
        ESOExporterSettings = { overrides = overrides or { [TOPIC] = true }, reminder = false, libraryHintShown = true }
        local game = ESO.Game(values)
        stub(values)
        IsHouseBankBag = function(bag)
            return bag == BAG_HOUSE_BANK_ONE
        end
        IsFurnitureVault = function(bag)
            return bag == BAG_FURNITURE_VAULT
        end
        ESO.LoadAddOn("src/LibExportStore")
        ESO.LoadAddOn("src/ESOExporterData")
        ESO.LoadAddOn("src/ESOExporter")
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        return game
    end

    local function stored()
        local account = (ESOExporterData or {}).account
        return account and account.topics[TOPIC]
    end

    it("saves on arriving in an owned house, and says so once", function()
        local game = arrive({ bags = chest, inOwnHouse = true })
        game.fire(EVENT_PLAYER_ACTIVATED)
        game.tick()
        eq(#stored().data.bags, 1)
        eq(#game.printed, 1)
        truthy(game.printed[1]:find("saved the house storage", 1, true), game.printed[1])

        game.fire(EVENT_INVENTORY_SINGLE_SLOT_UPDATE, BAG_HOUSE_BANK_ONE, 0)
        game.tick()
        eq(#game.printed, 1, "a change is saved quietly")
    end)

    it("saves again after items move in a chest, not for other bags", function()
        local values = { bags = chest, inOwnHouse = true }
        local game = arrive(values)
        game.fire(EVENT_INVENTORY_SINGLE_SLOT_UPDATE, BAG_BACKPACK, 0)
        game.tick()
        falsy(stored())
        game.fire(EVENT_INVENTORY_SINGLE_SLOT_UPDATE, BAG_HOUSE_BANK_ONE, 0)
        game.tick()
        truthy(stored())
    end)

    it("saves the furnishing vault by itself too, and again when its items move", function()
        local vault = { BAG_FURNITURE_VAULT = { size = 500, [3] = { link = "|H1:item:5|h|h" } } }
        local game = arrive({ bags = vault, inOwnHouse = true }, { ["account.inventory.furnishing_vault"] = true })
        local topics = ESOExporterData and ESOExporterData.account and ESOExporterData.account.topics
        falsy(topics, "nothing before the first timer")
        game.fire(EVENT_PLAYER_ACTIVATED)
        game.tick()
        topics = ESOExporterData.account.topics
        falsy(topics["account.inventory.house_storage"], "only the topics switched on")
        eq(topics["account.inventory.furnishing_vault"].data.bags[1].items, {
            { slot = 3, link = "|H1:item:5|h|h", count = 1 },
        })
        eq(#game.printed, 1)

        ESOExporterData = nil
        game.fire(EVENT_INVENTORY_SINGLE_SLOT_UPDATE, BAG_FURNITURE_VAULT, 3)
        game.tick()
        truthy(ESOExporterData.account.topics["account.inventory.furnishing_vault"])
    end)

    it("does nothing away from home, or with the topic switched off", function()
        for _, case in ipairs({
            { values = { bags = chest } },
            { values = { bags = chest, inOwnHouse = true }, overrides = {} },
        }) do
            local game = arrive(case.values, case.overrides)
            game.fire(EVENT_PLAYER_ACTIVATED)
            game.tick()
            falsy(stored())
            eq(#game.printed, 0)
        end
    end)

    it("keeps what is stored when no chest can be read", function()
        local game = arrive({ inOwnHouse = true })
        game.fire(EVENT_PLAYER_ACTIVATED)
        game.tick()
        eq(ESOExporterData, nil)
    end)

    it("never drops another server's or account's export", function()
        for _, stale in ipairs({ { server = "EU Megaserver" }, { account = "@Other" } }) do
            local game = arrive({ bags = chest, inOwnHouse = true })
            ESOExporterSettings.exportAccount = stale.account
            local export = { meta = { schema = 1, server = stale.server or "NA Megaserver" }, characters = {} }
            ESOExporterData = export
            game.fire(EVENT_PLAYER_ACTIVATED)
            game.tick()
            eq(ESOExporterData, export)
            falsy(stored())
        end
    end)
end)

describe("inventory extractors", function()
    before_each(function()
        LibAsync, ESOExporterSettings = nil, nil
    end)

    it("records the backpack's filled slots with what applies to each item", function()
        local data = save("character.inventory.backpack", {
            bags = {
                BAG_BACKPACK = {
                    size = 3,
                    [0] = { link = "|H1:item:1|h|h", count = 5, junk = true },
                    [2] = {
                        link = "|H1:item:2|h|h",
                        set = 40,
                        trait = 7,
                        condition = 90,
                        charges = { 3, 8 },
                        locked = true,
                        stolen = true,
                    },
                },
            },
        })
        eq(data.size, 3)
        eq(data.used, 2)
        eq(data.items, {
            { slot = 0, link = "|H1:item:1|h|h", count = 5, junk = true },
            {
                slot = 2,
                link = "|H1:item:2|h|h",
                count = 1,
                setId = 40,
                trait = 7,
                condition = 90,
                charges = 3,
                maxCharges = 8,
                locked = true,
                stolen = true,
            },
        })
    end)

    local bankValues = {
        bags = {
            BAG_BANK = { size = 2, [1] = { link = "|H1:item:3|h|h" } },
            BAG_HOUSE_BANK_ONE = { size = 1, [0] = { link = "|H1:item:4|h|h" } },
        },
    }

    it("reads the bank's bags, leaving out those the account does not have", function()
        local data = save("account.inventory.bank", bankValues)
        eq(#data.bags, 1)
        eq(data.bags[1].items, { { slot = 1, link = "|H1:item:3|h|h", count = 1 } })
    end)

    it("leaves the furnishing vault out of the bank", function()
        local data = save("account.inventory.bank", {
            bags = {
                BAG_BANK = { size = 2, [1] = { link = "|H1:item:3|h|h" } },
                BAG_FURNITURE_VAULT = { size = 500, [0] = { link = "|H1:item:6|h|h" } },
            },
        })
        eq(#data.bags, 1)
        eq(data.bags[1].bag, BAG_BANK)
    end)

    it("reads the furnishing vault only in the player's own house, and keeps it empty when it is", function()
        local vault = { BAG_FURNITURE_VAULT = { size = 500, [0] = { link = "|H1:item:6|h|h" } } }
        falsy(
            save("account.inventory.furnishing_vault", { bags = vault }),
            "outside a house the game answers none used"
        )
        local data = save("account.inventory.furnishing_vault", { bags = vault, inOwnHouse = true })
        eq(data.bags[1].size, 500)
        eq(data.bags[1].items, { { slot = 0, link = "|H1:item:6|h|h", count = 1 } })

        local empty = save(
            "account.inventory.furnishing_vault",
            { bags = { BAG_FURNITURE_VAULT = { size = 500 } }, inOwnHouse = true }
        )
        eq(empty.bags[1].used, 0)
        eq(empty.bags[1].items, {})
        falsy(save("account.inventory.furnishing_vault", { inOwnHouse = true }), "no vault at all keeps the old entry")
    end)

    it("reads house storage only in the player's own house", function()
        falsy(save("account.inventory.house_storage", bankValues))
        local data = save("account.inventory.house_storage", { bags = bankValues.bags, inOwnHouse = true })
        eq(data.bags[1].items, { { slot = 0, link = "|H1:item:4|h|h", count = 1 } })
    end)

    it("walks the craft bag's slots", function()
        local data = save("account.inventory.craft_bag", {
            bags = {
                BAG_VIRTUAL = {
                    size = 0,
                    [30] = { link = "|H1:item:30|h|h", count = 200 },
                    [31] = { link = "|H1:item:31|h|h", count = 4 },
                },
            },
        })
        truthy(data.hasAccess)
        eq(data.items, {
            { slot = 30, link = "|H1:item:30|h|h", count = 200 },
            { slot = 31, link = "|H1:item:31|h|h", count = 4 },
        })
    end)
end)
