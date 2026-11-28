-- Blizzard's icon popup, the macro window's, made to edit a tier: its name and its icon, with a search box and the
-- icons' tooltips added
local _, ns = ...
local L = ns.L
local W = ns.Widgets

local IconPicker = {}
ns.IconPicker = IconPicker

local frame, target
local names -- icon file names by file ID, from an icon names addon; false when there's none

local function template() return rawget(_G, "IconSelectorPopupFrameTemplateMixin") end

function IconPicker.Available() return template() ~= nil end

-- a name alone is under Interface\Icons
local function texture(icon)
    if type(icon) == "string" and not icon:find("\\", 1, true) then return "Interface\\Icons\\" .. icon end
    return icon
end

-- the macro window's lists, each filled into the table it's given
local lists
local function gameIcons()
    if lists then return lists end
    lists = {spell = {}, item = {}}
    for _, source in ipairs({
        {"GetLooseMacroIcons", "spell"}, {"GetMacroIcons", "spell"}, {"GetLooseMacroItemIcons", "item"},
        {"GetMacroItemIcons", "item"},
    }) do
        local fn = rawget(_G, source[1])
        if fn then pcall(fn, lists[source[2]]) end
    end
    return lists
end

-- an icon names addon's data, read only
local function iconNames()
    if names ~= nil then return names or nil end
    for _, addon in ipairs({"IconFileNames", "LargerMacroIconSelectionData"}) do
        -- a missing one only fails to load
        if not C_AddOns.IsAddOnLoaded(addon) then pcall(C_AddOns.LoadAddOn, addon) end
    end
    names = rawget(_G, "ICON_FILE_NAMES")
    local data = rawget(_G, "LargerMacroIconSelectionData")
    if type(names) ~= "table" and type(data) == "table" and data.GetFileData then
        local ok, found = pcall(data.GetFileData, data)
        names = ok and type(found) == "table" and found or nil
    end
    names = type(names) == "table" and names or false
    return names or nil
end

-- the popup asks it for icons by index, like Blizzard's provider. the first is the coloured star; a search replaces
-- the rest
local provider = {types = {spell = true, item = true}}

