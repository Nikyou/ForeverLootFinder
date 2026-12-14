-- the index is built on first use, then once per burst of changes, never in combat
local _, ns = ...
local Util = ns.Util

-- FDJ learns item IDs while you play
local FDJ_REREAD = 300

local index
local dirty = false
local pending = false -- a "data" change is owed once the new index is in
local scheduled = false
local sourceData, sourceReadAt, sourceForced
ns.indexStats = {builds = 0, ms = 0, lastMs = 0, fdjReads = 0, fdjMs = 0}

-- without FDJ (or with it off) an empty table, a new one each time that changes, Questie.Areas caches by it
function ns.SourceData(force)
    if not ns.DungeonJournal.Active() then
        if not (sourceData and sourceData.empty) then sourceData = ns.DungeonJournal.Empty() end
        return sourceData
    end
    if force or sourceForced or not sourceData or sourceData.empty or GetTime() - sourceReadAt > FDJ_REREAD then
        sourceForced = false
        local started = Util.Clock()
        sourceData = ns.DungeonJournal.Read()
        sourceReadAt = GetTime()
        local stats = ns.indexStats
        stats.fdjReads, stats.fdjMs = stats.fdjReads + 1, Util.Clock() - started
    end
    return sourceData
end

-- the Addons tab's boxes for each addon, Index.SWITCH_KINDS keys. QuestieDB's are its own (Questie.KindEnabled), and
-- forever-db's "chances" is whether its drop chances are used
ns.SOURCE_SWITCHES = {
    fdj = {"loot", "quests", "pvp"},
    atlasloot = {"loot", "quests", "vendors", "world", "crafts", "reputation", "pvp", "events"},
    att = {"loot", "quests", "vendors", "drops", "world", "crafts", "reputation", "pvp", "events"},
    foreverdb = {"quests", "vendors", "drops", "world", "containers", "crafts", "reputation", "chances"},
}

-- not written back, so an untouched profile follows a new default
function ns.SourceSwitch(provider, key)
    if provider == "questie" then return ns.Questie.KindEnabled(key) end
    local saved = ns.addon.db.profile.sourceKinds
    local switches = type(saved) == "table" and saved[provider]
    return not (type(switches) == "table" and switches[key] == false)
end

function ns.SetSourceSwitch(provider, key, value)
    if provider == "questie" then return ns.Questie.SetKindEnabled(key, value) end
    local profile = ns.addon.db.profile
    profile.sourceKinds = profile.sourceKinds or {}
    profile.sourceKinds[provider] = profile.sourceKinds[provider] or {}
    profile.sourceKinds[provider][key] = value and true or false
    ns.RebuildIndex()
end

-- the addons behind each filter and the chance column, with the Addons tab box for it
local GIVERS = {
    dungeon = {{"fdj", "loot"}, {"att", "loot"}, {"atlasloot", "loot"}},
    raid = {{"fdj", "loot"}, {"atlasloot", "loot"}, {"att", "loot"}},
    shared = {{"fdj", "loot"}},
    probable = {{"fdj", "loot"}},
    quest = {{"fdj", "quests"}, {"att", "quests"}, {"atlasloot", "quests"}},
    craft = {{"atlasloot", "crafts"}, {"foreverdb", "crafts"}, {"att", "crafts"}, {"skillup"}},
    zoneQuest = {{"questie", "quests"}, {"att", "quests"}, {"foreverdb", "quests"}, {"attune"}},
    vendor = {{"questie", "vendors"}, {"att", "vendors"}, {"foreverdb", "vendors"}, {"atlasloot", "vendors"}, {"visited"}},
    npcDrop = {{"questie", "drops"}, {"att", "drops"}, {"foreverdb", "drops"}, {"silverdragon"}},
    world = {{"atlasloot", "world"}, {"att", "world"}, {"foreverdb", "world"}, {"questie", "drops"}},
    container = {{"foreverdb", "containers"}},
    event = {{"atlasloot", "events"}, {"att", "events"}, {"questie", "quests"}},
    chance = {{"atlasloot"}, {"foreverdb", "chances"}},
}
local GIVER_MODULES = {
    questie = "Questie",
    att = "ATT",
    foreverdb = "ForeverDB",
    atlasloot = "AtlasLootLists",
    fdj = "DungeonJournal",
    skillup = "SkillUp",
    attune = "Attune",
    silverdragon = "SilverDragon",
    visited = "Visited",
}
local GIVER_NAMES = {
    questie = "QuestieDB",
    att = "ALL THE THINGS",
    foreverdb = "forever-db",
    atlasloot = "AtlasLoot Classic",
    fdj = "DungeonJournal",
    skillup = "SkillUp Forever",
    attune = "Attune",
    silverdragon = "SilverDragon",
}

