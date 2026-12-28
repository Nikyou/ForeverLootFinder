local _, ns = ...
local L = ns.L
local W, Options = ns.Widgets, ns.Options

local controls = {}

local function profile() return ns.addon.db.profile end

local function hiddenItems()
    local items = {}
    local index = ns.GetIndex()
    for key in pairs(ns.addon.db.char.hidden) do
        local record = index and index.byKey[key]
        local name = record and (ns.Items.Info(record).name or record.name) or tostring(key)
        items[#items + 1] = {value = key, text = name}
    end
    table.sort(items, function(a, b) return a.text < b.text end)
    return items
end

local SKIP_ROW = 22
local skipScale -- the scale whose list shows

local function scaleItems()
    local items, lastHeader = {}, nil
    for _, scale in ipairs(ns.Scoring.Scales()) do
        local header = scale.header or (scale.visible and L["Visible scales"] or L["Other scales"])
        if header ~= lastHeader then
            items[#items + 1] = {header = true, text = header}
            lastHeader = header
        end
        items[#items + 1] = {value = scale.name, text = scale.label}
    end
    return items
end

local function skipRow(list, n)
    local row = list.rows[n]
    if row then return row end
    row = CreateFrame("Button", nil, list)
    row:SetHeight(SKIP_ROW)
    row.text = W.Label(row, "")
    row.text:SetPoint("LEFT", 4, 0)
    row.text:SetPoint("RIGHT", -28, 0)
    row.text:SetWordWrap(false)
    row.remove = CreateFrame("Button", nil, row)
    row.remove:SetSize(20, 20)
    row.remove:SetPoint("RIGHT", -2, 0)
    row.remove:SetNormalAtlas("auctionhouse-ui-filter-redx")
    row.remove:SetHighlightAtlas("auctionhouse-ui-filter-redx", "ADD")
    row.remove:SetScript("OnClick", function(self) ns.Owned.SetSkipPair(skipScale, self:GetParent().id, false) end)
    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.id)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    list.rows[n] = row
    return row
end

local function showSkipped()
    local list = controls.skipList
    local ids = skipScale and ns.Owned.SkippedPairs(skipScale) or {}
    for n, id in ipairs(ids) do
        local row = skipRow(list, n)
        row.id = id
        row.text:SetText(ns.Tooltip.ItemText(id))
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -(n - 1) * SKIP_ROW)
        row:SetPoint("RIGHT")
        row:Show()
    end
    for n = #ids + 1, #list.rows do list.rows[n]:Hide() end
    list.height = #ids * SKIP_ROW
    list:SetHeight(math.max(1, list.height))
end

local function addSkipped(text)
    local id = ns.Util.ItemIDFromLink(text) or tonumber(strtrim(text or ""))
    if not (skipScale and id and ns.Owned.CanPair(id)) then return false end
    controls.skipAdd:SetText("")
    ns.Owned.SetSkipPair(skipScale, id, true)
    return true
end

local function modes()
    return {{value = "window", text = L["Small window"]}, {value = "chat", text = L["Chat"]}, {value = "off", text = L["Off"]}}
end

local function create(parent)
    local left = W.Column(parent, 0, Options.COLUMN)
    left.title(L["Window"])
    controls.minimap = left.check(L["Minimap button"], function(value) ns.addon:SetMinimapButtonShown(value) end)
    controls.stars = left.check(L["Favourite stars"], function(value)
        profile().stars = value
        ns.FireChange("profile")
    end)

    -- By slot and Favourites always show
    left.title(L["Tabs"])
    controls.tabs = {}
    for _, tab in ipairs({
        {key = "dungeon", label = L["Dungeons"]}, {key = "raids", label = L["Raids"]}, {key = "quests", label = L["Quests"]},
        {key = "crafts", label = L["Professions"]}, {key = "reputation", label = L["Reputation"]},
        {key = "pvp", label = L["PvP"]}, {key = "events", label = L["World events"]}, {key = "sets", label = L["Sets"]},
    }) do
        controls.tabs[tab.key] = left.check(format(L["Show the %s tab"], tab.label), function(value)
            profile().tabs[tab.key] = value
            ns.FireChange("profile")
        end)
    end

    left.title(L["Skipped in pairs"])
    left.help(L["Never shown beside another item in \"With:\" or counted in its upgrade. This character only."], 0)
    controls.skipScale = W.Dropdown(parent, 220, scaleItems, function(value)
        skipScale = value
        showSkipped()
        Options:RefreshActiveTab()
    end)
    left.place(controls.skipScale, 30)
    controls.skipAdd = W.EditBox(parent, 214)
    controls.skipAdd:SetScript("OnEnterPressed", function(self)
        addSkipped(self:GetText())
        self:ClearFocus()
    end)
    left.place(controls.skipAdd, 26, 6)
    left.help(L["Shift-click an item, or type its ID and press Enter."], 0)
    controls.skipList = CreateFrame("Frame", nil, parent)
    controls.skipList:SetSize(Options.COLUMN, 1)
    controls.skipList.rows = {}
    controls.skipList.height = 0
    left.row(function() return controls.skipList.height end, {{controls.skipList, 0}})
    -- a Shift-click goes to chat's InsertLink, even with no chat box open
    local function insert(link)
        if controls.skipAdd:IsVisible() and controls.skipAdd:HasFocus() and type(link) == "string" then addSkipped(link) end
    end
    local util = rawget(_G, "ChatFrameUtil")
    if type(util) == "table" and util.InsertLink then hooksecurefunc(util, "InsertLink", insert) end
    if rawget(_G, "ChatEdit_InsertLink") then hooksecurefunc("ChatEdit_InsertLink", insert) end

    local right = W.Column(parent, Options.RIGHT, Options.COLUMN)
    right.title(L["Dungeon reminder"])
    right.help(L["On entering a dungeon: your favourites there and their bosses."], 0)
    controls.reminder = W.Dropdown(parent, 220, modes, function(value) profile().reminder.mode = value end)
    right.place(controls.reminder, 34)

    right.title(L["Drop alert"])
    right.help(L["When a favourite drops: loot window, group roll or chat."], 0)
    controls.toast = right.check(L["On-screen notice"], function(value) profile().dropAlert.toast = value end)
    controls.chat = right.check(L["Chat line"], function(value) profile().dropAlert.chat = value end)
    controls.sound = right.check(L["Sound"], function(value) profile().dropAlert.sound = value end)

    right.title(L["Hidden items"])
    right.help(L["Hidden with \"Hide this item\", this character only."], 0)
    controls.hidden = W.Dropdown(parent, 260, hiddenItems, function(key)
        ns.addon.db.char.hidden[key] = nil
        controls.hidden:SetValue(nil)
        ns.FireChange("filters")
    end, L["Show one again"])
    right.place(controls.hidden, 30)
    right.button(L["Show all again"], function()
        wipe(ns.addon.db.char.hidden)
        controls.hidden:SetValue(nil)
        ns.FireChange("filters")
    end, 30)
end

local function refresh()
    local p = profile()
    controls.minimap:SetChecked(not p.minimap.hide)
    controls.stars:SetChecked(p.stars)
    for key, box in pairs(controls.tabs) do box:SetChecked(p.tabs[key] ~= false) end
    controls.reminder:SetValue(p.reminder.mode)
    controls.toast:SetChecked(p.dropAlert.toast)
    controls.chat:SetChecked(p.dropAlert.chat)
    controls.sound:SetChecked(p.dropAlert.sound)
    controls.hidden:SetValue(nil)
    local ready = ns.Scoring.IsReady()
    if ready and not (skipScale and ns.Scoring.Exists(skipScale)) then skipScale = ns.ActiveScale() end
    controls.skipScale:SetValue(skipScale)
    controls.skipScale:SetEnabled(ready and true or false)
    controls.skipAdd:SetEnabled(ready and true or false)
    showSkipped()
end

table.insert(ns.OptionsTabs, {key = "general", label = L["General"], Create = create, Refresh = refresh})
