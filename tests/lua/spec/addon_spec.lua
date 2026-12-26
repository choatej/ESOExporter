-- The add-ons as the game loads them: every manifest file in order, against stand-in game globals.
-- This covers the glue in ESOExporter.lua that the pure modules' specs do not.

local function readFile(path)
    local file = assert(io.open(ESO.root .. "/" .. path, "r"))
    local text = file:read("*a")
    file:close()
    return text
end

local function loadAll(values)
    local game = ESO.Game(values)
    ESO.LoadAddOn("src/LibExportStore")
    ESO.LoadAddOn("src/ESOExporterData")
    local manifest = ESO.LoadAddOn("src/ESOExporter")
    return game, manifest
end

describe("ESOExporter add-on", function()
    before_each(function()
        ESOExporter = nil
        ESOExporterData = nil
        ESOExporterSettings = nil
        LibAsync = nil
        LibAddonMenu2 = nil
        ESOExporterOptionsPanel = nil
    end)

    it("loads from its manifest and registers the slash commands once loaded", function()
        local game = loadAll()
        eq(SLASH_COMMANDS["/esoexport"], nil, "nothing is registered before EVENT_ADD_ON_LOADED")
        game.fire(EVENT_ADD_ON_LOADED, "SomeOtherAddOn")
        eq(SLASH_COMMANDS["/esoexport"], nil, "another add-on's load is ignored")
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        eq(SLASH_COMMANDS["/esoexport"], ESOExporter.HandleCommand)
        eq(SLASH_COMMANDS["/eox"], ESOExporter.HandleCommand)
    end)

    it("has the version its manifest declares", function()
        local _, manifest = loadAll()
        eq(manifest:match("## Version: (%S+)"), ESOExporter.VERSION)
    end)

    it("depends on the export library and the data add-on", function()
        local _, manifest = loadAll()
        local depends = manifest:match("## DependsOn: ([^\n]+)")
        truthy(depends and depends:find("LibExportStore", 1, true), "depends on LibExportStore")
        truthy(depends and depends:find("ESOExporterData", 1, true), "depends on ESOExporterData")
    end)

    it("lists LibAsync and LibAddonMenu as optional, not required", function()
        local _, manifest = loadAll()
        eq(manifest:match("## OptionalDependsOn: ([^\n]+)"), "LibAsync LibAddonMenu-2.0")
        falsy(manifest:match("## DependsOn: ([^\n]+)"):find("LibAsync", 1, true))
        falsy(manifest:match("## DependsOn: ([^\n]+)"):find("LibAddonMenu", 1, true))
    end)

    it("keeps its settings in its own SavedVariables, apart from the export", function()
        local _, manifest = loadAll()
        eq(manifest:match("## SavedVariables: ([^\n]+)"), "ESOExporterSettings")
    end)

    it("names the export global as the data add-on's SavedVariables", function()
        truthy(
            readFile("src/ESOExporterData/ESOExporterData.txt"):find("## SavedVariables: ESOExporterData\n", 1, true)
        )
    end)

    it("saves meta from the game, and an extractor's entry under the current character", function()
        local game = loadAll({ characterId = "4500000000000007", characterName = "Test Character Seven" })
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")

        SLASH_COMMANDS["/eox"]("save character.identity")

        eq(ESOExporterData.meta, {
            schema = 1,
            addon = "ESOExporter",
            addonVersion = ESOExporter.VERSION,
            apiVersion = 101051,
            gameVersion = "eso.live.12.1.7.3318083",
            server = "NA Megaserver",
        })
        local character = ESOExporterData.characters["4500000000000007"]
        eq(character.name, "Test Character Seven")
        eq(character.topics["character.identity"].data.level, 50)
        eq(character.topics["character.identity"].timestamp, 1795000000)
        truthy(game.printed[1]:find("saved 1 topic", 1, true), game.printed[1])
    end)

    it("keeps what is already saved", function()
        local game = loadAll()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        ESOExporterData = { account = { topics = { ["account.later_topic"] = { kind = "data" } } } }
        SLASH_COMMANDS["/esoexport"]("save")
        eq(ESOExporterData.account.topics["account.later_topic"], { kind = "data" })
        eq(ESOExporterData.meta.schema, 1)
    end)

    it("saves the character's identity as raw ids and numbers", function()
        local game = loadAll({
            identity = {
                raceId = 3,
                classId = 6,
                gender = 1,
                alliance = 2,
                level = 50,
                championPoints = 1234,
                lfgRole = 2,
                curseType = 2,
            },
        })
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        SLASH_COMMANDS["/eox"]("save character.identity")
        local entry = ESOExporterData.characters["4500000000000001"].topics["character.identity"]
        eq(entry.data, {
            raceId = 3,
            classId = 6,
            gender = 1,
            alliance = 2,
            level = 50,
            championPoints = 1234,
            lfgRole = 2,
            curseType = 2,
        })
        eq(entry.report.dropped, 0)
        truthy(game.printed[1]:find("saved 1 topic", 1, true), game.printed[1])
    end)

    it("has an extractor for every topic of the tree", function()
        loadAll()
        for _, id in ipairs(ESOExporter.index.topics) do
            truthy(ESOExporter.registry:Get(id), id)
        end
    end)

    it("a plain save stores the default character and account topics", function()
        local game = loadAll()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        SLASH_COMMANDS["/esoexport"]("save")
        truthy(ESOExporterData.characters["4500000000000001"].topics["character.identity"])
        truthy(ESOExporterData.account.topics["account.currency"])
        falsy(game.printed[1]:find("failed", 1, true), game.printed[1])
    end)

    it("drops the stored export of another game account, and remembers this one", function()
        local game = loadAll({ account = "@TestTwo" })
        ESOExporterSettings = { exportAccount = "@TestOne" }
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        ESOExporterData = {
            meta = { schema = 1, server = "NA Megaserver" },
            characters = { a = { name = "Test Character One", topics = {} } },
        }
        SLASH_COMMANDS["/eox"]("save character.identity")
        eq(ESOExporterData.characters.a, nil)
        eq(ESOExporterSettings.exportAccount, "@TestTwo")
        truthy(game.printed[1]:find("another game account", 1, true), game.printed[1])
        falsy(game.printed[1]:find("@Test", 1, true), "no account name in chat")

        SLASH_COMMANDS["/eox"]("save character.identity")
        eq(#game.printed, 3, "said once")
    end)

    it("keeps an export saved before the account was remembered", function()
        local game = loadAll()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        ESOExporterData = {
            meta = { schema = 1, server = "NA Megaserver" },
            characters = { a = { name = "Test Character One", topics = {} } },
        }
        SLASH_COMMANDS["/eox"]("save character.identity")
        truthy(ESOExporterData.characters.a)
        eq(ESOExporterSettings.exportAccount, "@Test")
    end)

    it("points an unknown subcommand to help, and reports an unknown id", function()
        local game = loadAll()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        SLASH_COMMANDS["/esoexport"]("dance")
        SLASH_COMMANDS["/esoexport"]("save character.nope")
        eq(game.printed[1], ESOExporter.Commands.UNKNOWN_COMMAND)
        eq(game.printed[2], "ESOExporter: 'character.nope' is not a topic or group.")
        eq(ESOExporterData, nil, "nothing is saved")
    end)

    it("with LibAddonMenu, registers a panel whose choices change what a save runs", function()
        local game = loadAll()
        local panels, options = {}, {}
        LibAddonMenu2 = {
            -- Like the real library, which creates a control that is a global of this name.
            RegisterAddonPanel = function(_, name, data)
                panels[name] = data
                _G[name] = { isControl = true }
            end,
            RegisterOptionControls = function(_, name, controls)
                options[name] = controls
            end,
        }
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        eq(panels.ESOExporterOptionsPanel.type, "panel")
        eq(ESOExporterSettings.overrides, ESOExporter.overrides, "the saved table is still the global")

        local function find(controls, name)
            for _, control in ipairs(controls) do
                if control.type == "checkbox" and control.name == name then
                    return control
                end
                local found = control.controls and find(control.controls, name)
                if found then
                    return found
                end
            end
        end
        for _, control in ipairs(options.ESOExporterOptionsPanel) do
            if control.name == "Open the converter" then
                control.func()
            end
        end
        eq(game.urls, { ESOExporter.Settings.VIEWER_URL })
        local identity = find(options.ESOExporterOptionsPanel, "Identity")
        falsy(identity.disabled(), "a registered extractor makes the topic available")
        identity.setFunc(false)
        SLASH_COMMANDS["/eox"]("save")
        local topics = ESOExporterData.characters["4500000000000001"] or { topics = {} }
        eq(topics.topics["character.identity"], nil)
    end)

    it("a plain save removes switched-off topics; a save that names topics removes nothing", function()
        local game = loadAll()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        SLASH_COMMANDS["/eox"]("save character.identity")
        local topics = ESOExporterData.characters["4500000000000001"].topics
        ESOExporterData.characters.other = { topics = { ["character.identity"] = { kind = "data" } } }
        ESOExporter.overrides["character.identity"] = false

        SLASH_COMMANDS["/eox"]("save character.stats")
        truthy(topics["character.identity"], "a save that names other topics leaves it")

        SLASH_COMMANDS["/eox"]("save")
        eq(topics["character.identity"], nil)
        truthy(game.printed[3]:find("removed 1 switched-off topic", 1, true), game.printed[3])
        truthy(ESOExporterData.characters.other.topics["character.identity"], "another character's data stays")
    end)

    it("keeps the choices in its own SavedVariables, and drops ids the tree no longer has", function()
        local game = loadAll()
        ESOExporterSettings = { overrides = { ["character.identity"] = false, ["character.gone"] = false } }
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        eq(ESOExporterSettings.overrides, { ["character.identity"] = false })
        eq(ESOExporter.overrides, ESOExporterSettings.overrides)

        SLASH_COMMANDS["/eox"]("save")
        local topics = ESOExporterData.characters["4500000000000001"].topics
        eq(topics["character.identity"], nil)
    end)

    it("saves, reloads, and says after the reload what was written, once", function()
        local game = loadAll()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        ESOExporter.SaveAndReload()
        eq(game.reloads, 1)
        truthy(ESOExporterData.characters, "saved before the reload")

        -- The reload: the add-ons load again, with the saved globals the game wrote.
        local data, settings = ESOExporterData, ESOExporterSettings
        ESOExporter = nil
        local after = loadAll()
        ESOExporterData, ESOExporterSettings = data, settings
        ESOExporterSettings.reminder = false
        ESOExporterSettings.libraryHintShown = true
        after.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        after.fire(EVENT_PLAYER_ACTIVATED)
        eq(#after.printed, 1)
        truthy(after.printed[1]:find("saved 1 topic", 1, true) or after.printed[1]:find("saved %d+ topics"))
        truthy(after.printed[1]:find("the file is written", 1, true), after.printed[1])
        eq(ESOExporterSettings.reloadNote, nil, "said once")
    end)

    local function storeOne(daysAgo)
        ESOExporterData = {
            meta = { schema = 1 },
            characters = {
                a = {
                    topics = {
                        t = {
                            kind = "data",
                            timestamp = 1795000000 - daysAgo * 86400,
                            data = {},
                            report = { nodes = 1, stringBytes = 0 },
                        },
                    },
                },
            },
        }
    end

    it("says once that there is no settings screen without LibAddonMenu, and not when it is there", function()
        local game = loadAll()
        ESOExporterSettings = { reminder = false }
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        game.fire(EVENT_PLAYER_ACTIVATED)
        eq(game.printed, { ESOExporter.Settings.MISSING_LIBRARY_HINT })
        eq(ESOExporterSettings.libraryHintShown, true)

        local again = loadAll()
        again.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        again.fire(EVENT_PLAYER_ACTIVATED)
        eq(#again.printed, 0, "not said a second time")

        local withLibrary = loadAll()
        LibAddonMenu2 = { RegisterAddonPanel = function() end, RegisterOptionControls = function() end }
        ESOExporterSettings = { reminder = false }
        withLibrary.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        withLibrary.fire(EVENT_PLAYER_ACTIVATED)
        eq(#withLibrary.printed, 0)
    end)

    it("reminds once about stored exports, unless the reminder is off", function()
        local game = loadAll()
        ESOExporterSettings = { libraryHintShown = true }
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        storeOne(2)
        game.fire(EVENT_PLAYER_ACTIVATED)
        game.fire(EVENT_PLAYER_ACTIVATED)
        eq(#game.printed, 1)
        truthy(game.printed[1]:find("1 topic stored", 1, true), game.printed[1])

        local quiet = loadAll()
        ESOExporterSettings = { reminder = false, libraryHintShown = true }
        quiet.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        storeOne(2)
        quiet.fire(EVENT_PLAYER_ACTIVATED)
        eq(#quiet.printed, 0)
    end)

    it("clears old exports at login when auto-clear is set", function()
        local game = loadAll()
        ESOExporterSettings = { autoClearDays = 7, libraryHintShown = true }
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        storeOne(8)
        game.fire(EVENT_PLAYER_ACTIVATED)
        eq(ESOExporterData.characters, nil)
        truthy(ESOExporterData.meta, "an empty export is still written")
        eq(game.printed, { ESOExporter.Commands.AutoClearedLine(1, 7) })
    end)

    it("clears every export on /eox clear all and keeps the settings", function()
        local game = loadAll()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        storeOne(0)
        ESOExporter.saving = true
        SLASH_COMMANDS["/eox"]("clear all")
        truthy(ESOExporterData, "not while a save is running")
        ESOExporter.saving = false
        SLASH_COMMANDS["/eox"]("clear all")
        eq(ESOExporterData, { meta = ESOExporterData.meta }, "only meta is left, not nil")
        truthy(ESOExporterData.meta.schema)
        eq(game.printed[2], ESOExporter.Commands.ClearedLine(1))
        eq(ESOExporterSettings.reminder, true)
        SLASH_COMMANDS["/eox"]("clear all")
        eq(game.printed[3], "ESOExporter: nothing to clear.")
    end)

    it("lists the commands on /eox help and on /eox alone", function()
        local game = loadAll()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        SLASH_COMMANDS["/eox"]("help")
        eq(game.printed, ESOExporter.Commands.HELP)
        SLASH_COMMANDS["/eox"]("")
        eq(#game.printed, 2 * #ESOExporter.Commands.HELP)
        SLASH_COMMANDS["/eox"]("helpme")
        eq(game.printed[#game.printed], ESOExporter.Commands.UNKNOWN_COMMAND)
    end)

    it("says what is stored on /eox status", function()
        local game = loadAll()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        SLASH_COMMANDS["/eox"]("status")
        eq(game.printed[#game.printed], "ESOExporter: nothing is stored.")
        SLASH_COMMANDS["/eox"]("save character.identity")
        SLASH_COMMANDS["/eox"]("status")
        truthy(game.printed[#game.printed]:find("1 topic stored", 1, true), game.printed[#game.printed])
        truthy(game.printed[#game.printed]:find("this character 1,", 1, true))
    end)

    it("removes nothing on a bare /eox clear, and says what to type", function()
        local game = loadAll()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        storeOne(0)
        local stored = ESOExporterData.characters
        SLASH_COMMANDS["/eox"]("clear")
        eq(ESOExporterData.characters, stored)
        truthy(next(stored), "still stored")
        eq(game.printed[#game.printed], ESOExporter.Commands.CLEAR_HELP)
    end)

    it("clears only the current character on /eox clear character", function()
        local game = loadAll({ characterId = "4500000000000001" })
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        SLASH_COMMANDS["/eox"]("save character.identity")
        local meta = ESOExporterData.meta
        local other = { topics = { ["character.identity"] = { kind = "data", report = {} } } }
        ESOExporterData.characters["4500000000000002"] = other

        ESOExporter.saving = true
        SLASH_COMMANDS["/eox"]("clear character")
        truthy(ESOExporterData.characters["4500000000000001"], "not while a save is running")
        ESOExporter.saving = false
        SLASH_COMMANDS["/eox"]("clear character")
        eq(ESOExporterData.characters, { ["4500000000000002"] = other })
        truthy(ESOExporterData.names, "the other character still needs names")
        eq(ESOExporterData.meta, meta)
        eq(game.printed[#game.printed], ESOExporter.Commands.ClearedCharacterLine(1))

        SLASH_COMMANDS["/eox"]("clear character")
        eq(game.printed[#game.printed], "ESOExporter: nothing to clear for this character.")
        SLASH_COMMANDS["/eox"]("clear everyone")
        eq(game.printed[#game.printed], ESOExporter.Commands.UNKNOWN_COMMAND)
        truthy(ESOExporterData.characters["4500000000000002"], "a mistyped scope removes nothing")
    end)

    -- With LibAsync installed. A stand-in for a LibAsync task: calls queue until the test runs them
    -- with queue.runNext(). Like LibAsync 3.1.6, a step that raises sets task.Error, drops the
    -- rest of the queue and calls the OnError handler with the task (or raises without one).
    local function installLibAsync()
        local queue = {}
        local task = {}
        function task.Call(_, fn)
            queue[#queue + 1] = fn
            return task
        end
        function task.OnError(_, fn)
            task.onError = fn
            return task
        end
        function queue.runNext()
            local ok, err = pcall(table.remove(queue, 1), task)
            if not ok then
                task.Error = err
                for i = #queue, 1, -1 do
                    queue[i] = nil
                end
                if not task.onError then
                    error(err, 0)
                end
                task.onError(task)
            end
        end
        LibAsync = {
            Create = function(_, name)
                queue.name = name
                return task
            end,
        }
        return queue
    end

    it("with LibAsync, saves across steps, with one line at the start and one summary", function()
        local game = loadAll()
        local queue = installLibAsync()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")

        SLASH_COMMANDS["/eox"]("save character.identity")
        eq(queue.name, "ESOExporter")
        eq(game.printed, { ESOExporter.Commands.StartLine(1) })
        eq(ESOExporterData, nil, "nothing is stored until the task runs")

        while #queue > 0 do
            queue.runNext()
        end
        truthy(ESOExporterData.characters["4500000000000001"].topics["character.identity"])
        eq(#game.printed, 2)
        truthy(game.printed[2]:find("saved 1 topic", 1, true), game.printed[2])
    end)

    it("with LibAsync, reloads only when the save has finished", function()
        local game = loadAll()
        local queue = installLibAsync()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")

        ESOExporter.SaveAndReload()
        ESOExporter.SaveAndReload()
        eq(game.printed[2], "ESOExporter: a save is already running.")
        while #queue > 0 do
            eq(game.reloads, 0, "not while steps remain")
            queue.runNext()
        end
        eq(game.reloads, 1)
        truthy(ESOExporterSettings.reloadNote)
    end)

    it("with LibAsync, does not reload when the save stops with an error", function()
        local game = loadAll()
        local queue = installLibAsync()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        local store = _G.LibExportStore -- reloaded by loadAll, so this does not leak into other specs
        store.Put = function()
            error("store broke", 0)
        end

        ESOExporter.SaveAndReload()
        while #queue > 0 do
            queue.runNext()
        end
        eq(game.printed[#game.printed], "ESOExporter: the save stopped: store broke")
        eq(game.reloads, 0)
        eq(ESOExporterSettings.reloadNote, nil)
    end)

    it("with LibAsync, refuses a second save while one is running, then allows one", function()
        local game = loadAll()
        local queue = installLibAsync()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")

        SLASH_COMMANDS["/eox"]("save character.identity")
        SLASH_COMMANDS["/eox"]("save character.identity")
        eq(game.printed[2], "ESOExporter: a save is already running.")

        while #queue > 0 do
            queue.runNext()
        end
        SLASH_COMMANDS["/eox"]("save character.identity")
        eq(#queue, 1, "a new save was scheduled")
    end)

    it("with LibAsync, a step that raises outside an extractor ends the save and allows another", function()
        local game = loadAll()
        local queue = installLibAsync()
        game.fire(EVENT_ADD_ON_LOADED, "ESOExporter")
        local store = _G.LibExportStore -- reloaded by loadAll, so this does not leak into other specs
        store.Put = function()
            error("store broke", 0)
        end

        SLASH_COMMANDS["/eox"]("save character.identity")
        while #queue > 0 do
            queue.runNext()
        end
        eq(game.printed[2], "ESOExporter: the save stopped: store broke")
        falsy(ESOExporter.saving, "the save is no longer marked as running")

        SLASH_COMMANDS["/eox"]("save character.identity")
        eq(game.printed[3], ESOExporter.Commands.StartLine(1), "a new save starts")
    end)
end)
