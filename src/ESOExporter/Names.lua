-- ESOExporter.Names
-- The pure half of the id-to-name tables. The export keeps raw ids; `names` beside them says what
-- the game calls each one, so a post-processor needs no reference data:
--
--   ESOExporterData.names = {
--       meta = { apiVersion = 101051, gameVersion = "...", language = "en" },
--       kinds = { races = { ["7"] = "..." }, sets = { ["19"] = "..." }, ... },
--   }
--
-- This file walks the stored topic data for the ids in it, and decides which still need a name.
-- NameResolvers.lua asks the game. Keys are strings, because a table keyed 1..n reads back as a
-- list. Names are stored as the game answers them, grammar suffix ("^F") included.
--
-- A save only adds what is missing. A table made under another API version, game version or client
-- language is dropped and made again from everything stored.

local Names = {}

--- Every kind of name, in the order `/esoexport names` lists them.
Names.KINDS = {
    "abilities",
    "achievements",
    "advanced_categories",
    "advanced_stats",
    "alliances",
    "antiquities",
    "armor_types",
    "attributes",
    "campaigns",
    "champion_disciplines",
    "champion_stars",
    "classes",
    "collectible_categories",
    "collectibles",
    "companion_skill_lines",
    "companions",
    "crafted_abilities",
    "crafting_types",
    "currencies",
    "emotes",
    "enchants",
    "equip_slots",
    "genders",
    "items",
    "lore_books",
    "lore_categories",
    "lore_collections",
    "quest_types",
    "qualities",
    "quests",
    "races",
    "recipe_lists",
    "recipes",
    "research_lines",
    "roles",
    "scripts",
    "sets",
    "skill_lines",
    "skill_types",
    "stats",
    "traits",
    "weapon_types",
}

-- A saved string of 2000 characters or more is dropped by the game.
local MAX_NAME = 1900

local KNOWN = {}
for _, kind in ipairs(Names.KINDS) do
    KNOWN[kind] = true
end

local function each(list, visit)
    if type(list) == "table" then
        for _, item in ipairs(list) do
            visit(item)
        end
    end
end

-- The item id of an item link, which is what its name is keyed by.
local function itemId(link)
    return type(link) == "string" and link:match("|H%d:item:(%d+)") or nil
end

-- One item link with the fields the inventory, gear and companion records share.
local function item(add, record)
    local link = record.link
    add("items", itemId(link), link)
    add("sets", record.setId)
    add("traits", record.trait)
    add("armor_types", record.armorType)
    add("weapon_types", record.weaponType)
    if record.finalEnchantId and record.finalEnchantId ~= 0 then
        add("enchants", record.finalEnchantId, link)
    end
end

local function slotAbility(add, slot)
    add("abilities", slot.abilityId)
    add("crafted_abilities", slot.craftedAbilityId)
    each(slot.scriptIds, function(id)
        add("scripts", id)
    end)
end

local function stats(add, list)
    each(list, function(stat)
        add("stats", stat.stat)
    end)
end

local function bags(add, data)
    each(data.bags, function(bag)
        each(bag.items, function(record)
            item(add, record)
        end)
    end)
end

local function items(add, data)
    each(data.items, function(record)
        item(add, record)
    end)
end

local function currencies(add, data)
    each(data.currencies, function(record)
        add("currencies", record.type)
    end)
end

local function collectibles(add, list)
    each(list, function(record)
        add("collectibles", record.collectibleId)
    end)
end

-- Wheel and quickslot records: a collectible's id, or an emote's.
local function wheel(add, data)
    each(data.slots, function(slot)
        if slot.categoryType then
            add("collectibles", slot.id)
            add("collectible_categories", slot.categoryType)
        elseif slot.link then
            add("items", itemId(slot.link), slot.link)
        end
    end)
end

local function emoteWheel(add, data)
    each(data.slots, function(slot)
        if slot.categoryType then
            add("collectibles", slot.id)
        else
            add("emotes", slot.id)
        end
    end)
end

