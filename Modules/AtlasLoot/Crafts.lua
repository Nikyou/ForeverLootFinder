-- AtlasLoot's crafting lists, plus whatever the profession window shows that AtlasLoot lacks
local _, ns = ...
local L = ns.L
local Util = ns.Util

local Crafts = {}
ns.Crafts = Crafts

local CRAFTING_MODULE = "AtlasLootClassic_Crafting"
local LOAD_DELAY = 3 -- keep it out of the loading screen

Crafts.PROFESSIONS = {
    {id = 164, name = "Blacksmithing", label = L["Blacksmithing"]},
    {id = 165, name = "Leatherworking", label = L["Leatherworking"]}, {id = 197, name = "Tailoring", label = L["Tailoring"]},
    {id = 202, name = "Engineering", label = L["Engineering"]}, {id = 333, name = "Enchanting", label = L["Enchanting"]},
    {id = 171, name = "Alchemy", label = L["Alchemy"]}, {id = 755, name = "Jewelcrafting", label = L["Jewelcrafting"]},
    {id = 185, name = "Cooking", label = L["Cooking"]}, {id = 129, name = "First Aid", label = L["First Aid"]},
    {id = 186, name = "Mining", label = L["Mining"]}, {id = 182, name = "Herbalism", label = L["Herbalism"]},
    {id = 393, name = "Skinning", label = L["Skinning"]}, {id = 356, name = "Fishing", label = L["Fishing"]},
}
Crafts.BY_ID = {}
for order, profession in ipairs(Crafts.PROFESSIONS) do
    profession.order = order
    Crafts.BY_ID[profession.id] = profession
end
-- AtlasLoot has its own numbers (Data\Profession.lua)
local ATLASLOOT_PROFESSION = {
    [1] = 129,
    [2] = 164,
    [3] = 165,
    [4] = 171,
    [5] = 182,
    [6] = 185,
    [7] = 186,
    [8] = 197,
    [9] = 202,
    [10] = 333,
    [11] = 356,
    [12] = 393,
    [14] = 755,
}

local atlasEntries = {}
local status = Util.NewStatus("atlasloot crafts", {sections = 0, spells = 0, equippable = 0, missing = 0, ms = 0})
local stats = status.counts

local isSecret = Util.IsSecret
local equippable = Util.Equippable

local function professionData()
    local al = ns.AtlasLoot.Get()
    local data = al and type(al.Data) == "table" and al.Data
    return data and type(data.Profession) == "table" and data or nil
end

function Crafts.Installed() return ns.AtlasLoot.Installed() and professionData() ~= nil end
function Crafts.Enabled() return ns.AtlasLoot.Enabled() end
function Crafts.State() return status.state end
function Crafts.Stats() return stats end
function Crafts.Status() return status end

-- only the game's name is kept, early on it may not know the profession yet
local nameCache = {}
local nameToID -- lower-case name in any language, for "Requires Engineering"
function Crafts.Name(id)
    if nameCache[id] then return nameCache[id] end
    if C_SkillInfo then
        local info = Util.SafeCall(C_SkillInfo.GetSkillLineInfoByID, id)
        if type(info) == "table" and type(info.name) == "string" and not isSecret(info.name) and info.name ~= "" then
            nameCache[id] = info.name
            if nameToID and Crafts.BY_ID[id] then nameToID[info.name:lower()] = id end
            return info.name
        end
    end
    local profession = Crafts.BY_ID[id]
    return profession and profession.label or tostring(id)
end

-- the spells a specialisation quest teaches, by profession. a master weaponsmith also has Weaponsmith. readers add
-- the ones they find (AddSpecs), so a new one works before this list has it
Crafts.SPECS = {
    [9788] = 164,
    [9787] = 164,
    [17039] = 164,
    [17040] = 164,
    [17041] = 164,
    [10656] = 165,
    [10658] = 165,
    [10660] = 165,
    [20219] = 202,
    [20222] = 202,
}

local function spellName(spell)
    local api = rawget(_G, "C_Spell")
    local name
    if api and api.GetSpellName then
        name = Util.SafeCall(api.GetSpellName, spell)
    else
        name = Util.SafeCall(rawget(_G, "GetSpellInfo"), spell)
    end
    return type(name) == "string" and not isSecret(name) and name ~= "" and name or nil
