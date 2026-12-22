-- FLF's own scores for Pawn's scales: Pawn's weights on the stats FLF already keeps, no hidden tooltip per item, the
-- same rules as Pawn's value (unusable stats, speed baseline, normalization). pure Lua
local _, ns = ...

local Score = {}
ns.Score = Score

-- bump when a score would come out different: the saved values of every scale start over
Score.VERSION = 3

-- rating per 1% (defense: per point of "Increased Defense +5"). Forever's "%" equip spells divide by these in their own
-- text (hit /10, crit /14, block /5, expertise /10); parry, dodge and defense from GetItemStats on items with such a
-- line. Pawn's Forever scales weigh the percent. haste isn't known yet: an item with it keeps Pawn's own score
Score.PER_PERCENT = {HIT = 10, CRIT = 14, BLOCK = 5, EXPERTISE = 10, PARRY = 15, DODGE = 12, DEFENSE = 1}

Score.CREATURES = {"BEAST", "DEMON", "DRAGONKIN", "ELEMENTAL", "GIANT", "HUMANOID", "MECHANICAL", "UNDEAD"}
Score.AREAS = {
    "FOREST", "GRASSLAND", "SNOWY", "MOUNTAINOUS", "DESERT", "WASTELAND", "HAUNTED", "VOLCANIC", "SWAMP", "MARSH", "CAVERNOUS",
    "UNDERGROUND", "STRONGHOLDS", "WATER",
}
Score.TIMES = {"DAY", "NIGHT"}

local PLAIN = {
    STR = "Strength",
    AGI = "Agility",
    STA = "Stamina",
    INT = "Intellect",
    SPI = "Spirit",
    SPELLDMG = "SpellDamage",
    HEAL = "Healing",
    ARCANEDMG = "ArcaneSpellDamage",
    FIREDMG = "FireSpellDamage",
    FROSTDMG = "FrostSpellDamage",
    HOLYDMG = "HolySpellDamage",
    NATUREDMG = "NatureSpellDamage",
    SHADOWDMG = "ShadowSpellDamage",
    SPELLPEN = "SpellPenetration",
    MP5 = "Mp5",
    HP5 = "Hp5",
    AP = "Ap",
    RAP = "Rap",
    FERALAP = "FeralAp",
    BLOCKVALUE = "BlockValue",
    ARMOR = "Armor",
    BONUSARMOR = "Armor",
    HEALTH = "Health",
    MANA = "Mana",
    ARCANERES = "ArcaneResist",
    FIRERES = "FireResist",
    FROSTRES = "FrostResist",
    NATURERES = "NatureResist",
    SHADOWRES = "ShadowResist",
}
-- Forever's hit and crit count for spells too: their auras cover both, and so does the character sheet
local RATED = {
    HIT = {"HitRating", "SpellHitRating"},
    CRIT = {"CritRating", "SpellCritRating"},
    BLOCK = {"BlockRating"},
    EXPERTISE = {"ExpertiseRating"},
    PARRY = {"ParryRating"},
    DODGE = {"DodgeRating"},
    DEFENSE = {"DefenseRating"},
    HASTE = {"HasteRating"},
    ARMORPEN = {"ArmorPenetration"},
}
-- percents a bonus line gives ("doubled in Snowy areas" on a crit line)
local PERCENT = {
    CRITPCT = {"CritRating", "SpellCritRating"},
    MCRITPCT = {"CritRating"},
    SCRITPCT = {"SpellCritRating"},
    MHITPCT = {"HitRating"},
    SHITPCT = {"SpellHitRating"},
    DODGEPCT = {"DodgeRating"},
    PARRYPCT = {"ParryRating"},
    BLOCKPCT = {"BlockRating"},
}
local PERCENT_OF = {
    CRITPCT = "CRIT",
    MCRITPCT = "CRIT",
    SCRITPCT = "CRIT",
    MHITPCT = "HIT",
    SHITPCT = "HIT",
    DODGEPCT = "DODGE",
    PARRYPCT = "PARRY",
    BLOCKPCT = "BLOCK",
}

