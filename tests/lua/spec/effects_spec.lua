-- The active effects extractor (src/ESOExporter/Extractors/Effects.lua), run through the add-on as
-- the game loads it, against the stand-in buffs in eso_stubs.lua (whose ids are made up).

local CHARACTER = "4500000000000001"

local function save(values)
    local game = ESO.Game(values)
    ESO.LoadAddOn("src/LibExportStore")
    ESO.LoadAddOn("src/ESOExporterData")
    ESO.LoadAddOn("src/ESOExporter")
    game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
    SLASH_COMMANDS["/eox"]("save character.effects")
    local character = ((ESOExporterData or {}).characters or {})[CHARACTER]
    local entry = character and character.topics["character.effects"]
    return entry and entry.data
end

describe("effects extractor", function()
    before_each(function()
        ESOExporter = nil
        ESOExporterData = nil
        LibAsync = nil
    end)

    it("records every active effect as the API answered, with the time of the save", function()
        local data = save({
            gameTime = 5000.5,
            effects = {
                { abilityId = 111, stacks = 2, timeStarted = 4000, timeEnding = 6000, castByPlayer = true },
                { abilityId = 222, effectType = 2, canClickOff = true },
            },
        })
        eq(data.savedAt, 5000.5)
        eq(#data.effects, 2)
        eq(data.effects[1], {
            index = 1,
            abilityId = 111,
            slot = 1,
            stacks = 2,
            timeStarted = 4000,
            timeEnding = 6000,
            effectType = 1,
            abilityType = 1,
            statusEffectType = 0,
            canClickOff = false,
            castByPlayer = true,
        })
        eq(data.effects[2].effectType, 2)
        eq(data.effects[2].canClickOff, true)
    end)

    it("marks only the buffs the game names as mundus stones", function()
        local data = save({ effects = { { abilityId = 1 }, { abilityId = 2, mundus = true }, { abilityId = 3 } } })
        eq(data.effects[1].mundus, nil)
        eq(data.effects[2].mundus, true)
        eq(data.effects[3].mundus, nil)
    end)

    it("saves no effects as an empty list", function()
        local data = save({})
        eq(#data.effects, 0)
        eq(data.savedAt, 1000)
    end)
end)
