-- the index and the filter context live in Core/State.lua
local ADDON_NAME, ns = ...
local L = LibStub("AceLocale-3.0"):GetLocale("ForeverLootFinder")

local addon = LibStub("AceAddon-3.0"):NewAddon(ADDON_NAME, "AceConsole-3.0")
ns.addon = addon
ns.L = L
ns.TITLE = "Forever LootFinder"

local ICON = 134344
local isSecret = ns.Util.IsSecret

local defaults = {
    profile = {
        minimap = {hide = false, showInCompartment = true},
        window = {width = 1040, height = 640},
        showUnknown = true, -- not loaded yet
        showMissing = false, -- the server doesn't know them. favourites show anyway
        randomPass = true, -- random-bonus items pass stat filters
        badges = {
            rare = true,
            trash = true,
            shared = true,
            quest = true,
            craft = true,
            probable = true,
            random = true,
            faction = true,
            notInGame = true,
            owned = true,
            boe = true,
            unique = true,
            set = true,
            vendor = true,
            creature = true,
            unlearned = true,
        },
        stars = true,
        -- allItems: every tooltip, not only FLF's windows. auction off by default, Auctionator has its own line
        -- scores unset: on with Pawn (Tooltip.ScoresOn)
        tooltip = {
            allItems = false,
            favourite = true,
            otherChars = false,
            auction = false,
            scoresWithPawn = true,
            withPartner = true,
            pairAlways = true,
        },
        -- fromPawn: Pawn's own numbers for its scales instead of FLF's
        scores = {fromPawn = false},
        dungeonTab = {hideEmpty = false},
        -- each card tab's groups ("none", "slot" or its own), one card for all (combine), rows instead of icons
        cardView = {
            dungeon = {group = "none", combine = false, list = false},
            raids = {group = "boss", combine = false, list = false},
            quests = {group = "quest", combine = false, list = false},
            crafts = {group = "none", combine = false, list = false},
            reputation = {group = "standing", combine = false, list = false},
            pvp = {group = "standing", combine = false, list = false},
            events = {group = "none", combine = false, list = false},
        },
        -- the card tabs' icons, a corner's marks as "quest,chance": see UI/Marks.lua
        iconCorners = {TOPLEFT = "upgrade", TOPRIGHT = "star", BOTTOMLEFT = "quest,learned", BOTTOMRIGHT = "chance"},
        -- textSize 0: the game's size, grown with the icon
        icons = {fadeLoading = true, fadeFiltered = true, levelRed = true, qualityBorder = true, size = 32, textSize = 0},
        -- what the logged-in character wears or carries, on every tab
        ownedTint = {
            equipped = true,
            owned = true,
            equippedColor = {r = 0.25, g = 0.9, b = 0.35},
            ownedColor = {r = 0.3, g = 0.6, b = 1},
        },
        favourites = {defaultTier = "MUST"},
        reminder = {mode = "window"}, -- off, chat or window
        dropAlert = {toast = true, chat = true, sound = true},
        fdj = true,
        syndicator = true,
        questie = true,
        questieKinds = {quests = true, vendors = true, drops = true},
        waypoints = "auto", -- auto (TomTom, else the map pin), tomtom or pin
        atlasloot = true,
        att = true,
        skillup = true,
        foreverdb = true,
        -- the Addons tab's boxes per addon, see ns.SOURCE_SWITCHES
        sourceKinds = {
            fdj = {loot = true, quests = true, pvp = true},
            atlasloot = {
                loot = true,
                quests = true,
                vendors = true,
                world = true,
                crafts = true,
                reputation = true,
                pvp = true,
                events = true,
            },
            att = {
                loot = true,
                quests = true,
                vendors = true,
                drops = true,
                world = true,
                crafts = true,
                reputation = true,
                pvp = true,
                events = true,
            },
            foreverdb = {
                quests = true,
                vendors = true,
                drops = true,
                world = true,
                containers = true,
                crafts = true,
                reputation = true,
                chances = true,
            },
        },
        visited = true,
        auctionator = true,
        -- a column with no data hides whatever the choice
        columns = {upgrade = true, pawn = true, weapon = true, chance = true, source = true, price = false},
        -- off: every favourite shows, only the search box narrows them
        favouritesTab = {useFilters = false, group = "place", list = false},
        tabs = {dungeon = true, raids = true, quests = true, crafts = true, reputation = true, pvp = true, events = true},
        craftTab = {learnedFirst = true},
        -- priority = {drops = "fdj>atlasloot", ...}, see Core/State.lua
    },
    char = {
        filters = ns.Filter.Defaults(),
        sort = {stat = "SPELLDMG"},
        pawnScale = nil,
        target = {}, -- creature, areas = {[area] = true}, time: picked beside the scale
        hidden = {}, -- [item key] = true
        skipPairs = {}, -- [scale] = {[itemID] = true}: never a partner on that scale
        skipWeights = {}, -- [scale] = its weights text, to find it again after a rename
        scalesSeen = {}, -- [name] = hash of its weights, at the last look
        bank = {items = {}, links = {}, seen = false}, -- links: copies with a random bonus
        reminder = {}, -- the instance it last showed for
        fdjHint = false,
    },
    global = {
        -- ["Name-Realm"] = {name, realm, class, classID, race, raceID, level, faction, professions, specs, recipes,
        -- pvpRank, standings}. recipes: [spell] = profession, the learned gear recipes
        characters = {},
        favourites = {}, -- ["Name-Realm"] = {[itemID] = "BIS" or "BIS,c3"}: its tiers, in tier order
        -- ["Name-Realm"] = {{key = "c3", label = name, color = {r, g, b}}}, a character's own tiers
        favouriteTiers = {},
        favouriteTierNext = 1,
        favouriteIcons = {}, -- [BIS, MUST or NICE] = file ID or path; own tiers keep theirs with them
        favouriteNames = {}, -- [BIS, MUST or NICE] = the name given to it
        favouriteOrder = {}, -- ["Name-Realm"] = tier keys as the character ordered them
        favouriteQuiet = {}, -- ["Name-Realm"] = {[itemID] = true}: no reminder or drop alert
        tradeSkills = {}, -- [skill line] = {[itemID] = spell or true}, from profession windows
        vendors = {}, -- [npcID] = {name, faction, map, x, y, items = {[itemID] = true}}, from merchant windows
    },
}
ns.DEFAULTS = defaults

