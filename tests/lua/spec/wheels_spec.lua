-- The wheel extractors (src/ESOExporter/Extractors/Wheels.lua), run through the add-on as the game
-- loads it, against the stand-in wheels in eso_stubs.lua (whose ids are made up).

local CHARACTER = "4500000000000001"

local function save(wheel, values, adjust)
    local game = ESO.Game(values)
    if adjust then
        adjust()
    end
    ESO.LoadAddOn("src/LibExportStore")
    ESO.LoadAddOn("src/ESOExporterData")
    ESO.LoadAddOn("src/ESOExporter")
    game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
    SLASH_COMMANDS["/eox"]("save character.wheels." .. wheel)
    local character = ((ESOExporterData or {}).characters or {})[CHARACTER]
    local entry = character and character.topics["character.wheels." .. wheel]
    return entry and entry.data
end

describe("wheel extractors", function()
    before_each(function()
        ESOExporter = nil
        ESOExporterData = nil
        LibAsync = nil
    end)

    it("records the filled slots of a wheel, with the collectible category of a collectible", function()
        local data = save("ally", {
            wheels = {
                ally = {
                    [2] = { type = 4, id = 7000, categoryType = 12 },
                    [5] = { type = 4, id = 7001, categoryType = 12 },
                },
            },
        })
        eq(data.slots, {
            { index = 2, type = 4, id = 7000, categoryType = 12 },
            { index = 5, type = 4, id = 7001, categoryType = 12 },
        })
    end)

    it("leaves the collectible category out of a slot that is not a collectible", function()
        local data = save("emote", { wheels = { emote = { [1] = { type = 5, id = 42 } } } })
        eq(data.slots, { { index = 1, type = 5, id = 42 } })
    end)

    it("reads each wheel on its own", function()
        local values = {
            wheels = {
                memento = { [3] = { type = 4, id = 100, categoryType = 3 } },
                tool = { [8] = { type = 4, id = 200, categoryType = 4 } },
            },
        }
        eq(save("memento", values).slots, { { index = 3, type = 4, id = 100, categoryType = 3 } })
        ESOExporter, ESOExporterData = nil, nil
        eq(save("tool", values).slots, { { index = 8, type = 4, id = 200, categoryType = 4 } })
    end)

    it("saves an empty wheel as no slots", function()
        local data = save("tool", {})
        eq(#data.slots, 0)
    end)

    it("fails the topic rather than read a skill bar when the category is unknown", function()
        local data = save("memento", {}, function()
            HOTBAR_CATEGORY_MEMENTO_WHEEL = nil
        end)
        falsy(data)
    end)
end)
