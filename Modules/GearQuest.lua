-- the only file that reads GearQuest Forever: its stat weights, as scales after Pawn's. read-only
local _, ns = ...
local Util = ns.Util

local GearQuest = {}
ns.GearQuest = GearQuest

local ADDON = "GearQuestForever"
local PREFIX = "gq:"
local COLOR = "|cff66ccff" -- GearQuest's own, as in its chat lines
-- before talents GearQuest has one set for the whole class (GQ.Spec.TALENT_LEVEL), so each spec's scale uses it
local LEVELLING, TALENT_LEVEL, MAX_LEVEL = "levelling_1_9", 10, 60
-- damage specs don't count healing (GearQuest's Compare.lua)
local HEALERS = {
    PALADIN = {holy = true},
    DRUID = {restoration = true},
    SHAMAN = {restoration = true},
    PRIEST = {holy = true, discipline = true},
}
-- its weight keys to Data/StatMap.lua's. ranged attack power counts only by its own weight (hunters'), as GearQuest does
local STATS = {
    str = {"STR"},
    agi = {"AGI"},
    sta = {"STA"},
    int = {"INT"},
    spi = {"SPI"},
    ap = {"AP"},
    rap = {"RAP"},
    feralAp = {"FERALAP"},
    hit = {"HIT"},
    -- Forever's hit lines cover spells and the client hands spell hit over as hit, so it counts once, by hit's weight (the same)
    spellHit = {},
    crit = {"CRIT"},
    haste = {"HASTE"},
    expertise = {"EXPERTISE"},
    sp = {"SPELLDMG"},
    heal = {"HEAL"},
    spArcane = {"ARCANEDMG"},
    spFire = {"FIREDMG"},
    spFrost = {"FROSTDMG"},
    spHoly = {"HOLYDMG"},
    spNature = {"NATUREDMG"},
    spShadow = {"SHADOWDMG"},
    mp5 = {"MP5"},
    hp5 = {"HP5"},
    mana = {"MANA"},
    health = {"HEALTH"},
    armor = {"ARMOR", "BONUSARMOR"},
    defense = {"DEFENSE"},
    dodge = {"DODGE"},
    parry = {"PARRY"},
    blockRating = {"BLOCK"},
    blockValue = {"BLOCKVALUE"},
    spellPen = {"SPELLPEN"},
    resArcane = {"ARCANERES"},
    resFire = {"FIRERES"},
    resFrost = {"FROSTRES"},
    resNature = {"NATURERES"},
    resShadow = {"SHADOWRES"},
    -- before 1.5.0, one weight for every school
    resist = {"ARCANERES", "FIRERES", "FROSTRES", "NATURERES", "SHADOWRES"},
}
local RANGED = {INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true}
GearQuest.STATS = STATS

local isSecret = Util.IsSecret

local function addon()
    if not Util.AddOnLoaded(ADDON) then return nil end
    local gq = rawget(_G, "GearQuest")
    return type(gq) == "table" and type(gq.ScoringWeights) == "table" and gq or nil
end

function GearQuest.Installed() return addon() ~= nil end

