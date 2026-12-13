-- account.currency and character.currency: how much of every currency is held, as raw ids.
--
-- Each topic is { currencies = { { type, location, amount }, ... } }, with one record for every
-- currency the game says can be stored in the location, zeros included. character.currency is what
-- the character carries; account.currency is the bank and what belongs to the whole account. Guild
-- banks are not read: their money is the guild's.
--
-- The functions and constants are from the API 101051 documentation.

-- Every CurrencyType constant except CURT_NONE, looked up by name when a save runs.
local TYPES = {
    "CURT_ALLIANCE_POINTS",
    "CURT_ARCHIVAL_FORTUNES",
    "CURT_CROWNS",
    "CURT_CROWN_GEMS",
    "CURT_IMPERIAL_FRAGMENTS",
    "CURT_MONEY",
    "CURT_SEALS",
    "CURT_STYLE_STONES",
    "CURT_TELVAR_STONES",
    "CURT_TOME_CHALLENGE_REROLLS",
    "CURT_TOME_POINTS",
    "CURT_TOME_POINT_CACHES",
    "CURT_TOME_TOKENS",
    "CURT_TRADE_BARS",
    "CURT_TRANSMUTE_CRYSTALS",
    "CURT_UNDAUNTED_CRESTS",
    "CURT_UNDAUNTED_KEYS",
    "CURT_WRIT_VOUCHERS",
}

local TOPICS = {
    ["character.currency"] = { "CURRENCY_LOCATION_CHARACTER" },
    ["account.currency"] = { "CURRENCY_LOCATION_BANK", "CURRENCY_LOCATION_ACCOUNT" },
}

local function read(locations)
    local currencies = {}
    for _, locationName in ipairs(locations) do
        local location = _G[locationName]
        if location == nil then
            error(locationName .. " is not defined")
        end
        for _, typeName in ipairs(TYPES) do
            local currency = _G[typeName]
            if currency ~= nil and CanCurrencyBeStoredInLocation(currency, location) then
                currencies[#currencies + 1] =
                    { type = currency, location = location, amount = GetCurrencyAmount(currency, location) }
            end
        end
    end
    return { currencies = currencies }
end

for topic, locations in pairs(TOPICS) do
    ESOExporter.Register(topic, function()
        return read(locations)
    end)
end
