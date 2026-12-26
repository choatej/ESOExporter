-- ESOExporter.Settings
-- The pure half of the settings screen: turns the topic tree into the list of controls
-- LibAddonMenu-2.0 draws. ESOExporter.lua registers the panel. No game calls, so it is tested
-- offline.
--
-- Layout: each root (account, character) is a header, each group below a root is a submenu, and
-- every node has its own checkbox. A node under a switched-off ancestor is greyed out but keeps
-- its value, which is how TopicTree.Resolve treats it. A topic with no extractor yet is greyed
-- out and says so.
--
-- The choices are the `overrides` table passed in (id -> boolean, only what differs from the
-- default). The caller keeps that table in SavedVariables.

local Settings = {}

Settings.NOTE = "Choose what to export; your choices apply to all your characters. Saving also removes "
    .. "what you switch off from this character's saved data. The game writes the file when you reload "
    .. "the UI, log out or quit. Topics marked large can add megabytes to that file, which the game "
    .. "loads at every login, so switch them on only when you need them."

--- The icon at the top of the screen, as the game addresses a file under AddOns.
Settings.LOGO = "ESOExporter/Textures/icon.dds"

--- The hosted copy of the web post-processor, which turns the saved file into something readable.
Settings.VIEWER_URL = "https://choatej.github.io/ESOExporter/"

Settings.VIEWER_NOTE = "To read the saved file or make an ESO-Hub link, open it at " .. Settings.VIEWER_URL

--- Shown when LibAddonMenu-2.0 is not installed, so there is no settings screen.
Settings.MISSING_LIBRARY_HINT = "ESOExporter: no settings screen without LibAddonMenu-2.0 (optional, from "
    .. "ESOUI). "
    .. ESOExporter.Commands.Command("/eox save")
    .. " saves the default topics."

Settings.HEAVY_TOOLTIP = "Large: can add megabytes to the saved file. Off by default."

--- The LibAddonMenu control list for the tree.
-- `overrides` is read and written in place by the checkboxes. `isAvailable(id)` says whether a
-- topic can be exported. `actions`, if given, has the functions behind the buttons:
-- `saveAndReload`, `openURL` and `clear`. `saved`, if given, is the saved settings table with the `reminder` and
-- `autoClearDays` settings.
function Settings.Controls(index, overrides, isAvailable, actions, saved)
    local TopicTree = ESOExporter.TopicTree

    local function ancestorOff(id)
        local parentId = index.parent[id]
        while parentId do
            if not TopicTree.Value(index, overrides, parentId) then
                return true
            end
            parentId = index.parent[parentId]
        end
        return false
    end

    local function checkbox(node, name)
        local id = node.id
        local available = node.type ~= "topic" or isAvailable(id)
        local tooltip = node.description
        if node.cost == "heavy" then
            tooltip = (tooltip and (tooltip .. " ") or "") .. Settings.HEAVY_TOOLTIP
        end
        return {
            type = "checkbox",
            name = available and name or (name .. " (not available yet)"),
            tooltip = tooltip,
            default = node.default,
            getFunc = function()
                return TopicTree.Value(index, overrides, id)
            end,
            setFunc = function(value)
                if value == node.default then
                    overrides[id] = nil
                else
                    overrides[id] = value
                end
            end,
            disabled = function()
                return not available or ancestorOff(id)
            end,
        }
    end

    local function add(controls, node)
        if node.type == "topic" then
            controls[#controls + 1] = checkbox(node, node.label)
            return
        end
        local inside = { checkbox(node, "Include " .. node.label:lower()) }
        for _, child in ipairs(node.children) do
            add(inside, child)
        end
        controls[#controls + 1] = { type = "submenu", name = node.label, controls = inside }
    end

    local Presets = ESOExporter.Presets
    local names, values = {}, {}
    for _, preset in ipairs(Presets.LIST) do
        names[#names + 1] = preset.name
        values[#values + 1] = preset.id
    end
    names[#names + 1] = "Custom"
    values[#values + 1] = Presets.CUSTOM

    local controls = {
        { type = "texture", image = Settings.LOGO, imageWidth = 64, imageHeight = 64 },
        { type = "description", text = Settings.NOTE },
    }
    if actions and actions.saveAndReload then
        controls[#controls + 1] = {
            type = "button",
            name = "Save and reload",
            tooltip = "Saves what is switched on, then reloads the UI so the export file is written.",
            func = actions.saveAndReload,
        }
    end
    if actions and actions.openURL then
        controls[#controls + 1] = {
            type = "button",
            name = "Open the converter",
            tooltip = "Opens " .. Settings.VIEWER_URL .. " in your web browser.",
            func = function()
                actions.openURL(Settings.VIEWER_URL)
            end,
        }
        controls[#controls + 1] = { type = "description", text = Settings.VIEWER_NOTE }
    end
    controls[#controls + 1] = {
        type = "dropdown",
        name = "Preset",
        tooltip = "Sets the checkboxes below. Change any of them afterwards; this then shows Custom.",
        choices = names,
        choicesValues = values,
        default = "default",
        getFunc = function()
            return Presets.Match(index, overrides)
        end,
        setFunc = function(presetId)
            Presets.Apply(index, overrides, presetId)
        end,
    }
    for _, id in ipairs(index.order) do
        if not index.parent[id] then
            local root = index.nodes[id]
            controls[#controls + 1] = { type = "header", name = root.label }
            controls[#controls + 1] = checkbox(root, "Include " .. root.label:lower() .. " data")
            for _, child in ipairs(root.children) do
                add(controls, child)
            end
        end
    end
    if saved then
        controls[#controls + 1] = { type = "header", name = "Stored exports" }
        controls[#controls + 1] = {
            type = "checkbox",
            name = "Remind me at login",
            tooltip = "A chat line saying how much is stored, when you log in or reload.",
            default = true,
            getFunc = function()
                return saved.reminder
            end,
            setFunc = function(value)
                saved.reminder = value
            end,
        }
        controls[#controls + 1] = {
            type = "dropdown",
            name = "Clear old exports automatically",
            tooltip = "Removes older topics, for all characters and the account. Checked when you log in or reload.",
            choices = { "Never", "After 7 days", "After 30 days" },
            choicesValues = { 0, 7, 30 },
            default = 0,
            getFunc = function()
                return saved.autoClearDays
            end,
            setFunc = function(value)
                saved.autoClearDays = value
            end,
        }
    end
    if actions and actions.clear then
        controls[#controls + 1] = {
            type = "button",
            name = "Clear all exports",
            func = actions.clear,
            isDangerous = true,
            warning = "Removes every stored export, for all your characters and the account. Your settings and "
                .. "any files you have downloaded are kept. To remove only this character's, type "
                .. ESOExporter.Commands.Command("/eox clear character")
                .. ".",
        }
    end
    return controls
end

ESOExporter = ESOExporter or {}
ESOExporter.Settings = Settings
return Settings
