local _, ns = ...
local L = ns.L
local W, Options = ns.Widgets, ns.Options

local controls = {}
local selected
local bisList

local function find(lists, field, value) for _, list in ipairs(lists) do if list[field] == value then return list end end end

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
    local found = find(lists, "key", bisList) or lists[1]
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
    local found = find(lists, "spec", guideSpec) or lists[1]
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
        local count = ns.Util.Count(F().List(entry.key))
        local data = entry.data
        local class = data.class and (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[data.class] or data.class) or "?"
        items[#items + 1] = {
            value = entry.key,
            text = format(L["%s (%s %d, %d favourites)"], F().CharacterLabel(entry.key), class, data.level or 0, count),
        }
    end
    return items
end

-- the chat frame's scroll arrows: every client has them, with a greyed state
local function arrow(parent, dir, step, tip)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(20, 20)
    local path = "Interface\\ChatFrame\\UI-ChatIcon-Scroll" .. dir
    button:SetNormalTexture(path .. "-Up")
    button:SetPushedTexture(path .. "-Down")
    button:SetDisabledTexture(path .. "-Disabled")
    button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    button:SetScript("OnClick", function() F().MoveTier(parent.key, step, selected) end)
    W.AddTooltip(button, function(tooltip) tooltip:AddLine(tip) end)
    return button
end

-- buttons right to left: down, up, Delete, Colour. the star opens Blizzard's icon popup, which renames the tier too
local function tierRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(Options.COLUMN, 24)
    -- the star is the icon button, every tier's
    row.icon = CreateFrame("Button", nil, row)
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", 0, 0)
    row.icon:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    row.icon:SetScript("OnClick", function() ns.IconPicker.EditTier(row.key) end)
    W.AddTooltip(row.icon, function(tooltip) tooltip:AddLine(L["Click: rename it or choose an icon"]) end)
    row.icon:SetEnabled(ns.IconPicker.Available())
    row.star = row.icon:CreateTexture(nil, "ARTWORK")
    row.star:SetAllPoints()
    local delete = W.Button(row, L["Delete"], nil, 20, function()
        Options:Confirm(format(L["Delete the tier \"%s\"? Its items stay in their other tiers, or stop being favourites."],
                               F().TierLabel(row.key)),
                        {{label = L["Delete"], onClick = function() F().DeleteTier(row.key) end}, {label = L["Cancel"]}})
    end)
    row.down = arrow(row, "Down", 1, L["Move down"])
    row.down:SetPoint("RIGHT", -20, 0)
    row.up = arrow(row, "Up", -1, L["Move up"])
    row.up:SetPoint("RIGHT", row.down, "LEFT", 0, 0)
    delete:FitWidth(16)
    delete:SetPoint("RIGHT", row.up, "LEFT", -4, 0)
    -- the star changes as you pick
    local colour = W.Button(row, L["Colour"], nil, 20, function()
        Options.PickColour(F().Tier(row.key).color, function(r, g, b) F().SetTierColour(row.key, r, g, b) end)
    end)
    colour:FitWidth(16)
    colour:SetPoint("RIGHT", delete, "LEFT", -4, 0)
    row.buttons = {delete, colour}
    row.label = W.Label(row, "")
    row.label:SetPoint("LEFT", row.star, "RIGHT", 6, 0)
    row.label:SetPoint("RIGHT", colour, "LEFT", -6, 0)
    row.label:SetWordWrap(false)
    return row
end

