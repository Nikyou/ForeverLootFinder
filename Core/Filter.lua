-- pure Lua, no WoW calls
local _, ns = ...
local Classes, Index, StatMap, Restrictions = ns.Classes, ns.Index, ns.StatMap, ns.Restrictions

local Filter = {}
ns.Filter = Filter

Filter.MAX_LEVEL = 60

-- per character (AceDB char)
function Filter.Defaults()
    return {
        slot = "HEAD",
        dungeonSlot = "ALL",
        armor = nil, -- nil follows the class and level, a table once the player picks
        weapons = nil,
        hiddenSlots = {}, -- [slot] = true: cloaks, necks, rings, trinkets out of every tab but By slot
        stats = {}, -- [STAT] = 1 want, -1 exclude
        statMode = "ANY",
        randomRolls = true, -- a random-bonus item passes the stats only with a bonus that fits
        -- rare, trash, shared and probable are parts of dungeon, worldRare (rares out in the world) of npcDrop
        sources = {
            dungeon = true,
            rare = true,
            trash = true,
            shared = true,
            quest = true,
            probable = false,
            zoneQuest = true,
            craft = true,
            raid = true, -- raids and world bosses
            reputation = true,
            pvp = true,
            event = true,
            world = true,
            container = true,
            vendor = true,
            npcDrop = true,
            worldRare = true,
        },
        hideCompleted = true, -- unless the item is owned
        craftOwnBoP = true, -- BoP crafts only from this character's professions
        craftOwnSkill = true, -- and only up to its skill and specialisation in them
        craftBoE = true, -- BoE (and unbound) crafts, any profession's
        craftOwnBoE = false, -- those only from this character's professions
        craftOwnBoESkill = true, -- and up to its skill and specialisation
        craftKnown = false, -- only recipes the character has learned, and other professions' BoE
        craftUnlearnedBoP = false, -- and its professions' recipes it can learn now from patterns that bind
        craftUnlearnedBoE = false, -- from patterns that can be traded
        craftUnlearnedTrainer = false, -- from trainers
        craftKnownOtherBoE = false, -- not other professions' BoE
        ownSkill = true, -- "Requires Engineering" only when the character has it
        ownSkillRank = true, -- and "Requires Engineering (225)" only at 225
        pvpOwnRank = false, -- PvP rewards only up to the character's rank
        repOwnStanding = false, -- reputation rewards only up to its standing
        pvpOwnStanding = false, -- battleground rewards only up to the battleground faction's standing
        hideCosmetic = true,
        faction = true,
        maxLevel = {on = true, mode = "relative", fixed = 60, plus = 5},
        dungeonLevel = {on = false, min = 1, max = 60},
        bind = "ANY",
        speed = {on = false, min = 1.0, max = 4.0},
        setsOnly = false,
        special = false,
        minQuality = 2,
        -- FDJ's or AtlasLoot's drop chances
        chance = {on = false, min = 5, keepUnknown = true},
        -- max is in gold. items with no price stay
        price = {only = false, maxOn = false, max = 50},
        dungeons = nil, -- nil is all
        raids = nil,
        search = "",
        hideOwned = false,
        pawnUpgradesOnly = false,
        pawnUpgradesSame = false,
    }
end

-- what Reset leaves alone, and the clear button doesn't look at
Filter.KEPT_ON_RESET = {slot = true, dungeonSlot = true, search = true}

-- nil is the default everywhere. an empty default is a set (stats, hidden slots), anything in it is a change; otherwise
-- only the default's own keys count, so a switch an older version left behind changes nothing
local function sameAsDefault(value, default)
    if value == nil then return true end
    if type(value) ~= "table" or type(default) ~= "table" then return value == default end
    if next(default) == nil then return next(value) == nil end
    for key, inner in pairs(default) do if not sameAsDefault(value[key], inner) then return false end end
    return true
end

local function sameSet(set, preset)
    for key, value in pairs(set) do if (value and true or false) ~= (preset[key] == true) then return false end end
    for key in pairs(preset) do if not set[key] then return false end end
    return true
end