function provider:Build()
    local list = {false}
    if self.found then
        for _, icon in ipairs(self.found) do list[#list + 1] = icon end
    else
        local icons = gameIcons()
        for _, kind in ipairs({"spell", "item"}) do
            if self.types[kind] then for _, icon in ipairs(icons[kind]) do list[#list + 1] = icon end end
        end
    end
    self.list = list
end

function provider:GetNumIcons() return #self.list end

function provider:GetIconByIndex(index)
    local icon = self.list[index]
    if icon == false then return ns.Tooltip.STAR_TEXTURE end
    return texture(icon)
end

function provider:GetIndexOfIcon(icon)
    if icon == nil or icon == ns.Tooltip.STAR_TEXTURE then return 1 end
    for index = 2, #self.list do if texture(self.list[index]) == icon then return index end end
end

-- Blizzard's filter: its icon type values
function provider:SetIconTypes(types)
    local enum = rawget(_G, "IconDataProviderIconType") or {Spell = 1, Item = 2}
    self.types = {}
    for _, kind in ipairs(types or {enum.Spell, enum.Item}) do
        if kind == enum.Spell then self.types.spell = true end
        if kind == enum.Item then self.types.item = true end
    end
    self:Build()
end

function provider:Release() end

-- the icons of the items whose names have the text, from the index: there's no list of icon names without an addon
local itemIcons
local function itemsNamed(text, add)
    if not itemIcons then
        itemIcons = {}
        local index = ns.GetIndex()
        for _, record in ipairs(index and index.records or {}) do
            local name = record.id > 0 and (ns.Items.Info(record).name or record.name)
            local icon = name and select(5, C_Item.GetItemInfoInstant(record.id))
            if icon then itemIcons[#itemIcons + 1] = {name = ns.Util.Lower(name), icon = icon} end
        end
    end
    for _, item in ipairs(itemIcons) do if item.name:find(text, 1, true) then add(item.icon) end end
end

-- a file ID, item:ID, spell:ID or a link, else a name
local function search(text)
    text = strtrim(text or "")
    if text == "" then return nil end
    local out, seen = {}, {}
    local function add(icon)
        if icon and not seen[icon] then
            seen[icon] = true
            out[#out + 1] = icon
        end
    end
    local kind, id = text:lower():match("(%a+)[:=](%d+)")
    local number = tonumber(text)
    if number then
        add(number)
        add(select(5, C_Item.GetItemInfoInstant(number)))
    elseif kind == "item" then
        add(select(5, C_Item.GetItemInfoInstant(tonumber(id))))
    elseif kind == "spell" then
        local spellTexture = rawget(_G, "C_Spell") and C_Spell.GetSpellTexture or rawget(_G, "GetSpellTexture")
        if spellTexture then add(spellTexture(tonumber(id))) end
    else
        local lower = ns.Util.Lower(text)
        for fileID, name in pairs(iconNames() or {}) do if name:find(lower, 1, true) then add(fileID) end end
        itemsNamed(lower, add)
    end
    return out
end

local function selectedButton() return frame.BorderBox.SelectedIconArea.SelectedIconButton end

-- the icons' tooltips: index and file ID, and the file name when an addon knows it
local function iconTooltip(button)
    local index, icon = button:GetSelectionIndex(), button:GetSelection()
    GameTooltip:SetOwner(button, "ANCHOR_TOPLEFT")
    if index == 1 then
        GameTooltip:AddLine(L["Coloured star"])
    else
        GameTooltip:AddLine(format("%d |cff71d5ff%s|r", index, tostring(icon)))
        local name = type(icon) == "number" and (iconNames() or {})[icon]
        if name then GameTooltip:AddLine(name, 1, 1, 1) end
    end
    GameTooltip:Show()
end

local function hookButtons()
    for _, button in pairs(frame.IconSelector.ScrollBox:GetFrames()) do
        if not button.flfTooltip then
            button.flfTooltip = true
            button:HookScript("OnEnter", iconTooltip)
            button:HookScript("OnLeave", function() GameTooltip:Hide() end)
        end
    end
end

local function create()
    local base = template()
    frame = CreateFrame("Frame", "ForeverLootFinderIconPicker", UIParent, "IconSelectorPopupFrameTemplate")
    -- the template sits it beside its parent's right edge, the macro window's; UIParent's is off the screen
    frame:ClearAllPoints()
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    tinsert(UISpecialFrames, "ForeverLootFinderIconPicker")
    frame.iconDataProvider = provider
    frame.BorderBox.EditBoxHeaderText:SetText(L["Tier name:"])

    -- the template's buttons and events call these on the frame. its OnShow and OnHide were bound when it was made, so
    -- those two are set again below
    function frame:OnShow()
        base.OnShow(self)
        -- the filter only rebuilds the list when it changes, and it opens as it was
        provider.found = nil
        provider:Build()
        local filters = rawget(_G, "IconSelectorPopupFrameIconFilterTypes")
        self:SetIconFilter(filters and filters.All or 1)
        self:Update()
        self.IconSelector:SetSelectedCallback(function(_, icon)
            self.chosen = icon
            selectedButton():SetIconTexture(icon)
            -- the index is set after this
            C_Timer.After(0, function() if self:IsShown() then self:SetSelectedIconText() end end)
        end)
        hookButtons()
    end

    function frame:OnHide()
        base.OnHide(self)
        self.search:SetText("")
    end
    frame:SetScript("OnShow", frame.OnShow)
    frame:SetScript("OnHide", frame.OnHide)

    function frame:Update()
        local edit = self.BorderBox.IconSelectorEditBox
        edit:SetText(target.label or "")
        edit:SetEnabled(target.renamable)
        if target.renamable then edit:SetFocus() end
        self.chosen = texture(target.icon) or ns.Tooltip.STAR_TEXTURE
        self.IconSelector:SetSelectionsDataProvider(function(index) return self:GetIconByIndex(index) end,
                                                    function() return self:GetNumIcons() end)
        self.IconSelector:SetSelectedIndex(self:GetIndexOfIcon(self.chosen))
        selectedButton():SetIconTexture(self.chosen)
        self.IconSelector:ScrollToSelectedIndex()
        self:SetSelectedIconText()
    end

    -- an item or spell dropped on it
    function frame:SetIconFromMouse()
        base.SetIconFromMouse(self)
        self.chosen = selectedButton():GetIconTexture()
    end

    function frame:OkayButton_OnClick()
        base.OkayButton_OnClick(self)
        local icon = self.chosen ~= ns.Tooltip.STAR_TEXTURE and self.chosen or nil
        target.done(strtrim(self.BorderBox.IconSelectorEditBox:GetText() or ""), icon)
    end

    -- left of Okay, along the bottom
    local box = W.EditBox(frame, 200)
    -- over the template's border box, which covers the frame
    box:SetFrameLevel(frame.BorderBox:GetFrameLevel() + 1)
    box:SetPoint("BOTTOMLEFT", 74, 15)
    box:SetPoint("RIGHT", frame.BorderBox.OkayButton, "LEFT", -8, 0)
    box.label = W.Label(box, L["Search:"], 13, ns.Style.ACCENT)
    box.label:SetPoint("RIGHT", box, "LEFT", -8, 0)
    local run = W.Debounce(0.25, function()
        provider.found = search(box:GetText())
        -- red: nothing found
        local none = provider.found ~= nil and #provider.found == 0
        box:SetTextColor(1, none and 0.3 or 1, none and 0.3 or 1)
        provider:Build()
        frame.IconSelector:UpdateSelections()
        frame:ReevaluateSelectedIcon()
        hookButtons()
    end)
    box:SetScript("OnTextChanged", function(_, userInput) if userInput then run() end end)
    frame.search = box
    -- a shift-clicked item or spell searches for its icon
    if rawget(_G, "ChatEdit_InsertLink") then
        hooksecurefunc("ChatEdit_InsertLink", function(link)
            if link and box:IsVisible() then
                box:SetText(link:match("H(%l+:%d+)") or "")
                run()
            end
        end)
    end
end

local function open(spec)
    if not template() then return end
    if not frame then create() end
    target = spec
    if frame:IsShown() then frame:Hide() end
    frame:Show()
    frame:Raise()
end

function IconPicker.EditTier(key)
    local F = ns.Favourites
    local tier = F.Tier(key)
    if not tier then return end
    open({
        label = tier.label,
        icon = F.TierIcon(key),
        renamable = tier.charKey ~= nil,
        done = function(name, icon)
            if tier.charKey and name ~= "" and name ~= tier.label then F.RenameTier(key, name) end
            F.SetTierIcon(key, icon)
        end,
    })
end

-- id: an item to put in it once it's made (the right-click menu)
function IconPicker.NewTier(charKey, id)
    local F = ns.Favourites
    open({
        label = "",
        renamable = true,
        done = function(name, icon)
            local key = F.CreateTier(name, charKey)
            if not key then
                return ns.Options:ShowMessage(format(L["Couldn't make it: the name is empty or taken, or there are %d already."],
                                                     F.MAX_OWN))
            end
            if icon then F.SetTierIcon(key, icon) end
            if id then F.SetTier(id, key, true, charKey) end
        end,
    })
end