function GearQuest.IsScale(scale) return type(scale) == "string" and scale:sub(1, #PREFIX) == PREFIX end

local function specOf(scale) return GearQuest.IsScale(scale) and scale:sub(#PREFIX + 1) or nil end

-- the character's class only: a scale is a spec of it. at 60 GearQuest has its own sets (ScoringWeights60), chosen by
-- the level viewed there; the character's here
local function classWeights()
    local gq = addon()
    if not gq then return nil end
    local char = ns.Character()
    local class = char.class
    local at60 = (char.level or 1) >= MAX_LEVEL and type(gq.ScoringWeights60) == "table" and gq.ScoringWeights60
    local byClass = class and (at60 and at60[class] or gq.ScoringWeights[class])
    return type(byClass) == "table" and byClass or nil, class, gq
end

local function rowOf(byClass, spec)
    local row = byClass and spec and byClass[spec]
    return type(row) == "table" and type(row.weights) == "table" and row or nil
end

function GearQuest.Exists(scale)
    local spec = specOf(scale)
    return spec ~= nil and spec ~= LEVELLING and rowOf(classWeights(), spec) ~= nil
end

-- "Holy - healing" is GearQuest's longer label, the part before the dash is enough here
local function specLabel(spec)
    local byClass, class, gq = classWeights()
    local specs = gq and type(gq.Spec) == "table" and gq.Spec
    local label = specs and Util.SafeCall(specs.GetSpecLabel, specs, spec, class)
    if type(label) ~= "string" or isSecret(label) or label == "" then
        local row = rowOf(byClass, spec)
        label = row and row.label
    end
    label = type(label) == "string" and label or spec
    return (label:gsub(" %- .*$", ""))
end

function GearQuest.Label(scale)
    if not GearQuest.Exists(scale) then return scale end
    return "GearQuest: " .. specLabel(specOf(scale))
end

GearQuest.COLOR = COLOR

function GearQuest.Scales()
    local list = {}
    local byClass = classWeights()
    for spec in pairs(byClass or {}) do
        local scale = PREFIX .. tostring(spec)
        if GearQuest.Exists(scale) then
            list[#list + 1] = {name = scale, label = GearQuest.Label(scale), header = "GearQuest", visible = true}
        end
    end
    table.sort(list, function(a, b) return a.label < b.label end)
    return list
end

-- the spec GearQuest itself goes by: the one picked there, else the talents, else its default
function GearQuest.Default()
    local _, _, gq = classWeights()
    local specs = gq and type(gq.Spec) == "table" and gq.Spec
    local spec = specs and Util.SafeCall(specs.GetDisplaySpec, specs)
    if type(spec) == "string" and GearQuest.Exists(PREFIX .. spec) then return PREFIX .. spec end
    local list = GearQuest.Scales()
    return list[1] and list[1].name or nil
end

-- the set in use: below talent level the class's levelling one, which counts no healing (no spec yet)
local function weightsFor(scale)
    local byClass, class = classWeights()
    local spec = specOf(scale)
    local row = rowOf(byClass, spec)
    if not row then return nil end
    if (ns.Character().level or 1) < TALENT_LEVEL and rowOf(byClass, LEVELLING) then
        return rowOf(byClass, LEVELLING), false, LEVELLING
    end
    return row, HEALERS[class] ~= nil and HEALERS[class][spec] == true, spec
end

local SPELL_KEYS = {"sp", "spArcane", "spFire", "spFrost", "spHoly", "spNature", "spShadow"}

local function sharesOf(row, healer)
    local spell = healer and tonumber(row.weights.heal) or 0
    for _, key in ipairs(SPELL_KEYS) do spell = math.max(spell, tonumber(row.weights[key]) or 0) end
    return ns.Score.Shares(tonumber(row.weights.ap), tonumber(row.weights.rap), spell)
end

-- the share of its value melee and ranged attacks, ranged attacks alone and spells give, as Core/Score.lua's
function GearQuest.Shares(scale)
    local row, healer = weightsFor(scale)
    return row and sharesOf(row, healer) or nil
end

function GearQuest.Score(stats, equipLoc, scale)
    local row, healer = weightsFor(scale)
    if not row or type(stats) ~= "table" then return nil end
    local total = 0
    for key, keys in pairs(STATS) do
        local weight = tonumber(row.weights[key])
        if weight and weight ~= 0 and (key ~= "heal" or healer) then
            for _, stat in ipairs(keys) do total = total + weight * (tonumber(stats[stat]) or 0) end
        end
    end
    -- crit or hit for some attacks only
    local shares
    for key, part in pairs(ns.Score.PARTS) do
        local amount = tonumber(stats[key])
        local weight = tonumber(row.weights[part[1]:lower()])
        if amount and weight then
            shares = shares or sharesOf(row, healer)
            total = total + weight * amount * shares[part[3]]
        end
    end
    local dpsWeight = tonumber(RANGED[equipLoc] and row.dpsWeightRanged or row.dpsWeight)
    if dpsWeight and tonumber(stats.DPS) then total = total + dpsWeight * stats.DPS end
    return total
end

-- 1.6.1+: a Use, chance on hit or when-struck line is worth a set number per spec, below 60 and at 60
local function effectsFor(scale)
    local gq = addon()
    local effects = gq and type(gq.EffectScores) == "table" and gq.EffectScores
    local _, _, set = weightsFor(scale)
    if not (effects and set) then return nil end
    local char = ns.Character()
    return effects, char.class, set, (char.level or 1) >= MAX_LEVEL and 2 or 1
end

local function effectOf(row, class, set, index)
    local specs = type(row) == "table" and row[class]
    local pair = type(specs) == "table" and specs[set]
    return type(pair) == "table" and tonumber(pair[index]) or nil
end

-- an item GearQuest doesn't list scores nothing for its effect, as in GearQuest
function GearQuest.Effect(id, scale)
    local effects, class, set, index = effectsFor(scale)
    return effects and id and effectOf(effects[id], class, set, index) or 0
end

local function statsOf(item)
    local stats = ns.StatMap.Convert(Util.SafeCall(C_Item.GetItemStats, item))
    local equipLoc = select(4, Util.SafeCall(C_Item.GetItemInfoInstant, item))
    return stats, equipLoc
end

-- like Pawn's: nil while the client lacks the item, false when there's nothing to score
function GearQuest.Value(id, scale)
    if not C_Item.GetItemInfo(id) then return nil, "uncached" end
    local stats, equipLoc = statsOf("item:" .. id)
    local value = GearQuest.Score(stats, equipLoc, scale)
    if value == nil then return nil end
    value = value + GearQuest.Effect(id, scale)
    return value > 0 and value or false
end

function GearQuest.SlotValue(link, scale)
    if not C_Item.GetItemInfo(link) then return nil end
    local stats, equipLoc = statsOf(link)
    return (GearQuest.Score(stats, equipLoc, scale) or 0) + GearQuest.Effect(Util.ItemIDFromLink(link), scale)
end

local effectSums = {}

-- what the values depend on: GearQuest's weights revision, the set in use (it changes at talent level) and its numbers
function GearQuest.SignatureText(scale)
    local row, healer, set = weightsFor(scale)
    if not row then return nil end
    local keys = {}
    for key, value in pairs(row.weights) do if type(value) == "number" then keys[#keys + 1] = key end end
    table.sort(keys)
    local parts = {"gq", tostring(addon().SCORING_WEIGHTS_REVISION), set, tostring(healer)}
    for _, key in ipairs(keys) do parts[#parts + 1] = key .. "=" .. row.weights[key] end
    parts[#parts + 1] = "dps=" .. tostring(row.dpsWeight) .. "/" .. tostring(row.dpsWeightRanged)
    -- the effect numbers have no revision of their own: their count and sum for the spec stand in
    local effects, class, effectSet, index = effectsFor(scale)
    if effects then
        local key = tostring(class) .. ";" .. effectSet .. ";" .. index
        if not effectSums[key] then
            local count, sum = 0, 0
            for _, effect in pairs(effects) do
                local value = effectOf(effect, class, effectSet, index)
                if value then count, sum = count + 1, sum + value end
            end
            effectSums[key] = count .. "/" .. sum
        end
        parts[#parts + 1] = "effects=" .. effectSums[key]
    end
    return table.concat(parts, ";")
end

-- the random bonuses an item can roll ("of the Bear"), in its load-on-demand part: GearQuest loads it itself the
-- first time a custom spec scores
local ROLLS_ADDON = "GearQuestForever_ItemStats"
local ROLL_STATS = {
    str = {"STR"},
    agi = {"AGI"},
    sta = {"STA"},
    int = {"INT"},
    spi = {"SPI"},
    ap = {"AP"},
    heal = {"HEAL"},
    sp = {"SPELLDMG", "HEAL"},
    damageDone = {"SPELLDMG"},
    spArcane = {"ARCANEDMG"},
    spFire = {"FIREDMG"},
    spFrost = {"FROSTDMG"},
    spHoly = {"HOLYDMG"},
    spNature = {"NATUREDMG"},
    spShadow = {"SHADOWDMG"},
    mp5 = {"MP5"},
    defense = {"DEFENSE"},
    dodge = {"DODGE"},
    blockPct = {"BLOCK"},
    resArcane = {"ARCANERES"},
    resFire = {"FIRERES"},
    resFrost = {"FROSTRES"},
    resNature = {"NATURERES"},
    resShadow = {"SHADOWRES"},
}
-- pure, for tests: {name, label, stats} with Data/StatMap.lua's keys, nil for a roll with nothing FLF knows
function GearQuest.RollFrom(raw, translate)
    if type(raw) ~= "table" or type(raw.n) ~= "string" then return nil end
    local stats = {}
    for key, keys in pairs(ROLL_STATS) do
        local amount = tonumber(raw[key])
        if amount and amount > 0 then for _, stat in ipairs(keys) do stats[stat] = (stats[stat] or 0) + amount end end
    end
    if next(stats) == nil then return nil end
    local label = translate and Util.SafeCall(translate, raw.n)
    return {name = raw.n, label = type(label) == "string" and not isSecret(label) and label or raw.n, stats = stats}
end

-- false: no lists, nil: not tried yet (or in combat)
local rollData, rollsByItem, rollCatalogue
local function rolls()
    if rollData ~= nil then return rollData end
    local gq = addon()
    if not gq then return nil end
    if not (type(gq.Data) == "table" and type(gq.Data.itemRolls) == "table") then
        if ns.inCombat then return nil end
        Util.SafeCall(C_AddOns.LoadAddOn, ROLLS_ADDON)
    end
    local data = type(gq.Data) == "table" and gq.Data.itemRolls
    rollData = type(data) == "table" and data or false
    rollsByItem, rollCatalogue = {}, nil
    return rollData
end

local function translator()
    local gq = addon()
    return gq and type(gq.TL) == "function" and gq.TL or nil
end

-- an item's possible random bonuses, nil when GearQuest doesn't list it
function GearQuest.Rolls(id)
    local data = rolls()
    if not data or type(data[id]) ~= "table" then return nil end
    if rollsByItem[id] then return rollsByItem[id] end
    local list, translate = {}, translator()
    for _, raw in ipairs(data[id]) do list[#list + 1] = GearQuest.RollFrom(raw, translate) end
    rollsByItem[id] = list
    return list
end

-- every random bonus GearQuest knows, once each: what an item it doesn't list may roll
function GearQuest.RollCatalogue()
    local data = rolls()
    if not data then return nil end
    if rollCatalogue then return rollCatalogue end
    local list, seen, translate = {}, {}, translator()
    for _, itemRolls in pairs(data) do
        for _, raw in ipairs(type(itemRolls) == "table" and itemRolls or {}) do
            local roll = GearQuest.RollFrom(raw, translate)
            if roll then
                local keys = {}
                for stat in pairs(roll.stats) do keys[#keys + 1] = stat end
                table.sort(keys)
                local key = roll.name .. ":" .. table.concat(keys, ",")
                if not seen[key] then
                    seen[key] = true
                    list[#list + 1] = roll
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.label < b.label end)
    rollCatalogue = list
    return list
end

-- its slot names to this addon's. a ring or trinket pick is one of two
local GUIDE_SLOTS = {
    Head = "HEAD",
    Neck = "NECK",
    Shoulder = "SHOULDER",
    Back = "BACK",
    Chest = "CHEST",
    Wrist = "WRIST",
    Hands = "HANDS",
    Waist = "WAIST",
    Legs = "LEGS",
    Feet = "FEET",
    Finger = "FINGER",
    Trinket = "TRINKET",
    MainHand = "MAINHAND",
    SecondaryHand = "OFFHAND",
    Ranged = "RANGED",
}
local PAIRED = {FINGER = true, TRINKET = true}
-- its class addons pack their rows as text, a line each: item slot minLevel maxLevel rank spec score extra
local PACKED_ROW = "(%d+) (%d+) (%d+) (%d+) (%d+) (%d+) (%S+) (%d+)\n"
-- rows for both sides
local NO_SIDE = "_"

-- pure, for tests: the level 60 gear in GearQuest's guide, a list per spec. place is the guide's order in that slot,
-- best is its first pick (two for rings and trinkets)
function GearQuest.GuideListsFrom(data, classFile, faction)
    local key = classFile:lower()
    local packed, facts = data[key .. "PicksPacked"], data[key .. "ItemFacts"]
    if type(packed) ~= "table" or type(packed.rows) ~= "table" or type(packed.extras) ~= "table" then return {} end
    facts = type(facts) == "table" and facts or {}
    local order = {}
    for i, slot in ipairs(ns.Index.SLOTS) do order[slot] = i end
    local bySpec, lists = {}, {}
    for _, side in ipairs({faction, NO_SIDE}) do
        local text = packed.rows[side]
        for item, slot, _, _, _, spec, _, extra in (type(text) == "string" and text or ""):gmatch(PACKED_ROW) do
            local more = packed.extras[tonumber(extra)]
            local slotKey = GUIDE_SLOTS[packed.slots[tonumber(slot)]]
            local specKey = packed.specs[tonumber(spec)]
            if type(more) == "table" and more.origin == "guide" and slotKey and type(specKey) == "string" then
                local list = bySpec[specKey]
                if not list then
                    list = {spec = specKey, items = {}, seen = {}}
                    bySpec[specKey] = list
                    lists[#lists + 1] = list
                end
                local id = tonumber(item)
                if not list.seen[id .. slotKey] then
                    list.seen[id .. slotKey] = true
                    local fact = type(facts[id]) == "table" and facts[id] or {}
                    local place = tonumber(more.guidePlace) or 99
                    -- its quest objectives are copied from web pages
                    local note = type(fact.instructions) == "string" and fact.instructions:gsub("&nbsp;", " ") or ""
                    list.items[#list.items + 1] = {
                        id = id,
                        slot = slotKey,
                        place = place,
                        best = place == 1 or (place == 2 and PAIRED[slotKey]) or false,
                        name = type(fact.name) == "string" and fact.name or nil,
                        note = note ~= "" and note or nil,
                    }
                end
            end
        end
    end
    for _, list in ipairs(lists) do
        list.seen = nil
        table.sort(list.items, function(a, b)
            if a.slot ~= b.slot then return (order[a.slot] or 99) < (order[b.slot] or 99) end
            if a.place ~= b.place then return a.place < b.place end
            return a.id < b.id
        end)
    end
    table.sort(lists, function(a, b) return a.spec < b.spec end)
    return lists
end

-- the character's class and side, from the class data GearQuest loaded itself
function GearQuest.GuideLists()
    local gq = addon()
    local character = ns.Character()
    if not gq or type(gq.Data) ~= "table" or not character.class then return {} end
    local lists = Util.SafeCall(GearQuest.GuideListsFrom, gq.Data, character.class, character.faction or "")
    if not lists then return {} end
    -- its notes are English, GearQuest translates them for the client
    local translate = translator()
    for _, list in ipairs(lists) do
        list.label = specLabel(list.spec)
        for _, item in ipairs(list.items) do
            local note = item.note and translate and Util.SafeCall(translate, item.note)
            if type(note) == "string" and not isSecret(note) then item.note = note end
        end
    end
    return lists
end