-- armor and weapons ticked back to the class's own picks count as untouched
function Filter.IsDefault(state, class, level)
    for key, default in pairs(Filter.Defaults()) do
        if not Filter.KEPT_ON_RESET[key] and not sameAsDefault(state[key], default) then return false end
    end
    if state.dungeons or state.raids then return false end
    if state.armor and not sameSet(state.armor, Classes.ArmorPreselect(class, level)) then return false end
    if state.weapons and not sameSet(state.weapons, Classes.WeaponPreselect(class)) then return false end
    return true
end

local ARMOR_SLOTS = {
    HEAD = true,
    SHOULDER = true,
    CHEST = true,
    WRIST = true,
    HANDS = true,
    WAIST = true,
    LEGS = true,
    FEET = true,
}
local WEAPON_SLOTS = {ONEHAND = true, MAINHAND = true, TWOHAND = true, RANGED = true}

function Filter.IsWeapon(info)
    if WEAPON_SLOTS[info.slot] then return true end
    return info.slot == "OFFHAND" and info.itemType ~= nil and info.itemType ~= "SHIELD" and info.itemType ~= "HELD"
end

-- Forever's race masks go past 32 bits, too wide for bit ops
function Filter.HasBit(mask, bit) return math.floor(mask / bit) % 2 == 1 end

function Filter.MasksOverlap(a, b)
    local bit = 1
    while bit <= a and bit <= b do
        if Filter.HasBit(a, bit) and Filter.HasBit(b, bit) then return true end
        bit = bit * 2
    end
    return false
end

-- fallback for QuestieDB's Enum.factionRaceMasks: classic races plus each side's Skyborne (bits 32 and 33)
Filter.FACTION_RACES = {Alliance = 1 + 4 + 8 + 64 + 2 ^ 32, Horde = 2 + 16 + 32 + 128 + 2 ^ 33}

function Filter.CharacterContext(character)
    local ctx = {class = character.class, faction = character.faction, classBit = character.classBit, raceBit = character.raceBit}
    local races = character.factionRaces or Filter.FACTION_RACES[character.faction or ""]
    if races and ctx.raceBit and not Filter.HasBit(races, ctx.raceBit) then races = races + ctx.raceBit end
    ctx.factionRaces = races
    return ctx
end

-- "class" and "race" are final, "faction" is up to the faction filter. class quests often have one copy per race.
-- classOnly: a class, or a list of them (Quel'Serrar's quest is for warriors and paladins)
function Filter.SourceBlock(source, ctx)
    local only = source.classOnly
    if type(only) == "table" then
        local allowed = false
        for _, class in ipairs(only) do allowed = allowed or class == ctx.class end
        if not allowed then return "class" end
    elseif only and only ~= ctx.class then
        return "class"
    end
    local mask = source.classMask
    if mask and mask > 0 and ctx.classBit and not Filter.HasBit(mask, ctx.classBit) then return "class" end
    mask = source.raceMask
    if mask and mask > 0 and ctx.raceBit and not Filter.HasBit(mask, ctx.raceBit) then
        if ctx.factionRaces and Filter.MasksOverlap(mask, ctx.factionRaces) then return "race" end
        return "faction"
    end
    if source.faction and ctx.faction and source.faction ~= ctx.faction then return "faction" end
    return nil
end

