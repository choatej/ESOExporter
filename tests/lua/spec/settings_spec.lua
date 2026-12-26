-- The settings screen's control list, built from a small tree and from the real one.

ESO.Load("src/ESOExporter/TopicTreeData.lua")
ESO.Load("src/ESOExporter/TopicTree.lua")
ESO.Load("src/ESOExporter/Presets.lua")
ESO.Load("src/ESOExporter/Commands.lua")
ESO.Load("src/ESOExporter/Settings.lua")

local TopicTree = ESOExporter.TopicTree
local Settings = ESOExporter.Settings

local function topic(id, label, extra)
    local node = { id = id, type = "topic", label = label, default = true, scope = "character", cost = "light" }
    for key, value in pairs(extra or {}) do
        node[key] = value
    end
    return node
end

local function group(id, label, children)
    return { id = id, type = "group", label = label, default = true, children = children }
end

local index = TopicTree.Index({
    version = 1,
    nodes = {
        group("character", "Character", {
            topic("character.identity", "Identity", { description = "Who you are." }),
            group("character.stats", "Stats", {
                topic("character.stats.offense", "Offense"),
                group("character.stats.deep", "Deep", {
                    topic("character.stats.deep.bag", "Bag", { default = false, cost = "heavy" }),
                }),
            }),
            topic("character.later", "Later"),
        }),
    },
})

local function build(overrides)
    return Settings.Controls(index, overrides, function(id)
        return id ~= "character.later"
    end)
end

-- Every checkbox by name, submenus included.
local function checkboxes(controls, found)
    found = found or {}
    for _, control in ipairs(controls) do
        if control.type == "checkbox" then
            found[control.name] = control
        elseif control.controls then
            checkboxes(control.controls, found)
        end
    end
    return found
end

describe("Settings.Controls", function()
    it("makes a root a header, a group a submenu, nested as the tree is", function()
        local controls = build({})
        eq(controls[1], { type = "texture", image = Settings.LOGO, imageWidth = 64, imageHeight = 64 })
        eq(controls[2], { type = "description", text = Settings.NOTE })
        eq(controls[4], { type = "header", name = "Character" })
        eq(controls[5].name, "Include character data")
        eq(controls[6].name, "Identity")
        eq(controls[7].type, "submenu")
        eq(controls[7].name, "Stats")
        eq(controls[7].controls[1].name, "Include stats")
        eq(controls[7].controls[3].type, "submenu")
        eq(controls[7].controls[3].controls[2].name, "Bag")
    end)

    it("shows defaults, and keeps only the choices that differ from them", function()
        local overrides = {}
        local boxes = checkboxes(build(overrides))
        eq(boxes.Identity.getFunc(), true)
        eq(boxes.Bag.getFunc(), false)
        eq(boxes.Bag.default, false)

        boxes.Identity.setFunc(false)
        boxes.Bag.setFunc(true)
        eq(overrides, { ["character.identity"] = false, ["character.stats.deep.bag"] = true })
        eq(boxes.Identity.getFunc(), false)

        boxes.Identity.setFunc(true)
        boxes.Bag.setFunc(false)
        eq(overrides, {})
    end)

    it("greys out everything under a switched-off group without losing its values", function()
        local overrides = {}
        local boxes = checkboxes(build(overrides))
        boxes["Include stats"].setFunc(false)
        falsy(boxes["Include stats"].disabled(), "the group itself can be switched back on")
        truthy(boxes.Offense.disabled())
        truthy(boxes.Bag.disabled())
        eq(boxes.Offense.getFunc(), true)
        falsy(boxes.Identity.disabled())
    end)

    it("greys out a topic with no extractor and says so", function()
        local boxes = checkboxes(build({}))
        truthy(boxes["Later (not available yet)"].disabled())
        eq(boxes.Later, nil)
    end)

    it("uses the description as the tooltip and notes a heavy topic", function()
        local boxes = checkboxes(build({}))
        eq(boxes.Identity.tooltip, "Who you are.")
        eq(boxes.Bag.tooltip, Settings.HEAVY_TOOLTIP)
        eq(boxes.Offense.tooltip, nil)
    end)

    it("puts one save and reload button under the note when it is given the action", function()
        local pressed = 0
        local controls = Settings.Controls(index, {}, function()
            return true
        end, {
            saveAndReload = function()
                pressed = pressed + 1
            end,
        })
        eq(controls[3].name, "Save and reload")
        eq(controls[4].type, "dropdown")
        controls[3].func()
        eq(pressed, 1)
    end)

    it("offers the presets in a dropdown that shows what the checkboxes amount to", function()
        local overrides = {}
        local controls = build(overrides)
        local dropdown = controls[3]
        eq(dropdown.type, "dropdown")
        eq(dropdown.choices, { "Default", "Everything", "ESO-Hub build", "Custom" })
        eq(dropdown.getFunc(), "default")
        checkboxes(controls).Identity.setFunc(false)
        eq(dropdown.getFunc(), "custom")
        dropdown.setFunc("everything")
        eq(overrides, { ["character.stats.deep.bag"] = true })
        eq(dropdown.getFunc(), "everything")
    end)

    it("adds the reminder, auto-clear and clear controls when given the settings", function()
        local saved = { reminder = true, autoClearDays = 0 }
        local cleared = false
        local controls = Settings.Controls(index, {}, function()
            return true
        end, {
            clear = function()
                cleared = true
            end,
        }, saved)
        local byName = {}
        for _, control in ipairs(controls) do
            if control.name then
                byName[control.name] = control
            end
        end
        byName["Remind me at login"].setFunc(false)
        byName["Clear old exports automatically"].setFunc(30)
        eq(saved, { reminder = false, autoClearDays = 30 })
        truthy(byName["Clear all exports"].isDangerous, "asks for confirmation")
        byName["Clear all exports"].func()
        truthy(cleared)
    end)

    it("has one checkbox for every node of the real tree", function()
        local real = TopicTree.Index(ESOExporter.TopicTreeData)
        local count = 0
        local function walk(controls)
            for _, control in ipairs(controls) do
                if control.type == "checkbox" then
                    count = count + 1
                end
                if control.controls then
                    walk(control.controls)
                end
            end
        end
        walk(Settings.Controls(real, {}, function()
            return true
        end))
        eq(count, #real.order)
    end)
end)

describe("Settings.Controls viewer link", function()
    it("has a button that opens the converter, with the address written out too", function()
        local opened = {}
        local controls = Settings.Controls(index, {}, function()
            return true
        end, {
            openURL = function(url)
                opened[#opened + 1] = url
            end,
        })
        eq(controls[3].name, "Open the converter")
        controls[3].func()
        eq(opened, { "https://choatej.github.io/ESOExporter/" })
        truthy(controls[4].text:find(Settings.VIEWER_URL, 1, true), controls[4].text)
    end)

    it("has no button without something to open it with", function()
        eq(build({})[3].name, "Preset")
    end)
end)

describe("Settings.LOGO", function()
    it("names a texture that ships in the add-on", function()
        local file = io.open("src/" .. Settings.LOGO, "rb")
        truthy(file, Settings.LOGO)
        eq(file:read(4), "DDS ")
        file:close()
    end)
end)
