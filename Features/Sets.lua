local _, ns = ...

local Sets = {}
ns.Sets = Sets

local L = ns.L
local SCHOOLS = {"SPELLDMG", "ARCANEDMG", "FIREDMG", "FROSTDMG", "HOLYDMG", "NATUREDMG", "SHADOWDMG"}

-- Forever's Tier 0.5 comes in a version per role under one set, told apart by what every piece of a version has
-- (the game's stats of all 112 role pieces, /flf dump sets 2026-12-06): Defense the tank's, healing above damage the
-- healer's (a damage-and-healing line is both), Strength, Agility or attack power melee's even beside spell power
-- (Enhancement and Retribution have both), spell damage alone the caster's
local function roleOf(info)
    local stats = info.stats
    if type(stats) ~= "table" then return nil end
    if (stats.DEFENSE or 0) > 0 then return "TANK" end
    local damage = 0
    for _, key in ipairs(SCHOOLS) do damage = math.max(damage, stats[key] or 0) end
    if (stats.HEAL or 0) > damage then return "HEALER" end
    if (stats.STR or 0) > 0 or (stats.AGI or 0) > 0 or (stats.AP or 0) > 0 then return "MELEE" end
    if damage > 0 then return "CASTER" end
    return "MELEE"
end
Sets.RoleOf = roleOf

-- each class's roles: its talent trees (TalentTab IDs) and a spell whose icon stands in when the game gives none.
-- druids' two Feral versions are told apart by the form and a role icon
local SPECS = {
    WARRIOR = {MELEE = {{161, 164}, 12294}, TANK = {{163}, 71}},
    PALADIN = {HEALER = {{382}, 635}, TANK = {{383}, 25780}, MELEE = {{381}, 7294}},
    PRIEST = {HEALER = {{202}, 2060}, CASTER = {{203}, 15473}},
    SHAMAN = {CASTER = {{261}, 403}, MELEE = {{263}, 17364}, HEALER = {{262}, 331}},
    DRUID = {
        CASTER = {{283}, 24858},
        HEALER = {{282}, 5185},
        MELEE = {{281}, 768, hybrid = "roleicon-tiny-dps"},
        TANK = {{281}, 5487, hybrid = "roleicon-tiny-tank"},
    },
}
local CLIENT_LOCALE = {enGB = "enUS"}

-- a talent tree's name and icon from the game where it knows the tree (C_SpecializationInfo, by its tab, the same ID
-- back); Forever 1.60.1 answers with the class itself (1489 "Shaman"), so Data/Specs.lua's name in the client's
-- language
local function tree(id)
    local data = ns.TALENT_TREES and ns.TALENT_TREES[id]
    if not data then return nil end
    local info = rawget(_G, "C_SpecializationInfo")
    local get = type(info) == "table" and info.GetSpecializationInfo
    if get and data.tab then
        local found, name, _, icon = ns.Util.SafeCall(get, data.tab)
        if found == id and type(name) == "string" and name ~= "" and not ns.Util.IsSecret(name) then
            return name, not ns.Util.IsSecret(icon) and icon or nil
        end
    end
    local locale = GetLocale()
    return data[CLIENT_LOCALE[locale] or locale] or data.enUS, nil
end
local ROLE_NAMES = {TANK = L["Tank"], HEALER = L["Healer"], CASTER = L["Caster"], MELEE = L["Melee"]}