end

function Crafts.SpellName(spell) return spell and spellName(spell) or nil end

-- profession, specialisation and faction names for a reader's entries. factionName(id) may give nil
function Crafts.NameEntries(found, factionName)
    local factions = {}
    for _, entry in ipairs(found) do
        if entry.profession then entry.professionName = Crafts.Name(entry.profession) end
        if entry.spec then entry.specName = Crafts.SpellName(entry.spec) end
        if entry.factionID then
            if factions[entry.factionID] == nil then factions[entry.factionID] = factionName(entry.factionID) or false end
            entry.factionName = factions[entry.factionID] or nil
        end
    end
end

-- "Requires Gnomish Engineer" names the spell
local specByName
function Crafts.SpecByName(name)
    if type(name) ~= "string" or isSecret(name) then return nil end
    if not specByName then
        local names = {}
        for spell in pairs(Crafts.SPECS) do
            local specName = spellName(spell)
            if specName then names[specName:lower()] = spell end
        end
        -- the client may not have the names this early
        if not next(names) then return nil end
        specByName = names
    end
    return specByName[name:lower()]
end

-- found: {[spell] = profession}. true when one was new
function Crafts.AddSpecs(found)
    local added = false
    for spell, profession in pairs(found or {}) do
        if type(spell) == "number" and Crafts.BY_ID[profession] and not Crafts.SPECS[spell] then
            Crafts.SPECS[spell], added = profession, true
        end
    end
    if added then specByName = nil end
    return added
end

-- {[spell] = true}, nil when the client can't say
function Crafts.LearnedSpecs()
    local book = rawget(_G, "C_SpellBook")
    local known = book and book.IsSpellKnown or rawget(_G, "IsPlayerSpell")
    if type(known) ~= "function" then return nil end
    local learned = {}
    for spell in pairs(Crafts.SPECS) do
        local ok, has = pcall(known, spell)
        if not ok or isSecret(has) then return nil end
        if has then learned[spell] = true end
    end
    return learned
end

-- the logged-in character's learned gear recipes: [spell] = profession. the client's no never drops one, only an open
-- profession window gives the exact list (see the scans)
function Crafts.ReadKnown(index, known, professions)
    local book = rawget(_G, "C_SpellBook")
    if not (book and book.IsSpellKnown and professions) then return known, false end
    known = known or {}
    local changed = false
    for spell, profession in pairs(known) do if not professions[profession] then known[spell], changed = nil, true end end
    for _, record in ipairs(index.records) do
        for _, source in ipairs(record.sources) do
            local spell = source.kind == "craft" and source.spell
            if spell and not known[spell] and professions[source.profession] then
                local has = Util.SafeCall(book.IsSpellKnown, spell)
                if not isSecret(has) and has then known[spell], changed = source.profession, true end
            end
        end
    end
    return known, changed
end

local function knownStore()
    local data = ns.charKey and ns.addon.db.global.characters[ns.charKey]
    if not data then return nil end
    data.recipes = data.recipes or {}
    return data.recipes
end

-- header rows have a string. Mining and Fishing list items, not spells
local function collect(data, storage, found, checkpoint)
    local Profession, Recipe = data.Profession, data.Recipe
    local seen = {}
    for contentKey, content in pairs(storage) do
        if type(content) == "table" and type(content.items) == "table" then
            for sectionIndex, section in ipairs(content.items) do
                if type(section) == "table" then
                    stats.sections = stats.sections + 1
                    for key, rows in pairs(section) do
                        if type(key) == "number" and type(rows) == "table" then
                            for _, row in ipairs(rows) do
                                local spell = type(row) == "table" and row[2]
                                if type(spell) == "number" and not seen[spell] then
                                    seen[spell] = true
                                    local ok, result = pcall(Profession.GetProfessionData, spell)
                                    if ok and type(result) == "table" and type(result[1]) == "number" then
                                        stats.spells = stats.spells + 1
                                        local itemID = result[1]
                                        if equippable(itemID) then
                                            stats.equippable = stats.equippable + 1
                                            local profession = ATLASLOOT_PROFESSION[result[2]]
                                            local recipe = Recipe and Util.SafeCall(Recipe.GetRecipeForSpell, spell)
                                            found[#found + 1] = {
                                                id = itemID,
                                                kind = "craft",
                                                profession = profession or ("al:" .. tostring(result[2])),
                                                skill = type(result[3]) == "number" and result[3] or nil,
                                                spell = spell,
                                                recipe = type(recipe) == "number" and recipe or nil,
                                                section = type(section.name) == "string" and section.name or nil,
                                                alModule = CRAFTING_MODULE,
                                                alContent = contentKey,
                                                alBoss = sectionIndex,
                                            }
                                        end
                                    elseif ok and result == nil then
                                        stats.missing = stats.missing + 1
                                    end
                                end
                            end
                        end
                    end
                    checkpoint()
                end
            end
        end
    end
