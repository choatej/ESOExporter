-- The advanced stats extractor (src/ESOExporter/Extractors/AdvancedStats.lua), run through the
-- add-on as the game loads it, against the stand-in panel in eso_stubs.lua (whose ids are made up).

local CHARACTER = "4500000000000001"

local function save(values, adjust)
    local game = ESO.Game(values)
    if adjust then
        adjust()
    end
    ESO.LoadAddOn("src/LibExportStore")
    ESO.LoadAddOn("src/ESOExporterData")
    ESO.LoadAddOn("src/ESOExporter")
    game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
    SLASH_COMMANDS["/eox"]("save character.stats.advanced")
    return ESOExporterData.characters[CHARACTER].topics["character.stats.advanced"].data.stats
end

describe("advanced stats extractor", function()
    before_each(function()
        ESOExporter = nil
        ESOExporterData = nil
        LibAsync = nil
    end)

    it("walks the panel in order, storing raw values and leaving absent ones out", function()
        local records = save({
            advancedCategories = { { id = 7, types = { 3, 1 } }, { id = 4, types = { 2 } } },
            advancedValues = { [3] = { 2, 100, 5.5 }, [1] = { 4, nil, 52 }, [2] = { 0 } },
        })
        eq(records[1], { category = 7, type = 3, format = 2, flat = 100, percent = 5.5 })
        eq(records[2], { category = 7, type = 1, format = 4, percent = 52 })
        eq(records[3], { category = 4, type = 2, format = 0 })
    end)

    it("reads every constant exactly once, without a category when the panel lacks it", function()
        local records = save({ advancedCategories = { { id = 7, types = { 3 } } } })
        eq(#records, #ESO.ADVANCED_STAT_NAMES)
        local seen = {}
        for _, r in ipairs(records) do
            falsy(seen[r.type])
            seen[r.type] = true
            eq(r.category, r.type == 3 and 7 or nil)
        end
    end)

    it("keeps a panel stat that no known constant names, and skips NONE", function()
        local records = save({ advancedCategories = { { id = 7, types = { 0, 900 } } } })
        eq(records[1].type, 900)
        eq(records[1].category, 7)
        eq(#records, #ESO.ADVANCED_STAT_NAMES + 1)
    end)

    it("skips a constant the game does not define", function()
        local records = save({ advancedCategories = {} }, function()
            ADVANCED_STAT_DISPLAY_TYPE_ARMOR = nil
        end)
        eq(#records, #ESO.ADVANCED_STAT_NAMES - 1)
    end)
end)
