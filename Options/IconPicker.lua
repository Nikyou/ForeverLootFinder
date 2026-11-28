-- a grid of the game's icons, or one typed: an item ID, an icon name or a link
local _, ns = ...
local L = ns.L
local W, Style = ns.Widgets, ns.Style

local IconPicker = {}
ns.IconPicker = IconPicker

local SIZE, GAP, COLUMNS, ROWS = 36, 4, 10, 7
local frame, icons, onPick

-- the macro window's lists. they fill the table they're given; an old client returns one instead
local function gameIcons()
    if icons then return icons end
    icons = {}
    for _, name in ipairs({"GetLooseMacroIcons", "GetMacroIcons", "GetMacroItemIcons"}) do
        local fn = rawget(_G, name)
        if fn then
            local ok, out = pcall(fn, icons)
            if ok and type(out) == "table" and out ~= icons then
                for _, icon in ipairs(out) do icons[#icons + 1] = icon end
            end
        end
    end
    return icons
end

-- a name alone is under Interface\Icons
local function texture(icon)
    if type(icon) == "string" and not icon:find("\\", 1, true) then return "Interface\\Icons\\" .. icon end
    return icon
end

-- an item ID, an item or spell link, or an icon name
function IconPicker.Parse(text)
    text = strtrim(text or "")
    if text == "" then return nil end
    local spell = tonumber(text:match("|Hspell:(%d+)"))
    if spell then
        local getTexture = rawget(_G, "GetSpellTexture")
        return getTexture and getTexture(spell) or nil
    end
    local id = ns.Util.ItemIDFromLink(text) or tonumber(text:match("^(%d+)$"))
    if id then return select(5, C_Item.GetItemInfoInstant(id)) end
    return texture(text)
end

local function pick(icon)
    frame:Hide()
    if onPick then onPick(icon) end
end

-- only the shown rows have buttons; the scroll moves which icons they show
local function update()
    local list = gameIcons()
    local first = math.floor(frame.scroll:GetVerticalScroll() / (SIZE + GAP)) * COLUMNS
    for i, button in ipairs(frame.buttons) do
        local icon = list[first + i]
        button.icon = icon
        button:SetShown(icon ~= nil)
        if icon then button.texture:SetTexture(texture(icon)) end
    end
end

local function create()
    frame = CreateFrame("Frame", "ForeverLootFinderIconPicker", UIParent)
    frame.Border = CreateFrame("Frame", nil, frame, "DialogBorderTranslucentTemplate")
    frame.Border:SetAllPoints()
    frame:SetSize(COLUMNS * (SIZE + GAP) + 64, ROWS * (SIZE + GAP) + 150)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    tinsert(UISpecialFrames, "ForeverLootFinderIconPicker")
    frame.title = W.Label(frame, L["Choose an icon"], 14)
    frame.title:SetPoint("TOP", 0, -16)

    frame.scroll = W.ScrollArea(frame)
    frame.scroll:SetPoint("TOPLEFT", 24, -44)
    frame.scroll:SetSize(COLUMNS * (SIZE + GAP), ROWS * (SIZE + GAP))
    frame.scroll:HookScript("OnVerticalScroll", update)
    frame.buttons = {}
    for i = 1, COLUMNS * ROWS do
        local button = CreateFrame("Button", nil, frame.scroll)
        button:SetSize(SIZE, SIZE)
        local column, row = (i - 1) % COLUMNS, math.floor((i - 1) / COLUMNS)
        button:SetPoint("TOPLEFT", column * (SIZE + GAP), -row * (SIZE + GAP))
        button.texture = button:CreateTexture(nil, "ARTWORK")
        button.texture:SetAllPoints()
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        button:SetScript("OnClick", function(self) pick(self.icon) end)
        frame.buttons[i] = button
    end
    frame.none = W.Label(frame, L["This client lists no icons: type one below."], nil, Style.MUTED)
    frame.none:SetPoint("CENTER", frame.scroll)

    frame.fieldLabel = W.Label(frame, L["Item ID, icon name, or shift-click a link:"], nil, Style.MUTED)
    frame.fieldLabel:SetPoint("TOPLEFT", frame.scroll, "BOTTOMLEFT", 0, -12)
    frame.field = W.EditBox(frame, 240)
    frame.field:SetPoint("TOPLEFT", frame.fieldLabel, "BOTTOMLEFT", 6, -4)
    frame.field:SetScript("OnEnterPressed", function(self)
        local icon = IconPicker.Parse(self:GetText())
        if icon then pick(icon) end
    end)
    frame.use = W.Button(frame, L["Use"], nil, 22, function()
        local icon = IconPicker.Parse(frame.field:GetText())
        if icon then pick(icon) end
    end)
    frame.use:FitWidth()
    frame.use:SetPoint("LEFT", frame.field, "RIGHT", 8, 0)

    local cancel = W.Button(frame, L["Cancel"], nil, 22, function() frame:Hide() end)
    cancel:FitWidth(30)
    cancel:SetPoint("BOTTOMRIGHT", -24, 20)
    local star = W.Button(frame, L["Coloured star"], nil, 22, function() pick(nil) end)
    star:FitWidth(30)
    star:SetPoint("RIGHT", cancel, "LEFT", -6, 0)
    frame:Hide()
end

-- a shift-click on an item or spell goes into the box while it has focus
local function insertLink(link)
    if frame and frame:IsShown() and frame.field:HasFocus() then
        frame.field:SetText(link)
        return true
    end
end

function IconPicker.Open(callback)
    if not frame then
        create()
        if rawget(_G, "ChatEdit_InsertLink") then hooksecurefunc("ChatEdit_InsertLink", insertLink) end
    end
    onPick = callback
    local list = gameIcons()
    frame.scroll:SetContentHeight(math.ceil(#list / COLUMNS) * (SIZE + GAP))
    frame.scroll:SetVerticalScroll(0)
    frame.scroll:SetShown(#list > 0)
    frame.none:SetShown(#list == 0)
    frame.field:SetText("")
    update()
    frame:Show()
    frame:Raise()
end
