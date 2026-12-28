-- the only file that calls Pawn, read only. everything in pcall, Pawn prints chat errors on misuse. Core/Scoring.lua scores
local _, ns = ...

local Pawn = {}
ns.Pawn = Pawn

local Util = ns.Util
local isSecret = Util.IsSecret

local function call(name, ...)
    local fn = rawget(_G, name)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end

function Pawn.IsInstalled() return Util.AddOnLoaded("Pawn") end

-- Pawn sets itself up on PLAYER_LOGIN
function Pawn.IsReady()
    if not Pawn.IsInstalled() then return false end
    local ok, ready = call("PawnIsReady")
    return ok and ready == true
end

function Pawn.Exists(scale)
    if type(scale) ~= "string" or scale == "" or not Pawn.IsReady() then return false end
    local ok, exists = call("PawnDoesScaleExist", scale)
    return ok and exists == true
end

-- visible ones first, as Pawn sorts them
function Pawn.Scales()
    local list = {}
    if not Pawn.IsReady() then return list end
    local ok, scales = call("PawnGetAllScalesEx")
    for _, scale in ipairs(ok and type(scales) == "table" and scales or {}) do
        if type(scale) == "table" and type(scale.Name) == "string" then
            list[#list + 1] = {
                name = scale.Name,
                label = type(scale.LocalizedName) == "string" and scale.LocalizedName or scale.Name,
                header = type(scale.Header) == "string" and scale.Header or nil,
                visible = scale.IsVisible == true,
            }
        end
    end
    return list
end

function Pawn.Color(scale)
    if not Pawn.Exists(scale) then return nil end
    local ok, color = call("PawnGetScaleColor", scale)
    if ok and type(color) == "string" and not isSecret(color) then return color end
    return nil
end

function Pawn.Label(scale)
    if not Pawn.Exists(scale) then return scale end
    local ok, label = call("PawnGetScaleLocalizedName", scale)
    return ok and type(label) == "string" and label or scale
end

local function scaleOptions(scale)
    local common = rawget(_G, "PawnCommon")
    local options = type(common) == "table" and type(common.Scales) == "table" and common.Scales[scale]
    return type(options) == "table" and options or nil
end

-- the name Pawn's tooltip gives a scale: a scale made for the character's class is just its spec, "Enhancement"
function Pawn.TooltipLabel(scale)
    local options = scaleOptions(scale)
    if options and options.SpecID and options.Provider then
        local classID = select(3, UnitClass("player"))
        if options.ClassID == classID then
            local ok, _, spec = call("PawnGetSpecializationInfoForClassID", classID, options.SpecID)
            if ok and type(spec) == "string" and not isSecret(spec) then return spec end
        end
    end
    return Pawn.Label(scale)
end

-- Pawn has no getter for the normalization
local function normalizationOf(scale)
    local options = scaleOptions(scale)
    if options and type(options.NormalizationFactor) == "number" then return options.NormalizationFactor end
    return nil
end

-- the scale's weights and normalization. a copy, Pawn hands out its own table
function Pawn.Weights(scale)
    local ok, values = call("PawnGetAllStatValues", scale)
    if not ok or type(values) ~= "table" then return nil end
    local weights = {}
    for key, value in pairs(values) do
        if type(key) == "string" and type(value) == "number" and not isSecret(value) then weights[key] = value end
    end
    return weights, normalizationOf(scale)
end

-- the weights and normalization: a renamed scale keeps them
function Pawn.WeightsText(scale)
    local weights, normalization = Pawn.Weights(scale)
    if not weights then return nil end
    local keys = {}
    for key in pairs(weights) do keys[#keys + 1] = key end
    table.sort(keys)
    local parts = {}
    for i, key in ipairs(keys) do parts[i] = key .. "=" .. weights[key] end
    if normalization then parts[#parts + 1] = "norm=" .. normalization end
    return table.concat(parts, ";")
end

-- what Pawn's values depend on: the weights, the normalization and Pawn's version
function Pawn.SignatureText(scale)
    local text = Pawn.WeightsText(scale)
    if not text then return nil end
    return (text == "" and "" or text .. ";") .. "pawn=" .. tostring(rawget(_G, "PawnVersion"))
end

-- a provider's scale ("Classic") can't be renamed. unclear counts as read-only, so nothing follows it
function Pawn.IsReadOnly(scale)
    local ok, readOnly = call("PawnScaleIsReadOnly", scale)
    return not (ok and readOnly == false)
end

-- base value, drops have no enchants
local function valueOf(item, scale)
    local ok, value, unenchanted = call("PawnGetSingleValueFromItem", item, scale)
    if not ok then return nil end
    local result = unenchanted or value
    if type(result) ~= "number" or isSecret(result) then return nil end
    return result
end

-- false: Pawn read the item and has no value for it. nil and "nodata": Pawn has nothing for the item
local function valueFrom(ok, item, scale)
    if not ok then return nil end
    if type(item) ~= "table" then return nil, "nodata" end
    return valueOf(item, scale) or false
end

function Pawn.Value(link, scale)
    local ok, item = call("PawnGetItemData", link)
    return valueFrom(ok, item, scale)
end

-- the worn item without its enchant
function Pawn.SlotValue(invSlot, scale)
    local ok, item = call("PawnGetItemDataForInventorySlot", invSlot, true)
    return valueFrom(ok, item, scale)
end

-- for /flf dump pawn: Pawn's value and the stats it read off the tooltip
function Pawn.Reading(id, scale)
    if not Pawn.IsReady() then return nil end
    local ok, item = call("PawnGetItemData", "item:" .. id)
    if not ok or type(item) ~= "table" then return nil end
    local stats = type(item.UnenchantedStats) == "table" and item.UnenchantedStats or item.Stats
    return valueOf(item, scale), type(stats) == "table" and stats or nil
end

-- the scales Pawn shows on this item's tooltip and its numbers: {{scale, value}}, nil without Pawn. link: a copy with
-- a random bonus, which Pawn scores as it is
function Pawn.ShownScales(id, link)
    if not Pawn.IsReady() then return nil end
    local ok, item = call("PawnGetItemData", link or ("item:" .. id))
    if not ok or type(item) ~= "table" or type(item.Values) ~= "table" then return {} end
    local list = {}
    for _, entry in ipairs(item.Values) do
        local value = type(entry) == "table" and (entry[3] or entry[2])
        if type(entry[1]) == "string" and type(value) == "number" and not isSecret(value) then
            list[#list + 1] = {scale = entry[1], value = value}
        end
    end
    return list
end

-- its upgrade line and the numbers on the right
function Pawn.TooltipSettings()
    local common = rawget(_G, "PawnCommon")
    if not Pawn.IsReady() or type(common) ~= "table" then return nil end
    local localized = rawget(_G, "PawnLocal")
    local digits = tonumber(common.Digits)
    return {
        upgrades = common.ShowUpgradesOnTooltips ~= false,
        alignRight = common.AlignNumbersRight == true,
        digits = digits and digits >= 0 and math.floor(digits) or nil,
        upgradeFormat = type(localized) == "table" and type(localized.TooltipUpgradeAnnotation) == "string"
          and localized.TooltipUpgradeAnnotation or nil,
    }
end
