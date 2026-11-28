-- Baganator's icon corners: four lists around a sample icon. click a mark to pick it up, click again to put it down
local _, ns = ...
local L = ns.L
local W, Style, Options, Marks = ns.Widgets, ns.Style, ns.Options, ns.Marks

local BOX_WIDTH, ROW, PAD = 210, 20, 6
local BOX_HEIGHT = #Marks.LIST * ROW + PAD * 2
local controls = {}
local carry -- the mark picked up: {key, corner, index}, the corner and index to put it back

local function profile() return ns.addon.db.profile end

-- the text marks' size before any is picked, for the slider
local function gameTextSize() return controls.sample.marks.chance.font[2] or 12 end

local function refresh()
    local look = profile().icons
    for key, box in pairs(controls.look) do box:SetChecked(look[key] ~= false) end
    controls.size:SetValue(look.size)
    controls.textSize:SetValue(look.textSize > 0 and look.textSize or gameTextSize())
    Marks.Size(controls.sample, 40, look.textSize)
    local corners = Marks.Corners(profile())
    for _, corner in ipairs(Marks.CORNERS) do
        local box, list = controls.boxes[corner], corners[corner]
        for i, row in ipairs(box.rows) do
            local key = list[i]
            row:SetShown(key ~= nil)
            if key then
                row.key = key
                row.label:SetText("|cff9d9d9d" .. i .. "|r  " .. Marks.BY_KEY[key].label)
            end
        end
    end
    Marks.Preview(controls.sample, corners)
end

local function changed(corners)
    Marks.Save(profile(), corners)
    refresh()
    ns.FireChange("profile")
end

