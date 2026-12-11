-- ESOExporter.Presets
-- Named starting points for the topic choices. Picking one writes its overrides into the user's
-- choices; from then on they are ordinary choices that can be changed one by one. Nothing about
-- the preset is saved. Pure Lua 5.1, no game calls.

local Presets = {}

--- What `Match` returns when the choices are not any preset.
Presets.CUSTOM = "custom"

-- `topics` lists exactly what a preset exports (see docs/BUILD_SITE_FORMATS.md for ESO-Hub).
Presets.LIST = {
    { id = "default", name = "Default" },
    { id = "everything", name = "Everything", everything = true },
    {
        id = "esohub",
        name = "ESO-Hub build",
        topics = {
            "character.identity",
            "character.stats.resources",
            "character.skills.lines",
            "character.skills.bars",
            "character.champion_points.assigned",
            "character.champion_points.slotted",
            "character.equipment.worn",
            "character.effects",
        },
    },
}

local function find(presetId)
    for _, preset in ipairs(Presets.LIST) do
        if preset.id == presetId then
            return preset
        end
    end
end

--- The overrides table of a preset (only what differs from the tree's defaults), or nil for an
-- unknown id. A preset with a topic list switches off the highest nodes that hold none of its
-- topics and leaves what is below them alone, so switching such a group back on gives its defaults.
function Presets.Overrides(index, presetId)
    local preset = find(presetId)
    if not preset then
        return nil
    end
    local overrides = {}
    local function set(id, value)
        if value ~= index.nodes[id].default then
            overrides[id] = value
        end
    end
    if preset.everything then
        for _, id in ipairs(index.order) do
            set(id, true)
        end
    elseif preset.topics then
        local wanted = {}
        for _, topicId in ipairs(preset.topics) do
            local id = index.nodes[topicId] and topicId
            while id do
                wanted[id] = true
                id = index.parent[id]
            end
        end
        for _, id in ipairs(index.order) do
            local parentId = index.parent[id]
            if parentId == nil or wanted[parentId] then
                set(id, wanted[id] == true)
            end
        end
    end
    return overrides
end

--- Replace the choices in `overrides`, in place, with those of a preset. An unknown id changes
-- nothing.
function Presets.Apply(index, overrides, presetId)
    local chosen = Presets.Overrides(index, presetId)
    if not chosen then
        return
    end
    for id in pairs(overrides) do
        overrides[id] = nil
    end
    for id, value in pairs(chosen) do
        overrides[id] = value
    end
end

--- The id of the preset that exports the same topics as these choices, or CUSTOM.
function Presets.Match(index, overrides)
    local TopicTree = ESOExporter.TopicTree
    local function exported(choices)
        return table.concat(TopicTree.Topics(index, TopicTree.Resolve(index, choices)), " ")
    end
    local current = exported(overrides)
    for _, preset in ipairs(Presets.LIST) do
        if exported(Presets.Overrides(index, preset.id)) == current then
            return preset.id
        end
    end
    return Presets.CUSTOM
end

ESOExporter = ESOExporter or {}
ESOExporter.Presets = Presets
return Presets
