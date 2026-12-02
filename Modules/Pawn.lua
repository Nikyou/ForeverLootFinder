-- the only file that calls Pawn. everything in pcall, Pawn prints chat errors on misuse. GearQuest Forever's
-- weights come in as more scales ("gq:<spec>", Modules/GearQuest.lua), after Pawn's. Pawn's scales are scored by
-- Core/Score.lua with their weights unless the player asks for Pawn's own numbers; an item with a stat FLF can't
-- weigh yet still goes to Pawn
local _, ns = ...

local Pawn = {}
ns.Pawn = Pawn

local Util, Score = ns.Util, ns.Score

local STEP_MS = 3 -- each value is a hidden tooltip scan inside Pawn

-- [scale][id] = number or false. the inner tables are Core/Cache.lua's when it's loaded
local values = {}
local signatures = {}
local slotValues = {} -- [scale][invSlot], false = empty
-- a stack, so the list on screen comes first. an id asked again moves up and leaves false behind
local queue, position, live = {}, {}, 0
-- the other slots' items, for their counts: only once the stack above is empty, in the order asked
local later, laterHead, inLater = {}, 1, {}
-- Pawn had nothing for these a few times this session (often not in the client's cache): left alone till next login
local LATER_TRIES, LATER_RETRY = 3, 2
local laterTries, noValue = {}, {}
-- the other slots' items the client doesn't have: not queued again till ItemReady
local waiting = {}
local paused = false
local listeners = {}
local changePending = false
-- [scale] = {weights, normalization, total}: a copy, Pawn hands out its own table
local ownWeights = {}
-- [scale .. link] = value of an owned copy with a random bonus, this session
local linkValues = {}
Pawn.timing = {count = 0, ms = 0, lastPassMs = nil, longestFrame = 0, fromCache = 0, own = 0, ownMs = 0, toPawn = 0}

local isSecret = Util.IsSecret

local function call(name, ...)
    local fn = rawget(_G, name)
    if type(fn) ~= "function" then return false end
    local result = {pcall(fn, ...)}
    if not result[1] then return false end
    return true, unpack(result, 2)
end

function Pawn.IsInstalled() return ns.Util.AddOnLoaded("Pawn") end

-- Pawn sets itself up on PLAYER_LOGIN
local function pawnReady()
    if not Pawn.IsInstalled() then return false end
    local ok, ready = call("PawnIsReady")
    return ok and ready == true
end

-- a scale to score with: GearQuest's only without Pawn. an installed Pawn is waited for, or the scale picked in it
-- would be swapped for GearQuest's before Pawn has set itself up
function Pawn.IsReady()
    if Pawn.IsInstalled() then return pawnReady() end
    return ns.GearQuest.Installed()
end

local function isGearQuest(scale) return ns.GearQuest.IsScale(scale) end

function Pawn.Exists(scale)
    if isGearQuest(scale) then return ns.GearQuest.Exists(scale) end
    if type(scale) ~= "string" or scale == "" or not pawnReady() then return false end
    local ok, exists = call("PawnDoesScaleExist", scale)
    return ok and exists == true
end

-- Pawn's first, visible ones first as Pawn sorts them, then GearQuest's
function Pawn.Scales()
    local list = {}
    local ok, scales = false, nil
    if pawnReady() then ok, scales = call("PawnGetAllScalesEx") end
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
    for _, scale in ipairs(ns.GearQuest.Scales()) do list[#list + 1] = scale end
    return list
end

-- with nothing picked: a scale Pawn shows, else the spec GearQuest goes by
function Pawn.Resolve(saved)
    if saved and Pawn.Exists(saved) then return saved end
    local scales = Pawn.Scales()
    for _, scale in ipairs(scales) do if scale.visible and not isGearQuest(scale.name) then return scale.name end end
    local gearQuest = ns.GearQuest.Default()
    if gearQuest then return gearQuest end
    return scales[1] and scales[1].name or nil
end

function Pawn.Color(scale)
    if isGearQuest(scale) then return ns.GearQuest.COLOR end
    if not Pawn.Exists(scale) then return "|cff8ec3e6" end
    local ok, color = call("PawnGetScaleColor", scale)
    if ok and type(color) == "string" and not isSecret(color) then return color end
    return "|cff8ec3e6"
end

function Pawn.Label(scale)
    if isGearQuest(scale) then return ns.GearQuest.Label(scale) end
    if not Pawn.Exists(scale) then return scale end
    local ok, label = call("PawnGetScaleLocalizedName", scale)
    return ok and type(label) == "string" and label or scale
end

-- Pawn's own numbers only when asked for: FLF's are faster and count Forever's hit and crit for spells too
function Pawn.UsesPawn(scale)
    if isGearQuest(scale) then return false end
    local scores = ns.addon and ns.addon.db.profile.scores
    return scores ~= nil and scores.fromPawn == true
end

-- the creature type and area picked beside the scale, nil for none
function Pawn.Target()
    local target = ns.addon and ns.addon.db.char.target
    if type(target) ~= "table" then return nil, nil end
    return target.creature, target.area
end

-- read only, Pawn has no getter for the normalization
local function normalizationOf(scale)
    local common = rawget(_G, "PawnCommon")
    local options = type(common) == "table" and type(common.Scales) == "table" and common.Scales[scale]
    if type(options) == "table" and type(options.NormalizationFactor) == "number" then return options.NormalizationFactor end
    return nil
end

local function weightsOf(scale)
    local cached = ownWeights[scale]
    if cached then return cached end
    local ok, values = call("PawnGetAllStatValues", scale)
    if not ok or type(values) ~= "table" then return nil end
    local weights = {}
    for key, value in pairs(values) do
        if type(key) == "string" and type(value) == "number" and not isSecret(value) then weights[key] = value end
    end
    cached = {weights = weights, normalization = normalizationOf(scale), total = Score.WeightTotal(weights)}
    ownWeights[scale] = cached
    return cached
end

local probe = {}
local function infoOf(id, now)
    probe.key, probe.id = id, id
    return ns.Items.Info(probe, now)
end

local function scoreItem(id, info)
    local _, _, _, equipLoc, _, classID, subclassID = Util.SafeCall(C_Item.GetItemInfoInstant, id)
    return {
        stats = info.stats,
        equipLoc = equipLoc,
        classID = classID,
        subclassID = subclassID,
        speed = info.speed,
        dps = info.dps,
        minDamage = info.minDamage,
        maxDamage = info.maxDamage,
    }
end

-- FLF's score of a Pawn scale. nil and why: "wait" till the item is built, "pawn" for Pawn's own (a rating with no
-- known percent yet)
local function ownValue(id, scale, now)
    local info = infoOf(id, now)
    if not (info and info.loaded and info.tooltipLoaded) or info.partial then return nil, "wait" end
    if info.tooltipMissing then return nil, "pawn" end
    local clock = Util.Clock()
    local stats = Score.PawnStats(scoreItem(id, info))
    local scaleWeights = stats and weightsOf(scale)
    if not scaleWeights then
        Pawn.timing.toPawn = Pawn.timing.toPawn + 1
        return nil, "pawn"
    end
    local value = Score.Value(stats, scaleWeights.weights, scaleWeights.normalization, scaleWeights.total)
    Pawn.timing.own, Pawn.timing.ownMs = Pawn.timing.own + 1, Pawn.timing.ownMs + (Util.Clock() - clock)
    return value > 0 and value or false
end

-- what the creature type and area picked add to the item's score, 0 for nothing
function Pawn.Bonus(id, scale)
    local creature, area = Pawn.Target()
    if not (creature or area) or not id or id <= 0 or not scale then return 0 end
    local info = infoOf(id)
    local stats = info and Score.Bonus(info.bonuses, creature, area)
    if not stats then return 0 end
    if isGearQuest(scale) then return ns.GearQuest.Score(Score.AsRatings(stats), nil, scale) or 0 end
    local scaleWeights = weightsOf(scale)
    local pawnStats = scaleWeights and Score.PawnStats({stats = stats})
    if not pawnStats then return 0 end
    return Score.Value(pawnStats, scaleWeights.weights, scaleWeights.normalization, scaleWeights.total)
end

-- a scale that makes a main-hand weapon worthless is made for the off hand ("Rogue: Off Hand")
function Pawn.IsOffHandScale(scale)
    if not scale or isGearQuest(scale) then return false end
    local scaleWeights = weightsOf(scale)
    return scaleWeights ~= nil and (scaleWeights.weights.MainHandDps or 0) <= -1000000
end

-- what a weapon's damage adds to its score, 0 for anything else
function Pawn.DamageValue(id, scale)
    if not (id and scale and Pawn.Exists(scale)) then return 0 end
    local info = infoOf(id)
    if not (info and info.loaded and info.dps) then return 0 end
    local item = scoreItem(id, info)
    if isGearQuest(scale) then
        if not item.equipLoc or item.equipLoc:find("RANGED") then return 0 end
        return ns.GearQuest.Score({DPS = info.dps}, item.equipLoc, scale) or 0
    end
    local scaleWeights = weightsOf(scale)
    -- an off-hand scale's weights already say what the off hand is worth
    if not scaleWeights or Pawn.IsOffHandScale(scale) then return 0 end
    return Score.DamageValue(item, scaleWeights.weights, scaleWeights.normalization, scaleWeights.total)
end

-- base value, drops have no enchants
local function valueOf(item, scale)
    local ok, value, unenchanted = call("PawnGetSingleValueFromItem", item, scale)
    if not ok then return nil end
    local result = unenchanted or value
    if type(result) ~= "number" or isSecret(result) then return nil end
    return result
end

-- Pawn reads the item through a tooltip, which asks the server again for one the client doesn't have
local function clientHas(id)
    if not C_Item.IsItemDataCachedByID then return true end
    local ok, result = pcall(C_Item.IsItemDataCachedByID, id)
    return not ok or result == true
end

-- nil: not scored yet (the client lacks it, or Pawn got nothing). false: no stats to score
function Pawn.Compute(id, scale)
    if not Pawn.Exists(scale) then return nil end
    -- FLF's own needs only what FLF keeps, the client may have dropped the item
    if not isGearQuest(scale) and not Pawn.UsesPawn(scale) then
        local value, why = ownValue(id, scale)
        if value ~= nil then return value end
        if why == "wait" then return nil, "uncached" end
    end
    if not clientHas(id) then return nil, "uncached" end
    if isGearQuest(scale) then return ns.GearQuest.Value(id, scale) end
    local ok, item = call("PawnGetItemData", "item:" .. id)
    if not ok then return nil end
    if type(item) ~= "table" then
        -- cached and still nothing: no stats
        if C_Item.GetItemInfo(id) then return false end
        return nil
    end
    return valueOf(item, scale) or false
end

-- changes with the weights, the normalization or Pawn's version, so saved values of an edited scale aren't used
local function hash(text)
    local h = 5381
    -- %x takes a 32-bit long on Windows
    for i = 1, #text do h = (h * 33 + text:byte(i)) % 2147483647 end
    return format("%d-%08x", #text, h)
end

function Pawn.Signature(scale)
    if not Pawn.Exists(scale) then return nil end
    if isGearQuest(scale) then
        local text = ns.GearQuest.SignatureText(scale)
        return text and hash(text) or nil
    end
    local ok, weights = call("PawnGetAllStatValues", scale)
    if not ok or type(weights) ~= "table" then return nil end
    local keys = {}
    for key, value in pairs(weights) do
        if type(key) == "string" and type(value) == "number" and not isSecret(value) then keys[#keys + 1] = key end
    end
    table.sort(keys)
    local parts = {}
    for i, key in ipairs(keys) do parts[i] = key .. "=" .. weights[key] end
    local normalization = normalizationOf(scale)
    if normalization then parts[#parts + 1] = "norm=" .. normalization end
    parts[#parts + 1] = "pawn=" .. tostring(rawget(_G, "PawnVersion"))
    -- FLF's scores and Pawn's are kept apart, and FLF's start over when its rules change
    if not Pawn.UsesPawn(scale) then
        local known = {}
        for key, per in pairs(Score.PER_PERCENT) do known[#known + 1] = key .. per end
        table.sort(known)
        parts[#parts + 1] = "flf=" .. Score.VERSION .. "/" .. table.concat(known, ",")
    end
    return hash(table.concat(parts, ";"))
end

-- two decimals are plenty and keep the saved file small
local function round(value)
    if type(value) ~= "number" then return value end
    return math.floor(value * 100 + 0.5) / 100
end

local function scaleValues(scale)
    local byScale = values[scale]
    if byScale then return byScale end
    local signature = Pawn.Signature(scale)
    byScale = ns.Cache and ns.Cache.PawnValues(scale, signature) or {}
    for _ in pairs(byScale) do Pawn.timing.fromCache = Pawn.timing.fromCache + 1 end
    values[scale], signatures[scale] = byScale, signature
    return byScale
end

local function compact()
    local kept = {}
    for _, job in ipairs(queue) do
        if job then
            kept[#kept + 1] = job
            position[job.key] = #kept
        end
    end
    queue = kept
end

local function want(id, scale)
    local key = scale .. ":" .. id
    local at = position[key]
    if at and at == #queue then return end
    local job
    if at then
        job = queue[at]
        queue[at] = false
    else
        job = {id = id, scale = scale, key = key}
        live = live + 1
    end
    queue[#queue + 1] = job
    position[key] = #queue
    if #queue > 2 * live + 64 then compact() end
end

local function pop()
    while #queue > 0 do
        local job = table.remove(queue)
        if job then
            position[job.key] = nil
            live = live - 1
            return job
        end
    end
    return nil
end

-- nil: not known yet, now queued. FLF's own score is worked out right away, it costs next to nothing
function Pawn.Lookup(id, scale)
    if not id or id <= 0 or not scale then return nil end
    local byScale = scaleValues(scale)
    local value = byScale[id]
    if value == nil and not isGearQuest(scale) and not Pawn.UsesPawn(scale) then
        local own, why = ownValue(id, scale)
        if own ~= nil then
            byScale[id] = round(own)
            return byScale[id]
        end
        -- the item builder redraws once it's done
        if why == "wait" then return nil end
    end
    -- one Pawn couldn't read waits for its data (ItemReady) or the next view, it isn't queued on every redraw
    if value == nil and not waiting[scale .. ":" .. id] then want(id, scale) end
    return value
end

-- a slot or tab opened: what waited is tried again
function Pawn.ResetWaiting() wipe(waiting) end

-- a copy with a random bonus ("of the Bear"): its own stats, not the item's. link without its enchant
function Pawn.LinkValue(id, link, scale)
    if not Pawn.Exists(scale) then return nil end
    local key = scale .. "\001" .. link
    if linkValues[key] ~= nil then return linkValues[key] end
    local value
    if isGearQuest(scale) then
        value = ns.GearQuest.SlotValue(link, scale)
    elseif not Pawn.UsesPawn(scale) then
        local info, scaleWeights = infoOf(id), weightsOf(scale)
        local ok, raw = pcall(C_Item.GetItemStats, link)
        if info and info.loaded and scaleWeights and ok and type(raw) == "table" then
            local item = scoreItem(id, info)
            item.stats = ns.StatMap.Convert(raw)
            local stats = Score.PawnStats(item)
            if stats then
                value = Score.Value(stats, scaleWeights.weights, scaleWeights.normalization, scaleWeights.total)
            end
        end
    end
    if value == nil then
        local ok, item = call("PawnGetItemData", link)
        if ok and type(item) == "table" then value = valueOf(item, scale) end
    end
    if value ~= nil then linkValues[key] = round(value) end
    return linkValues[key]
end

-- for a tooltip: worked out now, the item may be in no list
function Pawn.ScoreNow(id, scale)
    if not Pawn.Exists(scale) then return nil end
    local byScale = scaleValues(scale)
    if byScale[id] ~= nil then return byScale[id] end
    local value
    if not isGearQuest(scale) and not Pawn.UsesPawn(scale) then value = ownValue(id, scale, true) end
    if value == nil then value = Pawn.Compute(id, scale) end
    if value ~= nil then byScale[id] = round(value) end
    return byScale[id]
end

-- for /flf dump pawn: FLF's score and why not, Pawn's own and the stats it read off the tooltip
function Pawn.OwnScore(id, scale) return ownValue(id, scale) end

function Pawn.PawnReading(id, scale)
    if not pawnReady() then return nil end
    local ok, item = call("PawnGetItemData", "item:" .. id)
    if not ok or type(item) ~= "table" then return nil end
    local stats = type(item.UnenchantedStats) == "table" and item.UnenchantedStats or item.Stats
    return valueOf(item, scale), type(stats) == "table" and stats or nil
end

-- the scales Pawn shows on this item's tooltip and its numbers: {{scale, value}}, nil without Pawn. link: a copy with
-- a random bonus, which Pawn scores as it is
function Pawn.ShownScales(id, link)
    if not pawnReady() then return nil end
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

-- the name Pawn's tooltip gives a scale: a scale made for the character's class is just its spec, "Enhancement"
function Pawn.TooltipLabel(scale)
    local common = rawget(_G, "PawnCommon")
    local options = type(common) == "table" and type(common.Scales) == "table" and common.Scales[scale]
    if not isGearQuest(scale) and type(options) == "table" and options.SpecID and options.Provider then
        local classID = select(3, UnitClass("player"))
        if options.ClassID == classID then
            local ok, _, spec = call("PawnGetSpecializationInfoForClassID", classID, options.SpecID)
            if ok and type(spec) == "string" and not isSecret(spec) then return spec end
        end
    end
    return Pawn.Label(scale)
end

-- Pawn's own tooltip settings, read only: its upgrade line and the numbers on the right
function Pawn.TooltipSettings()
    local common = rawget(_G, "PawnCommon")
    if not pawnReady() or type(common) ~= "table" then return nil end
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

-- with what the creature type and area picked add. an owned copy with a random bonus is scored as it is
function Pawn.Total(id, scale)
    local owned = ns.Owned and ns.Owned.RandomLink(id)
    local value
    if owned then
        value = Pawn.LinkValue(id, Util.WithoutEnchant(owned), scale)
    else
        value = Pawn.Lookup(id, scale)
    end
    if value == nil then return nil end
    local bonus = Pawn.Bonus(id, scale)
    if bonus == 0 then return value end
    return (value or 0) + bonus
end

function Pawn.Value(id, scale) return Pawn.Total(id, scale) or nil end

-- like Lookup, but an unknown value waits behind everything Lookup asked for
function Pawn.Peek(id, scale)
    if not id or id <= 0 or not scale then return nil end
    local value = scaleValues(scale)[id]
    if value == nil then
        local key = scale .. ":" .. id
        if noValue[key] then return false end
        if not position[key] and not inLater[key] and not waiting[key] then
            inLater[key] = true
            later[#later + 1] = {id = id, scale = scale, key = key}
        end
    end
    return value
end

local function popLater()
    while laterHead <= #later do
        local job = later[laterHead]
        laterHead = laterHead + 1
        inLater[job.key] = nil
        if scaleValues(job.scale)[job.id] == nil then return job end
    end
    wipe(later)
    laterHead = 1
    return nil
end

local function pending() return live > 0 or laterHead <= #later end

function Pawn.Tables() return {values = values} end

function Pawn.Forget(id)
    for _, byScale in pairs(values) do byScale[id] = nil end
    if ns.Cache then ns.Cache.ForgetPawn(id) end
end

function Pawn.SlotValue(invSlot, scale)
    if not Pawn.Exists(scale) then return nil end
    slotValues[scale] = slotValues[scale] or {}
    local cached = slotValues[scale][invSlot]
    if cached ~= nil then return cached end
    local link = GetInventoryItemLink("player", invSlot)
    if not link or isSecret(link) then
        slotValues[scale][invSlot] = false
        return false
    end
    if isGearQuest(scale) then
        local value = ns.GearQuest.SlotValue(Util.WithoutEnchant(link), scale)
        if value ~= nil then slotValues[scale][invSlot] = value end
        return value
    end
    local id = Util.ItemIDFromLink(link)
    if id and not Pawn.UsesPawn(scale) then
        local value
        if Util.RandomBonus(link) then
            value = Pawn.LinkValue(id, Util.WithoutEnchant(link), scale)
        else
            value = ownValue(id, scale, true)
        end
        if value ~= nil then
            slotValues[scale][invSlot] = value or 0
            return value or 0
        end
    end
    local ok, item = call("PawnGetItemDataForInventorySlot", invSlot, true)
    if not ok then return nil end
    -- nothing Pawn can score (a trinket with only a "Use:") is worth 0, not "not scored yet": every trinket
    -- would wait on it for good
    if type(item) ~= "table" then
        if C_Item.GetItemInfo(link) then return 0 end
        return nil
    end
    local value = valueOf(item, scale) or 0
    slotValues[scale][invSlot] = value
    return value
end

function Pawn.SlotTotal(invSlot, scale)
    local value = Pawn.SlotValue(invSlot, scale)
    if type(value) ~= "number" then return value end
    local link = GetInventoryItemLink("player", invSlot)
    local id = not isSecret(link) and Util.ItemIDFromLink(link) or nil
    return value + (id and Pawn.Bonus(id, scale) or 0)
end

local function notify()
    changePending = false
    for _, fn in ipairs(listeners) do ns.Guard(fn) end
end

function Pawn.OnChange(fn) listeners[#listeners + 1] = fn end

-- the item loader just got it: score it for the scales in use while the client surely has it
local READY_TRIES, READY_RETRY = 4, 0.5
local readyTries = {}

-- Pawn reads a tooltip, and its lines can come a moment after the item's data: a few more tries then
function Pawn.ItemReady(id)
    if not Pawn.IsReady() then return end
    local any, missing = false, false
    for scale in pairs(signatures) do
        local byScale = scaleValues(scale)
        if byScale[id] == nil and Pawn.Exists(scale) then
            local value = Pawn.Compute(id, scale)
            if value ~= nil then
                byScale[id] = round(value)
                noValue[scale .. ":" .. id] = nil
                waiting[scale .. ":" .. id] = nil
                any = true
            else
                missing = true
            end
        end
    end
    if missing then
        local tries = (readyTries[id] or 0) + 1
        readyTries[id] = tries
        if tries < READY_TRIES then C_Timer.After(READY_RETRY, function() ns.Guard(Pawn.ItemReady, id) end) end
    else
        readyTries[id] = nil
    end
    if any and not changePending then
        changePending = true
        C_Timer.After(0.5, notify)
    end
end

-- for /flf dump pawn, no side effects
function Pawn.Known(id, scale) return scale and values[scale] and values[scale][id] end
function Pawn.ReadyTries(id) return readyTries[id] or 0 end
function Pawn.Waiting(id, scale) return scale ~= nil and waiting[scale .. ":" .. id] == true end

local passStart
function Pawn.Step()
    if paused or not pending() then return end
    local left = math.min(Util.BackgroundLeft(), STEP_MS)
    if left <= 0 then return end
    local clock = Util.Clock()
    passStart = passStart or clock
    local stored = 0
    repeat
        local job = pop()
        local fromLater = false
        if not job then job, fromLater = popLater(), true end
        if not job then break end
        local started = Util.Clock()
        local value, why = Pawn.Compute(job.id, job.scale)
        Pawn.timing.count = Pawn.timing.count + 1
        Pawn.timing.ms = Pawn.timing.ms + (Util.Clock() - started)
        if value ~= nil then
            scaleValues(job.scale)[job.id] = round(value)
            stored = stored + 1
        elseif why == "uncached" then
            -- the shown slot's: the item loader fetches it (within its limits). the other slots' wait till they're shown
            -- or the client has them anyway. ItemReady scores it then
            waiting[job.key] = true
            if not fromLater and ns.Items and ns.Items.Refetch then ns.Items.Refetch(job.id) end
        elseif not fromLater then
            -- the client has it but Pawn got nothing: its tooltip may be a moment behind
            waiting[job.key] = true
            local id = job.id
            C_Timer.After(READY_RETRY, function() ns.Guard(Pawn.ItemReady, id) end)
        else
            laterTries[job.key] = (laterTries[job.key] or 0) + 1
            if laterTries[job.key] >= LATER_TRIES then
                noValue[job.key] = true
            else
                -- the client may have it by then
                C_Timer.After(LATER_RETRY, function() Pawn.Peek(job.id, job.scale) end)
            end
        end
    until Util.Clock() - clock >= left
    local spent = Util.Clock() - clock
    Util.BackgroundUsed(spent)
    Pawn.timing.longestFrame = math.max(Pawn.timing.longestFrame, spent)
    if live == 0 then wipe(queue) end
    if not pending() then
        Pawn.timing.lastPassMs = Util.Clock() - passStart
        passStart = nil
    end
    -- only new values redraw: a redraw asks again, and nothing new would only go round
    if stored > 0 and not changePending then
        changePending = true
        C_Timer.After(pending() and 1 or 0.3, notify)
    end
end

function Pawn.IsBusy() return pending() end
function Pawn.QueueLength() return live + math.max(0, #later - laterHead + 1) end
function Pawn.SetPaused(value) paused = value and true or false end

local function cleared()
    if ns.Owned then ns.Owned.InvalidateEnv() end
    if ns.InvalidateScale then ns.InvalidateScale() end
end

function Pawn.ClearValues()
    wipe(values)
    wipe(signatures)
    wipe(ownWeights)
    wipe(linkValues)
    if ns.Cache then ns.Cache.ClearPawn() end
    wipe(queue)
    wipe(position)
    wipe(later)
    wipe(inLater)
    wipe(laterTries)
    wipe(noValue)
    wipe(waiting)
    live, laterHead = 0, 1
    cleared()
end

function Pawn.ClearEquipped()
    wipe(slotValues)
    cleared()
end

-- Pawn has no event for edited weights
function Pawn.CheckScales()
    local changed = false
    for scale, signature in pairs(signatures) do
        if Pawn.Signature(scale) ~= signature then
            values[scale], signatures[scale] = nil, nil
            changed = true
        end
    end
    if changed then
        wipe(ownWeights)
        wipe(linkValues)
        wipe(laterTries)
        wipe(noValue)
        wipe(waiting)
        cleared()
    end
    return changed
end

function Pawn.ScalesInUse()
    local list = {}
    for scale, byScale in pairs(values) do
        local count = 0
        for _ in pairs(byScale) do count = count + 1 end
        list[#list + 1] = {scale = scale, signature = signatures[scale], values = count}
    end
    table.sort(list, function(a, b) return a.scale < b.scale end)
    return list
end

function Pawn.Init()
    local frame = CreateFrame("Frame")
    frame:SetScript("OnUpdate", function() if pending() then ns.Guard(Pawn.Step) end end)
    Pawn.frame = frame
end