-- cancel puts it back where it came from, a click outside the lists takes it off
local function drop(cancel)
    if not carry then return end
    local corners = Marks.Corners(profile())
    local target, index
    if not cancel then
        for _, corner in ipairs(Marks.CORNERS) do
            local box = controls.boxes[corner]
            if box:IsMouseOver() then
                target, index = corner, #corners[corner] + 1
                for i, row in ipairs(box.rows) do
                    -- the top half of a row goes before it
                    if row:IsShown() and row:IsMouseOver() then
                        index = row:IsMouseOver(0, ROW / 2) and i or i + 1
                    end
                end
            end
        end
    elseif carry.corner then
        target, index = carry.corner, carry.index
    end
    if target then table.insert(corners[target], math.min(index, #corners[target] + 1), carry.key) end
    carry = nil
    controls.carrier:Hide()
    changed(corners)
end

local function follow(self)
    local scale = UIParent:GetEffectiveScale()
    local x, y = GetCursorPosition()
    self:ClearAllPoints()
    self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end

local function pickUp(key)
    if carry then drop(true) end
    local corners = Marks.Corners(profile())
    carry = {key = key}
    for _, corner in ipairs(Marks.CORNERS) do
        for i, k in ipairs(corners[corner]) do
            if k == key then
                carry.corner, carry.index = corner, i
                table.remove(corners[corner], i)
                break
            end
        end
    end
    changed(corners)
    controls.carrier.text:SetText(Marks.BY_KEY[key].label)
    follow(controls.carrier)
    controls.carrier:Show()
end

local function box(editor, corner)
    local b = W.Panel(editor)
    b:SetSize(BOX_WIDTH, BOX_HEIGHT)
    b:SetPoint(corner)
    b.rows = {}
    for i = 1, #Marks.LIST do
        local row = CreateFrame("Button", nil, b)
        row:SetHeight(ROW)
        row:SetPoint("TOPLEFT", PAD, -PAD - (i - 1) * ROW)
        row:SetPoint("RIGHT", -PAD, 0)
        W.StyleRow(row)
        row.label = W.Label(row, "")
        row.label:SetPoint("LEFT", 6, 0)
        row.label:SetPoint("RIGHT", -4, 0)
        row.label:SetWordWrap(false)
        row:SetScript("OnClick", function(self) pickUp(self.key) end)
        b.rows[i] = row
    end
    return b
end

local function create(parent)
    -- Baganator's switches and sizes over its corners
    local left = W.Column(parent, 0, Options.COLUMN)
    left.title(L["Look"])
    controls.look = {}
    for _, entry in ipairs({
        {"fadeLoading", L["Fade items still loading or not on this server"]},
        {"fadeFiltered", L["Sets: fade pieces your filters hide elsewhere"]},
        {"levelRed", L["Sets: red for pieces above your level filter"]}, {"qualityBorder", L["Quality colour border"]},
    }) do
        controls.look[entry[1]] = left.check(entry[2], function(value)
            profile().icons[entry[1]] = value
            ns.FireChange("profile")
        end)
    end

    -- a drag fires on every step, the cards redraw once it stops
    local resized = W.Debounce(0.2, function() ns.FireChange("profile") end)
    local right = W.Column(parent, Options.RIGHT, Options.COLUMN)
    right.title(L["Size"])
    controls.size = W.Slider(parent, L["Icon size"], 24, 48, 2, Options.COLUMN - 20, function(value)
        profile().icons.size = value
        resized()
    end)
    right.place(controls.size, 46)
    controls.textSize = W.Slider(parent, L["Text size"], 6, 20, 1, Options.COLUMN - 20, function(value)
        profile().icons.textSize = value
        Marks.Size(controls.sample, 40, value)
        resized()
    end)
    right.place(controls.textSize, 46)
    local sizes = W.Button(parent, L["Default sizes"], nil, 22, function()
        profile().icons.size, profile().icons.textSize = Marks.ICON, 0
        refresh()
        ns.FireChange("profile")
    end)
    sizes:FitWidth()
    right.place(sizes, 30)

    local col = W.Column(parent, 0, Options.RIGHT + Options.COLUMN)
    col.top = function() return math.max(left.y, right.y) + 6 end
    col.title(L["Icon corners"])
    col.help(
      L["Marks on the item icons of the card tabs: Dungeons, Quests, Professions and the rest. By slot is a list and has none."],
      0)
    col.help(
      L["Click a mark to pick it up, then click in a corner's list to put it there, or anywhere else to take it off. A corner shows the first mark in its list that the item has."],
      0)

    local editor = CreateFrame("Frame", nil, parent)
    editor:SetSize(Options.RIGHT + Options.COLUMN, BOX_HEIGHT * 2 + 16)
    controls.boxes = {}
    for _, corner in ipairs(Marks.CORNERS) do controls.boxes[corner] = box(editor, corner) end

    local sample = CreateFrame("Frame", nil, editor)
    sample:SetSize(40, 40)
    sample:SetPoint("CENTER", 0, 40)
    sample.icon = sample:CreateTexture(nil, "ARTWORK")
    sample.icon:SetAllPoints()
    sample.icon:SetTexture("Interface\\Icons\\INV_Sword_04")
    sample.border = sample:CreateTexture(nil, "OVERLAY")
    sample.border:SetTexture("Interface\\Common\\WhiteIconFrame")
    sample.border:SetAllPoints()
    sample.border:SetVertexColor(ns.Labels.QualityRGB(4))
    Marks.Attach(sample)
    controls.sample = sample

    controls.add = W.Dropdown(editor, 200, function()
        local items = {}
        for _, mark in ipairs(Marks.LIST) do items[#items + 1] = {value = mark.key, text = mark.label} end
        return items
    end, function(key)
        controls.add:SetValue(nil)
        pickUp(key)
    end, L["Add a mark"])
    controls.add:SetPoint("TOP", sample, "BOTTOM", 0, -24)
    local reset = W.Button(editor, L["Default corners"], nil, 22, function()
        if carry then drop(true) end
        local corners = {}
        for _, corner in ipairs(Marks.CORNERS) do corners[corner] = {Marks.DEFAULTS[corner]} end
        changed(corners)
    end)
    reset:FitWidth()
    reset:SetPoint("TOP", controls.add, "BOTTOM", 0, -10)
    -- another page, or the window closing, puts the mark back
    editor:SetScript("OnHide", function() drop(true) end)
    col.place(editor, BOX_HEIGHT * 2 + 16)

    col.help(
      L["Upgrade arrow: an upgrade for the scale picked at the top. Not shown while \"Upgrades only\" is on, every item there is one."],
      0)
    col.help(L["Quest mark: a quest gives the item there. Not shown on the Quests tab."], 0)

    local carrier = CreateFrame("Frame", nil, UIParent)
    carrier:SetSize(BOX_WIDTH - PAD * 2, ROW)
    carrier:SetFrameStrata("TOOLTIP")
    carrier.bg = carrier:CreateTexture(nil, "BACKGROUND")
    carrier.bg:SetAllPoints()
    carrier.bg:SetColorTexture(0.15, 0.15, 0.15, 0.9)
    carrier.text = W.Label(carrier, "", 12, Style.ACCENT)
    carrier.text:SetPoint("LEFT", 8, 0)
    carrier:EnableMouse(true)
    carrier:SetScript("OnUpdate", follow)
    carrier:SetScript("OnMouseDown", function(_, button) drop(button == "RightButton") end)
    carrier:Hide()
    controls.carrier = carrier
end

table.insert(ns.OptionsTabs, {key = "icons", label = L["Icons"], Create = create, Refresh = refresh})