end

-- swapped in whole, an index built meanwhile keeps the last full read
local function read()
    local storage, data = ns.AtlasLoot.Storage(CRAFTING_MODULE), professionData()
    if not (storage and data) then
        status.state = "nodata"
        return
    end
    status.state, status.error = "scanning", nil
    stats.sections, stats.spells, stats.equippable, stats.missing = 0, 0, 0, 0
    local found = {}
    Util.RunSliced(function(checkpoint) collect(data, storage, found, checkpoint) end, function(ok, err, ms)
        Util.ReaderDone(status, ok, err, ms)
        atlasEntries = found
        status.state = #found > 0 and "done" or "nodata"
        ns.RebuildIndex()
    end)
end

-- the profession window, remembered account-wide

local function tradeStore() return ns.addon.db.global.tradeSkills end

local function professionByName(name)
    if type(name) ~= "string" or isSecret(name) then return nil end
    if not nameToID then
        nameToID = {}
        for _, profession in ipairs(Crafts.PROFESSIONS) do
            nameToID[profession.name:lower()] = profession.id
            nameToID[profession.label:lower()] = profession.id
            nameToID[Crafts.Name(profession.id):lower()] = profession.id
        end
    end
    return nameToID[name:lower()]
end

Crafts.ProfessionByName = professionByName

-- learned: [recipe] = profession, or false for one the window says isn't learned
local function scanModern(list, learned)
    local ui = C_TradeSkillUI
    if not (ui and ui.GetAllRecipeIDs and ui.GetBaseProfessionInfo) then return nil end
    local base = Util.SafeCall(ui.GetBaseProfessionInfo)
    if type(base) ~= "table" then return nil end
    -- between windows it answers ID 0 and a blank name: no profession to file the list under
    local profession = Crafts.BY_ID[base.professionID] and base.professionID or professionByName(base.professionName)
    if not profession then return true end
    local recipeIDs = Util.SafeCall(ui.GetAllRecipeIDs)
    if type(recipeIDs) ~= "table" then return nil end
    list[profession] = list[profession] or {}
    for _, recipeID in ipairs(recipeIDs) do
        local itemID
        if ui.GetRecipeSchematic then
            local schematic = Util.SafeCall(ui.GetRecipeSchematic, recipeID, false)
            itemID = type(schematic) == "table" and schematic.outputItemID or nil
        end
        if not itemID and ui.GetRecipeItemLink then
            itemID = Util.ItemIDFromLink(Util.SafeCall(ui.GetRecipeItemLink, recipeID))
        end
        if type(itemID) == "number" and equippable(itemID) then
            list[profession][itemID] = recipeID
            local info = ui.GetRecipeInfo and Util.SafeCall(ui.GetRecipeInfo, recipeID)
            if type(info) == "table" and type(info.learned) == "boolean" then
                learned[recipeID] = info.learned and profession or false
            end
        end
    end
    return true
end

