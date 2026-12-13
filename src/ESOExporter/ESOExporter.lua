-- ESOExporter
-- The game-facing core: builds the topic index and the registry when the file loads (so extractor
-- files listed after this one in the manifest can register), registers the slash commands once
-- the add-on has loaded, and gathers what the runner needs from the game. Everything that can be
-- pure lives in TopicTree, Registry, Runner, Commands, Presets, Cleanup and Settings.
--
-- Extractor files call ESOExporter.Register("character.identity", function(id) ... end).

local ADDON_NAME = "ESOExporter"

ESOExporter = ESOExporter or {}
local Exporter = ESOExporter

-- Keep in step with ## Version in ESOExporter.txt (a test checks it).
Exporter.NAME = ADDON_NAME
Exporter.VERSION = "0.1.0"
Exporter.SCHEMA = 1

Exporter.index = Exporter.TopicTree.Index(Exporter.TopicTreeData)
Exporter.registry = Exporter.Registry.New(Exporter.index)

--- Register the extractor for a topic id. Raises on a bad id, so a typo fails at load.
function Exporter.Register(id, extractor)
    Exporter.registry:Register(id, extractor)
end

local function Print(line)
    if CHAT_ROUTER then
        CHAT_ROUTER:AddSystemMessage(line)
    else
        d(line)
    end
end

-- The user's topic choices, changed by the settings screen. Replaced by the saved table once the
-- add-on has loaded.
Exporter.overrides = {}

local function Meta()
    return {
        schema = Exporter.SCHEMA,
        addon = ADDON_NAME,
        addonVersion = Exporter.VERSION,
        apiVersion = GetAPIVersion(),
        gameVersion = GetESOVersionString(),
        server = GetWorldName(),
    }
end

--- A scheduler backed by LibAsync, and its task handle, or nil when LibAsync is not installed.
-- LibAsync is an optional dependency; without it a save runs in one go. A task:Call(fn) made from
-- inside the task's running call puts fn on the task's stack, and LibAsync's scheduler runs it as
-- a later step within its per-frame budget (LibAsync 3.1.6; checked in game, see PROJECT_PLAN.md).
-- A step that raises outside an extractor's pcall (the store, or the summary) would otherwise
-- leave the task suspended and `saving` set until /reloadui; LibAsync calls OnError with the task,
-- the message in task.Error, and drops the rest of the task's stack.
local function AsyncScheduler()
    if not LibAsync then
        return nil
    end
    local task = LibAsync:Create(ADDON_NAME)
    task:OnError(function(failed)
        Exporter.saving = false
        Print("ESOExporter: the save stopped: " .. tostring(failed.Error))
    end)
    return function(step)
        task:Call(step)
    end, task
end

-- The account that wrote the export is remembered in the settings file, outside the export. It is a
-- key of its own because ZO_SavedVars keeps what it manages per account.
local function Finish(container, result)
    ESOExporterData = container
    ESOExporterSettings.exportAccount = GetDisplayName()
    Exporter.saving = false
    for _, line in ipairs(Exporter.Commands.Summary(result)) do
        Print(line)
    end
end