-- weapon subclasses as Pawn reads them off the tooltip. a two-hander's axe, mace and sword are Is2H..
local WEAPON = {
    [0] = "IsAxe",
    [1] = "Is2HAxe",
    [2] = "IsBow",
    [3] = "IsGun",
    [4] = "IsMace",
    [5] = "Is2HMace",
    [6] = "IsPolearm",
    [7] = "IsSword",
    [8] = "Is2HSword",
    [10] = "IsStaff",
    [13] = "IsFist",
    [15] = "IsDagger",
    [16] = "IsThrown",
    [18] = "IsCrossbow",
    [19] = "IsWand",
}
local ARMOR = {[1] = "IsCloth", [2] = "IsLeather", [3] = "IsMail", [4] = "IsPlate", [6] = "IsShield"}
local WEAPON_CLASS, ARMOR_CLASS = 2, 4
-- the slot's prefix for damage, speed and DPS. Pawn only counts thrown weapons by type
local HANDS = {
    INVTYPE_WEAPONMAINHAND = "MainHand",
    INVTYPE_WEAPON = "OneHand",
    INVTYPE_WEAPONOFFHAND = "OffHand",
    INVTYPE_2HWEAPON = "TwoHand",
    INVTYPE_RANGED = "Ranged",
    INVTYPE_RANGEDRIGHT = "Ranged",
}
Score.HANDS = HANDS
local FLAGS = {INVTYPE_WEAPONOFFHAND = "IsOffHand", INVTYPE_HOLDABLE = "IsFrill", INVTYPE_RELIC = "IsRelic"}
local SPEEDS = {
    Speed = true,
    MeleeSpeed = true,
    MainHandSpeed = true,
    OffHandSpeed = true,
    OneHandSpeed = true,
    TwoHandSpeed = true,
    RangedSpeed = true,
}
-- Pawn's PawnIgnoreStatValue: a stat this low makes the item worth nothing
local UNUSABLE = -1000000

local function add(stats, key, amount) if amount and amount ~= 0 then stats[key] = (stats[key] or 0) + amount end end

