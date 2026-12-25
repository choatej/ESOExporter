-- Summaries, the reminder line, and removing old exports.

ESO.Load("src/LibExportStore/LibExportStore.lua")
ESO.Load("src/ESOExporter/Names.lua")
ESO.Load("src/ESOExporter/Commands.lua")
ESO.Load("src/ESOExporter/Cleanup.lua")

local Cleanup = ESOExporter.Cleanup

local DAY = 24 * 60 * 60
local NOW = 1795000000

local function entry(daysAgo)
    return { kind = "data", timestamp = NOW - daysAgo * DAY, data = {}, report = { nodes = 100, stringBytes = 10 } }
end

describe("Cleanup", function()
    it("says nothing when nothing is stored", function()
        eq(Cleanup.Reminder(Cleanup.Summary(nil)), nil)
        eq(Cleanup.Reminder(Cleanup.Summary({ meta = {} })), nil)
    end)

    it("reminds with the count and size", function()
        local one = { characters = { a = { topics = { t = entry(0) } } } }
        eq(
            Cleanup.Reminder(Cleanup.Summary(one)),
            "ESOExporter: 1 topic stored (about 6 KB). |cE6C35C/eox clear character|r or "
                .. "|cE6C35C/eox clear all|r to remove."
        )
    end)

    it("reports what is stored for whom, its size and when it was saved", function()
        eq(Cleanup.Status(nil, "a", NOW), "ESOExporter: nothing is stored.")
        local container = {
            account = { topics = { t = entry(9) } },
            characters = { a = { topics = { t = entry(3), u = entry(4) } }, b = { topics = { t = entry(5) } } },
        }
        eq(
            Cleanup.Status(container, "a", NOW),
            "ESOExporter: 4 topics stored, about 23 KB (this character 2, other characters 1, account 1)."
                .. " Last saved 3 days ago."
        )
    end)

    it("removes one character, and the names once nothing is left", function()
        local container = {
            meta = { schema = 1 },
            names = { kinds = {} },
            characters = { a = { topics = { t = entry(0), u = entry(1) } } },
        }
        local kept, removed = Cleanup.RemoveCharacter(container, "b")
        eq(removed, 0)
        truthy(kept.characters.a)
        kept, removed = Cleanup.RemoveCharacter(container, "a")
        eq(removed, 2)
        eq(kept, { meta = { schema = 1 } })
    end)

    it("gives a large size in MB", function()
        eq(Cleanup.Size({ nodes = 40000, stringBytes = 0 }), "about 2.3 MB")
    end)

    it("removes only entries older than the limit, and the tables that leaves empty", function()
        local container = {
            meta = {},
            account = { topics = { old = entry(40) } },
            characters = {
                a = { topics = { old = entry(8), new = entry(6) } },
                b = { topics = { old = entry(31) } },
            },
        }
        local kept, removed = Cleanup.RemoveOlderThan(container, 7, NOW)
        eq(removed, 3)
        eq(kept.account, nil)
        eq(kept.characters.b, nil)
        eq(kept.characters.a.topics.old, nil)
        truthy(kept.characters.a.topics.new)
    end)

    it("keeps the container, with its meta, once everything in it is old", function()
        local kept, removed =
            Cleanup.RemoveOlderThan({ meta = { schema = 1 }, account = { topics = { t = entry(9) } } }, 7, NOW)
        eq(kept, { meta = { schema = 1 } })
        eq(removed, 1)
    end)

    it("removes nothing when auto-clear is off", function()
        local container = { characters = { a = { topics = { t = entry(400) } } } }
        local kept, removed = Cleanup.RemoveOlderThan(container, 0, NOW)
        eq(kept, container)
        eq(removed, 0)
        truthy(container.characters.a.topics.t)
    end)
end)
