local _, ns = ...
local L = ns.L

local Favourites = {}
ns.Favourites = Favourites

-- saved data only stores the key
Favourites.TIERS = {
    {key = "BIS", label = L["BiS"], color = {1, 0.5, 0}}, {key = "MUST", label = L["Must have"], color = {0.64, 0.21, 0.93}},
    {key = "NICE", label = L["Nice to have"], color = {0.25, 0.6, 1}},
}
Favourites.BY_TIER = {}
for index, tier in ipairs(Favourites.TIERS) do
    tier.order, tier.default = index, tier.label
    Favourites.BY_TIER[tier.key] = tier
end
Favourites.IMPORT_TIER = "NICE"
-- a character's own tiers come after the three, a new one takes the next colour from here
Favourites.PALETTE = {
    {0.25, 0.9, 0.35}, {1, 0.3, 0.3}, {1, 0.9, 0.25}, {0.3, 0.9, 0.9}, {1, 0.5, 0.8}, {0.65, 0.45, 1}, {0.8, 0.8, 0.8},
    {0.7, 0.55, 0.3},
}
Favourites.MAX_OWN = 100

local PREFIX = "!FLFF1!"
local PAYLOAD_VERSION = 1

-- global: AceDB's global table
local function global() return ns.addon.db.global end

-- own tiers by key, all characters', worked out again after a change. keys are account-wide ("c3"), so two
-- characters' tiers of the same name never mix in a tooltip
local own, ownOf
local function ownTiers()
    local saved = global().favouriteTiers or {}
    if own and ownOf == saved then return own end
    own, ownOf = {}, saved
    for charKey, list in pairs(saved) do
        for _, tier in ipairs(list) do
            own[tier.key] = {
                key = tier.key,
                label = tier.label,
                color = type(tier.color) == "table" and tier.color or Favourites.PALETTE[tier.color] or Favourites.PALETTE[1],
                order = 100 + (tonumber(tier.key:match("%d+") or "") or 0),
                charKey = charKey,
                icon = tier.icon,
            }
        end
    end
    return own
end

local function changedTiers()
    own = nil
    ns.FireChange("favourites")
end

-- the three can be renamed too, for the whole account
local function builtIn(key)
    local tier = Favourites.BY_TIER[key]
    if not tier then return nil end
    local names = global().favouriteNames
    tier.label = names and names[key] or tier.default
    return tier
end

function Favourites.Tier(key) return builtIn(key) or (key and ownTiers()[key]) or nil end

