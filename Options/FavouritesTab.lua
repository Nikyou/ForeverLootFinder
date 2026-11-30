local _, ns = ...
local L = ns.L
local W, Options = ns.Widgets, ns.Options

local controls = {}
local selected
local bisList

local function bisLists()
    local data = ns.addon.db.global.characters[ns.charKey]
    return ns.AtlasLootBiS.Lists(data and data.class)
end

local function bisItems()
    local items = {}
    for _, list in ipairs(bisLists()) do items[#items + 1] = {value = list.key, text = ns.AtlasLootBiS.Label(list)} end
    return items
end

local function refreshBiS()
    local lists = bisLists()
    local found
    for _, list in ipairs(lists) do if list.key == bisList then found = list end end
    found = found or lists[1]
    bisList = found and found.key or nil
    controls.bis:SetValue(bisList, true)
    -- an empty dropdown and a greyed button looked broken, say why instead
    controls.bis:SetShown(found ~= nil)
    controls.bisImport:SetShown(found ~= nil)
    controls.bisMissing:SetShown(found == nil)
    controls.bisMissing:SetText(ns.AtlasLootBiS.Installed() and L["It has no lists for your class yet."]
                                  or L["Needs one of these addons:"] .. " AtlasLoot Classic")
end

local guideSpec

local function guideItems()
    local items = {}
    for _, list in ipairs(ns.GearQuest.GuideLists()) do
        items[#items + 1] = {value = list.spec, text = list.label .. " — " .. format(L["%d items"], #list.items)}
    end
    return items
end

local function refreshGuide()
    local lists = ns.GearQuest.GuideLists()
    local found
    for _, list in ipairs(lists) do if list.spec == guideSpec then found = list end end
    found = found or lists[1]
    guideSpec = found and found.spec or nil
    controls.guide:SetValue(guideSpec, true)
    controls.guide:SetShown(found ~= nil)
    controls.guideOpen:SetShown(found ~= nil)
    controls.guideMissing:SetShown(found == nil)
    controls.guideMissing:SetText(ns.GearQuest.Installed() and L["It has no lists for your class yet."]
                                    or L["Needs one of these addons:"] .. " GearQuest Forever")
end

local function F() return ns.Favourites end

-- clicking a star adds with it, on the logged-in character
local function tierItems()
    local items = {}
    for _, tier in ipairs(F().TiersFor(ns.charKey)) do items[#items + 1] = {value = tier.key, text = tier.label} end
    return items
end

local function characterItems()
    local items = {}
    for _, entry in ipairs(F().Characters()) do
        local count = 0
        for _ in pairs(F().List(entry.key)) do count = count + 1 end
        local data = entry.data
        local class = data.class and (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[data.class] or data.class) or "?"
        items[#items + 1] = {
            value = entry.key,
            text = format(L["%s (%s %d, %d favourites)"], F().CharacterLabel(entry.key), class, data.level or 0, count),
        }
    end
    return items
end

local function hasPicker()
    local picker = rawget(_G, "ColorPickerFrame")
    return picker ~= nil and picker.SetupColorPickerAndShow ~= nil
end

local function refresh()
    controls.defaultTier:SetValue(F().DefaultTier(), true)
    if not selected or not ns.addon.db.global.characters[selected] then selected = ns.charKey end
    controls.character:SetValue(selected, true)
    controls.delete:SetEnabled(selected ~= ns.charKey)
    local tiers = F().TiersFor(selected)
    for i, row in ipairs(controls.tiers) do
        local tier = tiers[i]
        row:SetShown(tier ~= nil)
        if tier then
            row.key = tier.key
            W.SetStar(row.star, tier.key)
            row.label:SetText(F().TierColor(tier.key) .. tier.label .. "|r")
            -- the three are everyone's
            for _, button in ipairs(row.buttons) do button:SetShown(tier.charKey ~= nil) end
            row.buttons[2]:SetShown(tier.charKey ~= nil and hasPicker())
        end
    end
    controls.newTier:SetEnabled(#tiers - #F().TIERS < F().MAX_OWN)
    local hasFDJ = F().HasFDJList()
    controls.fdj:SetShown(hasFDJ)
    controls.fdjTitle:SetShown(hasFDJ)
    controls.fdjHelp:SetShown(hasFDJ)
    refreshBiS()
    refreshGuide()
end

-- the game's colour picker: the star changes as you pick, Cancel puts the old colour back
local function pickColour(key)
    local picker = rawget(_G, "ColorPickerFrame")
    local old = F().Tier(key).color
    -- a drag changes it many times a second, the windows redraw once it rests
    local apply = W.Debounce(0.1, function(r, g, b) F().SetTierColour(key, r, g, b) end)
    picker:SetupColorPickerAndShow({
        r = old[1],
        g = old[2],
        b = old[3],
        swatchFunc = function() apply(picker:GetColorRGB()) end,
        cancelFunc = function() F().SetTierColour(key, old[1], old[2], old[3]) end,
    })
end

-- buttons right to left: Delete, Colour. the star opens Blizzard's icon popup, which renames an own tier too
local function tierRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(Options.COLUMN, 24)
    -- the star is the icon button, every tier's
    row.icon = CreateFrame("Button", nil, row)
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", 0, 0)
    row.icon:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    row.icon:SetScript("OnClick", function() ns.IconPicker.EditTier(row.key) end)
    W.AddTooltip(row.icon, function(tooltip)
        local tier = F().Tier(row.key)
        tooltip:AddLine(tier and tier.charKey and L["Click: rename it or choose an icon"] or L["Click: choose an icon"])
    end)
    row.icon:SetEnabled(ns.IconPicker.Available())
    row.star = row.icon:CreateTexture(nil, "ARTWORK")
    row.star:SetAllPoints()
    row.buttons = {}
    local right
    for _, spec in ipairs({
        {
            L["Delete"], function()
                Options:Confirm(format(
                                  L["Delete the tier \"%s\"? Its items stay in their other tiers, or stop being favourites."],
                                  F().TierLabel(row.key)),
                                {{label = L["Delete"], onClick = function() F().DeleteTier(row.key) end}, {label = L["Cancel"]}})
            end,
        }, {L["Colour"], function() pickColour(row.key) end},
    }) do
        local button = W.Button(row, spec[1], nil, 20, spec[2])
        button:FitWidth(16)
        if right then
            button:SetPoint("RIGHT", right, "LEFT", -4, 0)
        else
            button:SetPoint("RIGHT", -20, 0)
        end
        right = button
        row.buttons[#row.buttons + 1] = button
    end
    row.label = W.Label(row, "")
    row.label:SetPoint("LEFT", row.star, "RIGHT", 6, 0)
    row.label:SetPoint("RIGHT", right, "LEFT", -6, 0)
    row.label:SetWordWrap(false)
    return row
end

local function create(parent)
    local left = W.Column(parent, 0, Options.COLUMN)
    left.title(L["Characters"])
    controls.character = W.Dropdown(parent, Options.COLUMN - 20, characterItems, function(value)
        selected = value
        Options:RefreshActiveTab()
    end)
    left.place(controls.character, 34)
    controls.delete = W.Button(parent, L["Delete character"], nil, 22, function()
        Options:Confirm(format(L["Delete %s and their favourites?"], selected), {
            {
                label = L["Delete"],
                onClick = function()
                    F().DeleteCharacter(selected)
                    selected = ns.charKey
                    Options:RefreshActiveTab()
                end,
            }, {label = L["Cancel"]},
        })
    end)
    controls.delete:FitWidth()
    left.place(controls.delete, 34)
    left.help(L["Characters are added on login. The current one can't be deleted."], 0)

    left.title(L["Tiers"])
    left.help(
      L["BiS, Must have and Nice to have are every character's, the rest the selected one's own. An item can be in several: right-click it."],
      0)
    controls.tiers = {}
    for i = 1, #F().TIERS + F().MAX_OWN do
        controls.tiers[i] = tierRow(parent)
        left.place(controls.tiers[i], 26)
    end
    controls.newTier = W.Button(parent, L["New tier..."], nil, 22, function() Options:NewTier(selected) end)
    controls.newTier:FitWidth()
    left.place(controls.newTier, 34)

    local right = W.Column(parent, Options.RIGHT, Options.COLUMN)
    right.title(L["Adding"])
    right.label(L["Click adds items with this tier:"])
    controls.defaultTier = W.Dropdown(parent, 220, tierItems,
                                      function(value) ns.addon.db.profile.favourites.defaultTier = value end)
    right.place(controls.defaultTier, 34)

    right.title(L["Share"])
    right.help(L["The selected character's favourites and tiers, as a string."], 0)
    local export = W.Button(parent, L["Export favourites"], nil, 22, function() Options:ShowFavouritesExport(selected) end)
    export:FitWidth()
    right.place(export, 30)
    local import = W.Button(parent, L["Import favourites"], nil, 22, function() Options:ShowFavouritesImport(selected) end)
    import:FitWidth()
    import:SetPoint("LEFT", export, "RIGHT", 6, 0)

    controls.fdjTitle = right.title(L["From the Dungeon Journal"])
    controls.fdjHelp = right.help(L["Copies this character's Dungeon Journal favourites once, as \"Nice to have\"."], 0)
    controls.fdj = W.Button(parent, L["Import FDJ favourites"], nil, 22, function() Options:ImportFDJ() end)
    controls.fdj:FitWidth()
    right.place(controls.fdj, 30)

    right.title(L["AtlasLoot BiS lists"])
    right.help(L["Adds a list's items as \"BiS\". Nothing is imported until you click."], 0)
    controls.bis = W.Dropdown(parent, Options.COLUMN - 20, bisItems, function(value) bisList = value end)
    right.place(controls.bis, 34)
    controls.bisImport = W.Button(parent, L["Import BiS list"], nil, 22, function()
        for _, list in ipairs(bisLists()) do if list.key == bisList then return Options:ImportBiS(list) end end
    end)
    controls.bisImport:FitWidth()
    right.place(controls.bisImport, 30)
    controls.bisMissing = right.help("", 0)

    right.title(L["GearQuest guide lists"])
    right.help(
      L["The Wowhead Forever guide's gear for a spec. Its first pick in each slot starts as \"BiS\", the rest as \"Nice to have\": change any before adding."],
      0)
    controls.guide = W.Dropdown(parent, Options.COLUMN - 20, guideItems, function(value) guideSpec = value end)
    right.place(controls.guide, 34)
    controls.guideOpen = W.Button(parent, L["Choose items..."], nil, 22, function()
        for _, list in ipairs(ns.GearQuest.GuideLists()) do
            if list.spec == guideSpec then return ns.GuidePicker.Show(list) end
        end
    end)
    controls.guideOpen:FitWidth()
    right.place(controls.guideOpen, 30)
    controls.guideMissing = right.help("", 0)
end

table.insert(ns.OptionsTabs, {key = "favourites", label = L["Favourites"], Create = create, Refresh = refresh})

ns.OnChange(function(kinds) if kinds.favourites then Options:RefreshActiveTab() end end)