-- MIGRATIONS[scope][n] upgrades from version n - 1
local SCHEMA = {profile = 6, char = 3, global = 1}
local MIGRATIONS = {
    profile = {
        [1] = function() end,
        -- AceDB saves only changes and the old switch defaulted to on, so a saved value can only mean "off"
        [2] = function(profile) if type(profile.tooltip) == "table" then profile.tooltip.source = nil end end,
        -- the drop chance switch became a corner of the icons: off takes it out of its corner
        [3] = function(profile)
            if profile.cardChance == false then
                local corners = ns.Marks.Corners(profile)
                for _, corner in ipairs(ns.Marks.CORNERS) do
                    for i = #corners[corner], 1, -1 do
                        if corners[corner][i] == "chance" then table.remove(corners[corner], i) end
                    end
                end
                ns.Marks.Save(profile, corners)
            end
            profile.cardChance = nil
        end,
        -- a new mark: corners set up before it get it after the quest mark
        [4] = function(profile)
            local corners = ns.Marks.Corners(profile)
            for _, corner in ipairs(ns.Marks.CORNERS) do
                for _, key in ipairs(corners[corner]) do if key == "learned" then return end end
            end
            table.insert(corners.BOTTOMLEFT, "learned")
            ns.Marks.Save(profile, corners)
        end,
        -- the learned mark replaced the unlearned one as the default
        [5] = function(profile)
            if type(profile.iconCorners) == "table" and profile.iconCorners.BOTTOMLEFT == "quest,unlearned" then
                profile.iconCorners.BOTTOMLEFT = "quest,learned"
            end
        end,
        -- the "Group by boss/quest/skill" boxes became each card tab's group choice
        [6] = function(profile)
            local function pick(tab, group)
                profile.cardView = profile.cardView or {}
                profile.cardView[tab] = profile.cardView[tab] or {}
                profile.cardView[tab].group = group
            end
            if type(profile.dungeonTab) == "table" then
                if profile.dungeonTab.byBoss == true then pick("dungeon", "boss") end
                profile.dungeonTab.byBoss = nil
            end
            if type(profile.questTab) == "table" and profile.questTab.byQuest == false then pick("quests", "none") end
            profile.questTab = nil
            if type(profile.craftTab) == "table" then
                if profile.craftTab.bySkill == true then pick("crafts", "skill") end
                profile.craftTab.bySkill = nil
            end
        end,
    },
    char = {
        [1] = function() end,
        -- one area became a set of them: a place can be several kinds at once
        [2] = function(char)
            local target = char.target
            if type(target) == "table" and type(target.area) == "string" then target.areas = {[target.area] = true} end
            if type(target) == "table" then target.area = nil end
        end,
        -- the paired areas became one each
        [3] = function(char)
            local areas = type(char.target) == "table" and char.target.areas
            if type(areas) ~= "table" then return end
            for old, new in pairs({GRASSLAND = "FOREST", MARSH = "SWAMP", UNDERGROUND = "CAVERNOUS"}) do
                if areas[old] then areas[new], areas[old] = true, nil end
            end
        end,
    },
    global = {[1] = function() end},
}
ns.SCHEMA_VERSION = SCHEMA.profile
ns.MIGRATIONS = MIGRATIONS

