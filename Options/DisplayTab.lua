-- card grouping lives on each card tab, not here
local _, ns = ...
local L = ns.L
local W, Options = ns.Widgets, ns.Options

local controls = {}

local function profile() return ns.addon.db.profile end
local function changed() ns.FireChange("profile") end

-- a box's setter for profile[section][key], or profile[section] alone
local function setter(section, key)
    return function(value)
        if key then
            profile()[section][key] = value
        else
            profile()[section] = value
        end
        changed()
    end
end

-- greyed out but still showing the choice
local function setUsable(box, usable, why)
    box:SetEnabled(usable and true or false)
    box.why = (not usable) and why or nil
    box.Text:SetTextColor(unpack(usable and ns.Style.TEXT or ns.Style.MUTED))
end

local function pickColour(field)
    local color = profile().ownedTint[field]
    Options.PickColour({color.r, color.g, color.b}, function(r, g, b)
        color.r, color.g, color.b = r, g, b
        controls.swatches[field].color:SetColorTexture(r, g, b)
        changed()
    end)
end

-- a box, and the colour it tints with at the right
local function tintRow(col, key, label)
    local box = col.check(label, setter("ownedTint", key))
    box.Text:SetWidth(Options.COLUMN - 70)
    local swatch = CreateFrame("Button", nil, box)
    swatch:SetSize(24, 14)
    swatch:SetPoint("LEFT", box, "LEFT", Options.COLUMN - 30, 0)
    swatch.color = swatch:CreateTexture(nil, "ARTWORK")
    swatch.color:SetAllPoints()
    swatch:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    swatch:SetScript("OnClick", function() pickColour(key .. "Color") end)
    W.AddTooltip(swatch, function(tooltip) tooltip:AddLine(L["Colour"]) end)
    controls.tints[key] = box
    controls.swatches[key .. "Color"] = swatch
end