-- topic id -> what to add from its data: add(kind, id, argument for the resolver).
local COLLECT = {
    ["character.identity"] = function(add, data)
        add("races", data.raceId, data.gender)
        add("classes", data.classId, data.gender)
        add("alliances", data.alliance)
        add("genders", data.gender)
        add("roles", data.lfgRole)
    end,
    ["character.stats.resources"] = function(add, data)
        each(data.resources, function(resource)
            add("attributes", resource.attribute)
            stats(add, resource.stats)
        end)
        stats(add, data.otherStats)
    end,
    ["character.stats.offense"] = function(add, data)
        stats(add, data.stats)
    end,
    ["character.stats.defense"] = function(add, data)
        stats(add, data.stats)
    end,
    ["character.stats.advanced"] = function(add, data)
        each(data.stats, function(stat)
            add("advanced_stats", stat.type)
            add("advanced_categories", stat.category)
        end)
    end,
    ["character.equipment.worn"] = function(add, data)
        each(data.items, function(record)
            add("equip_slots", record.slot)
            add("qualities", record.displayQuality)
            item(add, record)
        end)
    end,
    ["character.equipment.quickslots"] = wheel,
    ["character.wheels.ally"] = wheel,
    ["character.wheels.memento"] = wheel,
    ["character.wheels.tool"] = wheel,
    ["character.wheels.emote"] = emoteWheel,
    ["character.effects"] = function(add, data)
        each(data.effects, function(effect)
            add("abilities", effect.abilityId)
        end)
    end,
    ["character.skills.lines"] = function(add, data)
        each(data.lines, function(line)
            add("skill_types", line.type)
            add("skill_lines", line.id)
            add("classes", line.classId)
            each(line.abilities, function(ability)
                slotAbility(add, ability)
                add("abilities", ability.baseAbilityId)
            end)
        end)
    end,
    ["character.skills.bars"] = function(add, data)
        each(data.bars, function(bar)
            each(bar.slots, function(slot)
                slotAbility(add, slot)
            end)
        end)
    end,
    ["character.champion_points.assigned"] = function(add, data)
        each(data.disciplines, function(discipline)
            add("champion_disciplines", discipline.id)
            each(discipline.stars, function(star)
                add("champion_stars", star.id)
                add("abilities", star.abilityId)
            end)
        end)
    end,
    ["character.champion_points.slotted"] = function(add, data)
        each(data.slots, function(slot)
            add("champion_stars", slot.id)
            add("champion_disciplines", slot.disciplineId)
        end)
    end,
    ["character.currency"] = currencies,
    ["account.currency"] = currencies,
    ["character.inventory.backpack"] = items,
    ["account.inventory.craft_bag"] = items,
    ["account.inventory.bank"] = bags,
    ["account.inventory.house_storage"] = bags,
    ["account.inventory.furnishing_vault"] = bags,
    ["account.achievements"] = function(add, data)
        each(data.achievements, function(record)
            add("achievements", record.id)
        end)
    end,
    ["account.collectibles"] = function(add, data)
        each(data.collectibles, function(record)
            add("collectibles", record.id)
            add("collectible_categories", record.categoryType)
        end)
    end,
    ["character.antiquities"] = function(add, data)
        each(data.antiquities, function(record)
            add("antiquities", record.id)
        end)
    end,
    ["character.crafting.recipes"] = function(add, data)
        each(data.recipes, function(record)
            add("recipe_lists", record.list)
            if record.list and record.index then
                add("recipes", record.list .. ":" .. record.index, { record.list, record.index })
            end
        end)
    end,
    ["character.crafting.research"] = function(add, data)
        each(data.crafts, function(craft)
            add("crafting_types", craft.craftingType)
            each(craft.lines, function(line)
                if craft.craftingType and line.index then
                    local key = craft.craftingType .. ":" .. line.index
                    add("research_lines", key, { craft.craftingType, line.index })
                end
                each(line.traits, function(trait)
                    add("traits", trait.trait)
                end)
            end)
        end)
    end,
    ["character.crafting.motifs"] = function(add, data)
        each(data.collections, function(collection)
            add("lore_categories", collection.categoryId, collection.collectionId)
            add("lore_collections", collection.collectionId)
            each(collection.books, function(book)
                add("lore_books", book.bookId)
            end)
        end)
    end,
    ["character.quests.journal"] = function(add, data)
        each(data.quests, function(quest)
            add("quests", quest.id)
            add("quest_types", quest.type)
        end)
    end,
    ["character.quests.completed"] = function(add, data)
        each(data.quests, function(quest)
            add("quests", quest.id)
            add("quest_types", quest.type)
        end)
    end,
    ["account.guilds"] = function(add, data)
        each(data.guilds, function(guild)
            add("alliances", guild.alliance)
        end)
    end,
    ["account.housing"] = function(add, data)
        collectibles(add, data.houses)
    end,
    ["account.companions"] = function(add, data)
        collectibles(add, data.companions)
    end,
    ["character.pvp"] = function(add, data)
        add("campaigns", data.campaignId)
    end,
    ["character.companion"] = function(add, data)
        add("companions", data.companionId)
        add("collectibles", data.collectibleId)
        each(data.gear, function(record)
            item(add, record)
        end)
        each(data.skillLines, function(line)
            add("skill_types", line.type)
            add("companion_skill_lines", line.id)
            each(line.abilities, function(ability)
                add("abilities", ability.abilityId)
            end)
        end)
        each(data.bar, function(slot)
            add("abilities", slot.id)
        end)
    end,
}

