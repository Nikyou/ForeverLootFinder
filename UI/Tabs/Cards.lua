-- the card view behind every tab except By slot and Favourites
local _, ns = ...
local L = ns.L
local W, Style, Labels = ns.Widgets, ns.Style, ns.Labels

local Cards = {}
ns.Cards = Cards

local GAP = 4
Cards.TOP = 32 -- the tab's top bar, also a card's header

-- every card tab shares one slot setting
local function slotItems()
    local items = {{value = "ALL", text = L["All slots"]}}
    for _, slot in ipairs(ns.Index.SLOTS) do items[#items + 1] = {value = slot, text = Labels.Slot(slot)} end
    return items
end

function Cards.SlotDropdown(parent)
    local label = W.Label(parent, L["Slot:"], 11, Style.MUTED)
    label:SetPoint("TOPLEFT", 4, -6)
    local dropdown = W.Dropdown(parent, 150, slotItems, function(value)
        ns.Filters().dungeonSlot = value
        ns.FireChange("filters")
    end)
    dropdown:SetPoint("LEFT", label, "RIGHT", 8, 0)
    return dropdown
end

function Cards.Slot()
    local slot = ns.Filters().dungeonSlot
    return slot ~= "ALL" and slot or nil
end

function Cards.Create(parent, top)
    local view = {cards = {}, icons = {}}
    view.scroll = W.ScrollArea(parent)
    view.scroll:SetPoint("TOPLEFT", 0, -(top or Cards.TOP))
    view.scroll:SetPoint("BOTTOMRIGHT", -22, 0)
    view.empty = W.Label(parent, L["No items match the filters."], 12, Style.MUTED)
    view.empty:SetPoint("CENTER")
    view.empty:SetJustifyH("CENTER")

    local function card(i)
        local c = view.cards[i]
        if c then return c end
        c = W.Group(view.scroll.content)
        c.name = CreateFrame("Button", nil, c)
        c.name:SetPoint("TOPLEFT", 10, -8)
        c.name:SetHeight(18)
        c.name.text = W.Label(c.name, "", 13, Style.ACCENT)
        c.name.text:SetPoint("LEFT")
        c.name:SetScript("OnClick", function(self) if self.onClick then ns.Guard(self.onClick) end end)
        W.AddTooltip(c.name, function(tooltip)
            if c.name.fillTooltip then
                c.name.fillTooltip(tooltip)
            else
                tooltip:AddLine(c.name.text:GetText() or "")
            end
        end)
        c.info = W.Label(c, "", 11, Style.MUTED)
        c.info:SetPoint("LEFT", c.name, "RIGHT", 10, 0)
        c.glow = c:CreateTexture(nil, "BACKGROUND", nil, 1)
        c.glow:SetPoint("TOPLEFT", 3, -3)
        c.glow:SetPoint("BOTTOMRIGHT", -3, 3)
        c.glow:SetColorTexture(0.2, 0.6, 0.2, 0.18)
        c.labels = {}
        view.cards[i] = c
        return c
    end

    local function iconButton(i)
        local b = view.icons[i]
        if b then return b end
        b = CreateFrame("Button", nil, view.scroll.content)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.border = b:CreateTexture(nil, "OVERLAY")
        b.border:SetTexture("Interface\\Common\\WhiteIconFrame")
        b.border:SetAllPoints()
        b.tint = b:CreateTexture(nil, "OVERLAY", nil, 1)
        b.tint:SetAllPoints()
        b.tint:Hide()
        ns.Marks.Attach(b)
        b.star, b.chance = b.marks.star, b.marks.chance
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        b:SetScript("OnEnter", function(self) ns.Guard(ns.Row.ShowTooltip, self) end)
        b:SetScript("OnLeave", function() ns.Row.HideTooltip() end)
        b:SetScript("OnClick", function(self, mouse) ns.Guard(ns.Row.OnClick, self, mouse) end)
        view.icons[i] = b
        return b
    end

    -- so group headers draw above the card's backdrop
    local function groupLabel(c, i)
        local label = c.labels[i]
        if label then return label end
        label = W.Label(c, "", 11, Style.MUTED)
        label:SetWordWrap(false)
        c.labels[i] = label
        return label
    end

    function view:ScrollToTop() self.scroll:SetVerticalScroll(0) end

    -- buttons stay shown while rebound, so a hovered icon keeps its tooltip. marks: ns.Marks.Env
    function view:Render(list, opts, marks)
        local look = ns.addon.db.profile.icons
        local size = math.max(24, math.min(48, type(look.size) == "number" and look.size or ns.Marks.ICON))
        local textSize = type(look.textSize) == "number" and look.textSize or 0
        local width = self.scroll:GetWidth()
        if not width or width < 100 then width = 600 end
        local perLine = math.max(1, math.floor((width - 24) / (size + GAP)))
        local item = {}
        local y, used = 0, 0
        for i, entry in ipairs(list) do
            local c = card(i)
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", 0, -y)
            c:SetPoint("RIGHT", -2, 0)
            c.name.onClick, c.name.fillTooltip = entry.onClick, entry.fillTooltip
            c.name.text:SetText(entry.title or "?")
            c.name:SetWidth(c.name.text:GetStringWidth() + 4)
            c.info:SetText(entry.info or "")
            c.glow:SetShown(entry.glow and true or false)
            c:SetAlpha(entry.dim and 0.45 or 1)
            local inner, labelCount = Cards.TOP, 0
            -- entry.inline: each group a block (its label over its icons), the blocks side by side
            local x, lineHeight = 12, 0
            for _, group in ipairs(entry.groups or {}) do
                local left, top = 12, inner
                if entry.inline then
                    local label = group.label and group.label ~= "" and groupLabel(c, labelCount + 1) or nil
                    local labelWidth = 0
                    if label then
                        label:SetText(group.label)
                        labelWidth = label:GetStringWidth() + 8
                    end
                    local blockWidth = math.max(labelWidth, math.min(#group.rows, perLine) * (size + GAP))
                    if x > 12 and x + blockWidth > width - 12 then
                        inner, x, lineHeight = inner + lineHeight, 12, 0
                    end
                    left, top = x, inner
                    if label then
                        labelCount = labelCount + 1
                        label:ClearAllPoints()
                        label:SetPoint("TOPLEFT", c, "TOPLEFT", left, -top)
                        label:SetWidth(blockWidth)
                        label:Show()
                        top = top + 16
                    end
                    x = x + blockWidth + 10
                    lineHeight = math.max(lineHeight, (top - inner) + math.ceil(#group.rows / perLine) * (size + GAP) + 4)
                elseif group.label and group.label ~= "" then
                    labelCount = labelCount + 1
                    local label = groupLabel(c, labelCount)
                    label:ClearAllPoints()
                    label:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -inner)
                    label:SetPoint("RIGHT", c, "RIGHT", -12, 0)
                    label:SetText(group.label)
                    label:Show()
                    inner = inner + 16
                    top = inner
                end
                for n, row in ipairs(group.rows) do
                    used = used + 1
                    row.opts = opts
                    local b = iconButton(used)
                    b.data = row
                    local column, line = (n - 1) % perLine, math.floor((n - 1) / perLine)
                    b:ClearAllPoints()
                    b:SetPoint("TOPLEFT", c, "TOPLEFT", left + column * (size + GAP), -(top + line * (size + GAP)))
                    b:SetSize(size, size)
                    b.icon:SetTexture(row.info.icon or 134400)
                    b.border:SetShown(look.qualityBorder ~= false)
                    b.border:SetVertexColor(Labels.QualityRGB(row.info.quality))
                    ns.Marks.Size(b, size, textSize)
                    item.row, item.chance, item.quest = row, group.chances and group.chances[n], group.quests and group.quests[n]
                    ns.Marks.Apply(b, marks.corners, item, marks)
                    local faded = (look.fadeLoading ~= false and (row.status == "unknown" or row.status == "missing"))
                                    or (look.fadeFiltered ~= false and row.filteredOut and row.filteredOut ~= "level")
                    b:SetAlpha(faded and 0.5 or 1)
                    local r, g, blue = ns.Owned.Tint(row.record.id)
                    if r then b.tint:SetColorTexture(r, g, blue, 0.35) end
                    b.tint:SetShown(r ~= nil)
                    -- too high a level for now: red, not faded
                    if row.filteredOut == "level" and look.levelRed ~= false then
                        b.icon:SetVertexColor(1, 0.3, 0.3)
                    else
                        b.icon:SetVertexColor(1, 1, 1)
                    end
                    b:SetFrameLevel(c:GetFrameLevel() + 5)
                    b:Show()
                    ns.Row.RefreshTooltip(b)
                end
                if not entry.inline then inner = inner + math.ceil(#group.rows / perLine) * (size + GAP) + 4 end
            end
            inner = inner + lineHeight
            for n = labelCount + 1, #c.labels do c.labels[n]:Hide() end
            c:SetHeight(math.max(36, inner + 6))
            c:Show()
            y = y + c:GetHeight() + 6
        end
        for i = #list + 1, #self.cards do self.cards[i]:Hide() end
        for i = used + 1, #self.icons do
            local b = self.icons[i]
            if GameTooltip:GetOwner() == b then ns.Row.HideTooltip() end
            b.data = nil
            b:Hide()
        end
        self.scroll:SetContentHeight(y)
    end

    return view
end

-- a set piece no addon gives a source for (SetsTab) goes on its card once, by the item alone
local NO_SOURCE = {{}}

-- folded into a PvP, reputation or event line, a quest leaves fromQuest or viaQuests on it
local function fromQuest(source) return ns.Index.IsQuest(source) or source.fromQuest or source.viaQuests ~= nil end

local SLOT_ORDER = {}
for i, slot in ipairs(ns.Index.SLOTS) do SLOT_ORDER[slot] = i end

local function slotGroup(_, _, row)
    local slot = row.info.slot
    if not slot then return "?", L["Other"], 99 end
    return slot, Labels.Slot(slot), SLOT_ORDER[slot] or 98
end

-- an item counts once per card however many of its groups it's in. combine: one card for the whole tab
local function collect(spec, rows, ctx, groupOf, combine)
    local cards, order, shown, counted = {}, {}, 0, {}
    for _, row in ipairs(rows) do
        local seen = {}
        for _, source in ipairs(row.record.noSource and NO_SOURCE or row.sources) do
            if spec.accept(source, ctx, row) then
                local cardKey, title, cardOrder
                if combine then
                    cardKey, title, cardOrder = "all", spec.label, 0
                else
                    cardKey, title, cardOrder = spec.card(source, ctx, row)
                end
                local card = cards[cardKey]
                if not card then
                    card = {key = cardKey, title = title, order = cardOrder or 0, groups = {}, list = {}, items = 0, has = {}}
                    cards[cardKey] = card
                    order[#order + 1] = card
                end
                if spec.onSource then spec.onSource(card, source, ctx, row) end
                local groupKey, groupLabel, groupOrder = "", "", 0
                if groupOf then groupKey, groupLabel, groupOrder = groupOf(source, ctx, row) end
                local seenKey = tostring(cardKey) .. "\001" .. tostring(groupKey)
                if not seen[seenKey] then
                    seen[seenKey] = true
                    local group = card.groups[groupKey]
                    if not group then
                        group = {
                            label = groupLabel or "",
                            order = groupOrder or (#card.list + 1),
                            rows = {},
                            chances = {},
                            quests = {},
                            at = {},
                        }
                        card.groups[groupKey] = group
                        card.list[#card.list + 1] = group
                    end
                    group.rows[#group.rows + 1] = row
                    group.chances[#group.rows] = source.chance
                    group.at[row] = #group.rows
                    if not card.has[row] then
                        card.has[row] = true
                        card.items = card.items + 1
                    end
                    if not counted[row] then
                        counted[row] = true
                        shown = shown + 1
                    end
                end
                -- a boss drop that a quest there also gives still gets the mark
                if fromQuest(source) then
                    local group = card.groups[groupKey]
                    group.quests[group.at[row]] = true
                end
            end
        end
    end
    for _, card in ipairs(order) do
        table.sort(card.list, function(a, b)
            if a.order ~= b.order then return a.order < b.order end
            return a.label < b.label
        end)
    end
    return cards, order, shown
end

local function plainEntries(_, order, _, _)
    table.sort(order, function(a, b)
        if a.order ~= b.order then return a.order < b.order end
        return a.title < b.title
    end)
    local list = {}
    for _, card in ipairs(order) do
        list[#list + 1] = {title = card.title, info = format(L["%d items"], card.items), groups = card.list}
    end
    return list
end

-- the source switches a tab ignores, it lists those anyway: [tab key] = {"pvp"}
Cards.OWN = {}

-- the card and group headers over rows, as on the Favourites tab. a row in two groups is copied: the list binds by row
local function listRows(list, combine)
    local out = {}
    for _, entry in ipairs(list) do
        if entry.groups and #entry.groups > 0 then
            if not combine then
                local info = entry.info and entry.info ~= "" and ("   |cff9d9d9d" .. entry.info .. "|r") or ""
                out[#out + 1] = {header = (entry.title or "?") .. info}
            end
            for _, group in ipairs(entry.groups) do
                if group.label ~= "" then out[#out + 1] = {header = group.label, indent = combine and 0 or 1} end
                for _, row in ipairs(group.rows) do
                    local copy = {}
                    for k, v in pairs(row) do copy[k] = v end
                    out[#out + 1] = copy
                end
            end
        end
    end
    return out
end

-- spec: key, label, accept, card, group?, groups?, onSource?, entries?, emptyHint?, rows?, own?, wholeItems?. see
-- DungeonTab for a full one. rows(slot, ctx) -> rows, ctx replaces the filtered list. alsoLoad() -> records asked for
-- after the shown ones. wholeItems: the tab shows items "Upgrades only" leaves out, so its icons keep the arrow
-- each gets (source, ctx, row): a tab can go by the item itself, not its sources (SetsTab)
-- groups = {{key, label, group}}: the tab's own choices beside "None" and "Slot", saved in profile.cardView[key]. a
-- tab without groups always groups by group() and has no view choices (SetsTab)
function Cards.Tab(spec)
    local ui = {}
    Cards.OWN[spec.key] = spec.own

    local function settings() return spec.groups and ns.addon.db.profile.cardView[spec.key] or nil end

    local function groupItems()
        local items = {{value = "none", text = L["None"]}}
        for _, choice in ipairs(spec.groups) do items[#items + 1] = {value = choice.key, text = choice.label} end
        items[#items + 1] = {value = "slot", text = L["Slot"]}
        return items
    end

    local function viewBox(parent, label, tip, field)
        local box = W.CheckBox(parent, "", function(on)
            settings()[field] = on
            ns.FireChange("view")
        end)
        box.Text:SetFontObject("GameFontHighlightSmall")
        box:SetLabel(label)
        W.AddTooltip(box, function(tooltip)
            tooltip:AddLine(label)
            tooltip:AddLine(tip, 1, 1, 1, true)
        end)
        return box
    end

    local function create(parent)
        ui.slot = Cards.SlotDropdown(parent)
        if spec.groups then
            ui.groupLabel = W.Label(parent, L["Group:"], 11, Style.MUTED)
            ui.groupLabel:SetPoint("LEFT", ui.slot, "RIGHT", 14, 0)
            ui.group = W.Dropdown(parent, 110, groupItems, function(value)
                settings().group = value
                ns.FireChange("view")
            end)
            ui.group:SetPoint("LEFT", ui.groupLabel, "RIGHT", 8, 0)
            ui.combine = viewBox(parent, L["Combine"], L["One card for the whole tab, without the names it's split by."],
                                 "combine")
            ui.combine:SetPoint("LEFT", ui.group, "RIGHT", 14, 0)
            ui.list = viewBox(parent, L["List view"], L["Rows with names, levels and scores instead of icons."], "list")
            ui.list:SetPoint("LEFT", ui.combine, "RIGHT", ui.combine.Text:GetStringWidth() + 16, 0)
            ui.rows = ns.SlotTab.CreateList(parent, function(key) ns.MainWindow.SetSort(key) end)
            ui.rows:Place(-Cards.TOP, 0, 0, 0)
        end
        ui.view = Cards.Create(parent)
    end

    -- the saved choice's group function; one the tab doesn't have (an imported profile) is "None"
    local function chosenGroup(view)
        if not view then return spec.group end
        if view.group == "slot" then return slotGroup end
        for _, choice in ipairs(spec.groups) do if choice.key == view.group then return choice.group end end
        return nil
    end

    local function refresh(ctx, kinds)
        local index = ns.GetIndex()
        if not index then return end
        local slot = ns.Filters().dungeonSlot or "ALL"
        ui.slot:SetValue(slot)
        local view = settings()
        local groupOf, combine, asList = chosenGroup(view), view and view.combine == true, view and view.list == true
        if view then
            ui.group:SetValue(groupOf and view.group or "none", true)
            ui.combine:SetChecked(combine)
            ui.list:SetChecked(asList)
        end
        local rows
        if spec.rows then
            rows, ctx = spec.rows(Cards.Slot(), ctx)
        else
            rows, ctx = ns.MainWindow.Rows(nil, Cards.Slot(), nil, ctx, ns.MainWindow.Filters(spec.key))
        end
        local cards, order, shown = collect(spec, rows, ctx, groupOf, combine)
        local list
        if combine then
            local all = order[1]
            list = all and {{title = all.title, info = format(L["%d items"], all.items), groups = all.list}} or {}
        else
            list = (spec.entries or plainEntries)(cards, order, ctx, index)
            -- a dungeon's slots side by side, a card stays a few lines tall
            if groupOf == slotGroup then for _, entry in ipairs(list) do entry.inline = true end end
        end
        local empty = L["No items match the filters."]
        local hint = spec.emptyHint and spec.emptyHint(index)
        if hint then empty = empty .. "\n" .. hint end
        empty = ns.MainWindow.EmptyText(empty)
        local toTop = (kinds and kinds.tab) or ui.shownSlot ~= slot or ui.shownAsList ~= asList
        ui.view.scroll:SetShown(not asList)
        if ui.rows then ui.rows:SetShown(asList) end
        if asList then
            ui.view.empty:Hide()
            ui.rows:SetRows(listRows(list, combine), ns.MainWindow.RowOptions(nil, nil, ctx), empty, toTop)
        else
            ui.view:Render(list, ns.MainWindow.RowOptions(nil, nil, ctx), ns.Marks.Env(ctx, spec.key, not spec.wholeItems))
            -- new data keeps the scroll position
            if toTop then ui.view:ScrollToTop() end
            ui.view.empty:SetText(empty)
            ui.view.empty:SetShown(shown == 0)
        end
        ui.shownAsList = asList
        if (kinds and (kinds.tab or kinds.data or kinds.filters)) or ui.shownSlot ~= slot then
            -- only this tab's items are asked for, card by card, top first: the first dungeon (raid, zone) fills in
            -- before the next
            local records = {}
            for _, entry in ipairs(list) do
                for _, group in ipairs(entry.groups or {}) do
                    for _, row in ipairs(group.rows) do records[#records + 1] = row.record end
                end
            end
            if spec.alsoLoad then for _, record in ipairs(spec.alsoLoad()) do records[#records + 1] = record end end
            ns.Items.Request(records, true)
        end
        ui.shownSlot = slot
        ns.MainWindow.shownCount, ns.MainWindow.shownText = shown, nil
    end

    table.insert(ns.MainTabs, {key = spec.key, label = spec.label, Create = create, Refresh = refresh})
    return ui
end
