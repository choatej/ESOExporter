-- character.crafting.recipes, .research and .motifs, character.progression, and
-- character.quests.journal and .completed: what the character has learned and is doing. The
-- catalogs list every entry, unknown ones included, as small records of ids. Names are not stored.
--
-- recipes: { recipes = { { list, index, known, itemId }, ... } }; itemId is what the recipe makes.
-- research: { crafts = { { craftingType, maxResearch, lines = { { index, traits = { { trait,
-- known, duration, remaining }, ... } } } }, ... } }; duration and remaining (seconds) only while
-- the trait is being researched.
-- motifs: { collections = { { categoryId, collectionId, books = { { bookId, known } } } } }: the
-- whole lore library, because motif knowledge is read from its books and only the game knows
-- which category holds them. It needs no crafting station.
-- progression: { xp, xpMax, championXP, enlightenedPool, enlightenedAvailable }.
-- journal: { quests = { { index, id, type, repeatType, level, stepType, completed, tracked } } }.
-- completed: { quests = { { id, type }, ... } }.
--
-- The functions and constants are from the API 101051 documentation.

local CRAFTS = {
    "CRAFTING_TYPE_BLACKSMITHING",
    "CRAFTING_TYPE_CLOTHIER",
    "CRAFTING_TYPE_WOODWORKING",
    "CRAFTING_TYPE_JEWELRYCRAFTING",
}

ESOExporter.Register("character.crafting.recipes", function()
    local recipes = {}
    for list = 1, GetNumRecipeLists() do
        local _, count = GetRecipeListInfo(list)
        for index = 1, count do
            local known, _, _, _, _, _, _, itemId = GetRecipeInfo(list, index)
            recipes[#recipes + 1] = { list = list, index = index, known = known, itemId = itemId }
        end
    end
    return { recipes = recipes }
end)

local function researchLine(craft, line)
    local _, _, numTraits = GetSmithingResearchLineInfo(craft, line)
    local traits = {}
    for index = 1, numTraits do
        local trait, _, known = GetSmithingResearchLineTraitInfo(craft, line, index)
        local record = { trait = trait, known = known }
        local duration, remaining = GetSmithingResearchLineTraitTimes(craft, line, index)
        if remaining then
            record.duration, record.remaining = duration, remaining
        end
        traits[index] = record
    end
    return { index = line, traits = traits }
end

ESOExporter.Register("character.crafting.research", function()
    local crafts = {}
    for _, name in ipairs(CRAFTS) do
        local craft = _G[name]
        if craft == nil then
            error(name .. " is not defined")
        end
        local lines = {}
        for line = 1, GetNumSmithingResearchLines(craft) do
            lines[line] = researchLine(craft, line)
        end
        crafts[#crafts + 1] =
            { craftingType = craft, maxResearch = GetMaxSimultaneousSmithingResearch(craft), lines = lines }
    end
    return { crafts = crafts }
end)

ESOExporter.Register("character.crafting.motifs", function()
    local collections = {}
    for category = 1, GetNumLoreCategories() do
        local _, numCollections, categoryId = GetLoreCategoryInfo(category)
        for collection = 1, numCollections do
            local _, _, _, total, _, _, collectionId = GetLoreCollectionInfo(category, collection)
            local books = {}
            for book = 1, total do
                local _, _, known, bookId = GetLoreBookInfo(category, collection, book)
                books[book] = { bookId = bookId, known = known }
            end
            collections[#collections + 1] = { categoryId = categoryId, collectionId = collectionId, books = books }
        end
    end
    return { collections = collections }
end)

ESOExporter.Register("character.progression", function()
    return {
        xp = GetUnitXP("player"),
        xpMax = GetUnitXPMax("player"),
        championXP = GetPlayerChampionXP(),
        enlightenedPool = GetEnlightenedPool(),
        enlightenedAvailable = IsEnlightenedAvailableForAccount(),
    }
end)

ESOExporter.Register("character.quests.journal", function()
    local quests = {}
    for index = 1, MAX_JOURNAL_QUESTS do
        if IsValidQuestIndex(index) then
            local _, _, _, stepType, _, completed, tracked, level = GetJournalQuestInfo(index)
            quests[#quests + 1] = {
                index = index,
                id = GetJournalQuestId(index),
                type = GetJournalQuestType(index),
                repeatType = GetJournalQuestRepeatType(index),
                level = level,
                stepType = stepType,
                completed = completed,
                tracked = tracked,
            }
        end
    end
    return { quests = quests }
end)

ESOExporter.Register("character.quests.completed", function()
    local quests = {}
    local id = GetNextCompletedQuestId(nil)
    while id do
        local _, questType = GetCompletedQuestInfo(id)
        quests[#quests + 1] = { id = id, type = questType }
        id = GetNextCompletedQuestId(id)
    end
    return { quests = quests }
end)
