local _, ns = ...
local L = ns.L
local W, Options = ns.Widgets, ns.Options

local controls = {}
local GAP = 10
local CARD = (Options.RIGHT + Options.COLUMN - GAP) / 2

local function profile() return ns.addon.db.profile end

local function good(text) return "|cff40ff40" .. text .. "|r" end
local function muted(text) return "|cff9d9d9d" .. text .. "|r" end

local PROVIDER_NAMES = {
    fdj = "DungeonJournal",
    questie = "Questie",
    atlasloot = "AtlasLoot",
    att = "ATT",
    skillup = "SkillUp",
    foreverdb = "forever-db",
    tradeskill = L["Profession window"],
}

-- each addon first, the rest in the default order. every order of five would be 120 lines
local function orders(list, current)
    local out = {}
    for i, first in ipairs(list) do
        local order = {first}
        for j, name in ipairs(list) do if j ~= i then order[#order + 1] = name end end
        out[#out + 1] = order
    end
    local currentText = table.concat(current, ">")
    for _, order in ipairs(out) do if table.concat(order, ">") == currentText then return out end end
    out[#out + 1] = current
    return out
end

local function orderText(order)
    local names = {}
    for _, name in ipairs(order) do names[#names + 1] = PROVIDER_NAMES[name] or name end
    return table.concat(names, " > ")
end

local GROUPS = {
    {key = "drops", label = L["Dungeon and raid drops"]}, {key = "quests", label = L["Quest rewards"]},
    {key = "crafts", label = L["Crafted items"]},
}

local function priorityDropdown(col, parent, group)
    col.label(group.label)
    local dropdown = W.Dropdown(parent, CARD - 20, function()
        local items = {}
        for _, order in ipairs(orders(ns.Index.DEFAULT_PRIORITY[group.key], ns.Priority()[group.key])) do
            local value = table.concat(order, ">")
            local text = orderText(order)
            if value == table.concat(ns.Index.DEFAULT_PRIORITY[group.key], ">") then
                text = format(L["%s (default)"], text)
            end
            items[#items + 1] = {value = value, text = text}
        end
        return items
    end, function(value)
        local list = {}
        for name in value:gmatch("[^>]+") do list[#list + 1] = name end
        ns.SetPriority(group.key, list)
    end)
    col.place(dropdown, 32)
    return dropdown
end

local SWITCH_LABELS = {
    quests = L["Quest rewards"],
    vendors = L["Vendors"],
    drops = L["Creature drops"],
    world = L["World drops"],
    containers = L["Containers"],
    crafts = L["Crafted items"],
    reputation = L["Reputation"],
    pvp = L["PvP rewards"],
    events = L["World events"],
    chances = L["Drop chances"],
}

local function cardSpecs()
    return {
        {
            key = "fdj",
            name = "DungeonJournal",
            help = L["The main source: Forever's dungeons, bosses, dungeon quests and PvP rewards."],
            set = function(value) ns.DungeonJournal.SetEnabled(value) end,
            switches = ns.SOURCE_SWITCHES.fdj,
        }, {
            key = "questie",
            name = "QuestieDB",
            help = L["Questie's database: quest rewards, vendor goods and creature drops."],
            set = function(value) ns.Questie.SetEnabled(value) end,
            switches = {"quests", "vendors", "drops"},
        }, {
            key = "atlasloot",
            name = "AtlasLoot",
            help = L["Crafts, raid and world boss loot, reputation, PvP and event rewards."],
            set = function(value) ns.AtlasLoot.SetEnabled(value) end,
            switches = ns.SOURCE_SWITCHES.atlasloot,
        }, {
            key = "att",
            name = "ALL THE THINGS",
            help = L["Dungeon loot, quests, vendors, crafts, reputation, PvP and event rewards. Fills what the others miss, and gives recipes their skill level on Forever."],
            set = function(value) ns.ATT.SetEnabled(value) end,
            switches = ns.SOURCE_SWITCHES.att,
        }, {
            key = "foreverdb",
            name = "forever-db",
            help = L["Links every recipe to what it makes, Forever's own included. Creature drops get their chance, mostly Classic's."],
            set = function(value) ns.ForeverDB.SetEnabled(value) end,
            switches = ns.SOURCE_SWITCHES.foreverdb,
        }, {
            key = "skillup",
            name = "SkillUp Forever",
            help = L["Gives recipes the skill they need on Forever. For trainer recipes ALL THE THINGS comes first."],
            set = function(value) ns.SkillUp.SetEnabled(value) end,
        }, {
            key = "attune",
            name = "Attune",
            help = L["Quest rewards from Wowhead's Forever pages. QuestieDB and DungeonJournal come first."],
            set = function(value) ns.Attune.SetEnabled(value) end,
        }, {
            key = "silverdragon",
            name = "SilverDragon",
            help = L["Rares and their loot. DungeonJournal and QuestieDB come first."],
            set = function(value) ns.SilverDragon.SetEnabled(value) end,
        }, {
            key = "visited",
            name = L["Vendors you visit"],
            help = L["Gear and recipes from every vendor your characters open, for the vendors the addons miss."],
            set = function(value) ns.Visited.SetEnabled(value) end,
        }, {
            key = "syndicator",
            name = "Syndicator",
            help = L["Knows your gear, bags, bank and mail across sessions. Without it, the bank counts once opened."],
            set = function(value)
                profile().syndicator = value
                ns.Owned.ScanSyndicator()
                ns.FireChange("owned")
                ns.FireChange("profile") -- the filter panel says what counts as owned
            end,
        }, {
            key = "auctionator",
            name = "Auctionator",
            help = L["Price column, sort, filters and shopping list. Prices are from your scans."],
            set = function(value) ns.Auctionator.SetEnabled(value) end,
        },
    }
end

-- the switch is the addon's name; the status and the help under it may wrap, so cards are restacked after each refresh
local function card(parent, spec)
    local c = W.Group(parent)
    c:SetWidth(CARD)
    c.box = W.CheckBox(c, spec.name, spec.set)
    c.box.Text:SetFontObject("GameFontNormal")
    c.box:SetLabel(spec.name)
    c.box:SetPoint("TOPLEFT", 8, -8)
    c.status = W.Label(c, "")
    c.status:SetWidth(CARD - 46)
    c.kinds = {}
    for _, key in ipairs(spec.switches or {}) do
        local label = SWITCH_LABELS[key]
        if key == "loot" then label = ns.Index.RAIDS_OPEN and L["Dungeon and raid drops"] or L["Dungeon drops"] end
        local box = W.CheckBox(c, label, function(value) ns.SetSourceSwitch(spec.key, key, value) end)
        box.key = key
        c.kinds[#c.kinds + 1] = box
    end
    c.help = W.Help(c, spec.help, CARD - 46)
    function c.layout()
        local y = 34
        c.status:ClearAllPoints()
        c.status:SetPoint("TOPLEFT", 36, -y)
        y = y + math.max(14, c.status:GetStringHeight()) + 6
        -- two a row when every label fits half the card
        local half = (CARD - 40) / 2
        local perRow = 2
        for _, box in ipairs(c.kinds) do if box:GetFullWidth() > half then perRow = 1 end end
        for i, box in ipairs(c.kinds) do
            local column = (i - 1) % perRow
            box:ClearAllPoints()
            box:SetPoint("TOPLEFT", 32 + column * half, -y)
            if column == perRow - 1 or i == #c.kinds then y = y + 24 end
        end
        c.help:ClearAllPoints()
        c.help:SetPoint("TOPLEFT", 36, -y)
        return y + c.help:GetStringHeight() + 12
    end
    return c
end

local function create(parent)
    local grid = {cards = {}, height = 0}
    controls.cards = {}
    for _, spec in ipairs(cardSpecs()) do
        local c = card(parent, spec)
        grid.cards[#grid.cards + 1] = c
        controls.cards[spec.key] = c
    end
    -- two cards a row, a row as tall as its taller card
    function grid.layout()
        local y = 0
        for i = 1, #grid.cards, 2 do
            local row = {grid.cards[i], grid.cards[i + 1]}
            local height = 0
            for _, c in ipairs(row) do height = math.max(height, c.layout()) end
            for n, c in ipairs(row) do
                c:ClearAllPoints()
                c:SetPoint("TOPLEFT", (n - 1) * (CARD + GAP), -y)
                c:SetHeight(height)
            end
            y = y + height + GAP
        end
        grid.height = y
        return y
    end
    -- laid out before the columns under it
    parent.columns = parent.columns or {}
    table.insert(parent.columns, grid)
    local function below() return grid.height + 4 end

    local left = W.Column(parent, 0, CARD)
    left.top = below
    left.title(L["Waypoints"])
    controls.waypoints = W.Dropdown(parent, CARD - 20, function()
        local hasTomTom, hasPin = ns.Waypoints.HasTomTom(), ns.Waypoints.HasPin()
        local function needs(names)
            return function(tooltip)
                tooltip:AddLine(L["Needs one of these addons:"], 1, 1, 1, true)
                for _, name in ipairs(names) do tooltip:AddLine("  " .. name, 0.6, 0.8, 1) end
            end
        end
        return {
            {
                value = "auto",
                text = L["Auto (TomTom, else map pin)"],
                disabled = not (hasTomTom or hasPin),
                tooltip = not (hasTomTom or hasPin) and needs({"TomTom"}) or nil,
            },
            {value = "tomtom", text = "TomTom", disabled = not hasTomTom, tooltip = not hasTomTom and needs({"TomTom"}) or nil},
            {
                value = "pin",
                text = L["Game map pin"],
                disabled = not hasPin,
                tooltip = not hasPin and function(tooltip)
                    tooltip:AddLine(L["This client has no map pins."], 1, 1, 1, true)
                end or nil,
            },
        }
    end, function(value)
        profile().waypoints = value
        ns.Options:RefreshActiveTab()
    end)
    left.place(controls.waypoints, 32)
    controls.waypointStatus = left.label("")
    left.help(L["Right-click an item for a waypoint to its source. Shift-click a dungeon name for its entrance."], 0)

    local right = W.Column(parent, CARD + GAP, CARD)
    right.top = below
    right.title(L["When addons overlap"])
    right.help(L["Same item, same place (dungeon, quest, profession): the first addon's entry wins."], 0)
    controls.priority = {}
    for _, group in ipairs(GROUPS) do controls.priority[group.key] = priorityDropdown(right, parent, group) end
end

local STATE_TEXT = {
    waiting = L["Waiting to load..."],
    scanning = L["Reading..."],
    nodata = L["Loaded, but no data found. See /flf dump questie or crafts."],
}

local function setStatus(key, installed, on, text)
    local c = controls.cards[key]
    c.box:SetChecked(on)
    c.box:SetEnabled(installed)
    c.box.Text:SetTextColor(unpack(installed and ns.Style.ACCENT or ns.Style.MUTED))
    c:SetAlpha(installed and 1 or 0.7)
    if not installed then
        c.status:SetText(muted(L["Not installed."]))
    elseif not on then
        c.status:SetText(muted(L["Off"]))
    else
        c.status:SetText(text)
    end
    local usable = installed and on
    for _, box in ipairs(c.kinds) do
        box:SetChecked(ns.SourceSwitch(key, box.key))
        box:SetEnabled(usable)
        box.Text:SetTextColor(unpack(usable and ns.Style.TEXT or ns.Style.MUTED))
    end
end

local function refresh()
    local p = profile()
    local fdjText = good(format(L["In use: %d dungeons."], #ns.SourceData().dungeons))
    if ns.DungeonJournal.Status() == "invalid" then fdjText = ns.FDJMessage() or "" end
    setStatus("fdj", ns.DungeonJournal.Installed(), p.fdj ~= false, fdjText)
    setStatus("syndicator", type(rawget(_G, "Syndicator")) == "table", p.syndicator ~= false,
              ns.Owned.HasSyndicator() and good(L["In use."]) or STATE_TEXT.waiting)
    local questState = ns.Questie.State()
    local qs = ns.Questie.Stats()
    local questText = questState == "done"
                        and good(format(L["%d quest rewards, %d vendor, %d creature sources."], qs.rewards, qs.vendors, qs.drops))
                        or STATE_TEXT[questState] or ""
    setStatus("questie", ns.Questie.Installed(), p.questie ~= false, questText)
    controls.waypoints:SetValue(ns.Waypoints.Setting(), true)
    local method = ns.Waypoints.Method()
    controls.waypointStatus:SetText(method == "tomtom" and good(L["In use: TomTom."]) or method == "pin"
                                      and good(L["In use: the game's map pin."]) or muted(L["Not available: install TomTom."]))
    local craftState, lootState = ns.Crafts.State(), ns.AtlasLootLists.State()
    local atlasText
    if craftState == "done" or lootState == "done" then
        atlasText = good(format(L["%d crafted, %d other items."], ns.Crafts.Stats().equippable, ns.AtlasLootLists.Stats().items))
    else
        atlasText = STATE_TEXT[lootState] or STATE_TEXT[craftState] or ""
    end
    setStatus("atlasloot", ns.Crafts.Installed(), p.atlasloot ~= false, atlasText)
    local att = ns.ATT.Stats()
    setStatus("att", ns.ATT.Installed(), p.att ~= false, ns.ATT.State() == "done"
                and good(format(L["%d sources, %d places."], att.items, att.places)) or STATE_TEXT[ns.ATT.State()] or "")
    local skillup = ns.SkillUp.Stats()
    setStatus("skillup", ns.SkillUp.Installed(), p.skillup ~= false,
              ns.SkillUp.State() == "done" and good(format(L["%d crafts, %d recipe skills."], skillup.items, skillup.skills))
                or STATE_TEXT[ns.SkillUp.State()] or "")
    local fdb = ns.ForeverDB.Stats()
    setStatus("foreverdb", ns.ForeverDB.Installed(), p.foreverdb ~= false, ns.ForeverDB.State() == "done"
                and good(
                  format(L["%d crafts, %d quest rewards, %d vendor and %d creature sources."], fdb.crafts, fdb.quests,
                         fdb.vendors, fdb.drops)) or STATE_TEXT[ns.ForeverDB.State()] or "")
    local attune = ns.Attune.Stats()
    setStatus("attune", ns.Attune.Installed(), p.attune ~= false,
              ns.Attune.State() == "done" and good(format(L["%d quests, %d rewards."], attune.quests, attune.rewards))
                or STATE_TEXT[ns.Attune.State()] or "")
    local rares = ns.SilverDragon.Stats()
    setStatus("silverdragon", ns.SilverDragon.Installed(), p.silverdragon ~= false,
              ns.SilverDragon.State() == "done" and good(format(L["%d rares, %d items."], rares.rares, rares.items))
                or STATE_TEXT[ns.SilverDragon.State()] or "")
    local seen = ns.Visited.Stats()
    setStatus("visited", true, p.visited ~= false,
              good(format(L["%d vendors, %d gear items, %d recipes."], seen.vendors, seen.gear, seen.recipes)))
    local auctionText = ""
    if ns.Auctionator.Active() then
        local index = ns.GetIndex()
        local coverage = ns.Auctionator.Coverage(index and index.records or {}, ns.Items.Info)
        auctionText = good(format(L["In use: %d of %d sellable items priced."], coverage.priced, coverage.sellable))
    end
    setStatus("auctionator", ns.Auctionator.Installed(), p.auctionator ~= false, auctionText)
    local priority = ns.Priority()
    for group, dropdown in pairs(controls.priority) do dropdown:SetValue(table.concat(priority[group], ">")) end
end

table.insert(ns.OptionsTabs, {key = "addons", label = L["Addons"], Create = create, Refresh = refresh})

ns.OnChange(function(kinds) if kinds.data or kinds.owned or kinds.prices then ns.Options:RefreshActiveTab() end end)
