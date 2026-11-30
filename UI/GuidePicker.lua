-- GearQuest's guide list for one spec: a tier for each item, slot by slot, then added as favourites in one go
local _, ns = ...
local L = ns.L
local W, Style, Labels = ns.Widgets, ns.Style, ns.Labels

local GuidePicker = {}
ns.GuidePicker = GuidePicker

local WIDTH, ROW, HEADING = 620, 52, 30
local SKIP = "skip"
local frame, current
local choice = {} -- [id .. slot] = a tier key or SKIP

local function keyOf(item) return item.id .. item.slot end

local function tierItems()
    local items = {}
    for _, tier in ipairs(ns.Favourites.TiersFor(ns.charKey)) do items[#items + 1] = {value = tier.key, text = tier.label} end
    items[#items + 1] = {value = SKIP, text = L["Don't add"]}
    return items
end

local function recordOf(item)
    local index = ns.GetIndex()
    return index and index.byKey[item.id] or {key = item.id, id = item.id, sources = {}, noSource = true}
end

local function add()
    local added, already = 0, 0
    for _, item in ipairs(current.items) do
        local tier = choice[keyOf(item)]
        if tier and tier ~= SKIP and ns.Favourites.CanAdd(item.id) then
            if ns.Favourites.Has(item.id, tier) then
                already = already + 1
            else
                ns.Favourites.SetTier(item.id, tier, true)
                added = added + 1
            end
        end
    end
    frame.status:SetText(format(L["%d added, %d already there."], added, already))
end

local function create()
    frame = CreateFrame("Frame", "ForeverLootFinderGuide", UIParent, "ButtonFrameTemplate")
    ButtonFrameTemplate_HidePortrait(frame)
    frame:SetSize(WIDTH, 520)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    tinsert(UISpecialFrames, "ForeverLootFinderGuide")
    frame.Inset:ClearAllPoints()
    frame.Inset:SetPoint("TOPLEFT", 4, -26)
    frame.Inset:SetPoint("BOTTOMRIGHT", -6, 36)
    frame.summary = W.Label(frame.Inset, "", 11, Style.MUTED)
    frame.summary:SetPoint("TOPLEFT", 10, -8)
    frame.summary:SetPoint("RIGHT", -10, 0)
    frame.scroll = W.ScrollArea(frame.Inset)
    frame.scroll:SetPoint("TOPLEFT", 8, -28)
    frame.scroll:SetPoint("BOTTOMRIGHT", -28, 8)
    frame.rows, frame.headings = {}, {}
    frame.add = W.Button(frame, L["Add to favourites"], nil, 22, add)
    frame.add:FitWidth()
    frame.add:SetPoint("BOTTOMLEFT", 10, 8)
    frame.status = W.Label(frame, "", 11, Style.MUTED)
    frame.status:SetPoint("LEFT", frame.add, "RIGHT", 10, 0)
    frame.status:SetPoint("RIGHT", -10, 0)
    frame:SetScript("OnHide", function() frame.status:SetText("") end)
    frame:Hide()
end

-- its dropdown sets every item of the slot, and shows their tier while they share one
local function heading(index)
    local head = frame.headings[index]
    if head then return head end
    head = CreateFrame("Frame", nil, frame.scroll.content)
    head:SetHeight(HEADING)
    head.label = W.Label(head, "", 13, Style.ACCENT)
    head.label:SetPoint("LEFT", 4, 0)
    head.tier = W.Dropdown(head, 130, tierItems, function(value)
        for _, item in ipairs(current.items) do if item.slot == head.slot then choice[keyOf(item)] = value end end
        GuidePicker.Refresh()
    end, L["Mixed"])
    head.tier:SetPoint("RIGHT", -4, 0)
    frame.headings[index] = head
    return head
end

local function itemRow(index)
    local row = frame.rows[index]
    if row then return row end
    row = CreateFrame("Button", nil, frame.scroll.content)
    row:SetHeight(ROW - 2)
    W.StyleRow(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(30, 30)
    row.icon:SetPoint("LEFT", 2, 0)
    row.tier = W.Dropdown(row, 130, tierItems, function(value)
        if not row.item then return end
        choice[keyOf(row.item)] = value
        GuidePicker.Refresh()
    end)
    row.tier:SetPoint("RIGHT", -4, 0)
    local lines = {}
    for i, line in ipairs({{12, -3}, {11, -19}, {11, -34}}) do
        lines[i] = W.Label(row, "", line[1], i > 1 and Style.MUTED or nil)
        lines[i]:SetPoint("TOPLEFT", 38, line[2])
        lines[i]:SetPoint("TOPRIGHT", -140, line[2])
        lines[i]:SetWordWrap(false)
    end
    row.name, row.sources, row.note = lines[1], lines[2], lines[3]
    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.item.id)
        if self.item.note then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(ns.GearQuest.COLOR .. "GearQuest:|r " .. self.item.note, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.rows[index] = row
    return row
end

function GuidePicker.Refresh()
    if not frame or not current or not frame:IsShown() then return end
    local index = ns.GetIndex()
    frame:SetTitle("GearQuest: " .. current.label)
    frame.summary:SetText(format(L["%d items from the Wowhead Forever guide. Pick a tier for each, or leave it out."],
                                 #current.items))
    for _, row in ipairs(frame.rows) do row:Hide() end
    for _, head in ipairs(frame.headings) do head:Hide() end
    local shared = {}
    for _, item in ipairs(current.items) do
        local tier = choice[keyOf(item)]
        if shared[item.slot] == nil then
            shared[item.slot] = tier
        elseif shared[item.slot] ~= tier then
            shared[item.slot] = false
        end
    end
    local y, rows, headings, slot = 0, 0, 0, nil
    for _, item in ipairs(current.items) do
        if item.slot ~= slot then
            slot = item.slot
            headings = headings + 1
            local head = heading(headings)
            head.slot = slot
            head:ClearAllPoints()
            head:SetPoint("TOPLEFT", 0, -y)
            head:SetPoint("RIGHT")
            head.label:SetText(Labels.Slot(slot))
            head.tier:SetValue(shared[slot] or nil, true)
            head:Show()
            y = y + HEADING
        end
        rows = rows + 1
        local row = itemRow(rows)
        local record = recordOf(item)
        local info = ns.Items.Info(record)
        row.item = item
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -y)
        row:SetPoint("RIGHT")
        row.icon:SetTexture(info.icon or 134400)
        local name = Labels.QualityHex(info.quality) .. (info.name or item.name or ("#" .. item.id)) .. "|r"
        if ns.Favourites.Value(item.id) then name = ns.Tooltip.STAR .. " " .. name end
        row.name:SetText(name .. "  |cff9d9d9d#" .. item.place .. "|r")
        local sources = {}
        for _, source in ipairs(ns.Tooltip.MergeQuests(ns.DoableSources(record.sources))) do
            sources[#sources + 1] = ns.Tooltip.SourceText(source, index and index.dungeonByKey)
        end
        row.sources:SetText(#sources > 0 and table.concat(sources, "; ") or ("|cffff8040" .. L["Source unknown"] .. "|r"))
        row.note:SetText(item.note and (ns.GearQuest.COLOR .. "GearQuest:|r " .. item.note) or "")
        row.tier:SetValue(choice[keyOf(item)], true)
        row:Show()
        y = y + ROW
    end
    frame.scroll:SetContentHeight(y)
end

-- every open starts from the guide's order: its first picks as BiS, the rest as Nice to have
function GuidePicker.Show(list)
    if not list then return end
    if not frame then create() end
    current = list
    wipe(choice)
    local records = {}
    for _, item in ipairs(list.items) do
        choice[keyOf(item)] = item.best and "BIS" or "NICE"
        records[#records + 1] = recordOf(item)
    end
    frame.status:SetText("")
    frame:Show()
    frame:Raise()
    GuidePicker.Refresh()
    ns.Items.Request(records)
end

function GuidePicker.Hide() if frame then frame:Hide() end end

ns.OnChange(function(kinds) if kinds.favourites or kinds.items or kinds.data then GuidePicker.Refresh() end end)