-- name and icon of a role for the logged-in character's class, and the game's role icon (an atlas) where one tree has
-- two roles; the plain role word for a class with one version
function Sets.RoleLabel(role)
    local spec = SPECS[select(2, UnitClass("player")) or ""]
    spec = spec and spec[role]
    if not spec then return ROLE_NAMES[role], nil end
    local names, icon = {}, nil
    for _, id in ipairs(spec[1]) do
        local name, treeIcon = tree(id)
        names[#names + 1] = name
        icon = icon or treeIcon
    end
    if #names < #spec[1] then return ROLE_NAMES[role], nil end
    if not icon and C_Spell and C_Spell.GetSpellTexture then
        icon = ns.Util.SafeCall(C_Spell.GetSpellTexture, spec[2])
        if ns.Util.IsSecret(icon) then icon = nil end
    end
    local name = table.concat(names, " / ")
    local form = spec.hybrid and ns.Crafts.SpellName(spec[2])
    if form then name = format("%s (%s)", name, form) end
    return name, icon, spec.hybrid
end

-- [set] = true when it comes in versions: an armour slot twice, more than one role. set by Group. not by the
-- tooltip's "(0/8)": its count isn't the set's size on Forever
local split = {}
local SINGLE = {
    HEAD = true,
    NECK = true,
    SHOULDER = true,
    BACK = true,
    CHEST = true,
    WRIST = true,
    HANDS = true,
    WAIST = true,
    LEGS = true,
    FEET = true,
}

-- an armour slot more than once: the set comes in versions
function Sets.Versions(infos)
    local seen = {}
    for _, info in ipairs(infos) do
        if SINGLE[info.slot] then
            if seen[info.slot] then return true end
            seen[info.slot] = true
        end
    end
    return false
end

-- Forever's client has no piece list for a set, only the setID and the "Name (0/8)" tooltip line
local function baseKey(info)
    if info.setID then return info.setID end
    if info.setName then return "name:" .. info.setName end
    return nil
end

local cached
function Sets.KeyOf(info)
    local base = baseKey(info)
    if not base then return nil end
    if not cached then Sets.All() end
    local role = split[base] and roleOf(info)
    return role and (base .. "|" .. role) or base
end

-- the listed pieces of each set, by base key, and the keys in first-seen order
function Sets.ByBase(records, infoOf)
    local byBase, order = {}, {}
    for _, record in ipairs(records) do
        local info = infoOf(record)
        local base = info.slot and baseKey(info)
        if base then
            if not byBase[base] then
                byBase[base] = {}
                order[#order + 1] = base
            end
            table.insert(byBase[base], {record = record, info = info})
        end
    end
    return byBase, order
end

-- sizeOf(set, item IDs): the set's size from another addon, else nil
function Sets.Group(records, infoOf, sizeOf)
    local byBase, order = Sets.ByBase(records, infoOf)
    local sets = {}
    for _, base in ipairs(order) do
        local pieces, roles, count, infos = byBase[base], {}, 0, {}
        for i, piece in ipairs(pieces) do infos[i] = piece.info end
        for _, piece in ipairs(pieces) do
            local role = roleOf(piece.info)
            if role and not roles[role] then
                roles[role] = true
                count = count + 1
            end
        end
        split[base] = count > 1 and Sets.Versions(infos) or nil
        local size
        if sizeOf and not split[base] and type(base) == "number" then
            local ids = {}
            for i, piece in ipairs(pieces) do ids[i] = piece.record.id end
            size = sizeOf(base, ids)
        end
        for _, piece in ipairs(pieces) do
            local info, role = piece.info, split[base] and roleOf(piece.info) or nil
            local key = role and (base .. "|" .. role) or base
            local set = sets[key]
            if not set then
                set = {key = key, pieces = {}, role = role}
                sets[key] = set
            end
            set.name = set.name or info.setName
            -- the tooltip's "(0/y)" counts the pieces the client has loaded so far, a piece read early gives too
            -- few: the largest any piece gives, and never fewer than the pieces listed
            if info.setTotal and info.setTotal > (set.total or 0) then set.total = info.setTotal end
            if size and size > (set.total or 0) then set.total = size end
            if not set.bonuses and info.setBonuses and #info.setBonuses > 0 then set.bonuses = info.setBonuses end
            set.pieces[#set.pieces + 1] = piece.record
            if set.total and #set.pieces > set.total then set.total = #set.pieces end
        end
    end
    return sets
end

function Sets.Name(set)
    local name = set.name
    if not name and type(set.key) == "number" and C_Item and C_Item.GetItemSetInfo then
        local found = ns.Util.SafeCall(C_Item.GetItemSetInfo, set.key)
        if type(found) == "string" and not ns.Util.IsSecret(found) then name = found end
    end
    if not name then return "?" end
    if set.role then return format("%s (%s)", name, (Sets.RoleLabel(set.role))) end
    return name
end

-- the whole set an item is in: DungeonJournal's lists have Forever's sets, AtlasLoot's classic's, ForeverDB's the
-- client's table
function Sets.PieceIDs(itemID)
    return ns.DungeonJournal.SetPieces(itemID) or ns.AtlasLoot.SetPieces(itemID) or ns.ForeverDB.SetPieces(itemID)
end

-- kept, so their item data stays put between refreshes
local sourceless = {}

-- the pieces no addon gives a source for, from the set lists. itemID: any piece of the set. a piece the game puts in
-- another set is left out
function Sets.Sourceless(key, itemID, index)
    local list = {}
    for _, id in ipairs(Sets.PieceIDs(itemID) or {}) do
        if type(id) == "number" and not index.byKey[id] then
            local record = sourceless[id]
            if not record then
                record = {key = id, id = id, sources = {}, noSource = true}
                sourceless[id] = record
            end
            local info = ns.Items.Info(record)
            local own = Sets.KeyOf(info)
            if info.slot and (own == nil or own == key) then list[#list + 1] = record end
        end
    end
    return list
end

-- extra: pieces shown besides the set's own
function Sets.Summary(set, L, extra)
    local count = #set.pieces + (extra or 0)
    if set.total then return format(L["%d of %d pieces listed"], count, math.max(set.total, count)) end
    return format(L["%d pieces listed"], count)
end

function Sets.All()
    if not cached then
        local index = ns.GetIndex()
        cached = index and Sets.Group(index.records, ns.Items.Info, ns.ForeverDB.SetSize) or {}
    end
    return cached
end

function Sets.Invalidate() cached = nil end

-- regrouped as item data arrives
ns.Items.OnChange(Sets.Invalidate)

function Sets.For(record)
    local info = ns.Items.Info(record)
    local key = Sets.KeyOf(info)
    return key and Sets.All()[key] or nil
end