-- Call visit(topicId, data) for every stored entry, the account's first, then each character's in
-- id order, so that which argument a shared id is resolved with does not change between saves.
local function eachEntry(container, visit)
    local function owner(table_)
        local topics = type(table_) == "table" and table_.topics
        if type(topics) ~= "table" then
            return
        end
        local ids = {}
        for id in pairs(topics) do
            ids[#ids + 1] = id
        end
        table.sort(ids)
        for _, id in ipairs(ids) do
            visit(id, type(topics[id]) == "table" and topics[id].data)
        end
    end
    owner(container.account)
    local characters = {}
    for id in pairs(container.characters or {}) do
        characters[#characters + 1] = id
    end
    table.sort(characters)
    for _, id in ipairs(characters) do
        owner(container.characters[id])
    end
end

local function stale(names, info)
    local meta = type(names) == "table" and names.meta
    return type(meta) ~= "table"
        or meta.apiVersion ~= info.apiVersion
        or meta.gameVersion ~= info.gameVersion
        or meta.language ~= info.language
end

--- Ready `container.names` and list the names it still needs.
-- `info` is { apiVersion, gameVersion, language }. `options`, all optional:
--   rebuild = { kind, ... }  drop these tables first, so they are read again
--   topic = id               only look for ids in this topic (ignored when the tables are stale)
-- Returns the list of pending lookups, { kind, key, id, argument }.
function Names.Plan(container, info, options)
    options = options or {}
    local names = container.names
    local outdated = stale(names, info)
    if outdated then
        names = { kinds = {} }
        container.names = names
    end
    names.meta = { apiVersion = info.apiVersion, gameVersion = info.gameVersion, language = info.language }
    names.kinds = names.kinds or {}
    for _, kind in ipairs(options.rebuild or {}) do
        names.kinds[kind] = nil
    end
    local only = not outdated and options.topic or nil

    local pending, queued = {}, {}
    local function add(kind, id, argument)
        -- 0 is the game's "none", and asking for its name can answer junk. It is the head slot.
        if id == nil or (id == 0 and kind ~= "equip_slots") then
            return
        end
        local key = tostring(id)
        local table_ = names.kinds[kind]
        if table_ and table_[key] then
            return
        end
        local mark = kind .. "\0" .. key
        if not queued[mark] then
            queued[mark] = true
            pending[#pending + 1] = { kind = kind, key = key, id = id, argument = argument }
        end
    end
    eachEntry(container, function(topicId, data)
        local collect = COLLECT[topicId]
        if collect and type(data) == "table" and (not only or only == topicId) then
            collect(add, data)
        end
    end)
    return pending
end

--- Look up pending[first..last] and store what comes back. `resolvers[kind](id, argument)` answers
-- a name, or nil or "" when the game has none. Returns how many lookups raised and how many names
-- were stored. A lookup that stores nothing is tried again next time.
function Names.Resolve(container, pending, resolvers, first, last)
    local kinds = container.names.kinds
    local failed, stored = 0, 0
    for i = first or 1, math.min(last or #pending, #pending) do
        local lookup = pending[i]
        local resolve = resolvers[lookup.kind]
        if resolve then
            local ok, name = pcall(resolve, lookup.id, lookup.argument)
            if not ok then
                failed = failed + 1
            elseif type(name) == "string" and name ~= "" and #name <= MAX_NAME then
                local table_ = kinds[lookup.kind] or {}
                kinds[lookup.kind] = table_
                table_[lookup.key] = name
                stored = stored + 1
            end
        end
    end
    return failed, stored
end

--- The kinds named by `words`, or nil and the first word that is not one.
function Names.ParseKinds(words)
    for _, word in ipairs(words) do
        if not KNOWN[word] then
            return nil, word
        end
    end
    return words
end

--- How many names are stored, and the bytes of their keys and text.
function Names.Count(container)
    local count, bytes = 0, 0
    local names = type(container) == "table" and container.names
    for _, table_ in pairs(type(names) == "table" and names.kinds or {}) do
        for key, name in pairs(table_) do
            count = count + 1
            bytes = bytes + #key + #name
        end
    end
    return count, bytes
end

ESOExporter = ESOExporter or {}
ESOExporter.Names = Names
return Names
