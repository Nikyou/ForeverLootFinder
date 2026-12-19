-- the marks in the corners of the card tabs' icons, like Baganator's icon corners. By slot is a list and has none
local _, ns = ...
local L = ns.L

local Marks = {}
ns.Marks = Marks

Marks.CORNERS = {"TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT"}
Marks.DEFAULTS = {TOPLEFT = "upgrade", TOPRIGHT = "star", BOTTOMLEFT = "quest,learned", BOTTOMRIGHT = "chance"}

-- where a drop chance goes, for a set piece no addon gives a source for
local UNKNOWN_SOURCE = "|cffff8040?|r"
local GOLD = {1, 0.82, 0}

local function texture(path, width, height)
    return function(button)
        local region = button:CreateTexture(nil, "OVERLAY", nil, 2)
        region:SetTexture(path)
        region:SetSize(width, height or width)
        return region
    end
end

local function text(r, g, b)
    return function(button)
        local region = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        if r then region:SetTextColor(r, g, b) end
        return region
    end
end

-- Pawn's own arrow when it's there; with GearQuest alone the list header's sort arrow, turned up and green
local function arrow(button)
    local region = button:CreateTexture(nil, "OVERLAY", nil, 2)
    if ns.Pawn.IsInstalled() then
        region:SetTexture("Interface\\AddOns\\Pawn\\Textures\\UpgradeArrow")
        region:SetSize(11, 12)
    else
        region:SetTexture("Interface\\Buttons\\UI-SortArrow")
        region:SetTexCoord(0, 1, 1, 0)
        region:SetVertexColor(0.2, 1, 0.2)
        region:SetSize(12, 12)
    end
    return region
end

-- the recipe scroll, its border trimmed
local function scroll(button)
    local region = button:CreateTexture(nil, "OVERLAY", nil, 2)
    region:SetTexture("Interface\\Icons\\INV_Scroll_03")
    region:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    region:SetSize(13, 13)
    return region
end

-- not learned: the scroll in the orange of the list's "Unlearned" badge
local function unlearnedScroll(button)
    local region = scroll(button)
    region:SetDesaturated(true)
    region:SetVertexColor(1, 0.5, 0.25)
    return region
end

local function setMark(button)
    local region = texture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_3", 11)(button)
    region:SetDesaturated(true)
    region:SetVertexColor(unpack(GOLD))
    return region
end

-- show(region, item, env) -> true when the item has it. item: row, chance, quest. env: see Marks.Env.
-- sample(region): what the settings page's sample icon shows
Marks.LIST = {
    {
        key = "upgrade",
        label = L["Upgrade arrow"],
        create = arrow,
        show = function(_, item, env)
            if not env.upgrade or not item.row.info.loaded then return false end
            local upgrade = env.upgrade(item.row.record, item.row.info)
            return upgrade ~= nil and upgrade > ns.Owned.MIN_UPGRADE
        end,
    }, {
        key = "star",
        label = L["Favourite star"],
        create = texture(nil, 14),
        show = function(region, item, env)
            local id = item.row.record.id
            -- on the Favourites tab, the tier of the card it's on
            local tier = env.stars and id > 0 and (item.row.starTier or ns.Favourites.Get(id))
            if tier then ns.Widgets.SetStar(region, tier) end
            return tier and true or false
        end,
        sample = function(region) ns.Widgets.SetStar(region, "MUST") end,
    }, {
        key = "quest",
        label = L["Quest mark"],
        create = texture("Interface\\GossipFrame\\AvailableQuestIcon", 13),
        show = function(_, item, env) return env.quests and item.quest == true end,
    }, {
        key = "chance",
        label = L["Drop chance"],
        text = true,
        create = text(),
        show = function(region, item)
            if item.row.record.noSource then
                region:SetText(UNKNOWN_SOURCE)
                return true
            end
            if not item.chance then return false end
            region:SetText(ns.Labels.Chance(item.chance))
            return true
        end,
        sample = function(region) region:SetText(ns.Labels.Chance(12)) end,
    }, {
        key = "owned",
        label = L["Owned"],
        create = texture("Interface\\RaidFrame\\ReadyCheck-Ready", 12),
        show = function(_, item, env)
            local id = item.row.record.id
            return id > 0 and env.owned ~= nil and env.owned[id] ~= nil
        end,
    }, {
        key = "boe",
        label = L["BoE"],
        text = true,
        create = text(0, 0.8, 1),
        show = function(region, item)
            region:SetText(L["BoE"])
            return item.row.info.bind == "BOE"
        end,
        sample = function(region) region:SetText(L["BoE"]) end,
    }, {
        key = "set",
        label = L["Set piece"],
        create = setMark,
        show = function(_, item)
            local info = item.row.info
            return (info.setID or info.setName) ~= nil
        end,
    }, {
        key = "learned",
        label = L["Recipe learned"],
        create = scroll,
        show = function(_, item, env) return env.learned and item.row.learned == true end,
    }, {
        key = "unlearned",
        label = L["Recipe not learned"],
        create = unlearnedScroll,
        show = function(_, item) return item.row.unlearned == true end,
    },
}
Marks.BY_KEY = {}
for _, mark in ipairs(Marks.LIST) do Marks.BY_KEY[mark.key] = mark end