-- returns the list itself when all pass
function Filter.Doable(sources, ctx, hideFaction)
    local out
    for i, source in ipairs(sources) do
        local block = Filter.SourceBlock(source, ctx)
        local ok = block == nil or (block == "faction" and not hideFaction)
        if ok then
            if out then out[#out + 1] = source end
        elseif not out then
            out = {}
            for j = 1, i - 1 do out[j] = sources[j] end
        end
    end
    return out or sources
end

function Filter.MaxLevel(state, level)
    local limit = state.maxLevel
    if not limit or not limit.on then return nil end
    if limit.mode == "fixed" then return limit.fixed end
    return math.min(Filter.MAX_LEVEL, (level or 1) + (limit.plus or 0))
end

local function statLists(stats)
    local wanted, excluded = {}, {}
    for key, mode in pairs(stats or {}) do
        if mode == 1 then
            wanted[#wanted + 1] = key
        elseif mode == -1 then
            excluded[#excluded + 1] = key
        end
    end
    return wanted, excluded
end

-- one context per list pass, it caches what it works out
function Filter.Context(state, character, opts)
    opts = opts or {}
    local ctx = Filter.CharacterContext(character)
    ctx.race = character.race
    ctx.level = character.level or 1
    ctx.classNames = Restrictions.NameSet(character.classNames or {})
    ctx.raceNames = Restrictions.NameSet(character.raceNames or {})
    ctx.showUnknown = opts.showUnknown ~= false
    ctx.showMissing = opts.showMissing == true
    ctx.randomPass = opts.randomPass ~= false
    ctx.owned = opts.owned or {}
    ctx.hidden = opts.hidden or {}
    ctx.dungeonByKey = opts.dungeonByKey or {}
    ctx.pawnUpgrade = opts.pawnUpgrade
    ctx.pawnUpgradePeek = opts.pawnUpgradePeek
    ctx.auctionPrice = opts.auctionPrice
    ctx.rollsOf = opts.rollsOf
    ctx.rollCatalogue = opts.rollCatalogue
    ctx.completed = opts.completed
    ctx.professions = character.professions
    ctx.specs = character.specs
    ctx.recipes = character.recipes
    ctx.recipeLevel = opts.recipeLevel
    ctx.recipeBind = opts.recipeBind
    ctx.recipeItem = opts.recipeItem
    ctx.pvpRank = character.pvpRank
    ctx.standings = character.standings
    ctx.armor = state.armor or Classes.ArmorPreselect(ctx.class, ctx.level)
    ctx.weapons = state.weapons or Classes.WeaponPreselect(ctx.class)
    ctx.maxLevel = Filter.MaxLevel(state, ctx.level)
    ctx.search = state.search and ns.Util.Lower(state.search):gsub("^%s+", ""):gsub("%s+$", "") or ""
    ctx.stats, ctx.statMode, ctx.randomRolls = state.stats, state.statMode, state.randomRolls ~= false
    ctx.wanted, ctx.excluded = statLists(state.stats)
    return ctx
end

-- not a filter, the player can't switch it off
function Filter.ForOtherClass(record, info, ctx)
    local itemType = info.itemType
    local relicClass = itemType and Classes.RELIC_CLASS[itemType]
    if relicClass and relicClass ~= ctx.class then return "relic" end
    if itemType and Index.ARMOR_KINDS[itemType] and info.slot ~= "BACK" and not Classes.CanEverWear(ctx.class, itemType) then
        return "armor type"
    end
    if itemType and not Index.ARMOR_KINDS[itemType] and not Classes.CanEverUse(ctx.class, itemType) then return "weapon type" end
    if info.classes and Restrictions.ExcludesName(info.classes, ctx.classNames) then return "class list" end
    local otherClass = 0
    for _, source in ipairs(record.sources) do
        if Index.IsQuest(source) and Filter.SourceBlock(source, ctx) == "class" then otherClass = otherClass + 1 end
    end
    if otherClass > 0 and otherClass == #record.sources then return "class quest" end
    return nil
end

function Filter.ForOtherRace(info, ctx)
    if info.races and Restrictions.ExcludesName(info.races, ctx.raceNames) then return "race list" end
    return nil
end

-- reputation, event and vendor gear often has no required level: item level minus this is close enough
local NO_LEVEL_KINDS = {reputation = true, pvp = true, event = true, world = true, vendor = true, container = true}
Filter.ILVL_MARGIN = 5

-- a vendor that also gives the item for a quest sells it from the quest's level when that's higher (Mokvar's Tier 0.5
-- gloves: item level 55, Just Compensation needs 58)
function Filter.EstimatedLevel(source, info, record)
    -- also a quest reward: Index gave it the quest's level
    if source.reqLevel then return nil end
    if not (NO_LEVEL_KINDS[source.kind] and info and info.loaded) then return nil end
    if (info.minLevel or 1) > 1 or type(info.ilvl) ~= "number" then return nil end
    local level = math.min(Filter.MAX_LEVEL, info.ilvl - Filter.ILVL_MARGIN)
    if level <= 1 then return nil end
    local quest
    for _, other in ipairs(record and record.sources or {}) do
        if Index.IsQuest(other) and other.reqLevel and (not quest or other.reqLevel < quest) then quest = other.reqLevel end
    end
    if quest and quest > level then level = quest end
    return level
end

local function dungeonFits(dungeon, range)
    if not dungeon or not dungeon.levelMin then return true end
    return dungeon.levelMin <= range.max and (dungeon.levelMax or dungeon.levelMin) >= range.min
end

-- rank: the character's, nil when not learned. needed: nil or false when any rank will do
function Filter.SkillEnough(rank, needed)
    if not rank then return false end
    return not (type(needed) == "number" and type(rank) == "number" and rank < needed)
end

-- withSkill: its skill and specialisation too. passes with no specialisations saved yet, or none known for the recipe
function Filter.CanCraft(ctx, source, withSkill)
    local rank = ctx.professions and ctx.professions[source.profession]
    if not rank then return false end
    if not withSkill then return true end
    if not Filter.SkillEnough(rank, source.skill) then return false end
    return not (source.spec and ctx.specs and not ctx.specs[source.spec])
end

-- a recipe of its profession it hasn't learned: its skill, specialisation and the recipe item's level
function Filter.CanLearn(ctx, source)
    if not Filter.CanCraft(ctx, source, true) then return false end
    local level = source.recipe and ctx.recipeLevel and ctx.recipeLevel(source.recipe)
    return not (level and ctx.level and level > ctx.level)
end

-- a craft line of one of the character's professions whose recipe it hasn't learned
function Filter.Unlearned(source, ctx)
    return source.kind == "craft" and ctx.recipes ~= nil and ctx.professions ~= nil and source.spell ~= nil
             and ctx.professions[source.profession] ~= nil and not ctx.recipes[source.spell]
end

-- a craft line whose recipe the character has learned
function Filter.Learned(source, ctx)
    return source.kind == "craft" and ctx.recipes ~= nil and source.spell ~= nil and ctx.recipes[source.spell] ~= nil
end

-- whether the craft switches hide a craft line when its item is BoP, and when it's BoE or unbound; third: it waits
-- for the pattern's data. "Only what I can craft" needs the character's learned recipes and replaces the other
-- switches. its unlearned boxes go by the pattern's own binding, a recipe with no pattern is a trainer's
function Filter.CraftHidden(source, state, ctx)
    local professions = ctx.professions
    if state.craftKnown and ctx.recipes and professions then
        if not professions[source.profession] then return true, state.craftKnownOtherBoE == true end
        if source.spell and ctx.recipes[source.spell] then return false, false end
        local bop, traded, trainer = state.craftUnlearnedBoP == true, state.craftUnlearnedBoE == true,
                                     state.craftUnlearnedTrainer == true
        if not (bop or traded or trainer) or not (source.spell and Filter.CanLearn(ctx, source)) then return true, true end
        local recipe = source.recipe or ctx.recipeItem and ctx.recipeItem(source.spell)
        if not recipe then return not trainer, not trainer end
        if bop and traded then return false, false end
        if not (bop or traded) then return true, true end
        local bind = ctx.recipeBind and ctx.recipeBind(recipe)
        if ctx.recipeBind and not bind then return false, false, true end
        local hidden = not (bind == "BOP" and bop or bind ~= "BOP" and traded)
        return hidden, hidden
    end
    local bop = professions ~= nil and state.craftOwnBoP ~= false
                  and not Filter.CanCraft(ctx, source, state.craftOwnSkill ~= false)
    local boe = state.craftBoE == false
                  or (professions ~= nil and state.craftOwnBoE == true
                    and not Filter.CanCraft(ctx, source, state.craftOwnBoESkill ~= false))
    return bop, boe
end

-- standings: the character's, see readStandings. a faction it has never met is below any standing
function Filter.HasStanding(standings, factionID, name, needed)
    if not (standings and needed) then return true end
    local have = (factionID and standings.byID[factionID]) or (name and standings.byName[name])
    if have then return have >= needed end
    return not standings.complete
end

-- raids have their own switch instead of "dungeon drops", the parts (rares, trash, shared) count for both
local function kindOn(kind, kinds, raid)
    -- a combined item follows its dungeon's drops
    if kind == "combine" then kind = "boss" end
    -- a raid token with no boss yet
    if kind == "token" then return kinds.raid ~= false end
    if Index.DROP_KINDS[kind] then
        if raid then
            if kinds.raid == false then return false end
        elseif kinds.dungeon == false then
            return false
        end
        return kind == "boss" or kinds[kind] == true
    end
    return kinds[kind] ~= false
end

-- an item that needs a PvP rank or a reputation is a PvP or reputation reward, whoever sells or gives it: without
-- FDJ's or AtlasLoot's lists the item's own tooltip says so. a battleground's faction makes it PvP
local BY_ITEM = {vendor = true, npcDrop = true, quest = true, zoneQuest = true, container = true}
function Filter.KindOf(source, info)
    local kind = source.kind
    if info and BY_ITEM[kind] then
        if info.pvpRank or info.pvpFaction then return "pvp" end
        if info.reqReputation then return "reputation" end
    end
    return kind
end

-- second result: a crafted item's binding hasn't loaded yet, so craftOwnBoP can't decide.
-- returns record.sources itself when all pass, callers only read it
function Filter.Sources(record, state, ctx, info)
    local out
    local kinds = state.sources or {}
    local unknown = false
    local all = record.sources
    for i, source in ipairs(all) do
        local placeKey = source.dungeon or source.tiedTo
        local place = placeKey and ctx.dungeonByKey[placeKey]
        local kind = Filter.KindOf(source, info)
        local ok = kindOn(kind, kinds, place and place.raid)
        if ok and kind == "npcDrop" and source.rare and kinds.worldRare == false then ok = false end
        local block = ok and Filter.SourceBlock(source, ctx)
        if block and (block ~= "faction" or state.faction) then ok = false end
        if ok and placeKey then
            if place and place.raid and kinds.raid == false then ok = false end
            local picked = state.dungeons
            if place and place.raid then picked = state.raids end
            if ok and picked and not picked[placeKey] then ok = false end
            if ok and state.dungeonLevel and state.dungeonLevel.on and not dungeonFits(place, state.dungeonLevel) then
                ok = false
            end
            -- loot from high dungeons often has no required level
            if ok and ctx.maxLevel and place and place.levelMin and place.levelMin > ctx.maxLevel then ok = false end
        end
        local chance = state.chance
        if ok and chance and chance.on and Index.DROP_KINDS[source.kind] then
            if source.chance then
                if source.chance < (chance.min or 0) - 0.0001 then ok = false end
            elseif chance.keepUnknown == false then
                ok = false
            end
        end
        if ok and ctx.maxLevel and (source.kind == "npcDrop" or source.kind == "world") and source.levelMin and source.levelMin
          > ctx.maxLevel then ok = false end
        if ok and ctx.maxLevel and source.reqLevel and source.reqLevel > ctx.maxLevel then ok = false end
        if ok and ctx.maxLevel then
            local estimate = Filter.EstimatedLevel(source, info, record)
            if estimate and estimate > ctx.maxLevel then ok = false end
        end
        if ok and state.hideCompleted ~= false and source.questID and ctx.completed and ctx.completed(source.questID)
          and not (record.id and ctx.owned[record.id]) then ok = false end
        if ok and state.hideCompleted ~= false and source.viaQuests and ctx.completed and not (record.id and ctx.owned[record.id]) then
            local allDone = true
            for _, questID in ipairs(source.viaQuests) do if not ctx.completed(questID) then allDone = false end end
            if allDone then ok = false end
        end
        -- the standing on a reputation or battleground list: what the quartermaster sells at. each under its own switch
        local ownStanding = state.repOwnStanding and kinds.reputation ~= false
        if source.kind == "pvp" then ownStanding = state.pvpOwnStanding and kinds.pvp ~= false end
        local standing = ok and ownStanding and source.standing
        if standing and (source.factionID or source.factionName)
          and not Filter.HasStanding(ctx.standings, source.factionID, source.factionName, standing) then ok = false end
        -- FDJ's rank on an Honor reward: a Premier epic's rank is its seal's, not on the item's tooltip
        if ok and state.pvpOwnRank and kinds.pvp ~= false and source.pvpRank and ctx.pvpRank and ctx.pvpRank < source.pvpRank then
            ok = false
        end
        if ok and source.kind == "craft" and info then
            local bopHidden, boeHidden, waits = Filter.CraftHidden(source, state, ctx)
            if waits then
                unknown = true
            elseif bopHidden == boeHidden then
                if bopHidden then ok = false end
            elseif not info.loaded then
                unknown = true
            elseif info.bind == "BOP" then
                ok = not bopHidden
            else
                ok = not boeHidden
            end
        end
        if ok then
            if out then out[#out + 1] = source end
        elseif not out then
            -- everything before this one passed
            out = {}
            for j = 1, i - 1 do out[j] = all[j] end
        end
    end
    return out or all, unknown
end

local function fits(stats, wanted, excluded, mode)
    for _, key in ipairs(excluded) do if (StatMap.Value(stats, key) or 0) > 0 then return false end end
    if #wanted == 0 then return true end
    local hits = 0
    for _, key in ipairs(wanted) do if (StatMap.Value(stats, key) or 0) > 0 then hits = hits + 1 end end
    if mode == "ALL" then return hits == #wanted end
    return hits > 0
end

local function withRoll(base, roll)
    local stats = {}
    for key, value in pairs(base) do stats[key] = value end
    for key, value in pairs(roll.stats) do stats[key] = (stats[key] or 0) + value end
    return stats
end

-- a random-bonus item's possible bonuses: its own when they're known, else every bonus known, which rules out the
-- stats no bonus gives together. nil without the lists or with the box off. second result: its own
local function rollsFor(record, ctx)
    if not (ctx.randomRolls and ctx.rollCatalogue) then return nil end
    local own = ctx.rollsOf and record.id and ctx.rollsOf(record.id)
    if own then return own, true end
    return ctx.rollCatalogue(), false
end

-- the bonuses with which it passes the stat filters, all of them with none set. nil when its bonuses aren't known
function Filter.FittingRolls(record, info, state, ctx)
    local rolls, own = rollsFor(record, ctx)
    if not rolls then return nil end
    local wanted, excluded = statLists(state.stats)
    if #wanted == 0 and #excluded == 0 then return own and rolls or nil, own end
    local list = {}
    for _, roll in ipairs(rolls) do
        if fits(withRoll(info.stats or {}, roll), wanted, excluded, state.statMode) then list[#list + 1] = roll end
    end
    return list, own
end

local function statsPass(record, info, state, ctx)
    local wanted, excluded = ctx.wanted, ctx.excluded
    if not wanted or ctx.stats ~= state.stats then wanted, excluded = statLists(state.stats) end
    if #wanted == 0 and #excluded == 0 then return "pass" end
    if record.randomBonus then
        local rolls = rollsFor(record, ctx)
        if rolls then
            if not info.stats then return "unknown" end
            for _, roll in ipairs(rolls) do
                if fits(withRoll(info.stats, roll), wanted, excluded, state.statMode) then return "pass" end
            end
            return "fail"
        end
        if ctx.randomPass then return "pass" end
    end
    if not info.stats then return "unknown" end
    return fits(info.stats, wanted, excluded, state.statMode) and "pass" or "fail"
end

-- "pass", "unknown" (greyed), "missing" (would pass, the server doesn't know it) or "fail"
function Filter.Evaluate(record, info, state, ctx, ignoreSlot, skipUpgrade)
    if not info.slot then return "fail", nil, "not equippable" end
    if not ignoreSlot and ctx.slot and info.slot ~= ctx.slot then return "fail", nil, "slot" end
    if ctx.hidden[record.key] then return "fail", nil, "hidden" end
    -- By slot (ignoreSlot) and a slot picked in a card tab always show them
    if not ignoreSlot and not ctx.slot and state.hiddenSlots and state.hiddenSlots[info.slot] then
        return "fail", nil, "slot kind"
    end
    if info.missing and not ctx.showMissing then return "fail", nil, "missing" end
    local other = Filter.ForOtherClass(record, info, ctx)
    if other then return "fail", nil, "class: " .. other end
    other = Filter.ForOtherRace(info, ctx)
    if other then return "fail", nil, "race: " .. other end
    local unknown = false
    if record.id and record.id > 0 and not info.tooltipLoaded then unknown = true end

    -- cheap checks before the sources, which may build a list
    local itemType = info.itemType
    if itemType and Index.ARMOR_KINDS[itemType] and ARMOR_SLOTS[info.slot] then
        if not ctx.armor[itemType] then return "fail", nil, "armor" end
    elseif itemType and not Index.ARMOR_KINDS[itemType] then
        if not ctx.weapons[itemType] then return "fail", nil, "weapon" end
    end

    -- not known till it loads: unknown, not a fail, or a row hidden for it would never be asked for
    local quality = info.quality or record.quality
    if quality == nil and record.id and record.id > 0 and not info.loaded then
        unknown = true
    elseif (quality or 0) < (state.minQuality or 0) then
        return "fail", nil, "quality"
    end

    if ctx.maxLevel then
        if info.minLevel == nil then
            unknown = true
        elseif info.minLevel > ctx.maxLevel then
            return "fail", nil, "level"
        end
    end

    local sources, sourceUnknown = Filter.Sources(record, state, ctx, info)
    if #sources == 0 then return "fail", nil, "source" end
    if sourceUnknown then unknown = true end

    if state.bind == "BOP" or state.bind == "BOE" then
        if info.bind == nil and not info.loaded and not info.tooltipLoaded then
            unknown = true
        elseif info.bind ~= state.bind then
            return "fail", nil, "bind"
        end
    end

    if state.speed and state.speed.on and Filter.IsWeapon(info) then
        if not info.speed then
            unknown = true
        elseif info.speed < state.speed.min - 0.001 or info.speed > state.speed.max + 0.001 then
            return "fail", nil, "speed"
        end
    end

    if state.hideCosmetic ~= false and info.cosmetic then return "fail", nil, "cosmetic" end

    -- engineering goggles and such, whatever the binding
    local skill = info.reqSkill
    if state.ownSkill ~= false and skill and ctx.professions then
        local rank = ctx.professions[skill.id]
        if not rank then return "fail", nil, "profession" end
        if state.ownSkillRank ~= false and not Filter.SkillEnough(rank, skill.rank) then return "fail", nil, "skill" end
    end
    -- "Requires Gnomish Engineer"
    if state.ownSkill ~= false and state.ownSkillRank ~= false and info.reqSpec and ctx.specs and not ctx.specs[info.reqSpec] then
        return "fail", nil, "skill"
    end

    local kinds = state.sources or {}
    if state.pvpOwnRank and kinds.pvp ~= false and info.pvpRank and ctx.pvpRank and ctx.pvpRank < info.pvpRank then
        return "fail", nil, "pvp rank"
    end
    local ownStanding = state.repOwnStanding and kinds.reputation ~= false
    if info.pvpFaction then ownStanding = state.pvpOwnStanding and kinds.pvp ~= false end
    if ownStanding and info.reqReputation and not Filter.HasStanding(ctx.standings, nil, info.reqReputation, info.reqStanding) then
        return "fail", nil, "standing"
    end

    if state.setsOnly then
        if not info.setID and not info.setName then
            if info.loaded and info.tooltipLoaded or info.notInGame then return "fail", nil, "set" end
            unknown = true
        end
    end

    if state.special then
        if not info.tooltipLoaded then
            unknown = true
        elseif not (info.hasUse or info.hasProc) then
            return "fail", nil, "special"
        end
    end

    local stats = statsPass(record, info, state, ctx)
    if stats == "fail" then return "fail", nil, "stats" end
    if stats == "unknown" then unknown = true end

    local search = ctx.search
    if search ~= "" then
        local name = ns.Util.Lower(info.name or record.name or "")
        if not name:find(search, 1, true) and not ns.Util.Lower(record.name or ""):find(search, 1, true) then
            return "fail", nil, "search"
        end
    end

    if state.hideOwned and record.id and ctx.owned[record.id] then return "fail", nil, "owned" end

    if state.pawnUpgradesOnly and ctx.pawnUpgrade and not skipUpgrade then
        local upgrade = ctx.pawnUpgrade(record, info)
        if upgrade == nil then
            unknown = true
        elseif not Filter.UpgradePasses(upgrade, state) then
            return "fail", nil, "upgrade"
        end
    end

    local price = state.price
    if ctx.auctionPrice and price and (price.only or price.maxOn) then
        local value = info.bind ~= "BOP" and ctx.auctionPrice(record, info) or nil
        if value == nil then
            if price.only and info.bind == nil and not info.loaded then
                unknown = true
            elseif price.only then
                return "fail", nil, "price"
            end
        elseif price.maxOn and value > (price.max or 0) * 10000 then
            return "fail", nil, "price"
        end
    end

    if info.missing then return "missing", sources end
    return unknown and "unknown" or "pass", sources
end

function Filter.Shows(status, ctx)
    return status == "pass" or (status == "unknown" and ctx.showUnknown) or (status == "missing" and ctx.showMissing)
end

function Filter.CountBySlot(records, infoOf, state, ctx)
    local counts = {}
    for _, record in ipairs(records) do
        local info = infoOf(record)
        if info.slot then
            local status = Filter.Evaluate(record, info, state, ctx, true)
            if Filter.Shows(status, ctx) then counts[info.slot] = (counts[info.slot] or 0) + 1 end
        end
    end
    return counts
end

-- any score above what's worn, Pawn's half a percent or not. the same score only with its box
function Filter.UpgradePasses(upgrade, state) return upgrade > 0 or upgrade == 0 and state.pawnUpgradesSame == true end

-- rows of one slot and the rail's counts in one pass. third result: the other slots whose count is a guess, or
-- false. their items load when the slot is shown, and "Pawn upgrades only" uses the values Pawn already has
function Filter.RunWithCounts(records, infoOf, state, ctx, slot)
    local rows, counts, approximate = {}, {}, false
    local peek = slot ~= nil and state.pawnUpgradesOnly and ctx.pawnUpgrade ~= nil
    local function rough(itemSlot)
        approximate = approximate or {}
        approximate[itemSlot] = true
    end
    for _, record in ipairs(records) do
        local info = infoOf(record)
        local itemSlot = info.slot
        if itemSlot then
            local elsewhere = slot ~= nil and itemSlot ~= slot
            local other = peek and elsewhere
            local status, sources = Filter.Evaluate(record, info, state, ctx, true, other)
            local shows = Filter.Shows(status, ctx)
            -- an item with no ID never loads, it isn't a guess
            local loadable = record.id and record.id > 0
            if elsewhere and status == "unknown" and loadable then rough(itemSlot) end
            if shows and other then
                local upgrade = ctx.pawnUpgradePeek and ctx.pawnUpgradePeek(record, info)
                if upgrade == nil then
                    if loadable then rough(itemSlot) end
                elseif not Filter.UpgradePasses(upgrade, state) then
                    shows = false
                end
            end
            if shows then
                counts[itemSlot] = (counts[itemSlot] or 0) + 1
                if slot == nil or itemSlot == slot then
                    rows[#rows + 1] = {record = record, info = info, status = status, sources = sources}
                end
            end
        end
    end
    return rows, counts, approximate
end

function Filter.Run(records, infoOf, state, ctx)
    local rows = {}
    for _, record in ipairs(records) do
        local info = infoOf(record)
        local status, sources = Filter.Evaluate(record, info, state, ctx)
        if Filter.Shows(status, ctx) then
            rows[#rows + 1] = {record = record, info = info, status = status, sources = sources}
        end
    end
    return rows
end