-- on while an addon gives it with its box ticked. why: the addons that could, "off in Settings" when one is off
function ns.Givers(kind)
    local on, off, needs = false, false, {}
    for _, giver in ipairs(GIVERS[kind] or {}) do
        local provider, box = giver[1], giver[2]
        local reader = ns[GIVER_MODULES[provider]]
        needs[#needs + 1] = GIVER_NAMES[provider]
        -- visited vendors count once there are some
        if reader.Installed() and not (provider == "visited" and reader.Stats().vendors == 0) then
            if reader.Enabled() and (not box or ns.SourceSwitch(provider, box)) then
                on = true
            else
                off = true
            end
        end
    end
    return on, {needs = needs, reason = not on and off and ns.L["Off in Settings, Addons tab."] or nil}
end

-- ATT's Never Implemented list, else the QuestieDB lines forever-db left out for it. a vendor seen selling it stays
local function neverImplemented(id, provider)
    if provider == "visited" then return false end
    local listed = ns.ATT.NeverImplemented(id)
    if listed ~= nil then return listed end
    return provider == "questie" and ns.ForeverDB.LeftOut(id) == true
end

local function instantSlot(id)
    local itemID, _, _, equipLoc, _, classID, subclassID = Util.SafeCall(C_Item.GetItemInfoInstant, id)
    if not itemID then return nil end
    return ns.Index.SlotFromEquipLoc(equipLoc), ns.Index.TypeFromClass(classID, subclassID, equipLoc)
end

-- a raid token's pieces: FDJ's own tables, else AtlasLoot's token list
function ns.TokenPieces(id) return ns.DungeonJournal.TokenPieces(id) or ns.AtlasLoot.TokenPieces(id) end

local function switchesOff()
    local use = {
        off = {},
        noChance = {foreverdb = not ns.SourceSwitch("foreverdb", "chances") or nil},
        unobtainable = neverImplemented,
        instant = instantSlot,
        tokens = ns.TokenPieces,
    }
    for provider, keys in pairs(ns.SOURCE_SWITCHES) do
        for _, key in ipairs(keys) do
            if not ns.SourceSwitch(provider, key) then
                use.off[provider] = use.off[provider] or {}
                for _, kind in ipairs(ns.Index.SWITCH_KINDS[key] or {}) do use.off[provider][kind] = true end
            end
        end
    end
    return use
end

-- the logged-in character's learned recipes, read against the crafts the index has
local function readRecipes(built)
    local data = ns.charKey and ns.addon.db.global.characters[ns.charKey]
    if not (built and data) then return end
    local known, changed = ns.Crafts.ReadKnown(built, data.recipes, data.professions)
    if known and (changed or data.recipes == nil) then
        data.recipes = known
        ns.InvalidateCharacters()
        ns.FireChange("professions")
    end
end

-- a recipe just learned may not count as known straight away
function ns.RefreshRecipes() C_Timer.After(1, function() if index then ns.Guard(readRecipes, index) end end) end

local function build()
    local data = ns.SourceData()
    local started = Util.Clock()
    ns.ForeverDB.Prune()
    ns.ForeverDB.ApplySkills()
    ns.SkillUp.ApplySkills()
    index = ns.Index.Build(data, {
        {provider = "questie", entries = ns.Questie.Entries(), areas = ns.Questie.Areas()},
        {provider = "atlasloot", entries = ns.Crafts.Entries()}, ns.AtlasLootLists.Entries(), ns.ATT.Entries(),
        ns.SkillUp.Entries(), ns.ForeverDB.Entries(), {provider = "attune", entries = ns.Attune.Entries()},
        {provider = "silverdragon", entries = ns.SilverDragon.Entries()}, ns.Visited.Entries(),
    }, ns.Priority(), {hidden = ns.Questie.HiddenQuest, holiday = ns.Questie.Holiday}, switchesOff())
    dirty = false
    ns.Sets.Invalidate()
    ns.Items.Track(index)
    local stats = ns.indexStats
    stats.merged, stats.hiddenQuests, stats.raidLines = index.merged, index.hiddenQuests, index.raidLines
    stats.rankLines, stats.switchedOff, stats.neverImplemented = index.rankLines, index.switchedOff, index.neverImplemented
    stats.lastMs = Util.Clock() - started
    stats.builds, stats.ms = stats.builds + 1, stats.ms + stats.lastMs
    readRecipes(index)
    return index
end

-- never nil. in combat the old index serves until it ends
function ns.GetIndex()
    if index and (not dirty or ns.inCombat) then return index end
    return build()
end

-- Attune and SilverDragon read while the index is built, so they never count as busy
function ns.ProvidersBusy()
    for _, provider in ipairs({ns.Questie, ns.Crafts, ns.AtlasLootLists, ns.ATT, ns.SkillUp, ns.ForeverDB}) do
        local state = provider.State()
        if state == "waiting" or state == "scanning" then return true end
    end
    return false
end

-- each build leaves ~30 MB of garbage. while addons are still reading, only what's on screen asks for one
local function flush()
    scheduled = false
    if ns.inCombat or not pending then return end
    pending = false
    if (dirty or not index) and not ns.ProvidersBusy() then ns.Guard(build) end
    ns.FireChange("data")
end

function ns.RebuildIndex(rereadSource)
    dirty, pending = true, true
    if rereadSource then sourceForced = true end
    if scheduled then return end
    scheduled = true
    C_Timer.After(0, flush)
end

function ns.IndexSettled() return index ~= nil and not dirty end

function ns.FlushIndex()
    if pending and not scheduled then
        scheduled = true
        C_Timer.After(0, flush)
    end
end

-- saved as text because AceDB merges saved lists with their defaults entry by entry
function ns.Priority()
    local saved = ns.addon.db.profile.priority or {}
    local out = {}
    for group, order in pairs(ns.Index.DEFAULT_PRIORITY) do
        local list, seen = {}, {}
        local text = type(saved[group]) == "string" and saved[group] or ""
        for name in text:gmatch("[^>%s]+") do
            for _, known in ipairs(order) do
                if known == name and not seen[name] then
                    seen[name] = true
                    list[#list + 1] = name
                end
            end
        end
        for _, name in ipairs(order) do if not seen[name] then list[#list + 1] = name end end
        out[group] = list
    end
    return out
end

function ns.SetPriority(group, list)
    local profile = ns.addon.db.profile
    profile.priority = profile.priority or {}
    profile.priority[group] = table.concat(list, ">")
    ns.RebuildIndex()
end

local function className(classFile, female)
    local list = female and LOCALIZED_CLASS_NAMES_FEMALE or LOCALIZED_CLASS_NAMES_MALE
    return list and list[classFile]
end

local characters = {}
function ns.InvalidateCharacters() wipe(characters) end

-- shared, don't change it
function ns.Character(charKey)
    charKey = charKey or ns.charKey
    local cached = charKey and characters[charKey]
    if cached then return cached end
    local data = ns.addon.db.global.characters[charKey] or {}
    local character = {key = charKey, class = data.class, race = data.race, level = data.level or 1, faction = data.faction}
    character.raceBit = ns.Questie.RaceBit(data.raceID)
    character.factionRaces = data.faction and ns.Questie.FactionRaces(data.faction)
    character.professions, character.specs, character.recipes = data.professions, data.specs, data.recipes
    character.pvpRank, character.standings = data.pvpRank, data.standings
    -- alts saved before classID was kept
    local classID = data.classID
    character.classNames = {className(data.class, false), className(data.class, true)}
    if C_CreatureInfo and C_CreatureInfo.GetClassInfo then
        for id = 1, 12 do
            local info = Util.SafeCall(C_CreatureInfo.GetClassInfo, id)
            if type(info) == "table" and info.classFile == data.class and type(info.className) == "string" then
                character.classNames[#character.classNames + 1] = info.className
                if not classID then classID = type(info.classID) == "number" and info.classID or id end
            end
        end
    end
    character.classID = classID
    character.classBit = ns.Questie.ClassBit(classID)
    character.raceNames = {}
    if data.raceID and C_CreatureInfo then
        local info = Util.SafeCall(C_CreatureInfo.GetRaceInfo, data.raceID)
        if type(info) == "table" and type(info.raceName) == "string" then character.raceNames[1] = info.raceName end
    end
    if charKey == ns.charKey then
        local localized = UnitRace("player")
        if type(localized) == "string" and not Util.IsSecret(localized) then table.insert(character.raceNames, localized) end
    end
    if charKey then characters[charKey] = character end
    return character
end

-- for tooltips, the set panel and the reminder
local doableCtx = setmetatable({}, {__mode = "k"})
local function contextOf(charKey)
    local character = ns.Character(charKey)
    local ctx = doableCtx[character]
    if not ctx then
        ctx = ns.Filter.CharacterContext(character)
        doableCtx[character] = ctx
    end
    return ctx
end

function ns.DoableSources(sources, charKey, hideFaction)
    if hideFaction == nil then hideFaction = ns.Filters().faction ~= false end
    return ns.Filter.Doable(sources, contextOf(charKey), hideFaction)
end

-- where a craft's recipe item comes from: forever-db's (it has drop chances), Questie's, else SkillUp's, with the
-- vendors seen selling it first. only what the character's side, race and class can get
function ns.RecipeSources(craft, charKey)
    local item = craft.recipe or ns.ForeverDB.RecipeItem(craft.spell)
    local found = item and (ns.ForeverDB.RecipeSources(item) or ns.Questie.RecipeSources(item))
    local seen = item and ns.Visited.RecipeVendors(item)
    if seen then
        local vendors = {}
        for _, row in ipairs(seen) do vendors[#vendors + 1] = row end
        for _, row in ipairs(found and found.vendors or {}) do vendors[#vendors + 1] = row end
        found = {
            vendors = vendors,
            quests = found and found.quests or {},
            drops = found and found.drops or {},
            world = found and found.world,
        }
    end
    if not found then return ns.SkillUp.RecipeSources(craft.spell) end
    local ctx = contextOf(charKey)
    local function doable(rows)
        local out = {}
        for _, row in ipairs(rows) do
            if ns.Filter.SourceBlock(row, ctx) == nil and not (row.questID and ns.Questie.HiddenQuest(row.questID)) then
                out[#out + 1] = row
            end
        end
        return out
    end
    -- forever-db knows which vendors have only a few, the other addons' rows name the creature
    local vendors = doable(found.vendors)
    for i, row in ipairs(vendors) do
        local restock = row.restock == nil and row.npcID and ns.ForeverDB.Restock(row.npcID, item)
        if restock then
            local copy = {}
            for key, value in pairs(row) do copy[key] = value end
            copy.restock, vendors[i] = restock, copy
        end
    end
    return {vendors = vendors, quests = doable(found.quests), drops = doable(found.drops), world = found.world}
end

local activeScale, scaleKnown = nil, false
function ns.InvalidateScale() scaleKnown = false end

function ns.ActiveScale()
    local saved = ns.addon.db.char.pawnScale
    if scaleKnown and activeScale == saved then return activeScale end
    if not ns.Scoring.IsReady() then return nil end
    local scale = ns.Scoring.Resolve(saved)
    if scale ~= saved then ns.addon.db.char.pawnScale = scale end
    activeScale, scaleKnown = scale, true
    return scale
end

-- a recipe item's required level, once the client has it
local function recipeLevel(item)
    local level = select(5, Util.SafeCall(C_Item.GetItemInfo, item))
    if level == nil and C_Item.RequestLoadItemDataByID then Util.SafeCall(C_Item.RequestLoadItemDataByID, item) end
    return type(level) == "number" and not Util.IsSecret(level) and level or nil
end

-- whether a pattern binds when picked up ("BOP") or can be traded ("TRADE"), once the client has it
local function recipeBind(item)
    local bindType = select(14, Util.SafeCall(C_Item.GetItemInfo, item))
    if bindType == nil and C_Item.RequestLoadItemDataByID then Util.SafeCall(C_Item.RequestLoadItemDataByID, item) end
    if type(bindType) ~= "number" or Util.IsSecret(bindType) then return nil end
    return (bindType == 1 or bindType == 4) and "BOP" or "TRADE"
end

-- a new one per list pass
function ns.FilterContext(charKey)
    local profile = ns.addon.db.profile
    local character = ns.Character(charKey)
    local idx = ns.GetIndex()
    local scale = ns.ActiveScale()
    local compare = scale and ns.Owned.Comparer(scale, character.class, character.level) or nil
    local function upgradeOf(record, info)
        local result = compare(record, info)
        if result.unique == "equipped" then return -1 end
        -- nothing to weigh: never the same score
        if result.upgradeKnown and result.upgrade == nil then return -1 end
        return result.upgrade
    end
    local ctx = ns.Filter.Context(ns.Filters(), character, {
        showUnknown = profile.showUnknown,
        showMissing = profile.showMissing,
        randomPass = profile.randomPass,
        rollsOf = ns.GearQuest.Rolls,
        rollCatalogue = ns.GearQuest.RollCatalogue,
        owned = ns.Owned.Set(),
        hidden = ns.addon.db.char.hidden,
        dungeonByKey = idx and idx.dungeonByKey or {},
        -- only the logged-in character's quest log is known
        completed = character.key == ns.charKey and ns.Questie.IsCompleted or nil,
        recipeLevel = recipeLevel,
        recipeBind = recipeBind,
        recipeItem = ns.ForeverDB.RecipeItem,
        pawnUpgrade = compare and function(record, info)
            if not info.loaded then return nil end
            -- asking queues it, the row stays greyed till then
            if record.id > 0 and not info.unique and ns.Scoring.Lookup(record.id, scale) == nil then return nil end
            return upgradeOf(record, info)
        end or nil,
        -- the other slots' counts: known values only, the rest asked for behind the shown slot's
        pawnUpgradePeek = compare and function(record, info)
            if not info.loaded then return nil end
            -- unique ones too: the comparer would otherwise ask Pawn ahead of the shown slot
            if record.id > 0 and ns.Scoring.Peek(record.id, scale) == nil then return nil end
            return upgradeOf(record, info)
        end or nil,
        auctionPrice = ns.Auctionator.Active() and function(record, info)
            local price = ns.Auctionator.ForRecord(record, info)
            return price and price.price or nil
        end or nil,
    })
    ctx.ownCharacter = character.key == ns.charKey
    ctx.compare = compare
    return ctx, character
end
