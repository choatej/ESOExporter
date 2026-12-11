-- The presets, against the real topic tree.

ESO.Load("src/ESOExporter/TopicTreeData.lua")
ESO.Load("src/ESOExporter/TopicTree.lua")
ESO.Load("src/ESOExporter/Presets.lua")

local TopicTree = ESOExporter.TopicTree
local Presets = ESOExporter.Presets
local index = TopicTree.Index(ESOExporter.TopicTreeData)

local function exported(overrides)
    return TopicTree.Topics(index, TopicTree.Resolve(index, overrides))
end

local function set(list)
    local result = {}
    for _, value in ipairs(list) do
        result[value] = true
    end
    return result
end

describe("Presets", function()
    it("default is no overrides, and everything exports every topic", function()
        eq(Presets.Overrides(index, "default"), {})
        eq(exported(Presets.Overrides(index, "everything")), index.topics)
    end)

    it("ESO-Hub exports exactly its topics, all of which the tree has", function()
        local preset = Presets.LIST[3]
        eq(preset.id, "esohub")
        eq(set(exported(Presets.Overrides(index, "esohub"))), set(preset.topics))
    end)

    it("leaves what is below a switched-off group at its default", function()
        local overrides = Presets.Overrides(index, "esohub")
        eq(overrides["character.wheels"], false)
        eq(overrides["character.wheels.ally"], nil)
        overrides["character.wheels"] = nil
        truthy(set(exported(overrides))["character.wheels.ally"])
    end)

    it("applies in place, replacing the choices", function()
        local overrides = { ["character.identity"] = false }
        local same = overrides
        Presets.Apply(index, overrides, "esohub")
        eq(overrides, Presets.Overrides(index, "esohub"))
        Presets.Apply(index, overrides, "default")
        eq(same, {})
        overrides["character.identity"] = false
        Presets.Apply(index, overrides, "custom")
        eq(overrides, { ["character.identity"] = false }, "an unknown id changes nothing")
    end)

    it("names the preset the choices amount to, or custom", function()
        eq(Presets.Match(index, {}), "default")
        local overrides = Presets.Overrides(index, "esohub")
        eq(Presets.Match(index, overrides), "esohub")
        overrides["character.equipment.worn"] = false
        eq(Presets.Match(index, overrides), Presets.CUSTOM)
        eq(Presets.Match(index, Presets.Overrides(index, "everything")), "everything")
    end)

    it("has no overrides for an unknown id", function()
        eq(Presets.Overrides(index, "nope"), nil)
    end)
end)