-- the share of a scale's value melee and ranged attacks, ranged attacks alone and spells give, by its attack power,
-- ranged attack power and best spell weight (a school's or healing). none of them: each counts in full
function Score.Shares(ap, rap, spell)
    ap, rap, spell = math.max(ap or 0, 0), math.max(rap or 0, 0), math.max(spell or 0, 0)
    local physical = math.max(ap, rap)
    local total = physical + spell
    if total <= 0 then return {physical = 1, ranged = 1, spell = 1} end
    return {physical = physical / total, ranged = rap / total, spell = spell / total}
end

local SPELL_WEIGHTS = {
    "SpellDamage", "Healing", "ArcaneSpellDamage", "FireSpellDamage", "FrostSpellDamage", "HolySpellDamage", "NatureSpellDamage",
    "ShadowSpellDamage",
}
local function number(value) return type(value) == "number" and value or 0 end

function Score.SharesOf(weights)
    local spell = 0
    for _, key in ipairs(SPELL_WEIGHTS) do spell = math.max(spell, number(weights[key])) end
    return Score.Shares(number(weights.Ap), number(weights.Rap), spell)
end

-- crit or hit for some attacks only: the share of the scale's crit or hit weight it gets. the off hand's is the
-- character's (Scoring)
local PARTS = {
    MCRIT = {"CRIT", "CritRating", "physical"},
    SCRIT = {"CRIT", "CritRating", "spell"},
    RHIT = {"HIT", "HitRating", "ranged"},
}
Score.PARTS = PARTS

-- "+2 Weapon Damage" on a weapon is more on its own hits
local function damageOf(item)
    local extra = item.stats and item.stats.WEAPONDMG or 0
    local low, high = item.minDamage, item.maxDamage
    if extra ~= 0 and (low or high) then low, high = (low or 0) + extra, (high or 0) + extra end
    return low, high
end

-- Pawn works DPS out from the tooltip's whole damage numbers; GetItemStats' DPS comes from the exact ones
local function pawnDps(item)
    local low, high = damageOf(item)
    if item.speed and item.speed > 0 and (low or high) then return ((low or 0) + (high or 0)) / item.speed / 2 end
    return item.dps
end

local function weapon(stats, prefix, item)
    local low, high = damageOf(item)
    add(stats, prefix .. "Dps", pawnDps(item))
    add(stats, prefix .. "Speed", item.speed)
    add(stats, prefix .. "MinDamage", low)
    add(stats, prefix .. "MaxDamage", high)
end

-- item: {stats, equipLoc, classID, subclassID, speed, dps, minDamage, maxDamage}. weights: the scale's, for the stats
-- that count only in part. nil and the stat when one of its ratings has no known percent
function Score.PawnStats(item, weights)
    local out = {}
    local shares
    for key, amount in pairs(item.stats or {}) do
        if PLAIN[key] then
            add(out, PLAIN[key], amount)
        elseif RATED[key] then
            local per = Score.PER_PERCENT[key]
            if not per then return nil, key end
            for _, name in ipairs(RATED[key]) do add(out, name, amount / per) end
        elseif PERCENT[key] then
            for _, name in ipairs(PERCENT[key]) do add(out, name, amount) end
        elseif PARTS[key] then
            local part = PARTS[key]
            shares = shares or (weights and Score.SharesOf(weights) or Score.Shares())
            add(out, part[2], amount / Score.PER_PERCENT[part[1]] * shares[part[3]])
        end
    end
    local equipLoc = item.equipLoc
    if FLAGS[equipLoc] then out[FLAGS[equipLoc]] = 1 end
    if item.classID == WEAPON_CLASS and WEAPON[item.subclassID] then out[WEAPON[item.subclassID]] = 1 end
    if item.classID == ARMOR_CLASS and ARMOR[item.subclassID] then out[ARMOR[item.subclassID]] = 1 end
    local hand = HANDS[equipLoc]
    -- an off-hand without damage is a frill to Pawn
    if hand and (hand ~= "OffHand" or item.dps) then
        weapon(out, "", item)
        weapon(out, hand, item)
        if hand ~= "Ranged" then weapon(out, "Melee", item) end
    end
    return out
end

-- the part of a weapon's value its damage gives, speed left out: an off-hand weapon deals only some of it
function Score.DamageValue(item, weights, normalization, total)
    local hand = HANDS[item.equipLoc]
    if not hand or hand == "Ranged" or not item.dps then return 0 end
    local low, high = damageOf(item)
    local damage, stats = {dps = pawnDps(item), minDamage = low, maxDamage = high}, {}
    weapon(stats, "", damage)
    weapon(stats, hand, damage)
    weapon(stats, "Melee", damage)
    return Score.Value(stats, weights, normalization, total)
end

-- "+2 Weapon Damage" on armour: that much more on every hit of the weapons worn. weapons: {{equipLoc, speed, share}},
-- share the part of its damage a weapon deals (an off hand's)
function Score.FlatDamageValue(amount, weapons, weights, normalization, total)
    local sum = 0
    for _, worn in ipairs(weapons) do
        local hand = HANDS[worn.equipLoc]
        if hand and worn.speed and worn.speed > 0 then
            local damage, stats = {dps = amount / worn.speed, minDamage = amount, maxDamage = amount}, {}
            weapon(stats, "", damage)
            weapon(stats, hand, damage)
            if hand ~= "Ranged" then weapon(stats, "Melee", damage) end
            sum = sum + (worn.share or 1) * Score.Value(stats, weights, normalization, total)
        end
    end
    return sum
end

function Score.WeightTotal(weights)
    local total = 0
    for _, weight in pairs(weights) do if type(weight) == "number" and weight > 0 then total = total + weight end end
    return total
end

-- normalization: the scale's factor, 0 or nil for none. total: Score.WeightTotal, passed in to work it out once
function Score.Value(stats, weights, normalization, total)
    local sum = 0
    local baseline = weights.SpeedBaseline
    for stat, amount in pairs(stats) do
        local weight = weights[stat]
        if type(weight) == "number" then
            if weight <= UNUSABLE then return 0 end
            if baseline and SPEEDS[stat] then amount = amount - baseline end
            sum = sum + amount * weight
        end
    end
    total = total or Score.WeightTotal(weights)
    if normalization and normalization > 0 and total > 0 then sum = normalization * sum / total end
    return sum
end

local function has(list, key)
    for _, value in ipairs(list) do if value == key then return true end end
    return false
end

-- what an item adds against the creature type, in the areas and at the time picked, in GetItemStats' units (a percent
-- from the tooltip stays as ...PCT). bonuses: info.bonuses, read off its equip lines. areas: a list. nil when nothing
function Score.Bonus(bonuses, creature, areas, time)
    local stats
    for _, bonus in ipairs(bonuses or {}) do
        local counts = bonus.kind == "creature" and creature and has(bonus.keys, creature)
        if bonus.kind == "time" and time then counts = has(bonus.keys, time) end
        -- one line counts once, however many of its areas are picked
        for _, area in ipairs(bonus.kind == "area" and areas or {}) do counts = counts or has(bonus.keys, area) end
        if counts then
            stats = stats or {}
            for key, amount in pairs(bonus.stats) do add(stats, key, amount) end
        end
    end
    return stats
end

-- a bonus for GearQuest's weights, which take ratings: a percent becomes the rating, when it's known
function Score.AsRatings(stats)
    local out = {}
    for key, amount in pairs(stats or {}) do
        local rating = PERCENT_OF[key]
        if rating then
            local per = Score.PER_PERCENT[rating]
            if per then add(out, rating, amount * per) end
        else
            add(out, key, amount)
        end
    end
    return out
end