-- in the character's order: the three, then its own as they were made, until it moves one
function Favourites.TiersFor(charKey)
    charKey = charKey or ns.charKey
    local list = {}
    for _, tier in ipairs(Favourites.TIERS) do list[#list + 1] = builtIn(tier.key) end
    local saved = global().favouriteTiers
    for _, tier in ipairs(saved and saved[charKey] or {}) do list[#list + 1] = Favourites.Tier(tier.key) end
    local placed = (global().favouriteOrder or {})[charKey]
    if not placed then return list end
    local rank = {}
    for i, key in ipairs(placed) do rank[key] = rank[key] or i end
    -- a tier made after the last move goes at the end
    for i, tier in ipairs(list) do rank[tier.key] = rank[tier.key] or 1000 + i end
    table.sort(list, function(a, b) return rank[a.key] < rank[b.key] end)
    return list
end

-- key -> place in the character's order. another character's tier comes after all of them
local function ranks(charKey)
    local out = {}
    for i, tier in ipairs(Favourites.TiersFor(charKey)) do out[tier.key] = i end
    return out
end

function Favourites.Rank(key, charKey)
    local tier = Favourites.Tier(key)
    if not tier then return 9999 end
    return ranks(charKey)[key] or 1000 + tier.order
end

function Favourites.TierColor(tier)
    local data = Favourites.Tier(tier)
    local c = data and data.color or {1, 1, 1}
    return format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
end

-- nil: the star in the tier's colour
function Favourites.TierIcon(tier)
    if Favourites.BY_TIER[tier] then return (global().favouriteIcons or {})[tier] end
    local data = Favourites.Tier(tier)
    return data and data.icon or nil
end

-- for text: the tier's icon, else the star
function Favourites.IconText(tier, size)
    local icon = Favourites.TierIcon(tier)
    if not icon then return ns.Tooltip.STAR end
    size = size or 12
    return "|T" .. icon .. ":" .. size .. ":" .. size .. ":0:0:64:64:4:60:4:60|t"
end

function Favourites.TierLabel(tier)
    local data = Favourites.Tier(tier)
    return data and data.label or tostring(tier)
end

-- a saved value ("BIS,c3") as its keys, worked out once per string
local splitCache = {}
function Favourites.Keys(value)
    if type(value) ~= "string" then return {} end
    local keys = splitCache[value]
    if not keys then
        keys = {}
        for key in value:gmatch("[^,]+") do keys[#keys + 1] = key end
        splitCache[value] = keys
    end
    return keys
end

-- known keys only, each once, in the character's tier order. nil when none is left
local function join(keys, charKey)
    local list, seen = {}, {}
    for _, key in ipairs(keys) do
        if Favourites.Tier(key) and not seen[key] then
            seen[key] = true
            list[#list + 1] = key
        end
    end
    if #list == 0 then return nil end
    local rank = ranks(charKey)
    table.sort(list, function(a, b) return (rank[a] or 9999) < (rank[b] or 9999) end)
    return table.concat(list, ",")
end

-- the item's tiers coloured, "BiS, Must have"
function Favourites.TiersText(value)
    local parts = {}
    for _, key in ipairs(Favourites.Keys(value)) do
        parts[#parts + 1] = Favourites.TierColor(key) .. Favourites.TierLabel(key) .. "|r"
    end
    return table.concat(parts, ", ")
end

-- the saved value, all its tiers
function Favourites.GetIn(store, charKey, id)
    local list = store[charKey]
    return list and list[id] or nil
end

-- tier: a key or several ("BIS,c3"); an unknown one is dropped, nil removes the item
function Favourites.SetIn(store, charKey, id, tier)
    local value = tier ~= nil and join(Favourites.Keys(tier), charKey) or nil
    if tier ~= nil and value == nil then return end
    store[charKey] = store[charKey] or {}
    store[charKey][id] = value
end

function Favourites.WhoIn(store, id)
    local out = {}
    for charKey, list in pairs(store) do
        for _, tier in ipairs(Favourites.Keys(list[id])) do
            out[tier] = out[tier] or {}
            table.insert(out[tier], charKey)
        end
    end
    for _, list in pairs(out) do table.sort(list) end
    return out
end

function Favourites.PlanImport(fdjList, current, known)
    local plan = {new = {}, existing = {}, skipped = {}}
    local seen = {}
    for _, entry in ipairs(fdjList) do
        local id = entry.id
        if not id or id <= 0 then
            plan.skipped[#plan.skipped + 1] = {id = id, name = entry.name, reason = "no item ID"}
        elseif not known(id) then
            plan.skipped[#plan.skipped + 1] = {id = id, name = entry.name, reason = "not wearable"}
        elseif not seen[id] then
            seen[id] = true
            if current and current[id] then
                plan.existing[#plan.existing + 1] = id
            else
                plan.new[#plan.new + 1] = id
            end
        end
    end
    return plan
end

-- only adds, existing tiers stay
function Favourites.ApplyImport(store, charKey, plan, tier)
    tier = tier or Favourites.IMPORT_TIER
    for _, id in ipairs(plan.new) do
        if not Favourites.GetIn(store, charKey, id) then Favourites.SetIn(store, charKey, id, tier) end
    end
end

function Favourites.CharKey()
    local name = UnitName("player")
    local realm = GetRealmName()
    if ns.IsSecret(name) or ns.IsSecret(realm) then return nil end
    return (name or "?") .. "-" .. (realm or "?")
end

-- the item's first tier: its star's colour
function Favourites.Get(id, charKey) return Favourites.Keys(Favourites.GetIn(global().favourites, charKey or ns.charKey, id))[1] end

-- all its tiers, saved as one string
function Favourites.Value(id, charKey) return Favourites.GetIn(global().favourites, charKey or ns.charKey, id) end

function Favourites.Has(id, tier, charKey)
    for _, key in ipairs(Favourites.Keys(Favourites.Value(id, charKey))) do if key == tier then return true end end
    return false
end

-- "don't notify": no dungeon reminder or drop alert for it
function Favourites.Quiet(id, charKey)
    charKey = charKey or ns.charKey
    local quiet = (global().favouriteQuiet or {})[charKey]
    return quiet and quiet[id] and Favourites.Value(id, charKey) ~= nil or false
end

function Favourites.SetQuiet(id, on, charKey)
    charKey = charKey or ns.charKey
    local saved = global().favouriteQuiet
    saved[charKey] = saved[charKey] or {}
    saved[charKey][id] = on or nil
    ns.FireChange("favourites")
end

-- replaces its tiers
function Favourites.Set(id, tier, charKey)
    charKey = charKey or ns.charKey
    Favourites.SetIn(global().favourites, charKey, id, tier)
    local quiet = (global().favouriteQuiet or {})[charKey]
    if tier == nil and quiet then quiet[id] = nil end
    ns.FireChange("favourites")
end

-- one tier on or off, the others stay
function Favourites.SetTier(id, tier, on, charKey)
    local keys = {}
    for _, key in ipairs(Favourites.Keys(Favourites.Value(id, charKey))) do if key ~= tier then keys[#keys + 1] = key end end
    if on then keys[#keys + 1] = tier end
    Favourites.SetIn(global().favourites, charKey or ns.charKey, id, join(keys, charKey))
    ns.FireChange("favourites")
end

-- the profile's default, unless it's another character's own tier
function Favourites.DefaultTier(charKey)
    local tier = Favourites.Tier(ns.addon.db.profile.favourites.defaultTier)
    if tier and (not tier.charKey or tier.charKey == (charKey or ns.charKey)) then return tier.key end
    return "MUST"
end

function Favourites.OwnTiers(charKey)
    local saved = global().favouriteTiers
    saved[charKey] = saved[charKey] or {}
    return saved[charKey]
end

-- nil when the character has as many as it may, or one by that name
function Favourites.CreateTier(label, charKey)
    label = strtrim(label or "")
    local list = Favourites.OwnTiers(charKey or ns.charKey)
    if label == "" or #list >= Favourites.MAX_OWN then return nil end
    for _, tier in ipairs(Favourites.TiersFor(charKey)) do if tier.label == label then return nil end end
    local key = "c" .. global().favouriteTierNext
    global().favouriteTierNext = global().favouriteTierNext + 1
    local colour = Favourites.PALETTE[(#list % #Favourites.PALETTE) + 1]
    list[#list + 1] = {key = key, label = label, color = {colour[1], colour[2], colour[3]}}
    changedTiers()
    return key
end

local function ownTier(key)
    for charKey, list in pairs(global().favouriteTiers) do
        for i, tier in ipairs(list) do if tier.key == key then return tier, list, i, charKey end end
    end
end

-- one of the three goes back to its own name when emptied
function Favourites.RenameTier(key, label)
    label = strtrim(label or "")
    local default = Favourites.BY_TIER[key] and Favourites.BY_TIER[key].default
    if default then
        global().favouriteNames[key] = label ~= "" and label ~= default and label or nil
        return changedTiers()
    end
    local tier = ownTier(key)
    if not tier or label == "" then return end
    tier.label = label
    changedTiers()
end

-- one place up (-1) or down (1) in the character's order. its items' tiers are saved in the new order, so the
-- first one stays the star's
function Favourites.MoveTier(key, step, charKey)
    charKey = charKey or ns.charKey
    local keys = {}
    for i, tier in ipairs(Favourites.TiersFor(charKey)) do keys[i] = tier.key end
    local from
    for i, k in ipairs(keys) do if k == key then from = i end end
    local to = from and from + step
    if not to or to < 1 or to > #keys then return end
    keys[from], keys[to] = keys[to], keys[from]
    global().favouriteOrder[charKey] = keys
    local items = global().favourites[charKey] or {}
    for id, value in pairs(items) do items[id] = join(Favourites.Keys(value), charKey) end
    changedTiers()
end

-- nil goes back to the star
function Favourites.SetTierIcon(key, icon)
    if Favourites.BY_TIER[key] then
        global().favouriteIcons[key] = icon
    else
        local tier = ownTier(key)
        if not tier then return end
        tier.icon = icon
    end
    changedTiers()
end

function Favourites.SetTierColour(key, r, g, b)
    local tier = ownTier(key)
    if not tier then return end
    tier.color = {r, g, b}
    changedTiers()
end

-- its items lose it, an item with no tier left stops being a favourite
function Favourites.DeleteTier(key)
    local _, list, i, charKey = ownTier(key)
    if not list then return end
    table.remove(list, i)
    own = nil
    local items = global().favourites[charKey] or {}
    for id, value in pairs(items) do
        local keys = {}
        for _, k in ipairs(Favourites.Keys(value)) do if k ~= key then keys[#keys + 1] = k end end
        items[id] = join(keys, charKey)
    end
    changedTiers()
end

function Favourites.Who(id) return Favourites.WhoIn(global().favourites, id) end

function Favourites.List(charKey) return global().favourites[charKey or ns.charKey] or {} end

function Favourites.Characters()
    local list = {}
    for key, data in pairs(global().characters) do list[#list + 1] = {key = key, data = data} end
    table.sort(list, function(a, b)
        if a.key == ns.charKey then return true end
        if b.key == ns.charKey then return false end
        return a.key < b.key
    end)
    return list
end

function Favourites.CharacterName(charKey)
    local data = global().characters[charKey]
    return data and data.name or (charKey and charKey:match("^(.-)%-") or charKey)
end

-- the realm only when it's another one
function Favourites.CharacterLabel(charKey)
    local data = global().characters[charKey] or {}
    local name = Favourites.CharacterName(charKey) or "?"
    local realm = data.realm or (charKey and charKey:match("%-(.+)$"))
    local current = ns.charKey and ns.charKey:match("%-(.+)$")
    if realm and current and realm ~= current then name = name .. " - " .. realm end
    local color = data.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[data.class]
    if color and color.colorStr then name = "|c" .. color.colorStr .. name .. "|r" end
    return name
end

function Favourites.DeleteCharacter(charKey)
    global().characters[charKey] = nil
    global().favourites[charKey] = nil
    global().favouriteTiers[charKey] = nil
    global().favouriteOrder[charKey] = nil
    global().favouriteQuiet[charKey] = nil
    own = nil
    if ns.InvalidateCharacters then ns.InvalidateCharacters() end
    ns.FireChange("favourites")
end

-- a character's own tiers go by name: the one importing has its own keys
function Favourites.Export(charKey)
    local list, tiers, icons = {}, {}, {}
    for id, value in pairs(Favourites.List(charKey)) do
        list[id] = value
        for _, key in ipairs(Favourites.Keys(value)) do
            if not Favourites.BY_TIER[key] then
                tiers[key], icons[key] = Favourites.TierLabel(key), Favourites.TierIcon(key)
            end
        end
    end
    return ns.Util.Encode(PREFIX, {
        v = PAYLOAD_VERSION,
        items = list,
        tiers = tiers,
        icons = icons,
        from = Favourites.CharacterName(charKey),
    })
end

local DECODE_ERRORS = {
    empty = L["The string is empty."],
    prefix = L["Not a favourites string."],
    damaged = L["The string is damaged."],
}

function Favourites.Decode(text)
    local payload, why = ns.Util.Decode(text, PREFIX)
    if not payload then return nil, DECODE_ERRORS[why] end
    if type(payload.items) ~= "table" then return nil, L["The string is damaged."] end

    if payload.v ~= PAYLOAD_VERSION then return nil, L["Needs a newer Forever LootFinder."] end
    local tiers, icons = {}, {}
    for key, label in pairs(type(payload.tiers) == "table" and payload.tiers or {}) do
        if type(key) == "string" and type(label) == "string" and strtrim(label) ~= "" then tiers[key] = strtrim(label) end
    end
    for key, icon in pairs(type(payload.icons) == "table" and payload.icons or {}) do
        if tiers[key] and (type(icon) == "number" or type(icon) == "string") then icons[key] = icon end
    end
    local items, count = {}, 0
    for id, value in pairs(payload.items) do
        if type(id) == "number" and id > 0 and id == math.floor(id) then
            local keys = {}
            for _, key in ipairs(Favourites.Keys(value)) do
                if Favourites.BY_TIER[key] or tiers[key] then keys[#keys + 1] = key end
            end
            if #keys > 0 then
                items[id] = keys
                count = count + 1
            end
        end
    end
    return {
        items = items,
        tiers = tiers,
        icons = icons,
        count = count,
        from = type(payload.from) == "string" and payload.from or nil,
    }
end

-- the imported keys as this character's: a tier of the same name, else a new one (none when it has too many)
local function mapTiers(data, charKey, create)
    local map = {}
    for key, label in pairs(data.tiers) do
        for _, tier in ipairs(Favourites.TiersFor(charKey)) do if tier.label == label then map[key] = tier.key end end
        if not map[key] and create then
            map[key] = Favourites.CreateTier(label, charKey)
            if map[key] and data.icons[key] then Favourites.SetTierIcon(map[key], data.icons[key]) end
        end
    end
    return function(keys)
        local out = {}
        for _, key in ipairs(keys) do out[#out + 1] = Favourites.BY_TIER[key] and key or map[key] or ("?" .. key) end
        return out
    end
end

local function labels(keys, data)
    local out = {}
    for _, key in ipairs(keys) do out[#out + 1] = Favourites.BY_TIER[key] and key or data.tiers[key] or key end
    table.sort(out)
    return table.concat(out, ",")
end

function Favourites.Summary(data, charKey)
    local current = Favourites.List(charKey)
    local new, changed, same = 0, 0, 0
    local mine = {tiers = {}}
    for _, tier in ipairs(Favourites.TiersFor(charKey)) do mine.tiers[tier.key] = tier.label end
    for id, keys in pairs(data.items) do
        if not current[id] then
            new = new + 1
        elseif labels(Favourites.Keys(current[id]), mine) ~= labels(keys, data) then
            changed = changed + 1
        else
            same = same + 1
        end
    end
    local text = format(L["%d favourites: %d new, %d tier changed, %d unchanged."], data.count, new, changed, same)
    if data.from then text = format(L["From %s."], data.from) .. "\n" .. text end
    return text
end

function Favourites.ApplyDecoded(data, mode, charKey)
    charKey = charKey or ns.charKey
    local store = global().favourites
    local mapped = mapTiers(data, charKey, true)
    if mode == "overwrite" then store[charKey] = {} end
    for id, keys in pairs(data.items) do
        if mode == "overwrite" or not Favourites.GetIn(store, charKey, id) then
            Favourites.SetIn(store, charKey, id, table.concat(mapped(keys), ","))
        end
    end
    ns.FireChange("favourites")
end

-- an item with no known source can still be a favourite, it just stays out of the slot lists
function Favourites.CanAdd(id)
    if type(id) ~= "number" or id <= 0 then return false end
    local index = ns.GetIndex()
    local record = index and index.byKey[id]
    if record then return ns.Items.Info(record).slot ~= nil end
    return ns.Util.Equippable(id)
end

function Favourites.FDJPlan()
    return Favourites.PlanImport(ns.DungeonJournal.FavouriteItems(), Favourites.List(), Favourites.CanAdd)
end

-- AtlasLoot ranks each slot's items from 1: the first goes in the list's own BiS tier, the others in its Nice to have.
-- the tiers are made on the first import and found by name after
function Favourites.BiSTierNames(list)
    return format("AL (%s) %s", list.spec, L["BiS"]), format("AL (%s) %s", list.spec, L["Nice to have"])
end

local function tierNamed(label, charKey)
    for _, tier in ipairs(Favourites.TiersFor(charKey)) do if tier.label == label then return tier.key end end
end

function Favourites.BiSPlan(list, charKey)
    local best, rest = Favourites.BiSTierNames(list)
    local plan = Favourites.PlanImport(list.items, nil, Favourites.CanAdd)
    plan.labels, plan.charKey = {}, charKey or ns.charKey
    for _, item in ipairs(list.items) do plan.labels[item.id] = item.rank == 1 and best or rest end
    local new, needed = {}, {}
    for _, id in ipairs(plan.new) do
        local key = tierNamed(plan.labels[id], plan.charKey)
        if key and Favourites.Has(id, key, plan.charKey) then
            plan.existing[#plan.existing + 1] = id
        else
            new[#new + 1] = id
            if not key then needed[plan.labels[id]] = true end
        end
    end
    plan.new, plan.missing = new, 0
    for _ in pairs(needed) do plan.missing = plan.missing + 1 end
    return plan
end

-- false when there's no room for its tiers
function Favourites.ApplyBiS(plan)
    if #Favourites.OwnTiers(plan.charKey) + plan.missing > Favourites.MAX_OWN then return false end
    local store, keys = global().favourites, {}
    for _, id in ipairs(plan.new) do
        local label = plan.labels[id]
        keys[label] = keys[label] or tierNamed(label, plan.charKey) or Favourites.CreateTier(label, plan.charKey)
        local value = Favourites.GetIn(store, plan.charKey, id)
        Favourites.SetIn(store, plan.charKey, id, value and value .. "," .. keys[label] or keys[label])
    end
    ns.FireChange("favourites")
    return true
end

function Favourites.FDJSummary(plan)
    local text = format(L["%d new, %d unchanged, %d skipped."], #plan.new, #plan.existing, #plan.skipped)
    if #plan.skipped > 0 then
        local names = {}
        for i, entry in ipairs(plan.skipped) do
            if i > 10 then
                names[#names + 1] = format(L["and %d more"], #plan.skipped - 10)
                break
            end
            names[#names + 1] = format("%s (%s)", entry.name or "?",
                                       entry.id and entry.id > 0 and tostring(entry.id) or L["no ID"])
        end
        text = text .. "\n\n" .. L["Skipped:"] .. " " .. table.concat(names, ", ")
    end
    return text
end

function Favourites.ApplyFDJ(plan)
    Favourites.ApplyImport(global().favourites, ns.charKey, plan)
    ns.FireChange("favourites")
end

function Favourites.HasFDJList() return #ns.DungeonJournal.FavouriteItems() > 0 end