function addon:Migrate(scope)
    local data = self.db[scope]
    local version = type(data.schemaVersion) == "number" and data.schemaVersion or 0
    for target = version + 1, SCHEMA[scope] do
        local migrate = MIGRATIONS[scope][target]
        if migrate then migrate(data, self.db) end
    end
    data.schemaVersion = SCHEMA[scope]
end

-- skill lines we don't know can't show anywhere
local function pruneTradeSkills(global)
    for id, items in pairs(global.tradeSkills) do
        if not ns.Crafts.BY_ID[id] or type(items) ~= "table" then global.tradeSkills[id] = nil end
    end
end

function addon:Print(...) print("|cff66ccff" .. ns.TITLE .. "|r:", ...) end
function ns.Print(...) addon:Print(...) end

-- the game's error handler gets every error; the last few stay for /flf dump all
local MAX_ERRORS = 10
local errors = {} -- oldest first

function ns.ReportError(err, stack)
    local message = tostring(err)
    local known = false
    for _, entry in ipairs(errors) do
        if entry.message == message then
            entry.count = entry.count + 1
            known = true
            break
        end
    end
    if not known then
        errors[#errors + 1] = {message = message, stack = stack, count = 1}
        if #errors > MAX_ERRORS then table.remove(errors, 1) end
    end
    local handler = geterrorhandler and geterrorhandler()
    if handler then handler(err) end
end

function ns.Errors() return errors end

-- the handler runs before unwinding, so the stack is still there for us and BugGrabber
local function onError(err)
    ns.ReportError(err, debugstack and debugstack(2) or nil)
    return err
end

-- closure because 5.1's xpcall drops extra arguments
function ns.Guard(fn, ...)
    local count = select("#", ...)
    if count == 0 then return (xpcall(fn, onError)) end
    local args = {...}
    return (xpcall(function() return fn(unpack(args, 1, count)) end, onError))
end

-- redraws wait until combat ends
local changeListeners = {}
function ns.OnChange(fn) changeListeners[#changeListeners + 1] = fn end

local pendingKinds = {}
local changeQueued = false
local function flushChanges()
    changeQueued = false
    if ns.inCombat then return end
    local kinds = pendingKinds
    pendingKinds = {}
    for _, fn in ipairs(changeListeners) do ns.Guard(fn, kinds) end
end

function ns.FireChange(kind)
    pendingKinds[kind or "data"] = true
    if changeQueued or ns.inCombat then return end
    changeQueued = true
    C_Timer.After(0, flushChanges)
end

local function sameRanks(a, b)
    if a == nil or b == nil then return a == b end
    for id, rank in pairs(a) do if b[id] ~= rank then return false end end
    for id in pairs(b) do if a[id] == nil then return false end end
    return true
end

-- standing 1 Hated .. 8 Exalted, by faction ID and by name (a tooltip names it). complete: no collapsed header hid a
-- faction, so one missing was never met. nil when the client can't say
local function readStandings()
    local get = ns.Util.SafeCall
    local rep = rawget(_G, "C_Reputation")
    local count, at
    if type(rep) == "table" and rep.GetNumFactions and rep.GetFactionDataByIndex then
        count = get(rep.GetNumFactions)
        at = function(i)
            local d = get(rep.GetFactionDataByIndex, i)
            if type(d) ~= "table" then return nil end
            return d.name, d.reaction, d.isHeader, d.isCollapsed, d.factionID, d.isHeaderWithRep
        end
    else
        local num, info = rawget(_G, "GetNumFactions"), rawget(_G, "GetFactionInfo")
        if type(num) ~= "function" or type(info) ~= "function" then return nil end
        count = get(num)
        at = function(i)
            local name, _, standing, _, _, _, _, _, isHeader, isCollapsed, hasRep, _, _, factionID = get(info, i)
            return name, standing, isHeader, isCollapsed, factionID, hasRep
        end
    end
    if type(count) ~= "number" or isSecret(count) or count == 0 then return nil end
    local out = {byID = {}, byName = {}, complete = true}
    for i = 1, count do
        local name, standing, isHeader, isCollapsed, factionID, hasRep = at(i)
        if isHeader and isCollapsed then out.complete = false end
        if type(standing) == "number" and not isSecret(standing) and (not isHeader or hasRep) then
            if type(factionID) == "number" and not isSecret(factionID) then out.byID[factionID] = standing end
            if type(name) == "string" and not isSecret(name) then out.byName[name] = standing end
        end
    end
    return out
end

-- vendors sell by the current rank (patch 1.7), but Forever has no UnitPVPRank: the highest ever reached is the
-- closest. its GetPVPLifetimeStats gives kills and that rank, older clients kills, dishonorable kills and the rank
local function readPvpRank()
    local current = rawget(_G, "UnitPVPRank")
    local rank = type(current) == "function" and ns.Util.SafeCall(current, "player")
    if type(rank) ~= "number" or isSecret(rank) then
        local lifetime = rawget(_G, "GetPVPLifetimeStats")
        if type(lifetime) == "function" then
            local _, second, third = ns.Util.SafeCall(lifetime)
            rank = third or second
        end
    end
    return type(rank) == "number" and not isSecret(rank) and rank or nil
end

local function sameStandings(a, b)
    if a == nil or b == nil then return a == b end
    return a.complete == b.complete and sameRanks(a.byID, b.byID) and sameRanks(a.byName, b.byName)
end

-- true when the professions changed; second: the PvP rank or a standing did
local function updateCharacter()
    local key = ns.Favourites.CharKey()
    if not key then return false, false end
    ns.charKey = key
    local _, class, classID = UnitClass("player")
    local _, raceFile, raceID = UnitRace("player")
    local level = UnitLevel("player")
    local faction = UnitFactionGroup("player")
    local name, realm = UnitName("player"), GetRealmName()
    local data = addon.db.global.characters[key] or {}
    local before, standingsBefore, rankBefore, specsBefore = data.professions, data.standings, data.pvpRank, data.specs
    data.name = not isSecret(name) and name or data.name
    data.realm = not isSecret(realm) and realm or data.realm
    if not isSecret(class) and class then data.class = class end
    if not isSecret(classID) and type(classID) == "number" then data.classID = classID end
    -- kept so alts' lists know them too
    local professions = ns.Crafts.LearnedProfessions()
    if professions then data.professions = professions end
    data.specs = ns.Crafts.LearnedSpecs() or data.specs
    if not isSecret(raceFile) and raceFile then data.race = raceFile end
    if not isSecret(raceID) and raceID then data.raceID = raceID end
    if not isSecret(level) and type(level) == "number" and level > 0 then data.level = level end
    if not isSecret(faction) and faction then data.faction = faction end
    data.standings = readStandings() or data.standings
    data.pvpRank = readPvpRank() or data.pvpRank
    addon.db.global.characters[key] = data
    ns.InvalidateCharacters()
    return not (sameRanks(before, data.professions) and sameRanks(specsBefore, data.specs)),
           rankBefore ~= data.pvpRank or not sameStandings(standingsBefore, data.standings)
end
ns.UpdateCharacter = updateCharacter

function ns.Filters() return addon.db.char.filters end

function ns.ResetFilters()
    local filters = addon.db.char.filters
    local keep = {}
    for key in pairs(ns.Filter.KEPT_ON_RESET) do keep[key] = filters[key] end
    for key in pairs(filters) do filters[key] = nil end
    for key, value in pairs(ns.Filter.Defaults()) do filters[key] = value end
    for key, value in pairs(keep) do filters[key] = value end
    ns.FireChange("filters")
end

local started = false

function addon:OnProfileChanged()
    self:Migrate("profile")
    LibStub("LibDBIcon-1.0"):Refresh(ADDON_NAME, self.db.profile.minimap)
    if started then
        for _, provider in ipairs({
            ns.Questie, ns.Crafts, ns.AtlasLootLists, ns.ATT, ns.SkillUp, ns.ForeverDB, ns.Attune, ns.SilverDragon, ns.Visited,
        }) do if provider.Enabled() and provider.State() == "off" then provider.Init() end end
        ns.Owned.ScanSyndicator()
        ns.Auctionator.Hook()
        ns.Auctionator.Invalidate()
        ns.RebuildIndex()
        ns.FireChange("owned")
    end
    if ns.Options then ns.Options:OnProfileChanged() end
    ns.FireChange("profile")
end

function addon:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New("ForeverLootFinderDB", defaults, true)
    ForeverLootFinderCache = ns.Cache.Load(rawget(_G, "ForeverLootFinderCache"))
    self.db.RegisterCallback(self, "OnProfileChanged", "OnProfileChanged")
    self.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
    self.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")
    for scope in pairs(SCHEMA) do self:Migrate(scope) end
    pruneTradeSkills(self.db.global)
    for _, command in ipairs({"flf", "foreverlootfinder"}) do self:RegisterChatCommand(command, "OnSlashCommand") end
    self:SetupMinimapButton()
end

local fdjNoticeShown = false
-- FDJ is optional, so only a broken one gets a message
function ns.FDJMessage()
    if ns.DungeonJournal.Enabled() and ns.DungeonJournal.Status() == "invalid" then
        return L["Can't read DungeonJournal's loot data. Forever LootFinder may need an update."]
    end
    return nil
end

local function onCombat(inCombat)
    ns.inCombat = inCombat
    ns.Items.SetPaused(inCombat)
    ns.Scoring.SetPaused(inCombat)
    if inCombat then
        if ns.Widgets then ns.Widgets.CloseMenu() end
    else
        ns.FlushIndex()
        if next(pendingKinds) ~= nil then ns.FireChange("combat") end
    end
end

local bankOpen = false

-- an off-hand weapon's share of its damage comes from a talent
local function talentsChanged()
    ns.Owned.TalentsChanged()
    ns.FireChange("owned")
end

local function onMerchant() ns.Visited.OnMerchant() end
local function onStanding() if select(2, updateCharacter()) then ns.FireChange("standing") end end

-- a plain frame, so an event this client lacks doesn't break the others
local HANDLERS = {
    PLAYER_REGEN_DISABLED = function() onCombat(true) end,
    PLAYER_REGEN_ENABLED = function() onCombat(false) end,
    PLAYER_LEVEL_UP = function(level)
        updateCharacter()
        if type(level) == "number" and not isSecret(level) and ns.charKey then
            addon.db.global.characters[ns.charKey].level = level
            ns.InvalidateCharacters()
        end
        ns.FireChange("level")
        -- GearQuest's scales change set at talent level and at 60
        if ns.Scoring.CheckScales() then ns.FireChange("pawn") end
    end,
    PLAYER_TALENT_UPDATE = talentsChanged,
    CHARACTER_POINTS_CHANGED = talentsChanged,
    TRAIT_CONFIG_UPDATED = talentsChanged,
    PLAYER_EQUIPMENT_CHANGED = function()
        ns.Owned.Invalidate()
        ns.Scoring.ClearEquipped()
        ns.FireChange("owned")
    end,
    BAG_UPDATE_DELAYED = function()
        ns.Owned.ScanBags()
        if bankOpen then ns.Owned.ScanBank() end
        ns.FireChange("owned")
    end,
    BANKFRAME_OPENED = function()
        bankOpen = true
        ns.Owned.ScanBank()
        ns.FireChange("owned")
    end,
    BANKFRAME_CLOSED = function() bankOpen = false end,
    MERCHANT_SHOW = onMerchant,
    MERCHANT_UPDATE = onMerchant,
    PLAYERBANKSLOTS_CHANGED = function()
        if not bankOpen then return end
        ns.Owned.ScanBank()
        ns.FireChange("owned")
    end,
    -- FDJ loads before FLF as a rule, a late one is still read
    ADDON_LOADED = function(name)
        if name == "ForeverDungeonJournal" then
            ns.AtlasLootLists.Reread()
            ns.RebuildIndex(true)
        end
    end,
    PLAYER_ENTERING_WORLD = function(_, isReload) ns.Reminder.OnEnteringWorld(isReload == true) end,
    LOOT_READY = function() ns.DropAlert.OnLootReady() end,
    START_LOOT_ROLL = function(...) ns.DropAlert.OnLootRoll(...) end,
    CHAT_MSG_LOOT = function(...) ns.DropAlert.OnChatLoot(...) end,
    QUEST_TURNED_IN = function(...)
        ns.Questie.OnQuestTurnedIn(...)
        ns.FireChange("quests")
    end,
    AUCTION_HOUSE_CLOSED = function() ns.Auctionator.Invalidate() end,
    -- fires on every weapon skill-up too
    SKILL_LINES_CHANGED = function()
        if updateCharacter() then ns.FireChange("professions") end
        ns.RefreshRecipes()
    end,
    UPDATE_FACTION = onStanding,
    PLAYER_PVP_RANK_CHANGED = onStanding,
    -- an index still missing an addon's items would prune them
    PLAYER_LOGOUT = function()
        local settled = ns.IndexSettled() and not ns.ProvidersBusy()
        ns.Cache.Prune(settled and ns.Items.Tracked() or nil, ns.Scoring.IsReady() and ns.Scoring.Exists or nil)
    end,
}
local function onTradeSkill() ns.Crafts.OnTradeSkill() end
for _, event in ipairs({"TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_UPDATE"}) do HANDLERS[event] = onTradeSkill end
-- a specialisation is a spell. the second is the newer client's name
for _, event in ipairs({"LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE"}) do HANDLERS[event] = HANDLERS.SKILL_LINES_CHANGED end
HANDLERS.NEW_RECIPE_LEARNED = function() ns.RefreshRecipes() end

local function onEvent(_, event, ...)
    local handler = HANDLERS[event]
    if handler then handler(...) end
end

function addon:OnEnable()
    started = true
    updateCharacter()
    ns.Items.Init()
    ns.Scoring.Init()
    ns.Owned.Scan()
    ns.Owned.HookSyndicator()
    ns.Questie.Init()
    ns.Attune.Init()
    ns.SilverDragon.Init()
    ns.Crafts.Init()
    ns.AtlasLootLists.Init()
    ns.ATT.Init()
    ns.SkillUp.Init()
    ns.ForeverDB.Init()
    ns.Visited.Init()
    ns.Auctionator.Init()
    ns.Holidays.Init()
    ns.Tooltip.Enable()
    local frame = CreateFrame("Frame")
    for event in pairs(HANDLERS) do ns.Util.SafeCall(frame.RegisterEvent, frame, event) end
    frame:SetScript("OnEvent", function(...) ns.Guard(onEvent, ...) end)
    ns.Items.OnChange(function() ns.FireChange("items") end)
    ns.Scoring.OnChange(function() ns.FireChange("pawnValues") end)

    local message = ns.FDJMessage()
    if message and not fdjNoticeShown then
        fdjNoticeShown = true
        self:Print(message)
    elseif not message and not self.db.char.fdjHint and ns.Favourites.HasFDJList() then
        self.db.char.fdjHint = true
        self:Print(L["Copy your Dungeon Journal favourites: Favourites tab, \"Import FDJ favourites\"."])
    end
end

local function printHelp()
    local function line(usage, text) print("  |cffffd100/flf " .. usage .. "|r - " .. text) end
    addon:Print(L["Commands (also /foreverlootfinder):"])
    print("  |cffffd100/flf|r - " .. L["open the window"])
    line("config", L["open the settings"])
    line("reset", L["move the windows back to the centre"])
    line("fav <item>", L["add an item (link or ID) to favourites"])
    line("refresh", L["reread the Dungeon Journal, rebuild the lists"])
    line("dump stats", L["all item stats from the client"])
    line("dump fdj", L["Dungeon Journal data"])
    line("dump questie", L["Questie data"])
    line("dump crafts", L["AtlasLoot and profession data"])
    line("dump items", L["items not loaded, and why"])
    line("dump pawn", L["the selected slot's items with no Pawn value, and why"])
    line("dump scores", L["every item: FLF's score beside Pawn's, and the bonus lines read"])
    line("dump bis", L["AtlasLoot's BiS items: stats, equip lines, FLF's score beside Pawn's"])
    line("dump status", L["each addon's state and memory"])
    line("dump sets", L["sets with a version per role: each piece's stats and role"])
    line("dump all", L["all dumps but stats"])
end

function addon:OnSlashCommand(input)
    local command, nextPos = self:GetArgs(input, 1)
    command = command and command:lower()
    local rest = strtrim(input:sub(nextPos or #input + 1))
    if not command then
        ns.MainWindow.Toggle()
    elseif command == "help" then
        printHelp()
    elseif command == "config" or command == "options" then
        ns.Options:Toggle()
    elseif command == "reset" then
        ns.MainWindow.ResetPosition()
        ns.Options:ResetPosition()
    elseif command == "refresh" then
        ns.RebuildIndex(true)
    elseif command == "fav" then
        local id = ns.Util.ItemIDFromLink(rest) or tonumber(rest:match("^(%d+)$"))
        local idx = ns.GetIndex()
        if not id then
            self:Print(L["Usage: /flf fav <item link or ID>"])
        elseif not ns.Favourites.CanAdd(id) then
            self:Print(L["That item can't be worn."])
        else
            local tier = ns.Favourites.DefaultTier()
            ns.Favourites.SetTier(id, tier, true)
            self:Print(format(L["Added to favourites (%s)."], ns.Favourites.TierLabel(tier)))
            if not (idx and idx.byKey[id]) then
                self:Print(L["No addon lists where it's from, so it shows only under Favourites."])
            end
        end
    elseif command == "dump" then
        ns.Dump.Start(rest:lower())
    else
        self:Print(format(L["Unknown command \"%s\"."], command))
        printHelp()
    end
end

function addon:SetupMinimapButton()
    local launcher = LibStub("LibDataBroker-1.1"):NewDataObject(ADDON_NAME, {
        type = "launcher",
        text = ns.TITLE,
        icon = ICON,
        OnClick = function(_, button)
            if button == "RightButton" then
                ns.Options:Toggle()
            else
                ns.MainWindow.Toggle()
            end
        end,
        OnTooltipShow = function(tooltip)
            tooltip:AddLine(ns.TITLE)
            tooltip:AddLine(L["Click: loot list"], 1, 1, 1)
            tooltip:AddLine(L["Right-click: settings"], 1, 1, 1)
        end,
    })
    LibStub("LibDBIcon-1.0"):Register(ADDON_NAME, launcher, self.db.profile.minimap)
end

function addon:SetMinimapButtonShown(shown)
    self.db.profile.minimap.hide = not shown
    local icon = LibStub("LibDBIcon-1.0")
    if shown then
        icon:Show(ADDON_NAME)
    else
        icon:Hide(ADDON_NAME)
    end
end

-- read by Bindings.xml
BINDING_HEADER_FOREVERLOOTFINDER = ns.TITLE
BINDING_NAME_FOREVERLOOTFINDER_TOGGLE = L["Toggle the loot list"]
function ForeverLootFinder_Toggle() ns.Guard(ns.MainWindow.Toggle) end