-- the old window lists learned recipes only, and only under open headers
local function scanClassic(list, learned)
    local getLine, getCount = rawget(_G, "GetTradeSkillLine"), rawget(_G, "GetNumTradeSkills")
    local getInfo, getLink = rawget(_G, "GetTradeSkillInfo"), rawget(_G, "GetTradeSkillItemLink")
    local getRecipe = rawget(_G, "GetTradeSkillRecipeLink")
    if type(getLine) ~= "function" or type(getCount) ~= "function" or type(getLink) ~= "function" then return nil end
    local profession = professionByName(Util.SafeCall(getLine))
    if not profession then return nil end
    local count = Util.SafeCall(getCount)
    if type(count) ~= "number" then return nil end
    list[profession] = list[profession] or {}
    for i = 1, count do
        local _, kind = Util.SafeCall(getInfo, i)
        if kind ~= "header" then
            local itemID = Util.ItemIDFromLink(Util.SafeCall(getLink, i))
            if itemID and equippable(itemID) then
                list[profession][itemID] = true
                local link = Util.SafeCall(getRecipe, i)
                local spell = type(link) == "string" and not isSecret(link) and tonumber(link:match("enchant:(%d+)"))
                if spell then learned[spell] = profession end
            end
        end
    end
    return true
end

local function countStored(store)
    local count = 0
    for _, items in pairs(store) do count = count + Util.Count(items) end
    return count
end

local tradePending = false
function Crafts.OnTradeSkill()
    if tradePending then return end
    tradePending = true
    C_Timer.After(1, function()
        tradePending = false
        ns.Guard(function()
            local store, learned = tradeStore(), {}
            local before = countStored(store)
            if not scanModern(store, learned) then scanClassic(store, learned) end
            if countStored(store) ~= before then ns.RebuildIndex() end
            local known, changed = knownStore(), false
            for spell, profession in pairs(known and learned or {}) do
                if (known[spell] or false) ~= profession then known[spell], changed = profession or nil, true end
            end
            if changed then
                ns.InvalidateCharacters()
                ns.FireChange("professions")
            end
        end)
    end)
end

function Crafts.Entries()
    local list = {}
    if Crafts.Enabled() then
        for _, entry in ipairs(atlasEntries) do
            entry.provider = "atlasloot"
            list[#list + 1] = entry
        end
    end
    -- overlaps are settled in Index.Build
    for profession, items in pairs(tradeStore()) do
        for itemID, spell in pairs(Crafts.BY_ID[profession] and items or {}) do
            list[#list + 1] = {
                id = itemID,
                kind = "craft",
                provider = "tradeskill",
                profession = profession,
                spell = type(spell) == "number" and spell or nil,
            }
        end
    end
    local names = {}
    for _, entry in ipairs(list) do
        local profession = entry.profession
        if type(profession) == "number" then
            names[profession] = names[profession] or Crafts.Name(profession)
            entry.professionName = names[profession]
        end
    end
    return list
end

-- {[skill line] = rank}, nil when the client can't say

function Crafts.LearnedProfessions()
    local learned, known = {}, false
    if C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
        for _, profession in ipairs(Crafts.PROFESSIONS) do
            local info = Util.SafeCall(C_SkillInfo.GetSkillLineInfoByID, profession.id)
            if type(info) == "table" then
                known = true
                local rank = info.skillLineRank or info.rank
                if type(rank) == "number" and not isSecret(rank) and rank > 0 then learned[profession.id] = rank end
            end
        end
        -- it answers nil for a profession not learned. Forever has no GetNumSkillLines global, so with none learned
        -- only its own count tells "none" from "skills not loaded yet"
        if not known and C_SkillInfo.GetNumSkillLines then
            local lines = Util.SafeCall(C_SkillInfo.GetNumSkillLines)
            if type(lines) == "number" and not isSecret(lines) and lines > 0 then known = true end
        end
    end
    local count, getLine = rawget(_G, "GetNumSkillLines"), rawget(_G, "GetSkillLineInfo")
    if not known and type(count) == "function" and type(getLine) == "function" then
        local lines = Util.SafeCall(count)
        if type(lines) == "number" then
            known = true
            for i = 1, lines do
                local lineOk, name, isHeader, _, rank = pcall(getLine, i)
                local id = lineOk and not isHeader and professionByName(name)
                if id then learned[id] = type(rank) == "number" and rank or 1 end
            end
        end
    end
    return known and learned or nil
end

function Crafts.Init()
    if not (Crafts.Installed() and Crafts.Enabled()) then
        status.state = "off"
        return
    end
    status.state = "waiting"
    C_Timer.After(LOAD_DELAY, function() ns.AtlasLoot.LoadModule(CRAFTING_MODULE, read) end)
end

Crafts.SetEnabled = ns.AtlasLoot.SetEnabled
ns.AtlasLoot.AddReader(Crafts)