--- Save the topics named in `ids`, or every effective one. `onDone(result)`, if given, is called once
-- the save has finished; not when it could not start or stopped with an error.
function Exporter.Save(ids, onDone)
    if Exporter.saving then
        Print("ESOExporter: a save is already running.")
        return
    end
    local index = Exporter.index
    local effective = Exporter.TopicTree.Resolve(index, Exporter.overrides)
    local selected, problem = Exporter.Commands.SelectTopics(index, effective, ids)
    if not selected then
        Print(problem)
        return
    end
    local job = {
        index = index,
        registry = Exporter.registry,
        ids = selected,
        remove = Exporter.Commands.SwitchedOff(index, effective, ids),
        container = ESOExporterData,
        meta = Meta(),
        account = GetDisplayName(),
        previousAccount = ESOExporterSettings.exportAccount,
        character = { id = GetCurrentCharacterId(), name = GetUnitName("player") },
        timestamp = GetTimeStamp(),
    }
    local function finish(container, result)
        Finish(container, result)
        if onDone then
            onDone(result)
        end
    end
    local scheduler, task = AsyncScheduler()
    if not scheduler then
        finish(Exporter.Runner.Run(job))
        return
    end
    job.task = task
    Exporter.saving = true
    Print(Exporter.Commands.StartLine(#selected))
    local started, err = pcall(Exporter.Runner.RunAsync, job, scheduler, finish)
    if not started then
        Exporter.saving = false
        Print("ESOExporter: could not start the save: " .. tostring(err))
    end
end

--- Save, then reload the UI, which is when the game writes the export file. What was saved is said
-- again after the reload, which empties the chat.
function Exporter.SaveAndReload()
    Exporter.Save({}, function(result)
        Exporter.settings.reloadNote = Exporter.Commands.ReloadNote(result)
        ReloadUI("ingame")
    end)
end

--- Remove every stored export, for all characters. Settings are kept.
function Exporter.Clear()
    if Exporter.saving then
        Print("ESOExporter: a save is still running; clear when it has finished.")
        return
    end
    local count = Exporter.Cleanup.Summary(ESOExporterData).entries
    -- Not nil: the game does not write a SavedVariables file whose global is nil, so the old file
    -- would stay on disk and load again. An export with only `meta` is valid and empty.
    ESOExporterData = { meta = Meta() }
    if count == 0 then
        Print("ESOExporter: there were no stored exports.")
    else
        Print(Exporter.Commands.ClearedLine(count))
    end
end

function Exporter.HandleCommand(text)
    local words = Exporter.Commands.Parse(text)
    if words[1] == "save" then
        local ids = {}
        for i = 2, #words do
            ids[#ids + 1] = words[i]
        end
        Exporter.Save(ids)
    elseif words[1] == "clear" and #words == 1 then
        Exporter.Clear()
    else
        Print(Exporter.Commands.USAGE)
    end
end

-- Settings live in this add-on's own SavedVariables, shared by every character on the account.
local function LoadSettings()
    local defaults = { overrides = {}, reminder = true, autoClearDays = 0 }
    local saved = ZO_SavedVars:NewAccountWide("ESOExporterSettings", 1, nil, defaults)
    -- Drops anything that is not a choice for a node of this version's tree.
    local overrides = type(saved.overrides) == "table" and saved.overrides or {}
    saved.overrides = Exporter.TopicTree.Compact(Exporter.index, overrides)
    Exporter.settings = saved
    Exporter.overrides = saved.overrides
end

-- The settings screen. LibAddonMenu-2.0 is an optional dependency; without it there is no screen
-- and the slash commands work as before. Called after every extractor file has registered.
local function RegisterSettingsPanel()
    if not LibAddonMenu2 then
        return
    end
    -- LibAddonMenu makes a global control with this name, so it must not be the name of the
    -- SavedVariables table ("ESOExporterSettings"), which it would replace.
    local panelName = ADDON_NAME .. "OptionsPanel"
    LibAddonMenu2:RegisterAddonPanel(panelName, {
        type = "panel",
        name = ADDON_NAME,
        author = "Jon Choate",
        version = Exporter.VERSION,
        registerForRefresh = true, -- greys and un-greys children when a parent changes
        registerForDefaults = true,
    })
    local function isAvailable(id)
        return Exporter.registry:Get(id) ~= nil
    end
    local controls = Exporter.Settings.Controls(Exporter.index, Exporter.overrides, isAvailable, {
        saveAndReload = Exporter.SaveAndReload,
        clear = Exporter.Clear,
    }, Exporter.settings)
    LibAddonMenu2:RegisterOptionControls(panelName, controls)
end

-- Once per UI load, when chat can be seen: clear what is old, if asked to, then say what is left.
local function OnPlayerActivated()
    EVENT_MANAGER:UnregisterForEvent(ADDON_NAME, EVENT_PLAYER_ACTIVATED)
    local now = GetTimeStamp()
    local removed
    ESOExporterData, removed = Exporter.Cleanup.RemoveOlderThan(ESOExporterData, Exporter.settings.autoClearDays, now)
    if removed > 0 then
        Print(Exporter.Commands.ClearedLine(removed))
    end
    for _, line in ipairs(Exporter.settings.reloadNote or {}) do
        Print(line)
    end
    Exporter.settings.reloadNote = nil
    if Exporter.settings.reminder then
        local line = Exporter.Cleanup.Reminder(Exporter.Cleanup.Summary(ESOExporterData), now)
        if line then
            Print(line)
        end
    end
end

local function OnAddOnLoaded(_, name)
    if name ~= ADDON_NAME then
        return
    end
    EVENT_MANAGER:UnregisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED)
    LoadSettings()
    SLASH_COMMANDS["/esoexport"] = Exporter.HandleCommand
    SLASH_COMMANDS["/eox"] = Exporter.HandleCommand
    RegisterSettingsPanel()
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_PLAYER_ACTIVATED, OnPlayerActivated)
end

EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED, OnAddOnLoaded)