local function refresh()
    controls.defaultTier:SetValue(F().DefaultTier(), true)
    if not selected or not ns.addon.db.global.characters[selected] then selected = ns.charKey end
    controls.character:SetValue(selected, true)
    controls.delete:SetEnabled(selected ~= ns.charKey)
    local tiers = F().TiersFor(selected)
    for i = #controls.tiers + 1, #tiers do
        controls.tiers[i] = tierRow(controls.tierList)
        controls.tiers[i]:SetPoint("TOPLEFT", 0, -(i - 1) * 26)
    end
    controls.shownTiers = #tiers
    for i, row in ipairs(controls.tiers) do
        local tier = tiers[i]
        row:SetShown(tier ~= nil)
        if tier then
            row.key = tier.key
            W.SetStar(row.star, tier.key)
            row.label:SetText(F().TierColor(tier.key) .. tier.label .. "|r")
            -- the three are everyone's
            for _, button in ipairs(row.buttons) do button:SetShown(tier.charKey ~= nil) end
            row.buttons[2]:SetShown(tier.charKey ~= nil and Options.HasColourPicker())
            row.up:SetEnabled(i > 1)
            row.down:SetEnabled(i < #tiers)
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

local function create(parent)
    local left = W.Column(parent, 0, Options.COLUMN)
    left.title(L["Characters"])
    controls.character = W.Dropdown(parent, Options.COLUMN - 20, characterItems, function(value)
        selected = value
        Options:RefreshActiveTab()
    end)
    left.place(controls.character, 34)
    controls.delete = left.button(L["Delete character"], function()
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
    end, 34)
    left.help(L["Characters are added on login. The current one can't be deleted."], 0)

    left.title(L["Tiers"])
    left.help(
      L["BiS, Must have and Nice to have are every character's, the rest the selected one's own. An item can be in several: right-click it. The first of its tiers colours its star."],
      0)
    -- rows are made as the character's tiers need them
    controls.tiers, controls.shownTiers = {}, 0
    controls.tierList = CreateFrame("Frame", nil, parent)
    controls.tierList:SetSize(Options.COLUMN, 1)
    left.row(function() return controls.shownTiers * 26 end, {{controls.tierList, 0}})
    controls.newTier = left.button(L["New tier..."], function() Options:NewTier(selected) end, 34)

    local right = W.Column(parent, Options.RIGHT, Options.COLUMN)
    right.title(L["Adding"])
    right.label(L["New favourites go in this tier:"])
    controls.defaultTier = W.Dropdown(parent, 220, tierItems,
                                      function(value) ns.addon.db.profile.favourites.defaultTier = value end)
    right.place(controls.defaultTier, 34)

    right.title(L["Share"])
    right.help(L["The selected character's favourites and tiers, as a string."], 0)
    local export = right.button(L["Export favourites"], function() Options:ShowFavouritesExport(selected) end, 30)
    local import = W.Button(parent, L["Import favourites"], nil, 22, function() Options:ShowFavouritesImport(selected) end)
    import:FitWidth()
    import:SetPoint("LEFT", export, "RIGHT", 6, 0)

    controls.fdjTitle = right.title(L["From the Dungeon Journal"])
    controls.fdjHelp = right.help(L["Copies this character's Dungeon Journal favourites once, as \"Nice to have\"."], 0)
    controls.fdj = right.button(L["Import FDJ favourites"], function() Options:ImportFDJ() end, 30)

    right.title(L["AtlasLoot BiS lists"])
    right.help(
      L["Makes two tiers for a list, its BiS and its Nice to have: each slot's best item goes in the first, the rest in the second. Nothing is imported until you click."],
      0)
    controls.bis = W.Dropdown(parent, Options.COLUMN - 20, bisItems, function(value) bisList = value end)
    right.place(controls.bis, 34)
    controls.bisImport = right.button(L["Import BiS list"], function()
        local list = find(bisLists(), "key", bisList)
        if list then Options:ImportBiS(list) end
    end, 30)
    controls.bisMissing = right.help("", 0)

    right.title(L["GearQuest guide lists"])
    right.help(
      L["The Wowhead Forever guide's gear for a spec. Its first pick in each slot starts as \"BiS\", the rest as \"Nice to have\": change any before adding."],
      0)
    controls.guide = W.Dropdown(parent, Options.COLUMN - 20, guideItems, function(value) guideSpec = value end)
    right.place(controls.guide, 34)
    controls.guideOpen = right.button(L["Choose items..."], function()
        local list = find(ns.GearQuest.GuideLists(), "spec", guideSpec)
        if list then ns.GuidePicker.Show(list) end
    end, 30)
    controls.guideMissing = right.help("", 0)
end

table.insert(ns.OptionsTabs, {key = "favourites", label = L["Favourites"], Create = create, Refresh = refresh})

ns.OnChange(function(kinds) if kinds.favourites then Options:RefreshActiveTab() end end)
