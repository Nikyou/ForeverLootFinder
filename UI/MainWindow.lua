-- tabs register themselves in ns.MainTabs
local _, ns = ...
local L = ns.L
local W, Style = ns.Widgets, ns.Style

local MainWindow = {}
ns.MainWindow = MainWindow
ns.MainTabs = ns.MainTabs or {}

local MIN_WIDTH = 900
local PANEL_WIDTH = 300
local INSET_TOP, INSET_BOTTOM = 60, 26
local BODY_TOP, BODY_PAD = 54, 6 -- below the top bar and the filter summary
local SEARCH_DELAY = 0.2
local frame, activeTab
local tabFrames = {}

-- changes not drawn yet, while hidden or in combat
local missed, missedAll = {}, true

function MainWindow.IsShown() return frame ~= nil and frame:IsShown() end

-- tall enough for the slot rail
local function minHeight() return INSET_TOP + INSET_BOTTOM + BODY_TOP + BODY_PAD + ns.SlotTab.RailHeight() end

function MainWindow.SortSettings()
    local sort = ns.addon.db.char.sort
    local key = sort.key
    local scale = ns.ActiveScale()
    local entry = key and ns.Sort.BY_KEY[key]
    -- Pawn or Auctionator may be off by now
    if not key or (entry and entry.pawn and not scale) or (entry and entry.price and not ns.Auctionator.Active()) then
        key = scale and "pawn" or "ilvl"
    end
    local desc = sort.desc
    if desc == nil or sort.key ~= key then desc = ns.Sort.BY_KEY[key] and ns.Sort.BY_KEY[key].desc end
    return {key = key, desc = desc, stat = sort.stat}
end

-- the compare with worn gear only for the logged-in character
function MainWindow.PrepareRows(rows, ctx)
    local index = ns.GetIndex()
    local scale = ns.ActiveScale()
    local compare = ctx.ownCharacter ~= false and ctx.compare or nil
    local prices = ns.Auctionator.Active()
    for _, row in ipairs(rows) do
        local record, info = row.record, row.info
        if prices then row.auction = ns.Auctionator.ForRecord(record, info) end
        row.unlearned, row.learned = nil, nil
        for _, source in ipairs(row.sources or record.sources) do
            if ns.Filter.Unlearned(source, ctx) then row.unlearned = true end
            if ns.Filter.Learned(source, ctx) then row.learned = true end
        end
        if scale and info.loaded and record.id > 0 then
            row.pawn = ns.Scoring.Value(record.id, scale)
            if compare then
                row.compare = compare(record, info)
                row.upgrade = row.compare.unique ~= "equipped" and row.compare.upgrade or nil
            end
        end
    end
    local sort = MainWindow.SortSettings()
    sort.dungeonByKey = index and index.dungeonByKey or {}
    ns.Sort.Rows(rows, sort)
    return rows
end

-- a card tab always shows its own sources: "PvP rewards" off still leaves the PvP tab its items
function MainWindow.Filters(tab)
    local filters = ns.Filters()
    local own = ns.Cards.OWN[tab or activeTab]
    if not own then return filters end
    local copy = {}
    for key, value in pairs(filters) do copy[key] = value end
    copy.sources = {}
    for key, value in pairs(filters.sources or {}) do copy.sources[key] = value end
    for _, kind in ipairs(own) do copy.sources[kind] = true end
    return copy
end

function MainWindow.ActiveTab() return activeTab end

function MainWindow.Rows(records, slot, charKey, ctx, state)
    local index = ns.GetIndex()
    if not index then return {}, ctx end
    ctx = ctx or ns.FilterContext(charKey)
    ctx.slot = slot
    local rows = ns.Filter.Run(records or index.records, ns.Items.Info, state or ns.Filters(), ctx)
    return MainWindow.PrepareRows(rows, ctx), ctx
end

-- every item of a slot, worked out once per index
local slotMaps = setmetatable({}, {__mode = "k"})
function MainWindow.RecordsOfSlot(slot)
    local index = ns.GetIndex()
    if not index then return {} end
    local map = slotMaps[index]
    if not map then
        map = {}
        for _, record in ipairs(index.records) do
            local itemSlot = ns.Items.Info(record).slot
            if itemSlot then
                map[itemSlot] = map[itemSlot] or {}
                table.insert(map[itemSlot], record)
            end
        end
        slotMaps[index] = map
    end
    return map[slot] or {}
end

