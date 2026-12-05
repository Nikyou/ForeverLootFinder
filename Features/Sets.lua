local _, ns = ...

local Sets = {}
ns.Sets = Sets

local L = ns.L
local StatMap = ns.StatMap
local SCHOOLS = {"SPELLDMG", "ARCANEDMG", "FIREDMG", "FROSTDMG", "HOLYDMG", "NATUREDMG", "SHADOWDMG"}

-- Forever's Tier 0.5 comes in a version per role under one set. every piece of a version has its role's line
-- (checked on all 112 role pieces): Defense the tank's, healing alone the healer's, spell damage the caster's, none
-- of them melee. a damage-and-healing line is both damage and healing, so healing has to be more than damage
local function roleOf(info)
    local stats = info.stats
    if type(stats) ~= "table" then return nil end
    if (stats.DEFENSE or 0) > 0 then return "TANK" end
    local damage = 0
    for _, key in ipairs(SCHOOLS) do damage = math.max(damage, stats[key] or 0) end
    if (stats.HEAL or 0) > damage then return "HEALER" end
    if damage > 0 then return "CASTER" end
    return "MELEE"
end
Sets.RoleOf = roleOf

-- the talent trees (or a form, for druids' two Feral versions) that stand for a role: the game names them and has
-- their icons in the client's language
local SPECS = {
    WARRIOR = {MELEE = {1, 2}, TANK = {3}},
    PALADIN = {HEALER = {1}, TANK = {2}, MELEE = {3}},
    PRIEST = {HEALER = {2}, CASTER = {3}},
    SHAMAN = {CASTER = {1}, MELEE = {2}, HEALER = {3}},
    DRUID = {CASTER = {1}, HEALER = {3}, MELEE = {spell = 768}, TANK = {spell = 5487}},
}
local ROLE_NAMES = {TANK = L["Tank"], HEALER = L["Healer"], CASTER = L["Caster"], MELEE = L["Melee"]}

-- the client's tab info comes in two orders (classic: name, icon, points; newer: id, name, description, icon...).
-- the name is the first string, the icon a file ID or a texture path
local tabs = {}
local function talentTab(tab)
    if tabs[tab] then return tabs[tab] end
    local get = rawget(_G, "GetTalentTabInfo")
    local values = get and {pcall(get, tab)} or {}
    local name, icon
    for i = 2, values[1] and #values or 0 do
        local value = values[i]
        local path = type(value) == "string" and value:find("[\\/]") ~= nil
        if not ns.Util.IsSecret(value) then
            if not name and type(value) == "string" and value ~= "" and not path then name = value end
            if not icon and (path or type(value) == "number" and value > 100000) then icon = value end
        end
    end
    -- not kept when missing: the talents may not be in yet
    if name then tabs[tab] = {name = name, icon = icon} end
    return tabs[tab]
end

-- name and icon of a role for the logged-in character's class; the plain role word when the game won't say
function Sets.RoleLabel(role)
    local spec = SPECS[select(2, UnitClass("player")) or ""]
    spec = spec and spec[role]
    if spec and spec.spell then
        local name = ns.Crafts.SpellName(spec.spell)
        local icon = C_Spell and C_Spell.GetSpellTexture and ns.Util.SafeCall(C_Spell.GetSpellTexture, spec.spell)
        if name then return name, not ns.Util.IsSecret(icon) and icon or nil end
    elseif spec then
        local names, icon = {}, nil
        for _, tab in ipairs(spec) do
            local info = talentTab(tab)
            if info then
                names[#names + 1] = info.name
                icon = icon or info.icon
            end
        end
        if #names == #spec then return table.concat(names, " / "), icon end
    end
    return ROLE_NAMES[role], nil
end

-- [set] = true: more pieces than the set has, in more than one role. set by Group
local split = {}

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

function Sets.Group(records, infoOf)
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
    local sets = {}
    for _, base in ipairs(order) do
        local pieces, roles, count = byBase[base], {}, 0
        local total = pieces[1].info.setTotal
        for _, piece in ipairs(pieces) do
            local role = roleOf(piece.info)
            if role and not roles[role] then
                roles[role] = true
                count = count + 1
            end
        end
        split[base] = total and #pieces > total and count > 1 or nil
        for _, piece in ipairs(pieces) do
            local info, role = piece.info, split[base] and roleOf(piece.info) or nil
            local key = role and (base .. "|" .. role) or base
            local set = sets[key]
            if not set then
                set = {key = key, pieces = {}, role = role}
                sets[key] = set
            end
            set.name = set.name or info.setName
            set.total = set.total or info.setTotal
            if not set.bonuses and info.setBonuses and #info.setBonuses > 0 then set.bonuses = info.setBonuses end
            set.pieces[#set.pieces + 1] = piece.record
        end
    end
    return sets
end

function Sets.Name(set)
    local name = set.name
    if not name and type(set.key) == "number" and C_Item and C_Item.GetItemSetInfo then
        local ok, found = pcall(C_Item.GetItemSetInfo, set.key)
        if ok and type(found) == "string" and not ns.Util.IsSecret(found) then name = found end
    end
    if not name then return "?" end
    if set.role then return format("%s (%s)", name, (Sets.RoleLabel(set.role))) end
    return name
end

-- the whole set an item is in: DungeonJournal's lists have Forever's sets, AtlasLoot's classic's
function Sets.PieceIDs(itemID) return ns.DungeonJournal.SetPieces(itemID) or ns.AtlasLoot.SetPieces(itemID) end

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
    if set.total then return format(L["%d of %d pieces listed"], count, set.total) end
    return format(L["%d pieces listed"], count)
end

function Sets.All()
    if not cached then
        local index = ns.GetIndex()
        cached = index and Sets.Group(index.records, ns.Items.Info) or {}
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
