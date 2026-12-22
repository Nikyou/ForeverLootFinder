-- item scores on every scale: Pawn's (Modules/Pawn.lua) and GearQuest Forever's ("gq:<spec>", Modules/GearQuest.lua),
-- worked out in the background and saved, the worn items' and what the creature type and area picked add. Pawn's
-- scales are scored by Core/Score.lua with their weights unless the player asks for Pawn's own numbers; an item with a
-- stat FLF can't weigh yet still goes to Pawn
local _, ns = ...

local Scoring = {}
ns.Scoring = Scoring

local Util, Score, Pawn, GearQuest = ns.Util, ns.Score, ns.Pawn, ns.GearQuest

local STEP_MS = 3 -- each of Pawn's values is a hidden tooltip scan inside Pawn
local COLOR = "|cff8ec3e6"

-- [scale][id] = number or false. the inner tables are Core/Cache.lua's when it's loaded
local values = {}
local signatures = {}
local slotValues = {} -- [scale][invSlot], false = empty
-- a stack, so the list on screen comes first. an id asked again moves up and leaves false behind
local queue, position, live = {}, {}, 0
-- the other slots' items, for their counts: only once the stack above is empty, in the order asked
local later, laterHead, inLater = {}, 1, {}
-- nothing for these a few times this session (often not in the client's cache): left alone till next login
local LATER_TRIES, LATER_RETRY = 3, 2
local laterTries, noValue = {}, {}
-- the other slots' items the client doesn't have: not queued again till ItemReady
local waiting = {}
local paused = false
local listeners = {}
local changePending = false
-- [scale] = {weights, normalization, total} of a Pawn scale
local ownWeights = {}
-- [scale .. id] = {value, roll}: the best random bonus of an item not owned
local bestRolls = {}
-- [scale .. link] = value of an owned copy with a random bonus, this session
local linkValues = {}
Scoring.timing = {count = 0, ms = 0, lastPassMs = nil, longestFrame = 0, fromCache = 0, own = 0, ownMs = 0, toPawn = 0}

local isSecret = Util.IsSecret
local isGearQuest = GearQuest.IsScale

-- a scale to score with: GearQuest's only without Pawn. an installed Pawn is waited for, or the scale picked in it
-- would be swapped for GearQuest's before Pawn has set itself up
function Scoring.IsReady()
    if Pawn.IsInstalled() then return Pawn.IsReady() end
    return GearQuest.Installed()
end

function Scoring.Exists(scale)
    if isGearQuest(scale) then return GearQuest.Exists(scale) end
    return Pawn.Exists(scale)
end

-- Pawn's first, visible ones first as Pawn sorts them, then GearQuest's
function Scoring.Scales()
    local list = Pawn.Scales()
    for _, scale in ipairs(GearQuest.Scales()) do list[#list + 1] = scale end
    return list
end

-- with nothing picked: a scale Pawn shows, else the spec GearQuest goes by
function Scoring.Resolve(saved)
    if saved and Scoring.Exists(saved) then return saved end
    local scales = Scoring.Scales()
    for _, scale in ipairs(scales) do if scale.visible and not isGearQuest(scale.name) then return scale.name end end
    local gearQuest = GearQuest.Default()
    if gearQuest then return gearQuest end
    return scales[1] and scales[1].name or nil
end

function Scoring.Color(scale)
    if isGearQuest(scale) then return GearQuest.COLOR end
    return Pawn.Color(scale) or COLOR
end

function Scoring.Label(scale)
    if isGearQuest(scale) then return GearQuest.Label(scale) end
    return Pawn.Label(scale)
end

function Scoring.TooltipLabel(scale)
    if isGearQuest(scale) then return GearQuest.Label(scale) end
    return Pawn.TooltipLabel(scale)
end

-- Pawn's own numbers only when asked for: FLF's are faster and count Forever's hit and crit for spells too
function Scoring.UsesPawn(scale)
    if isGearQuest(scale) then return false end
    local scores = ns.addon and ns.addon.db.profile.scores
    return scores ~= nil and scores.fromPawn == true
end

local function usesOwn(scale) return not isGearQuest(scale) and not Scoring.UsesPawn(scale) end

-- the creature type, areas (a sorted list) and time of day picked beside the scale, nil for none
function Scoring.Target()
    local target = ns.addon and ns.addon.db.char.target
    if type(target) ~= "table" then return nil, nil, nil end
    local areas
    for area, on in pairs(type(target.areas) == "table" and target.areas or {}) do
        if on then
            areas = areas or {}
            areas[#areas + 1] = area
        end
    end
    if areas then table.sort(areas) end
    return target.creature, areas, target.time
end

local function weightsOf(scale)
    local cached = ownWeights[scale]
    if cached then return cached end
    local weights, normalization = Pawn.Weights(scale)
    if not weights then return nil end
    cached = {weights = weights, normalization = normalization, total = Score.WeightTotal(weights)}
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
    local scaleWeights = weightsOf(scale)
    local stats = scaleWeights and Score.PawnStats(scoreItem(id, info), scaleWeights.weights)
    if not stats then
        Scoring.timing.toPawn = Scoring.timing.toPawn + 1
        return nil, "pawn"
    end
    local value = Score.Value(stats, scaleWeights.weights, scaleWeights.normalization, scaleWeights.total)
    Scoring.timing.own, Scoring.timing.ownMs = Scoring.timing.own + 1, Scoring.timing.ownMs + (Util.Clock() - clock)
    return value > 0 and value or false
end

-- stats on top of an item's own (a bonus line, a random bonus), on the scale
local function extraValue(stats, scale)
    if isGearQuest(scale) then return GearQuest.Score(Score.AsRatings(stats), nil, scale) or 0 end
    local scaleWeights = weightsOf(scale)
    local pawnStats = scaleWeights and Score.PawnStats({stats = stats}, scaleWeights.weights)
    if not pawnStats then return 0 end
    return Score.Value(pawnStats, scaleWeights.weights, scaleWeights.normalization, scaleWeights.total)
end

-- what the creature type, areas and time picked add to the item's score, 0 for nothing
function Scoring.Bonus(id, scale)
    local creature, areas, time = Scoring.Target()
    if not (creature or areas or time) or not id or id <= 0 or not scale then return 0 end
    local info = infoOf(id)
    local stats = info and Score.Bonus(info.bonuses, creature, areas, time)
    if not stats then return 0 end
    return extraValue(stats, scale)
end

local MAIN_HAND, OFF_HAND, RANGED_SLOT = 16, 17, 18

-- the weapons worn: {equipLoc, speed, share}, an off hand's share the part of its damage it deals
local function wornWeapons(offShare)
    local list = {}
    for _, slot in ipairs({MAIN_HAND, OFF_HAND, RANGED_SLOT}) do
        local link = GetInventoryItemLink("player", slot)
        local id = link and not isSecret(link) and Util.ItemIDFromLink(link)
        local info = id and infoOf(id)
        local equipLoc = id and select(4, Util.SafeCall(C_Item.GetItemInfoInstant, id))
        if info and info.loaded and info.speed and Score.HANDS[equipLoc] and (slot ~= OFF_HAND or info.dps) then
            list[#list + 1] = {equipLoc = equipLoc, speed = info.speed, share = slot == OFF_HAND and offShare or 1}
        end
    end
    return list
end

-- what an item adds through the character, so not saved: "+2 Weapon Damage" on armour on the weapons worn, and hit with
-- the off hand only for one who dual-wields (the off hand's part of the damage of two like weapons). 0 for nothing
function Scoring.CharacterValue(id, scale)
    if not id or id <= 0 or not scale or not Scoring.Exists(scale) then return 0 end
    local info = infoOf(id)
    local stats = info and info.loaded and info.stats
    if not (stats and (stats.WEAPONDMG or stats.OHHIT)) then return 0 end
    local equipLoc = select(4, Util.SafeCall(C_Item.GetItemInfoInstant, id))
    local flat = not Score.HANDS[equipLoc] and stats.WEAPONDMG or nil
    local character = ns.Character()
    local offShare = ns.Owned.OffHandShare(character.class)
    local offHit = stats.OHHIT and ns.Owned.DualWields(character.class, character.level) and stats.OHHIT * offShare
                     / (1 + offShare) or nil
    if not (flat or offHit) then return 0 end
    local value = 0
    if isGearQuest(scale) then
        if offHit then
            value = value + (GearQuest.Score({HIT = offHit * GearQuest.Shares(scale).physical}, nil, scale) or 0)
        end
        for _, worn in ipairs(flat and wornWeapons(offShare) or {}) do
            value = value + worn.share * (GearQuest.Score({DPS = flat / worn.speed}, worn.equipLoc, scale) or 0)
        end
        return value
    end
    local scaleWeights = weightsOf(scale)
    if not scaleWeights then return 0 end
    local weights, normalization, total = scaleWeights.weights, scaleWeights.normalization, scaleWeights.total
    if offHit then
        local hit = {HitRating = offHit / Score.PER_PERCENT.HIT * Score.SharesOf(weights).physical}
        value = value + Score.Value(hit, weights, normalization, total)
    end
    if flat then value = value + Score.FlatDamageValue(flat, wornWeapons(offShare), weights, normalization, total) end
    return value
end

-- GearQuest's rolls give dodge and block as percents
local ROLL_PERCENT = {DODGE = "DODGEPCT", BLOCK = "BLOCKPCT"}

-- a random-bonus item: the bonus GearQuest lists for it that scores best and what it adds, as GearQuest's hunts
-- score them. 0 without its list
function Scoring.BestRoll(id, scale)
    if not id or id <= 0 or not scale or not (isGearQuest(scale) or weightsOf(scale)) then return 0, nil end
    local key = scale .. "\001" .. id
    local best = bestRolls[key]
    if best then return best.value, best.roll end
    local rolls = GearQuest.Rolls(id)
    if not rolls then return 0, nil end
    best = {value = 0}
    for _, roll in ipairs(rolls) do
        local stats = {}
        for stat, amount in pairs(roll.stats) do stats[ROLL_PERCENT[stat] or stat] = amount end
        local value = extraValue(stats, scale)
        if value > best.value then best.value, best.roll = value, roll end
    end
    bestRolls[key] = best
    return best.value, best.roll
end

-- a scale that makes a main-hand weapon worthless is made for the off hand ("Rogue: Off Hand")
function Scoring.IsOffHandScale(scale)
    if not scale or isGearQuest(scale) then return false end
    local scaleWeights = weightsOf(scale)
    return scaleWeights ~= nil and (scaleWeights.weights.MainHandDps or 0) <= -1000000
end

-- what a weapon's damage adds to its score, 0 for anything else
function Scoring.DamageValue(id, scale)
    if not (id and scale and Scoring.Exists(scale)) then return 0 end
    local info = infoOf(id)
    if not (info and info.loaded and info.dps) then return 0 end
    local item = scoreItem(id, info)
    if isGearQuest(scale) then
        if not item.equipLoc or item.equipLoc:find("RANGED") then return 0 end
        return GearQuest.Score({DPS = info.dps}, item.equipLoc, scale) or 0
    end
    local scaleWeights = weightsOf(scale)
    -- an off-hand scale's weights already say what the off hand is worth
    if not scaleWeights or Scoring.IsOffHandScale(scale) then return 0 end
    return Score.DamageValue(item, scaleWeights.weights, scaleWeights.normalization, scaleWeights.total)
end

-- Pawn reads the item through a tooltip, which asks the server again for one the client doesn't have
local function clientHas(id)
    if not C_Item.IsItemDataCachedByID then return true end
    local ok, result = pcall(C_Item.IsItemDataCachedByID, id)
    return not ok or result == true
end

-- the stats the client leaves out (equip lines read off the tooltip) and a weapon's own extra damage as DPS, for
-- GearQuest's weights
local function gearQuestExtras(info, equipLoc)
    local extras = {}
    for key in pairs(Score.PARTS) do extras[key] = info.stats and info.stats[key] end
    local flat = info.stats and info.stats.WEAPONDMG
    if flat and Score.HANDS[equipLoc] and info.speed and info.speed > 0 then extras.DPS = flat / info.speed end
    return extras
end

-- what GearQuest's own reading of a link (GetItemStats) leaves out
local function gearQuestExtra(id, info, scale)
    local equipLoc = select(4, Util.SafeCall(C_Item.GetItemInfoInstant, id))
    local extras = gearQuestExtras(info, equipLoc)
    if not next(extras) then return 0 end
    return GearQuest.Score(extras, equipLoc, scale) or 0
end

local function gearQuestValue(id, info, scale)
    local equipLoc = select(4, Util.SafeCall(C_Item.GetItemInfoInstant, id))
    local stats = {}
    for key, amount in pairs(info.stats) do stats[key] = amount end
    stats.DPS = (stats.DPS or 0) + (gearQuestExtras(info, equipLoc).DPS or 0)
    local value = GearQuest.Score(stats, equipLoc, scale)
    if value == nil then return nil end
    return value > 0 and value or false
end

-- nil: not scored yet (the client lacks it, or Pawn got nothing). false: no stats to score
function Scoring.Compute(id, scale)
    if not Scoring.Exists(scale) then return nil end
    -- FLF's own needs only what FLF keeps, the client may have dropped the item
    if usesOwn(scale) then
        local value, why = ownValue(id, scale)
        if value ~= nil then return value end
        if why == "wait" then return nil, "uncached" end
    end
    if isGearQuest(scale) then
        local info = infoOf(id)
        if info and info.loaded and info.tooltipLoaded and not info.partial and info.stats then
            local value = gearQuestValue(id, info, scale)
            if value ~= nil then return value end
        end
    end
    if not clientHas(id) then return nil, "uncached" end
    if isGearQuest(scale) then return GearQuest.Value(id, scale) end
    local value, why = Pawn.Value("item:" .. id, scale)
    -- cached and still nothing: no stats
    if why == "nodata" and C_Item.GetItemInfo(id) then return false end
    return value
end

-- decimals kept: few keep the saved file small
local KEEP = 10000

-- changes with the weights, so saved values of an edited scale aren't used
local function hash(text)
    local h = 5381
    -- %x takes a 32-bit long on Windows
    for i = 1, #text do h = (h * 33 + text:byte(i)) % 2147483647 end
    return format("%d-%08x", #text, h)
end

function Scoring.Signature(scale)
    if not Scoring.Exists(scale) then return nil end
    local text
    if isGearQuest(scale) then
        text = GearQuest.SignatureText(scale)
    else
        text = Pawn.SignatureText(scale)
        -- FLF's scores and Pawn's are kept apart, and FLF's start over when its rules change
        if text and not Scoring.UsesPawn(scale) then
            local known = {}
            for key, per in pairs(Score.PER_PERCENT) do known[#known + 1] = key .. per end
            table.sort(known)
            text = text .. ";flf=" .. Score.VERSION .. "/" .. table.concat(known, ",")
        end
    end
    -- values saved with fewer decimals start over
    return text and hash(text .. ";keep=" .. KEEP) or nil
end

-- Pawn shows tostring(value) to its decimals: a kept value that shows another (16.95 for 16.951 shows 16.9, Pawn's
-- 17.0) moves a step toward the real one. each number of decimals rounds at other points, so one step fits them all
local function round(value)
    if type(value) ~= "number" then return value end
    local kept = math.floor(value * KEEP + 0.5) / KEEP
    for digits = 0, 3 do
        local shown = "%." .. digits .. "f"
        if format(shown, kept) ~= format(shown, tostring(value)) then return kept + (value > kept and 1 or -1) / KEEP end
    end
    return kept
end

-- a score as it's shown: a Pawn scale's with Pawn's decimals, through tostring as Pawn does (11.6499999 is 11.7);
-- GearQuest's whole, as GearQuest shows its numbers, and its weights make the tenths noise
function Scoring.Text(value, scale)
    local digits = 0
    if not isGearQuest(scale) then
        local settings = Pawn.TooltipSettings()
        digits = settings and settings.digits or 1
    end
    return format("%." .. digits .. "f", tostring(value))
end

local function scaleValues(scale)
    local byScale = values[scale]
    if byScale then return byScale end
    local signature = Scoring.Signature(scale)
    byScale = ns.Cache and ns.Cache.ScaleValues(scale, signature) or {}
    Scoring.timing.fromCache = Scoring.timing.fromCache + Util.Count(byScale)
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
function Scoring.Lookup(id, scale)
    if not id or id <= 0 or not scale then return nil end
    local byScale = scaleValues(scale)
    local value = byScale[id]
    if value == nil and usesOwn(scale) then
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
function Scoring.ResetWaiting() wipe(waiting) end

-- a copy with a random bonus ("of the Bear"): its own stats, not the item's. link without its enchant
function Scoring.LinkValue(id, link, scale)
    if not Scoring.Exists(scale) then return nil end
    local key = scale .. "\001" .. link
    if linkValues[key] ~= nil then return linkValues[key] end
    local value
    if isGearQuest(scale) then
        value = GearQuest.SlotValue(link, scale)
        local info = infoOf(id)
        if value and info and info.loaded then value = value + gearQuestExtra(id, info, scale) end
    else
        if not Scoring.UsesPawn(scale) then
            local info, scaleWeights = infoOf(id), weightsOf(scale)
            local raw = Util.SafeCall(C_Item.GetItemStats, link)
            if info and info.loaded and scaleWeights and type(raw) == "table" then
                local item = scoreItem(id, info)
                item.stats = ns.StatMap.Convert(raw)
                for key in pairs(Score.PARTS) do item.stats[key] = info.stats and info.stats[key] end
                local stats = Score.PawnStats(item, scaleWeights.weights)
                if stats then
                    value = Score.Value(stats, scaleWeights.weights, scaleWeights.normalization, scaleWeights.total)
                end
            end
        end
        if value == nil then value = Pawn.Value(link, scale) or nil end
    end
    if value ~= nil then linkValues[key] = round(value) end
    return linkValues[key]
end

-- for a tooltip: worked out now, the item may be in no list
function Scoring.ScoreNow(id, scale)
    if not Scoring.Exists(scale) then return nil end
    local byScale = scaleValues(scale)
    if byScale[id] ~= nil then return byScale[id] end
    local value
    if usesOwn(scale) then value = ownValue(id, scale, true) end
    if value == nil then value = Scoring.Compute(id, scale) end
    if value ~= nil then byScale[id] = round(value) end
    return byScale[id]
end

-- for /flf dump pawn: FLF's score and why not
function Scoring.OwnScore(id, scale) return ownValue(id, scale) end

-- with what the creature type, areas and time picked add. an owned copy with a random bonus is scored as it is,
-- one not owned with its best bonus
function Scoring.Total(id, scale)
    local owned = ns.Owned and ns.Owned.RandomLink(id)
    local value
    if owned then
        value = Scoring.LinkValue(id, Util.WithoutEnchant(owned), scale)
    else
        value = Scoring.Lookup(id, scale)
        if value ~= nil then
            local roll = Scoring.BestRoll(id, scale)
            if roll > 0 then value = (value or 0) + roll end
        end
    end
    if value == nil then return nil end
    local bonus = Scoring.Bonus(id, scale) + Scoring.CharacterValue(id, scale)
    if bonus == 0 then return value end
    return (value or 0) + bonus
end

function Scoring.Value(id, scale) return Scoring.Total(id, scale) or nil end

-- like Lookup, but an unknown value waits behind everything Lookup asked for
function Scoring.Peek(id, scale)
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

function Scoring.Tables() return {values = values} end

function Scoring.Forget(id)
    for _, byScale in pairs(values) do byScale[id] = nil end
    if ns.Cache then ns.Cache.ForgetScores(id) end
end

-- the worn item without its enchant
function Scoring.SlotValue(invSlot, scale)
    if not Scoring.Exists(scale) then return nil end
    slotValues[scale] = slotValues[scale] or {}
    local cached = slotValues[scale][invSlot]
    if cached ~= nil then return cached end
    local link = GetInventoryItemLink("player", invSlot)
    if not link or isSecret(link) then
        slotValues[scale][invSlot] = false
        return false
    end
    if isGearQuest(scale) then
        local value = GearQuest.SlotValue(Util.WithoutEnchant(link), scale)
        local id = Util.ItemIDFromLink(link)
        local info = id and infoOf(id)
        if value and info and info.loaded then value = value + gearQuestExtra(id, info, scale) end
        if value ~= nil then slotValues[scale][invSlot] = value end
        return value
    end
    local id = Util.ItemIDFromLink(link)
    if id and not Scoring.UsesPawn(scale) then
        local value
        if Util.RandomBonus(link) then
            value = Scoring.LinkValue(id, Util.WithoutEnchant(link), scale)
        else
            value = ownValue(id, scale, true)
        end
        if value ~= nil then
            slotValues[scale][invSlot] = value or 0
            return value or 0
        end
    end
    local value, why = Pawn.SlotValue(invSlot, scale)
    if value == nil then
        -- nothing Pawn can score (a trinket with only a "Use:") is worth 0, not "not scored yet": every trinket
        -- would wait on it for good
        if why == "nodata" and C_Item.GetItemInfo(link) then return 0 end
        return nil
    end
    value = value or 0
    slotValues[scale][invSlot] = value
    return value
end

function Scoring.SlotTotal(invSlot, scale)
    local value = Scoring.SlotValue(invSlot, scale)
    if type(value) ~= "number" then return value end
    local link = GetInventoryItemLink("player", invSlot)
    local id = not isSecret(link) and Util.ItemIDFromLink(link) or nil
    return value + (id and Scoring.Bonus(id, scale) + Scoring.CharacterValue(id, scale) or 0)
end

local function notify()
    changePending = false
    for _, fn in ipairs(listeners) do ns.Guard(fn) end
end

function Scoring.OnChange(fn) listeners[#listeners + 1] = fn end

-- the item loader just got it: score it for the scales in use while the client surely has it
local READY_TRIES, READY_RETRY = 4, 0.5
local readyTries = {}

-- Pawn reads a tooltip, and its lines can come a moment after the item's data: a few more tries then
function Scoring.ItemReady(id)
    if not Scoring.IsReady() then return end
    local any, missing = false, false
    for scale in pairs(signatures) do
        local byScale = scaleValues(scale)
        if byScale[id] == nil and Scoring.Exists(scale) then
            local value = Scoring.Compute(id, scale)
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
        if tries < READY_TRIES then C_Timer.After(READY_RETRY, function() ns.Guard(Scoring.ItemReady, id) end) end
    else
        readyTries[id] = nil
    end
    if any and not changePending then
        changePending = true
        C_Timer.After(0.5, notify)
    end
end

-- for /flf dump pawn, no side effects
function Scoring.Known(id, scale) return scale and values[scale] and values[scale][id] end
function Scoring.ReadyTries(id) return readyTries[id] or 0 end
function Scoring.Waiting(id, scale) return scale ~= nil and waiting[scale .. ":" .. id] == true end

local passStart
function Scoring.Step()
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
        local value, why = Scoring.Compute(job.id, job.scale)
        Scoring.timing.count = Scoring.timing.count + 1
        Scoring.timing.ms = Scoring.timing.ms + (Util.Clock() - started)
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
            C_Timer.After(READY_RETRY, function() ns.Guard(Scoring.ItemReady, id) end)
        else
            laterTries[job.key] = (laterTries[job.key] or 0) + 1
            if laterTries[job.key] >= LATER_TRIES then
                noValue[job.key] = true
            else
                -- the client may have it by then
                C_Timer.After(LATER_RETRY, function() Scoring.Peek(job.id, job.scale) end)
            end
        end
    until Util.Clock() - clock >= left
    local spent = Util.Clock() - clock
    Util.BackgroundUsed(spent)
    Scoring.timing.longestFrame = math.max(Scoring.timing.longestFrame, spent)
    if live == 0 then wipe(queue) end
    if not pending() then
        Scoring.timing.lastPassMs = Util.Clock() - passStart
        passStart = nil
    end
    -- only new values redraw: a redraw asks again, and nothing new would only go round
    if stored > 0 and not changePending then
        changePending = true
        C_Timer.After(pending() and 1 or 0.3, notify)
    end
end

function Scoring.IsBusy() return pending() end
function Scoring.QueueLength() return live + math.max(0, #later - laterHead + 1) end
function Scoring.SetPaused(value) paused = value and true or false end

local function cleared()
    if ns.Owned then ns.Owned.InvalidateEnv() end
    if ns.InvalidateScale then ns.InvalidateScale() end
end

local function dropDerived()
    wipe(ownWeights)
    wipe(linkValues)
    wipe(bestRolls)
    wipe(laterTries)
    wipe(noValue)
    wipe(waiting)
    cleared()
end

function Scoring.ClearValues()
    wipe(values)
    wipe(signatures)
    if ns.Cache then ns.Cache.ClearScores() end
    wipe(queue)
    wipe(position)
    wipe(later)
    wipe(inLater)
    live, laterHead = 0, 1
    dropDerived()
end

function Scoring.ClearEquipped()
    wipe(slotValues)
    cleared()
end

-- Pawn has no event for edited weights
function Scoring.CheckScales()
    local changed = false
    for scale, signature in pairs(signatures) do
        if Scoring.Signature(scale) ~= signature then
            values[scale], signatures[scale] = nil, nil
            changed = true
        end
    end
    if changed then
        -- the worn items too, or upgrades compare new scores with old ones ("Normalize values" toggled)
        wipe(slotValues)
        dropDerived()
    end
    return changed
end

function Scoring.ScalesInUse()
    local list = {}
    for scale, byScale in pairs(values) do
        list[#list + 1] = {scale = scale, signature = signatures[scale], values = Util.Count(byScale)}
    end
    table.sort(list, function(a, b) return a.scale < b.scale end)
    return list
end

function Scoring.Init()
    local frame = CreateFrame("Frame")
    frame:SetScript("OnUpdate", function() if pending() then ns.Guard(Scoring.Step) end end)
end