-- a corner's list is a string ("quest,chance"): AceDB fills a saved list's missing entries back from the defaults
function Marks.Corners(profile)
    local out, used = {}, {}
    local saved = profile.iconCorners or Marks.DEFAULTS
    for _, corner in ipairs(Marks.CORNERS) do
        local list = {}
        for key in tostring(saved[corner] or ""):gmatch("[^,]+") do
            if Marks.BY_KEY[key] and not used[key] then
                used[key] = true
                list[#list + 1] = key
            end
        end
        out[corner] = list
    end
    return out
end

function Marks.Save(profile, corners)
    for _, corner in ipairs(Marks.CORNERS) do profile.iconCorners[corner] = table.concat(corners[corner], ",") end
end

-- textures hang over the icon's edge like the star always did, text sits just inside
local OFFSET = {
    texture = {TOPLEFT = {-3, 3}, TOPRIGHT = {3, 3}, BOTTOMLEFT = {-3, -3}, BOTTOMRIGHT = {3, -3}},
    text = {TOPLEFT = {0, -1}, TOPRIGHT = {1, -1}, BOTTOMLEFT = {0, 1}, BOTTOMRIGHT = {1, 1}},
}

Marks.ICON = 32 -- the size the marks are drawn for

-- the sizes they're made with, so a bigger icon grows them
function Marks.Attach(button)
    button.marks = {}
    for _, mark in ipairs(Marks.LIST) do
        local region = mark.create(button)
        region:Hide()
        if mark.text then
            region.font = {region:GetFont()}
        else
            region.width, region.height = region:GetWidth(), region:GetHeight()
        end
        button.marks[mark.key] = region
    end
end

-- textSize 0: the game's size, grown with the icon
function Marks.Size(button, size, textSize)
    if button.markSize == size and button.markText == textSize then return end
    button.markSize, button.markText = size, textSize
    local scale = size / Marks.ICON
    for _, mark in ipairs(Marks.LIST) do
        local region = button.marks[mark.key]
        if mark.text then
            local font, base, flags = unpack(region.font)
            if font then region:SetFont(font, textSize > 0 and textSize or math.floor(base * scale + 0.5), flags) end
        else
            region:SetSize(region.width * scale, region.height * scale)
        end
    end
end

local function place(region, mark, corner)
    local offset = OFFSET[mark.text and "text" or "texture"][corner]
    region:ClearAllPoints()
    region:SetPoint(corner, offset[1], offset[2])
    region:Show()
end

-- each corner shows the first of its marks the item has
function Marks.Apply(button, corners, item, env)
    for _, region in pairs(button.marks) do region:Hide() end
    for _, corner in ipairs(Marks.CORNERS) do
        for _, key in ipairs(corners[corner]) do
            local mark, region = Marks.BY_KEY[key], button.marks[key]
            if mark.show(region, item, env) then
                place(region, mark, corner)
                break
            end
        end
    end
end

-- the settings page's sample: each corner shows its first mark
function Marks.Preview(button, corners)
    for _, region in pairs(button.marks) do region:Hide() end
    for _, corner in ipairs(Marks.CORNERS) do
        local key = corners[corner][1]
        if key then
            local mark, region = Marks.BY_KEY[key], button.marks[key]
            if mark.sample then mark.sample(region) end
            place(region, mark, corner)
        end
    end
end

-- tab: the card tab's key. upgradesApply: false where the tab shows items the "Upgrades only" filter would leave out
function Marks.Env(ctx, tab, upgradesApply)
    local profile = ns.addon.db.profile
    local filters = ns.MainWindow.Filters(tab)
    -- with "Upgrades only" on, every item shown is one
    local upgradesOnly = upgradesApply and filters.pawnUpgradesOnly and not filters.pawnUpgradesSame
    -- "Only what I can craft" without its unlearned boxes: every craft shown is learned
    local allLearned = filters.craftKnown and ctx.recipes ~= nil
                         and not (filters.craftUnlearnedBoP or filters.craftUnlearnedBoE or filters.craftUnlearnedTrainer)
    return {
        corners = Marks.Corners(profile),
        stars = profile.stars,
        quests = tab ~= "quests",
        owned = ctx.owned,
        upgrade = not upgradesOnly and ctx.pawnUpgrade or nil,
        learned = not allLearned,
    }
end