local function create(parent)
    local left = W.Column(parent, 0, Options.COLUMN)
    left.title(L["List"])
    controls.unknown = left.check(L["Show items still loading (greyed)"], setter("showUnknown"))
    controls.missing = left.check(L["Show items not on this server"], setter("showMissing"))
    left.help(L["Greyed. Missing favourites always show."])
    controls.random = left.check(L["Random-bonus items pass stat filters"], setter("randomPass"))
    left.help(L["Their base stats differ from the drop."])
    controls.hideEmpty = left.check(L["Dungeons, Raids: hide empty places"], setter("dungeonTab", "hideEmpty"))
    controls.learnedFirst = left.check(L["Professions: mine first"], setter("craftTab", "learnedFirst"))

    left.title(L["Items you have"])
    controls.tints, controls.swatches = {}, {}
    tintRow(left, "equipped", L["Tint what I'm wearing"])
    tintRow(left, "owned", L["Tint what I own"])
    left.help(L["On every tab. Owned: bags, bank and, with Syndicator, mail."])

    -- same as right-clicking the list header
    left.title(L["Columns"])
    controls.columns = {}
    for _, column in ipairs(ns.Row.CHOOSABLE) do
        local box = left.check(column.menu, function(value) ns.Row.SetColumn(column.key, value) end)
        W.WhyTooltip(box, column.menu)
        controls.columns[column.key] = box
    end
    left.help(L["Empty columns stay hidden. Also: right-click the list header."])

    -- two to a row in their row colours, the labels are a word or two
    local right = W.Column(parent, Options.RIGHT, Options.COLUMN)
    right.title(L["Badges on rows"])
    controls.badges = {}
    local half = math.floor(Options.COLUMN / 2)
    local badges = ns.Labels.BADGES
    for i = 1, #badges, 2 do
        local entries = {}
        for j = i, math.min(i + 1, #badges) do
            local badge = badges[j]
            local box = W.CheckBox(parent, "|c" .. badge.color .. badge.label .. "|r", setter("badges", badge.key))
            box.Text:SetWidth(half - 30)
            box.Text:SetJustifyH("LEFT")
            box:SetHitRectInsets(0, -math.min(box.Text:GetStringWidth() + 4, half - 26), 0, 0)
            controls.badges[badge.key] = box
            entries[#entries + 1] = {box, (j - i) * half}
        end
        right.row(function()
            local height = 26
            for _, entry in ipairs(entries) do height = math.max(height, entry[1].Text:GetStringHeight() + 12) end
            return height
        end, entries)
    end

    right.title(L["Item tooltips"])
    controls.source = right.check(L["Source on all item tooltips"], setter("tooltip", "allItems"))
    right.help(L["LootFinder's windows always show it."])
    controls.favourite = right.check(L["Favourite tier"], function(value)
        profile().tooltip.favourite = value
        setUsable(controls.otherChars, value)
        changed()
    end)
    controls.otherChars = right.check(L["Other characters' favourites"], setter("tooltip", "otherChars"), 20)
    controls.auction = right.check(L["Auction price (Auctionator)"], setter("tooltip", "auction"))
    W.WhyTooltip(controls.auction, L["Auction price (Auctionator)"])
    right.help(L["For when Auctionator's own price lines are off."])
    controls.scores = right.check(L["Scores, like Pawn's"], function(value)
        profile().tooltip.scores = value
        setUsable(controls.scoresWithPawn, ns.Pawn.IsInstalled() and value)
        setUsable(controls.withPartner, value)
        setUsable(controls.pairAlways, value and profile().tooltip.withPartner ~= false)
        changed()
    end)
    W.WhyTooltip(controls.scores, L["Scores, like Pawn's"])
    right.help(L["In brackets: with the creature, areas and time picked."])
    controls.scoresWithPawn = right.check(L["Only where Pawn shows scores"], setter("tooltip", "scoresWithPawn"), 20)
    W.WhyTooltip(controls.scoresWithPawn, L["Only where Pawn shows scores"])
    right.help(L["Each of Pawn's scales, where the number differs from Pawn's."])
    controls.withPartner = right.check(L["Item for the other hand"], function(value)
        profile().tooltip.withPartner = value
        setUsable(controls.pairAlways, value)
        changed()
    end, 20)
    W.WhyTooltip(controls.withPartner, L["Item for the other hand"])
    right.help(
      L["Beside a two-hander: \"With:\" under a one-hander's or off-hand's score, the best item for the other hand from your bags or bank and the pair's score."])
    controls.pairAlways = right.check(L["Also where the score is Pawn's"], setter("tooltip", "pairAlways"), 40)
    W.WhyTooltip(controls.pairAlways, L["Also where the score is Pawn's"])
    right.help(L["Pawn shows no upgrade for these beside a two-hander."])

    right.title(L["Scores"])
    controls.fromPawn = right.check(L["Pawn's own numbers"], function(value)
        profile().scores.fromPawn = value
        ns.Scoring.ClearValues()
        ns.Scoring.ClearEquipped()
        ns.FireChange("pawn")
    end)
    W.WhyTooltip(controls.fromPawn, L["Pawn's own numbers"])
    right.help(L["Off: LootFinder works out Pawn's scales itself. Faster, and Forever's hit and crit count for spells too."])
end

local function refresh()
    local p = profile()
    controls.unknown:SetChecked(p.showUnknown)
    controls.missing:SetChecked(p.showMissing == true)
    controls.random:SetChecked(p.randomPass)
    controls.hideEmpty:SetChecked(p.dungeonTab.hideEmpty)
    controls.learnedFirst:SetChecked(p.craftTab.learnedFirst ~= false)
    for key, box in pairs(controls.tints) do
        box:SetChecked(p.ownedTint[key])
        local color, swatch = p.ownedTint[key .. "Color"], controls.swatches[key .. "Color"]
        swatch.color:SetColorTexture(color.r, color.g, color.b)
        swatch:SetShown(Options.HasColourPicker())
        swatch:SetAlpha(p.ownedTint[key] and 1 or 0.4)
    end
    for key, box in pairs(controls.columns) do
        box:SetChecked(ns.Row.ColumnChosen(p.columns, key))
        setUsable(box, ns.Row.ColumnStatus(key))
    end
    for key, box in pairs(controls.badges) do box:SetChecked(p.badges[key]) end
    controls.source:SetChecked(p.tooltip.allItems == true)
    controls.favourite:SetChecked(p.tooltip.favourite)
    controls.otherChars:SetChecked(p.tooltip.otherChars == true)
    setUsable(controls.otherChars, p.tooltip.favourite ~= false)
    setUsable(controls.auction, ns.Auctionator.Active(),
              {needs = {"Auctionator"}, reason = ns.Auctionator.Installed() and L["Off in Settings, Addons tab."] or nil})
    controls.auction:SetChecked(p.tooltip.auction == true)
    local pawn = ns.Pawn.IsInstalled()
    local needsPawn = {needs = {"Pawn"}}
    local scores = ns.Tooltip.ScoresOn()
    controls.scores:SetChecked(scores)
    setUsable(controls.scores, ns.Scoring.IsReady(), {needs = {"Pawn", "GearQuest Forever"}})
    controls.scoresWithPawn:SetChecked(p.tooltip.scoresWithPawn ~= false)
    setUsable(controls.scoresWithPawn, pawn and scores, not pawn and needsPawn or nil)
    controls.withPartner:SetChecked(p.tooltip.withPartner ~= false)
    setUsable(controls.withPartner, ns.Scoring.IsReady() and scores)
    controls.pairAlways:SetChecked(p.tooltip.pairAlways ~= false)
    setUsable(controls.pairAlways, ns.Scoring.IsReady() and scores and p.tooltip.withPartner ~= false)
    controls.fromPawn:SetChecked(p.scores.fromPawn == true)
    setUsable(controls.fromPawn, pawn, needsPawn)
end

table.insert(ns.OptionsTabs, {key = "display", label = L["Display"], Create = create, Refresh = refresh})