local WEAPON_COLUMN_SLOTS = {ONEHAND = true, MAINHAND = true, TWOHAND = true, OFFHAND = true, RANGED = true}

function MainWindow.RowOptions(charKey, slot, ctx)
    local index = ns.GetIndex()
    local scale = ns.ActiveScale()
    return {
        pawn = scale ~= nil,
        scale = scale,
        scaleColor = scale and ns.Scoring.Color(scale) or "",
        chance = index and index.hasChance or false,
        dungeonByKey = index and index.dungeonByKey or {},
        charKey = charKey or ns.charKey,
        weapons = slot == nil or WEAPON_COLUMN_SLOTS[slot] == true,
        price = ns.Auctionator.Active(),
        columns = ns.addon.db.profile.columns,
        compare = ctx and ctx.ownCharacter ~= false and ctx.compare or nil,
    }
end

local function sortItems()
    local items = {}
    local scale = ns.ActiveScale()
    local index = ns.GetIndex()
    if scale then
        items[#items + 1] = {value = "pawn", text = L["Score"]}
        items[#items + 1] = {value = "upgrade", text = L["Upgrade %"]}
    end
    items[#items + 1] = {value = "ilvl", text = L["Item level"]}
    items[#items + 1] = {value = "reqlevel", text = L["Required level"]}
    items[#items + 1] = {value = "dungeonlevel", text = L["Dungeon level"]}
    items[#items + 1] = {value = "speed", text = L["Weapon speed"]}
    items[#items + 1] = {value = "dps", text = L["Weapon DPS"]}
    if index and index.hasChance then items[#items + 1] = {value = "chance", text = L["Drop chance"]} end
    -- the sort list follows the data, not the visible columns
    if ns.Auctionator.Active() then items[#items + 1] = {value = "price", text = L["Auction price"]} end
    items[#items + 1] = {value = "name", text = L["Name"]}
    items[#items + 1] = {value = "quality", text = L["Quality"]}
    items[#items + 1] = {header = true, text = L["One stat"]}
    for _, stat in ipairs(ns.StatMap.STATS) do
        if not stat.hidden then items[#items + 1] = {value = "stat:" .. stat.key, text = ns.Labels.Stat(stat.key)} end
    end
    return items
end

function MainWindow.SetSort(key, stat)
    local sort = ns.addon.db.char.sort
    local current = MainWindow.SortSettings()
    if key == current.key and (key ~= "stat" or stat == sort.stat) then
        sort.desc = not current.desc
    else
        sort.desc = nil
    end
    sort.key = key
    if stat then sort.stat = stat end
    ns.FireChange("sort")
end

local function pawnItems()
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

local CREATURE_NAMES = {
    BEAST = L["Beast"],
    DEMON = L["Demon"],
    DRAGONKIN = L["Dragonkin"],
    ELEMENTAL = L["Elemental"],
    GIANT = L["Giant"],
    HUMANOID = L["Humanoid"],
    MECHANICAL = L["Mechanical"],
    UNDEAD = L["Undead"],
}
local AREA_NAMES = {
    FOREST = L["Forest and Grassland"],
    SNOWY = L["Snowy"],
    MOUNTAINOUS = L["Mountainous"],
    DESERT = L["Desert"],
    WASTELAND = L["Wasteland"],
    HAUNTED = L["Haunted"],
    VOLCANIC = L["Volcanic"],
    SWAMP = L["Marsh and Swamp"],
    CAVERNOUS = L["Cavernous or Underground"],
    STRONGHOLDS = L["Strongholds and Cities"],
    WATER = L["Water"],
}
local TIME_NAMES = {DAY = L["Day"], NIGHT = L["Night"]}

local function targetItems(keys, names)
    local items = {}
    for _, key in ipairs(keys) do items[#items + 1] = {value = key, text = names[key]} end
    table.sort(items, function(a, b) return a.text < b.text end)
    table.insert(items, 1, {value = "NONE", text = L["None (no creature or area)"]})
    return items
end

local function setTarget(field, value)
    ns.addon.db.char.target[field] = value ~= "NONE" and value or nil
    ns.Owned.InvalidateEnv()
    ns.FireChange("pawn")
end

local function areaTicked(area)
    local areas = ns.addon.db.char.target.areas
    return areas ~= nil and areas[area] == true
end

local function toggleArea(area)
    local areas = ns.addon.db.char.target.areas or {}
    areas[area] = not areas[area] or nil
    setTarget("areas", next(areas) and areas or "NONE")
end

-- the names when they fit the button, else how many
local function areaSummary()
    local _, areas = ns.Scoring.Target()
    if not areas then return L["None (no creature or area)"] end
    local names = {}
    for i, area in ipairs(areas) do names[i] = AREA_NAMES[area] end
    table.sort(names)
    local joined, text = table.concat(names, ", "), frame.area.Text
    if #names == 1 or not (text and text.IsTruncated) then return joined end
    local shown = text:GetText()
    text:SetText(joined)
    local cut = text:IsTruncated()
    text:SetText(shown)
    return cut and format(L["%d picked"], #names) or joined
end

-- By slot and Favourites can't be hidden
MainWindow.OPTIONAL_TABS = {
    dungeon = true,
    raids = true,
    quests = true,
    crafts = true,
    reputation = true,
    pvp = true,
    events = true,
}

function MainWindow.TabShown(key)
    if not MainWindow.OPTIONAL_TABS[key] then return true end
    local tabs = ns.addon.db.profile.tabs
    return not (tabs and tabs[key] == false)
end

local function layoutTabs()
    local previous
    for index, tab in ipairs(ns.MainTabs) do
        local button = frame.Tabs[index]
        local shown = MainWindow.TabShown(tab.key)
        button:SetShown(shown)
        if shown then
            button:ClearAllPoints()
            if previous then
                button:SetPoint("LEFT", previous, "RIGHT", 4, 0)
            else
                button:SetPoint("BOTTOMLEFT", frame.Inset, "TOPLEFT", 8, -2)
            end
            previous = button
        end
    end
end

local function selectTab(key)
    if not MainWindow.TabShown(key) then key = ns.MainTabs[1].key end
    activeTab = key
    for index, tab in ipairs(ns.MainTabs) do
        local selected = tab.key == key
        if selected then PanelTemplates_SetTab(frame, index) end
        if selected and not tabFrames[tab.key] then
            local content = CreateFrame("Frame", nil, frame.body)
            content:SetAllPoints()
            tab.Create(content)
            tabFrames[tab.key] = content
        end
        if tabFrames[tab.key] then tabFrames[tab.key]:SetShown(selected) end
    end
    ns.addon.db.char.tab = key
    MainWindow.Refresh({tab = true})
end

-- after StartMoving the client anchors the window to whatever screen point is nearest (CENTER, TOP...), and sizing
-- grows around that point. FLF keeps its own copy, so the client's layout cache stays out of it
local function pinTopLeft()
    frame:SetUserPlaced(false)
    local left, top = frame:GetLeft(), frame:GetTop()
    if not (left and top) then return false end
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    return true
end

local function savePosition()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    ns.addon.db.profile.window.point = {point, relativePoint, x, y}
    ns.addon.db.profile.window.width, ns.addon.db.profile.window.height = frame:GetWidth(), frame:GetHeight()
end

local function applyPanelShown()
    local shown = ns.addon.db.profile.window.filters ~= false
    frame.panel:SetShown(shown)
    frame.body:ClearAllPoints()
    frame.body:SetPoint("TOPLEFT", frame.Inset, "TOPLEFT", BODY_PAD, -BODY_TOP)
    frame.body:SetPoint("BOTTOMRIGHT", frame.Inset, "BOTTOMRIGHT", shown and -(PANEL_WIDTH + 10) or -BODY_PAD, BODY_PAD)
end

-- labels go first, then the search box and dropdowns shrink
local BAR_STEPS = {
    {search = 170, labels = true, dropdown = 150, target = 110}, {search = 170, labels = false, dropdown = 150, target = 110},
    {search = 120, labels = false, dropdown = 150, target = 100}, {search = 110, labels = false, dropdown = 120, target = 90},
    {search = 90, labels = false, dropdown = 110, target = 80},
}
local function layoutBar()
    local bar = frame.bar
    local pawn = frame.pawn:IsShown()
    local right = frame.filtersToggle:GetWidth() + frame.settings:GetWidth() + 26
    local function need(step)
        local width = 6 + step.search + 14 + step.dropdown
        if step.labels then width = width + frame.sortLabel:GetStringWidth() + 6 end
        if pawn then
            width = width + 14 + step.dropdown + 4 + frame.pawnRefresh:GetWidth() + 3 * (10 + step.target)
            if step.labels then
                width = width + frame.pawnLabel:GetStringWidth() + frame.creatureLabel:GetStringWidth()
                          + frame.areaLabel:GetStringWidth() + frame.timeLabel:GetStringWidth() + 24
            end
        end
        return width + right
    end
    local available = bar:GetWidth() or 0
    local pick = BAR_STEPS[#BAR_STEPS]
    for _, step in ipairs(BAR_STEPS) do
        if need(step) <= available then
            pick = step
            break
        end
    end
    if frame.barStep == pick and frame.barPawn == pawn then return end
    frame.barStep, frame.barPawn = pick, pawn
    frame.search:SetWidth(pick.search)
    frame.sortLabel:SetShown(pick.labels)
    frame.pawnLabel:SetShown(pick.labels and pawn)
    frame.creatureLabel:SetShown(pick.labels and pawn)
    frame.areaLabel:SetShown(pick.labels and pawn)
    frame.timeLabel:SetShown(pick.labels and pawn)
    frame.sort:SetWidth(pick.dropdown)
    frame.pawn:SetWidth(pick.dropdown)
    frame.creature:SetWidth(pick.target)
    frame.area:SetWidth(pick.target)
    frame.time:SetWidth(pick.target)
    frame.sort:ClearAllPoints()
    frame.sort:SetPoint("LEFT", pick.labels and frame.sortLabel or frame.search, "RIGHT", pick.labels and 6 or 14, 0)
    frame.pawn:ClearAllPoints()
    frame.pawn:SetPoint("LEFT", pick.labels and frame.pawnLabel or frame.sort, "RIGHT", pick.labels and 6 or 14, 0)
    frame.creature:ClearAllPoints()
    frame.creature:SetPoint("LEFT", pick.labels and frame.creatureLabel or frame.pawnRefresh, "RIGHT", pick.labels and 6 or 10, 0)
    frame.area:ClearAllPoints()
    frame.area:SetPoint("LEFT", pick.labels and frame.areaLabel or frame.creature, "RIGHT", pick.labels and 6 or 10, 0)
    frame.time:ClearAllPoints()
    frame.time:SetPoint("LEFT", pick.labels and frame.timeLabel or frame.area, "RIGHT", pick.labels and 6 or 10, 0)
    frame.area:ShowTicked()
end

local function create()
    local settings = ns.addon.db.profile.window
    local minimum = minHeight()
    frame = CreateFrame("Frame", "ForeverLootFinderFrame", UIParent, "ButtonFrameTemplate")
    ButtonFrameTemplate_HidePortrait(frame)
    frame:SetTitle(ns.TITLE)
    frame:SetSize(math.max(MIN_WIDTH, settings.width or 1040), math.max(minimum, settings.height or 640))
    if settings.point then
        frame:SetPoint(settings.point[1], UIParent, settings.point[2], settings.point[3], settings.point[4])
    else
        frame:SetPoint("CENTER")
    end
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(false)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
        self:SetUserPlaced(false)
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        pinTopLeft()
        savePosition()
    end)
    frame:Hide()
    tinsert(UISpecialFrames, "ForeverLootFinderFrame")

    frame.Inset:ClearAllPoints()
    frame.Inset:SetPoint("TOPLEFT", 4, -INSET_TOP)
    frame.Inset:SetPoint("BOTTOMRIGHT", -6, INSET_BOTTOM)
    local r, g, b = CreateColorFromHexString("ff1f1e21"):GetRGB()
    frame.Bg:SetColorTexture(r, g, b, 0.92)
    frame.Inset.Bg:Hide()

    frame.Tabs = {}
    for index, tab in ipairs(ns.MainTabs) do
        local button = CreateFrame("Button", nil, frame, "PanelTopTabButtonTemplate")
        button:SetID(index)
        button:SetText(tab.label)
        PanelTemplates_TabResize(button, 0)
        button:SetScript("OnClick", function()
            PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
            selectTab(tab.key)
        end)
        frame.Tabs[index] = button
    end
    PanelTemplates_SetNumTabs(frame, #frame.Tabs)
    layoutTabs()

    local gear = W.IconButton(frame, 136243, 18, function() ns.Options:Toggle() end)
    gear:SetPoint("TOPRIGHT", -28, -3)
    W.AddTooltip(gear, function(tooltip) tooltip:AddLine(L["Settings"]) end)

    local bar = CreateFrame("Frame", nil, frame.Inset)
    bar:SetPoint("TOPLEFT", 8, -6)
    bar:SetPoint("TOPRIGHT", -8, -6)
    bar:SetHeight(26)
    frame.bar = bar

    local searchChanged = W.Debounce(SEARCH_DELAY, function() ns.FireChange("filters") end)
    frame.search = W.EditBox(bar, 170, function(text)
        ns.Filters().search = text
        searchChanged()
    end)
    frame.search:SetPoint("LEFT", 6, 0)
    -- first Escape empties the box, the second closes the window
    frame.search:SetScript("OnEscapePressed", function(self)
        if self:GetText() ~= "" then
            self:SetText("")
            ns.Filters().search = ""
            ns.FireChange("filters")
        end
        self:ClearFocus()
    end)
    frame.searchHint = W.Label(frame.search, L["Search"], 11, Style.MUTED)
    frame.searchHint:SetPoint("LEFT", 4, 0)
    frame.search:HookScript("OnEditFocusGained", function() frame.searchHint:Hide() end)
    frame.search:HookScript("OnEditFocusLost", function(self) frame.searchHint:SetShown(self:GetText() == "") end)

    frame.sortLabel = W.Label(bar, L["Sort:"], 11, Style.MUTED)
    frame.sortLabel:SetPoint("LEFT", frame.search, "RIGHT", 14, 0)
    frame.sort = W.Dropdown(bar, 150, sortItems, function(value)
        local stat = value:match("^stat:(.+)$")
        MainWindow.SetSort(stat and "stat" or value, stat)
    end)
    frame.sort:SetPoint("LEFT", frame.sortLabel, "RIGHT", 6, 0)

    frame.pawnLabel = W.Label(bar, L["Scale:"], 11, Style.MUTED)
    frame.pawnLabel:SetPoint("LEFT", frame.sort, "RIGHT", 14, 0)
    frame.pawn = W.Dropdown(bar, 150, pawnItems, function(value)
        ns.addon.db.char.pawnScale = value
        ns.FireChange("pawn")
    end)
    frame.pawn:SetPoint("LEFT", frame.pawnLabel, "RIGHT", 6, 0)
    -- Pawn has no event for edited weights
    frame.pawnRefresh = W.IconButton(bar, "Interface\\Buttons\\UI-RefreshButton", 18, function()
        ns.Scoring.ClearValues()
        ns.Scoring.ClearEquipped()
        ns.FireChange("pawn")
    end)
    frame.pawnRefresh:SetPoint("LEFT", frame.pawn, "RIGHT", 4, 0)
    W.AddTooltip(frame.pawnRefresh, function(tooltip) tooltip:AddLine(L["Reread scores (after editing a Pawn scale)"]) end)

    frame.creatureLabel = W.Label(bar, L["Creature:"], 11, Style.MUTED)
    frame.creatureLabel:SetPoint("LEFT", frame.pawnRefresh, "RIGHT", 10, 0)
    frame.creature = W.Dropdown(bar, 110, function() return targetItems(ns.Score.CREATURES, CREATURE_NAMES) end,
                                function(value) setTarget("creature", value) end)
    frame.creature:SetPoint("LEFT", frame.creatureLabel, "RIGHT", 6, 0)
    W.AddTooltip(frame.creature, function(tooltip)
        tooltip:AddLine(L["Creature type"], 1, 1, 1)
        tooltip:AddLine(L["Scores count what gear adds against this creature type."], nil, nil, nil, true)
    end)
    frame.areaLabel = W.Label(bar, L["Area:"], 11, Style.MUTED)
    frame.areaLabel:SetPoint("LEFT", frame.creature, "RIGHT", 10, 0)
    -- ticked, not picked: a place can be forest, mountainous and snowy at once
    frame.area = CreateFrame("DropdownButton", nil, bar, "WowStyle1DropdownTemplate")
    frame.area:SetWidth(110)
    frame.area:SetPoint("LEFT", frame.areaLabel, "RIGHT", 6, 0)
    -- the stock text joins every ticked name
    if frame.area.SetSelectionText then frame.area:SetSelectionText(function() return areaSummary() end) end
    function frame.area:ShowTicked()
        local text = areaSummary()
        if self.summary == text then return end
        if self.OverrideText then
            self:OverrideText(text)
        elseif self.IsMenuOpen and self:IsMenuOpen() then
            -- rebuilding an open menu redraws it under the mouse, wait till it closes
            self.pending = true
            return
        else
            self:SetDefaultText(text)
            self:GenerateMenu()
        end
        self.pending = nil
        self.summary = text
    end
    if frame.area.RegisterCallback and DropdownButtonMixin and DropdownButtonMixin.Event and DropdownButtonMixin.Event.OnMenuClose then
        frame.area:RegisterCallback(DropdownButtonMixin.Event.OnMenuClose, function()
            if frame.area.pending then C_Timer.After(0, function() ns.Guard(frame.area.ShowTicked, frame.area) end) end
        end, frame.area)
    end
    frame.area:SetupMenu(function(_, root)
        root:CreateButton(L["None (no creature or area)"], function() setTarget("areas", "NONE") end)
        root:CreateDivider()
        local terrain = {}
        for _, area in ipairs(ns.Score.AREAS) do if area ~= "WATER" then terrain[#terrain + 1] = area end end
        table.sort(terrain, function(a, b) return AREA_NAMES[a] < AREA_NAMES[b] end)
        for _, area in ipairs(terrain) do root:CreateCheckbox(AREA_NAMES[area], areaTicked, toggleArea, area) end
        root:CreateDivider()
        root:CreateCheckbox(AREA_NAMES.WATER, areaTicked, toggleArea, "WATER")
    end)
    W.AddTooltip(frame.area, function(tooltip)
        tooltip:AddLine(L["Area type"], 1, 1, 1)
        tooltip:AddLine(L["Scores count what gear adds in the kinds of area ticked."], nil, nil, nil, true)
        local _, areas = ns.Scoring.Target()
        local names = {}
        for i, area in ipairs(areas or {}) do names[i] = AREA_NAMES[area] end
        table.sort(names)
        if #names > 1 then tooltip:AddLine(table.concat(names, ", "), 1, 1, 1, true) end
    end)
    frame.timeLabel = W.Label(bar, L["Time:"], 11, Style.MUTED)
    frame.timeLabel:SetPoint("LEFT", frame.area, "RIGHT", 10, 0)
    frame.time = W.Dropdown(bar, 110, function() return targetItems(ns.Score.TIMES, TIME_NAMES) end,
                            function(value) setTarget("time", value) end)
    frame.time:SetPoint("LEFT", frame.timeLabel, "RIGHT", 6, 0)
    W.AddTooltip(frame.time, function(tooltip)
        tooltip:AddLine(L["Time of day"], 1, 1, 1)
        tooltip:AddLine(L["Scores count what gear adds at this time of day."], nil, nil, nil, true)
    end)

    frame.filtersToggle = W.Button(bar, L["Filters"], nil, 22, function()
        ns.addon.db.profile.window.filters = not (ns.addon.db.profile.window.filters ~= false)
        applyPanelShown()
        MainWindow.Refresh({window = true})
    end)
    frame.filtersToggle:FitWidth()
    frame.filtersToggle:SetPoint("RIGHT", -10, 0)
    -- the auction house's clear button: there only while a filter is off its default
    frame.clearFilters = CreateFrame("Button", nil, frame.filtersToggle)
    frame.clearFilters:SetSize(23, 23)
    frame.clearFilters:SetPoint("CENTER", frame.filtersToggle, "TOPRIGHT", -3, 0)
    frame.clearFilters:SetNormalAtlas("auctionhouse-ui-filter-redx")
    frame.clearFilters:SetHighlightAtlas("auctionhouse-ui-filter-redx", "ADD")
    frame.clearFilters:GetHighlightTexture():SetAlpha(0.4)
    frame.clearFilters:SetScript("OnClick", function() ns.ResetFilters() end)
    frame.clearFilters:Hide()
    W.AddTooltip(frame.clearFilters, function(tooltip) tooltip:AddLine(L["Reset filters to class defaults"]) end)
    -- the title bar gear is easy to miss
    frame.settings = W.Button(bar, L["Settings"], nil, 22, function() ns.Options:Toggle() end)
    frame.settings:FitWidth()
    frame.settings:SetPoint("RIGHT", frame.filtersToggle, "LEFT", -6, 0)
    bar:SetScript("OnSizeChanged", function() layoutBar() end)

    frame.summary = W.Label(frame.Inset, "", 11, Style.MUTED)
    frame.summary:SetPoint("TOPLEFT", 14, -36)
    frame.summary:SetPoint("RIGHT", -14, 0)
    frame.summary:SetWordWrap(false)
    frame.summaryHover = CreateFrame("Frame", nil, frame.Inset)
    frame.summaryHover:SetAllPoints(frame.summary)
    frame.summaryHover:EnableMouse(true)
    W.FullTextTooltip(frame.summaryHover, frame.summary)

    frame.body = CreateFrame("Frame", nil, frame.Inset)
    frame.panel = ns.FilterBar.Create(frame.Inset, PANEL_WIDTH)
    frame.panel:SetPoint("TOPRIGHT", frame.Inset, "TOPRIGHT", -BODY_PAD, -BODY_TOP)
    frame.panel:SetPoint("BOTTOMRIGHT", frame.Inset, "BOTTOMRIGHT", -BODY_PAD, BODY_PAD)
    frame.panel:SetWidth(PANEL_WIDTH)

    frame.status = W.Label(frame, "", 11, Style.MUTED)
    frame.status:SetPoint("BOTTOMLEFT", 14, 8)

    frame.versionText = W.Label(frame, ns.Options.GetVersionText(), 10)
    frame.versionText:SetPoint("BOTTOMRIGHT", -24, 8)
    frame.versionText:SetJustifyH("RIGHT")

    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    -- sized by hand from the cursor rather than StartSizing, which needs the button to come up on the grip and sizes
    -- around the anchor. the top left stays put, no wider or taller than the screen
    local start
    local function stopSizing()
        if not start then return end
        start = nil
        grip:SetScript("OnUpdate", nil)
        savePosition()
        MainWindow.Refresh({window = true})
    end
    grip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or not pinTopLeft() then return end
        local scale = frame:GetEffectiveScale()
        local x, y = GetCursorPosition()
        start = {x = x / scale, y = y / scale, width = frame:GetWidth(), height = frame:GetHeight(), scale = scale}
        grip:SetScript("OnUpdate", function()
            -- the button can come up anywhere, even off the grip
            if not IsMouseButtonDown("LeftButton") then return stopSizing() end
            local cx, cy = GetCursorPosition()
            local maxWidth, maxHeight = math.max(MIN_WIDTH, UIParent:GetWidth()), math.max(minHeight(), UIParent:GetHeight())
            local width = math.min(maxWidth, math.max(MIN_WIDTH, start.width + cx / start.scale - start.x))
            local height = math.min(maxHeight, math.max(minHeight(), start.height + start.y - cy / start.scale))
            frame:SetSize(width, height)
        end)
    end)
    grip:SetScript("OnMouseUp", stopSizing)

    frame:SetScript("OnHide", function()
        W.CloseMenu()
        GameTooltip:Hide()
        MainWindow.UpdateStatus()
    end)
    frame:SetScript("OnShow", function() MainWindow.OnOpen() end)
    applyPanelShown()
end

function MainWindow.UpdateStatus()
    if not frame then return end
    local pending = ns.Items.Pending()
    local busy = pending > 0 or ns.Scoring.IsBusy()
    local tick = busy and frame:IsShown()
    if tick and not frame.statusTicker then
        frame.statusTicker = C_Timer.NewTicker(1, function() ns.Guard(MainWindow.UpdateStatus) end)
    elseif not tick and frame.statusTicker then
        frame.statusTicker:Cancel()
        frame.statusTicker = nil
    end
    if not frame:IsShown() then return end
    local parts = {}
    if pending > 0 then parts[#parts + 1] = format(L["Loading %s items..."], BreakUpLargeNumbers(pending)) end
    if ns.Scoring.IsBusy() then parts[#parts + 1] = L["Scores..."] end
    if ns.inCombat then parts[#parts + 1] = L["Paused in combat"] end
    if MainWindow.shownText then
        parts[#parts + 1] = MainWindow.shownText
    elseif MainWindow.shownCount then
        parts[#parts + 1] = format(L["%d items"], MainWindow.shownCount)
    end
    frame.status:SetText(ns.Labels.Join(parts, "   "))
end

-- any other kind only redraws the tab's list
local BAR_KINDS = {
    tab = true,
    window = true,
    filters = true,
    sort = true,
    pawn = true,
    profile = true,
    data = true,
    prices = true,
}
local PANEL_KINDS = {
    tab = true,
    window = true,
    filters = true,
    pawn = true,
    profile = true,
    data = true,
    professions = true,
    level = true,
    prices = true,
}

local function wants(kinds, set)
    if not kinds then return true end
    for kind in pairs(kinds) do if set[kind] then return true end end
    return false
end

local function withMissed(kinds)
    if missedAll then
        missedAll = false
        wipe(missed)
        return nil
    end
    if next(missed) == nil then return kinds end
    local all = {}
    for kind in pairs(missed) do all[kind] = true end
    for kind in pairs(kinds or {}) do all[kind] = true end
    wipe(missed)
    return kinds and all or nil
end

local function remember(kinds)
    if not kinds then
        missedAll = true
        return
    end
    for kind in pairs(kinds) do missed[kind] = true end
end

-- a tab's empty text. when no addon has anything, and none is still reading, it says which addons FLF reads
function MainWindow.EmptyText(text)
    if #ns.GetIndex().records > 0 then return text end
    for _, provider in ipairs({ns.Questie, ns.Crafts, ns.AtlasLootLists, ns.ATT, ns.SkillUp, ns.ForeverDB}) do
        local state = provider.State()
        if state == "waiting" or state == "scanning" then return text end
    end
    return L["Nothing to list yet."] .. "\n\n" .. L["Needs one of these addons:"] .. "\n"
             .. "DungeonJournal\nQuestie, QuestieDB\nAtlasLoot Classic Forever\nALL THE THINGS\nforever-db\nSkillUp Forever"
end

-- kinds nil redraws everything
function MainWindow.Refresh(kinds)
    if not frame or not frame:IsShown() then return remember(kinds) end
    if ns.inCombat then
        remember(kinds)
        ns.FireChange("window")
        MainWindow.UpdateStatus()
        return
    end
    kinds = withMissed(kinds)
    frame.panel:SetShown(ns.addon.db.profile.window.filters ~= false)
    layoutTabs()
    -- the tab in use was just hidden in the settings
    if activeTab and not MainWindow.TabShown(activeTab) then return selectTab(ns.MainTabs[1].key) end

    if wants(kinds, BAR_KINDS) then
        local hasPawn = ns.ActiveScale() ~= nil
        frame.pawn:SetShown(hasPawn)
        frame.pawnRefresh:SetShown(hasPawn)
        frame.creature:SetShown(hasPawn)
        frame.area:SetShown(hasPawn)
        frame.time:SetShown(hasPawn)
        if hasPawn then
            local creature, _, time = ns.Scoring.Target()
            frame.pawn:SetValue(ns.ActiveScale())
            frame.creature:SetValue(creature or "NONE")
            frame.area:ShowTicked()
            frame.time:SetValue(time or "NONE")
        end
        local sort = MainWindow.SortSettings()
        frame.sort:SetValue(sort.key == "stat" and ("stat:" .. tostring(sort.stat)) or sort.key)
        if not frame.search:HasFocus() then
            frame.search:SetText(ns.Filters().search or "")
            frame.searchHint:SetShown((ns.Filters().search or "") == "")
        end
        frame.barStep = nil
        layoutBar()
    end

    local tab
    for _, entry in ipairs(ns.MainTabs) do if entry.key == activeTab then tab = entry end end
    local charKey = tab and tab.CharKey and tab.CharKey() or ns.charKey
    local ctx = ns.FilterContext(charKey)
    if wants(kinds, PANEL_KINDS) then
        frame.summary:SetText(ns.FilterBar.Summary(MainWindow.Filters(), ctx))
        frame.clearFilters:SetShown(not ns.Filter.IsDefault(ns.Filters(), ctx.class, ctx.level))
        if frame.panel:IsShown() then ns.FilterBar.Refresh(ctx) end
    end
    if tab and tab.Refresh then tab.Refresh(ctx, kinds) end
    MainWindow.UpdateStatus()
end

ns.OnChange(function(kinds) MainWindow.Refresh(kinds) end)

function MainWindow.OnOpen()
    -- a scale may have been edited while the window was closed
    if ns.Scoring.CheckScales() then ns.FireChange("pawn") end
    -- the tab asks for what it shows
    MainWindow.Refresh({tab = true})
end

local function ensureWindow()
    if frame then return end
    create()
    selectTab(ns.addon.db.char.tab or (ns.MainTabs[1] and ns.MainTabs[1].key))
end

function MainWindow.Toggle()
    ensureWindow()
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end

function MainWindow.Show() if not frame or not frame:IsShown() then MainWindow.Toggle() end end

function MainWindow.ShowTab(key)
    MainWindow.Show()
    selectTab(key)
end

function MainWindow.ResetPosition()
    ensureWindow()
    frame:ClearAllPoints()
    frame:SetPoint("CENTER")
    ns.addon.db.profile.window.point = nil
end
