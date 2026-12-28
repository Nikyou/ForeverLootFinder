-- Syndicator first, it also knows the bank from earlier sessions and the mail. our own scan is the fallback
local _, ns = ...
local StatMap, Util = ns.StatMap, ns.Util

local Owned = {}
ns.Owned = Owned

Owned.SLOT_INV = {
    HEAD = {1},
    NECK = {2},
    SHOULDER = {3},
    BACK = {15},
    CHEST = {5},
    WRIST = {9},
    HANDS = {10},
    WAIST = {6},
    LEGS = {7},
    FEET = {8},
    FINGER = {11, 12},
    TRINKET = {13, 14},
    ONEHAND = {16},
    MAINHAND = {16},
    TWOHAND = {16},
    OFFHAND = {17},
    RANGED = {18},
    RELIC = {18},
}
local MAIN_HAND, OFF_HAND = 16, 17
local FIRST_SLOT, LAST_SLOT = 1, 19
local BAGS = {0, 1, 2, 3, 4}
local DUAL_WIELD = {ROGUE = 10, WARRIOR = 20, HUNTER = 20}
-- an off-hand weapon hits for half. these talents add a percent of that per rank: [class] = {spell, per rank}
local OFF_HAND_TALENTS = {
    ROGUE = {13715, {25, 50}},
    WARRIOR = {23584, {5, 10, 15, 20, 25}},
    HUNTER = {1310627, {10, 20, 30, 40, 50}},
}
-- what can go beside a weapon in the main hand, and what can hold one there
local OFF_PARTNER = {INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true, INVTYPE_WEAPON = "dual", INVTYPE_WEAPONOFFHAND = "dual"}
local MAIN_PARTNER = {INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true}
-- Pawn's: under half a percent better isn't an upgrade. FLF's window still lists those
Owned.MIN_UPGRADE = 0.005

local equipped = {} -- [id] = {invSlot, ...}
local inBags = {}
local fromSyndicator = {} -- [id] = "equipped", "bags", "bank" or "mail"
-- [id] = link of a copy with a random bonus ("of the Bear"): its stats and name aren't the item's
local equippedLinks, bagLinks, syndicatorLinks = {}, {}, {}
local ownedSet

local isSecret = Util.IsSecret
local idFromLink = Util.ItemIDFromLink

local function bank() return ns.addon.db.char.bank end

function Owned.ScanEquipped()
    ownedSet = nil
    wipe(equipped)
    wipe(equippedLinks)
    for slot = FIRST_SLOT, LAST_SLOT do
        local link = GetInventoryItemLink("player", slot)
        local id = idFromLink(link)
        if id then
            equipped[id] = equipped[id] or {}
            table.insert(equipped[id], slot)
            if Util.RandomBonus(link) and not equippedLinks[id] then equippedLinks[id] = link end
        end
    end
end

local function scanContainers(list, into, links)
    for _, bag in ipairs(list) do
        local slots = Util.SafeCall(C_Container.GetContainerNumSlots, bag)
        if type(slots) == "number" and not isSecret(slots) then
            for slot = 1, slots do
                local item = Util.SafeCall(C_Container.GetContainerItemInfo, bag, slot)
                if type(item) == "table" and not isSecret(item.itemID) and type(item.itemID) == "number" then
                    into[item.itemID] = true
                    if Util.RandomBonus(item.hyperlink) and not links[item.itemID] then
                        links[item.itemID] = item.hyperlink
                    end
                end
            end
        end
    end
end

function Owned.ScanBags()
    ownedSet = nil
    wipe(inBags)
    wipe(bagLinks)
    scanContainers(BAGS, inBags, bagLinks)
end

-- Forever has the tabbed bank, the bought character tabs are containers
local function bankContainers()
    local list = {}
    if C_Bank and C_Bank.FetchPurchasedBankTabData and Enum and Enum.BankType then
        local tabs = Util.SafeCall(C_Bank.FetchPurchasedBankTabData, Enum.BankType.Character)
        if type(tabs) == "table" then
            for _, tab in ipairs(tabs) do
                if type(tab) == "table" and type(tab.ID) == "number" then list[#list + 1] = tab.ID end
            end
        end
    end
    if #list == 0 and Enum and Enum.BagIndex then
        for i = 1, 9 do
            local id = Enum.BagIndex["CharacterBankTab_" .. i]
            if id then list[#list + 1] = id end
        end
    end
    return list
end

function Owned.ScanBank()
    ownedSet = nil
    local saved = bank()
    wipe(saved.items)
    saved.links = {}
    scanContainers(bankContainers(), saved.items, saved.links)
    saved.seen = true
end

function Owned.Scan()
    Owned.ScanEquipped()
    Owned.ScanBags()
end

local function syndicator()
    local lib = rawget(_G, "Syndicator")
    local api = type(lib) == "table" and lib.API
    if type(api) ~= "table" or type(api.IsReady) ~= "function" or not api.IsReady() then return nil end
    if ns.addon.db.profile.syndicator == false then return nil end
    return api
end

function Owned.HasSyndicator() return syndicator() ~= nil end

local function addItems(list, where)
    for _, item in ipairs(type(list) == "table" and list or {}) do
        if type(item) == "table" and type(item.itemID) == "number" and not fromSyndicator[item.itemID] then
            fromSyndicator[item.itemID] = where
            if Util.RandomBonus(item.itemLink) then syndicatorLinks[item.itemID] = item.itemLink end
        end
    end
end

function Owned.ScanSyndicator()
    ownedSet = nil
    wipe(fromSyndicator)
    wipe(syndicatorLinks)
    local api = syndicator()
    if not api then return end
    local ok, data = pcall(function() return api.GetByCharacterFullName(api.GetCurrentCharacter()) end)
    if not ok or type(data) ~= "table" then return end
    local slots = {}
    for _, item in pairs(type(data.equipped) == "table" and data.equipped or {}) do slots[#slots + 1] = item end
    addItems(slots, "equipped")
    for _, bag in ipairs(type(data.bags) == "table" and data.bags or {}) do addItems(bag, "bags") end
    for _, bag in ipairs(type(data.bank) == "table" and data.bank or {}) do addItems(bag, "bank") end
    -- on Forever it keeps the tabbed bank here and empties bank
    for _, tab in ipairs(type(data.bankTabs) == "table" and data.bankTabs or {}) do
        if type(tab) == "table" then addItems(tab.slots, "bank") end
    end
    addItems(data.mail, "mail")
end

function Owned.HookSyndicator()
    local lib = rawget(_G, "Syndicator")
    local registry = type(lib) == "table" and lib.CallbackRegistry
    if type(registry) ~= "table" or type(registry.RegisterCallback) ~= "function" then return end
    local function update(_, character)
        local api = syndicator()
        if character and api and character ~= api.GetCurrentCharacter() then return end
        Owned.ScanSyndicator()
        ns.FireChange("owned")
    end
    for _, event in ipairs({"Ready", "BagCacheUpdate", "MailCacheUpdate", "EquippedCacheUpdate"}) do
        pcall(registry.RegisterCallback, registry, event, function(...) ns.Guard(update, ...) end, Owned)
    end
    Owned.ScanSyndicator()
end

local function scanned(id)
    if equipped[id] then return "equipped" end
    if inBags[id] then return "bags" end
    if bank().items[id] then return "bank" end
    return nil
end

-- what the logged-in character wears
function Owned.EquippedIDs()
    local list = {}
    for id in pairs(equipped) do list[#list + 1] = id end
    table.sort(list)
    return list
end

function Owned.Where(id)
    if not id then return nil end
    return fromSyndicator[id] or scanned(id)
end

-- the copy with a random bonus the character has, worn first: nil when it has none
function Owned.RandomLink(id)
    if not id then return nil end
    return equippedLinks[id] or bagLinks[id] or (bank().links or {})[id] or syndicatorLinks[id]
end

-- the colour of an item the logged-in character wears, else carries, nil when its switch is off
function Owned.Tint(id)
    local where = id and id > 0 and Owned.Where(id)
    if not where then return nil end
    local tint = ns.addon.db.profile.ownedTint
    local color = (where == "equipped" and tint.equipped and tint.equippedColor) or (tint.owned and tint.ownedColor)
    if not color then return nil end
    return color.r, color.g, color.b
end

-- shared until the next scan, don't change it
function Owned.Set()
    if ownedSet then return ownedSet end
    local set = {}
    for id in pairs(fromSyndicator) do set[id] = true end
    for id in pairs(equipped) do set[id] = true end
    for id in pairs(inBags) do set[id] = true end
    for id in pairs(bank().items) do set[id] = true end
    ownedSet = set
    return set
end

local function sumStats(list)
    local total = {}
    for _, entry in ipairs(list) do for key, value in pairs(entry.stats or {}) do total[key] = (total[key] or 0) + value end end
    return total
end

local function noCut() return 0 end
local function noPartner() return nil, false end

-- env is passed in so the tests can fake the client
function Owned.CompareWith(env, record, info)
    local result = {against = {}, deltas = {}}
    local id = record.id
    local where = id and id > 0 and env.owned(id) or nil
    if info.unique and where == "equipped" then
        result.unique = "equipped"
    elseif info.unique and where then
        result.unique = "owned"
    end
    local slots = Owned.SLOT_INV[info.slot]
    if not slots then return result end

    local mainHand = env.equipped(MAIN_HAND)
    local twoHandWorn = mainHand and mainHand.twoHand
    -- the hand an owned item takes beside the one shown, when a two-hander is worn
    local partnerHand
    local candidates
    if info.slot == "TWOHAND" then
        candidates = {MAIN_HAND}
        if not twoHandWorn then candidates[2] = OFF_HAND end
    elseif twoHandWorn and (info.slot == "ONEHAND" or info.slot == "MAINHAND" or info.slot == "OFFHAND") then
        candidates = {MAIN_HAND}
        partnerHand = info.slot == "OFFHAND" and "main" or "off"
    elseif info.slot == "ONEHAND" and env.dualWield then
        -- Pawn weighs a one-hander against the weaker hand: on its off-hand scale a fast junk dagger beat the main hand's sword
        candidates = env.offHandScale and {OFF_HAND} or {MAIN_HAND, OFF_HAND}
    else
        candidates = slots
    end

    -- rings, trinkets, dual wield: against the weaker slot
    local chosen
    if #candidates == 2 and info.slot ~= "TWOHAND" then
        local first, second = env.equipped(candidates[1]), env.equipped(candidates[2])
        if first and first.id == id then
            chosen = {candidates[2]}
        elseif second and second.id == id then
            chosen = {candidates[1]}
        elseif not first then
            chosen = {candidates[1]}
        elseif not second then
            chosen = {candidates[2]}
        else
            local va, vb = env.slotValue(candidates[1]), env.slotValue(candidates[2])
            if type(va) == "number" and type(vb) == "number" then
                -- Pawn shows no trinket upgrades, a "Use:" one is worth 0 to it: with two worn there's nothing to weigh against
                if info.slot == "TRINKET" and va == 0 and vb == 0 then result.unscored = true end
                local low, high = candidates[1], candidates[2]
                if vb < va then low, high = high, low end
                -- as in Pawn, one worth 0 (a main hand on "Rogue: Off Hand", a "Use:" trinket) is worn for something the
                -- scale can't see, so the other is the one to beat
                chosen = {math.min(va, vb) == 0 and high or low}
            else
                chosen = {(first.ilvl or 0) <= (second.ilvl or 0) and candidates[1] or candidates[2]}
            end
        end
    else
        chosen = candidates
    end

    local items = {}
    for _, slot in ipairs(chosen) do
        local item = env.equipped(slot)
        if item then
            items[#items + 1] = item
            result.against[#result.against + 1] = {slot = slot, id = item.id, link = item.link}
        end
    end
    result.empty = #items == 0
    if info.stats then
        local before = sumStats(items)
        for key, value in pairs(info.stats) do result.deltas[key] = value - (before[key] or 0) end
        for key, value in pairs(before) do if info.stats[key] == nil then result.deltas[key] = -value end end
    end

    -- an equipped unique item is never an upgrade, whatever Pawn says
    if result.unique == "equipped" or result.unscored then
        result.upgrade, result.upgradeKnown = nil, true
        return result
    end
    local newValue = env.pawnValue and env.pawnValue(id)
    if type(newValue) ~= "number" then
        result.upgradeKnown = newValue == false
        return result
    end
    local cut, partner = env.offHandCut or noCut, env.partner or noPartner
    local pending = false
    local base, worn = 0, false
    for _, slot in ipairs(chosen) do
        local item = env.equipped(slot)
        if item then
            local value = env.slotValue(slot)
            if value == nil then return result end
            value = value or 0
            if slot == OFF_HAND and value > 0 then value = value - cut(item.id) end
            base = base + value
            worn = true
        end
    end
    -- a one-hander worn alone would have the best carried item beside it: no class leaves that hand empty
    if info.slot == "TWOHAND" and not twoHandWorn and #items == 1 then
        local with, waiting = partner(env.equipped(OFF_HAND) and "main" or "off")
        pending = waiting or pending
        if with then
            base = base + with.value
            result.against[#result.against + 1] = {id = with.id, link = with.link, where = with.where}
        end
    end

    local newTotal = newValue
    if #chosen == 1 and chosen[1] == OFF_HAND then newTotal = newValue - cut(id) end
    if partnerHand then
        local best, with
        local function try(total, item) if not best or total > best then best, with = total, item end end
        if partnerHand == "main" then
            local main, waiting = partner("main", id)
            pending = waiting or pending
            try(newValue - cut(id) + (main and main.value or 0), main)
        else
            local off, waiting = partner("off", id)
            pending = waiting or pending
            try(newValue + (off and off.value or 0), off)
            -- a one-hander can go in the off hand too, beside a better main hand
            if info.slot == "ONEHAND" and env.dualWield then
                local main, waitingMain = partner("main", id)
                pending = waitingMain or pending
                if main then try(main.value + newValue - cut(id), main) end
            end
        end
        newTotal = best
        if with then
            result.partner = {id = with.id, link = with.link, where = with.where}
            result.pairValue = best
        else
            result.alone = partnerHand
        end
    end

    result.upgradeKnown = true
    -- a carried item not scored yet: right for now, worked out again later
    result.provisional = pending or nil
    if base <= 0 then
        -- an empty slot, or what's there has nothing Pawn scores
        result.upgrade = (not worn or newTotal > 0) and 1 or 0
        result.emptySlot = not worn
        result.overNothing = worn and newTotal > 0 or nil
    else
        -- scores keep two decimals: a pair's sum can be a hair off the same score
        result.upgrade = math.abs(newTotal - base) < 0.005 and 0 or (newTotal - base) / base
    end
    return result
end

local equippedCache = {}
local envCache = {}
local function equippedItem(slot)
    local cached = equippedCache[slot]
    if cached ~= nil then return cached or nil end
    local link = GetInventoryItemLink("player", slot)
    local id = idFromLink(link)
    if not id then
        equippedCache[slot] = false
        return nil
    end
    local stats = StatMap.Convert(Util.SafeCall(C_Item.GetItemStats, link))
    local _, _, _, ilvl, _, _, _, _, equipLoc = C_Item.GetItemInfo(link)
    local item = {id = id, link = link, stats = stats, ilvl = ilvl, twoHand = equipLoc == "INVTYPE_2HWEAPON"}
    if ilvl then equippedCache[slot] = item end -- only once it has loaded
    return item
end

function Owned.Invalidate()
    wipe(equippedCache)
    wipe(envCache)
    Owned.ScanEquipped()
end

function Owned.InvalidateEnv() wipe(envCache) end

local function noValue() return nil end

-- Forever's talents are C_Traits trees, the classic tabs are the fallback
local function talentRank(spell)
    local traits, classTalents = rawget(_G, "C_Traits"), rawget(_G, "C_ClassTalents")
    if type(traits) == "table" and type(classTalents) == "table" then
        local config = Util.SafeCall(classTalents.GetActiveConfigID)
        local configInfo = config and Util.SafeCall(traits.GetConfigInfo, config)
        for _, tree in ipairs(type(configInfo) == "table" and configInfo.treeIDs or {}) do
            for _, node in ipairs(Util.SafeCall(traits.GetTreeNodes, tree) or {}) do
                local nodeInfo = Util.SafeCall(traits.GetNodeInfo, config, node)
                local entry = type(nodeInfo) == "table" and nodeInfo.activeEntry
                local entryInfo = entry and Util.SafeCall(traits.GetEntryInfo, config, entry.entryID)
                local definition = type(entryInfo) == "table" and entryInfo.definitionID
                                     and Util.SafeCall(traits.GetDefinitionInfo, entryInfo.definitionID)
                if type(definition) == "table" and definition.spellID == spell then
                    return nodeInfo.activeRank or nodeInfo.currentRank or 0
                end
            end
        end
    end
    local tabs, count, talentInfo = rawget(_G, "GetNumTalentTabs"), rawget(_G, "GetNumTalents"), rawget(_G, "GetTalentInfo")
    local name = ns.Crafts.SpellName(spell)
    if not (name and tabs and count and talentInfo) then return 0 end
    for tab = 1, Util.SafeCall(tabs) or 0 do
        for index = 1, Util.SafeCall(count, tab) or 0 do
            local talent, _, _, _, rank = Util.SafeCall(talentInfo, tab, index)
            if talent == name then return rank or 0 end
        end
    end
    return 0
end

local offHandShare, offHandRank
-- the part of its damage an off-hand weapon deals for the logged-in character, and the talent's rank
function Owned.OffHandShare(class)
    if offHandShare then return offHandShare, offHandRank end
    local talent = OFF_HAND_TALENTS[class]
    local percent, rank = 0, nil
    if talent then
        local ok
        -- secret in some lockdowns: half for now, read again next time
        ok, rank = pcall(talentRank, talent[1])
        if not ok or type(rank) ~= "number" or isSecret(rank) then return 0.5, nil end
        percent = talent[2][math.min(rank, #talent[2])] or 0
    end
    offHandShare, offHandRank = 0.5 * (1 + percent / 100), rank
    return offHandShare, offHandRank
end

function Owned.TalentsChanged()
    offHandShare, offHandRank = nil, nil
    wipe(envCache)
end

-- bags and bank, Syndicator's lists too: [id] = "bags" or "bank"
local function carried()
    local list = {}
    for id, where in pairs(fromSyndicator) do if where == "bags" or where == "bank" then list[id] = where end end
    for id in pairs(bank().items) do list[id] = list[id] or "bank" end
    for id in pairs(inBags) do list[id] = "bags" end
    return list
end

-- what the character carries and can wear in that hand beside the other one, best first, and whether one isn't
-- known yet
local function partnersFor(env, hand)
    local fits = hand == "off" and OFF_PARTNER or MAIN_PARTNER
    local names = ns.Restrictions.NameSet(ns.Character().classNames or {})
    local list, waiting, asked = {}, false, {}
    for id, where in pairs(carried()) do
        local _, _, _, equipLoc, _, classID, subclassID = Util.SafeCall(C_Item.GetItemInfoInstant, id)
        local fit = fits[equipLoc]
        if env.skips and env.skips(id) then fit = nil end
        local itemType = ns.Index.TypeFromClass(classID, subclassID, equipLoc)
        if fit and (fit ~= "dual" or env.dualWield) and not (itemType and not ns.Classes.CanEverUse(env.class, itemType)) then
            local probe = {key = id, id = id}
            local info = ns.Items.Info(probe)
            if not info.loaded then
                waiting = true
                asked[#asked + 1] = probe
            elseif (info.minLevel or 1) <= (env.level or 1)
              and not (info.classes and ns.Restrictions.ExcludesName(info.classes, names)) then
                local value = env.pawnValue(id)
                if value == nil then
                    waiting = true
                elseif type(value) == "number" then
                    if hand == "off" then value = value - env.offHandCut(id) end
                    if value > 0 then
                        list[#list + 1] = {id = id, where = where, value = value, link = Owned.RandomLink(id)}
                    end
                end
            end
        end
    end
    if #asked > 0 then ns.Items.Request(asked) end
    table.sort(list, function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        return a.id < b.id
    end)
    return list, waiting
end

-- kept till the bags or bank change, not while one is still being worked out
local function bestPartner(env, hand, exclude)
    local owned = Owned.Set()
    local kept = env.partners
    if not kept or kept.owned ~= owned then
        kept = {owned = owned}
        env.partners = kept
    end
    local found = kept[hand]
    if not found then
        local list, waiting = partnersFor(env, hand)
        found = {list = list, waiting = waiting}
        if not waiting then kept[hand] = found end
    end
    for _, item in ipairs(found.list) do if item.id ~= exclude then return item, found.waiting end end
    return nil, found.waiting
end

local function skipped() return ns.addon.db.char.skipPairs end

-- pure. Pawn has no rename event, it moves the scale's table to the new name: a list whose scale went since the last
-- look follows the one new scale with the same weights, unless another scale with them went or came too.
-- seen: [name] = hash of its weights then. now: [name] = false for a read-only scale. returns {[old] = new}
function Owned.Renamed(lists, weights, seen, now, textOf)
    local hash = Util.Hash
    local went = {}
    for name, h in pairs(seen) do if now[name] == nil then went[h] = (went[h] or 0) + 1 end end
    local gone = {}
    for scale in pairs(lists) do
        local text = weights[scale]
        if now[scale] == nil and type(text) == "string" and text ~= "" and seen[scale] == hash(text) and went[seen[scale]] == 1 then
            gone[text] = scale
        end
    end
    local moves = {}
    if next(gone) == nil then return moves end
    local fresh = {}
    for name, renamable in pairs(now) do
        if renamable and not seen[name] then
            local text = textOf(name)
            if text and gone[text] then fresh[text] = (fresh[text] == nil and not lists[name]) and name or false end
        end
    end
    for text, old in pairs(gone) do if fresh[text] then moves[old] = fresh[text] end end
    return moves
end

-- nil until Pawn is ready: an empty list would forget every scale
local function pawnScales()
    local Pawn = ns.Pawn
    if not Pawn.IsReady() then return nil end
    local list = Pawn.Scales()
    if #list == 0 then return nil end
    local now = {}
    for _, scale in ipairs(list) do now[scale.name] = not Pawn.IsReadOnly(scale.name) end
    return now
end

local function remember(now)
    local char = ns.addon.db.char
    wipe(char.scalesSeen)
    for name in pairs(now) do
        local text = ns.Pawn.WeightsText(name)
        char.scalesSeen[name] = text and Util.Hash(text) or true
    end
    local weights = char.skipWeights
    for scale in pairs(weights) do if not char.skipPairs[scale] then weights[scale] = nil end end
    for scale in pairs(char.skipPairs) do if now[scale] then weights[scale] = ns.Pawn.WeightsText(scale) end end
end

function Owned.FollowRenamedScales()
    local char = ns.addon.db.char
    if next(char.skipPairs) == nil then return false end
    local now = pawnScales()
    if not now then return false end
    local moves = Owned.Renamed(char.skipPairs, char.skipWeights, char.scalesSeen, now, ns.Pawn.WeightsText)
    for old, new in pairs(moves) do char.skipPairs[new], char.skipPairs[old] = char.skipPairs[old], nil end
    remember(now)
    if next(moves) == nil then return false end
    wipe(envCache)
    ns.FireChange("owned")
    return true
end

-- carried items never put beside another on a scale, this character only: a shield kept for another spec
function Owned.SkipsPair(scale, id)
    local list = scale and id and skipped()[scale]
    return list ~= nil and list[id] == true
end

function Owned.SetSkipPair(scale, id, skip)
    -- first: a renamed scale with a list of its own can't take the old one
    Owned.FollowRenamedScales()
    local all = skipped()
    all[scale] = all[scale] or {}
    all[scale][id] = skip and true or nil
    if not next(all[scale]) then all[scale] = nil end
    local now = pawnScales()
    if now then remember(now) end
    wipe(envCache)
    ns.FireChange("owned")
end

function Owned.SkippedPairs(scale)
    local list = {}
    for id in pairs(scale and skipped()[scale] or {}) do list[#list + 1] = id end
    table.sort(list)
    return list
end

function Owned.CanPair(id)
    local equipLoc = select(4, Util.SafeCall(C_Item.GetItemInfoInstant, id))
    return OFF_PARTNER[equipLoc] ~= nil or MAIN_PARTNER[equipLoc] ~= nil
end

function Owned.DualWields(class, level) return DUAL_WIELD[class] ~= nil and (level or 1) >= DUAL_WIELD[class] end

function Owned.Env(scale, class, level)
    local dualWield = Owned.DualWields(class, level)
    local Scoring = ns.Scoring
    local creature, areas, time
    if scale then creature, areas, time = Scoring.Target() end
    local key = table.concat({
        tostring(scale), tostring(dualWield), tostring(creature), table.concat(areas or {}, ","), tostring(time), tostring(class),
        tostring(level),
    }, "\001")
    if envCache[key] then return envCache[key] end
    local usePawn = scale and Scoring.IsReady() and Scoring.Exists(scale)
    local env = {
        equipped = equippedItem,
        owned = Owned.Where,
        pawnValue = usePawn and function(id) return Scoring.Total(id, scale) end or nil,
        slotValue = usePawn and function(slot) return Scoring.SlotTotal(slot, scale) end or noValue,
        dualWield = dualWield,
        class = class,
        level = level,
        skips = function(id) return Owned.SkipsPair(scale, id) end,
    }
    if usePawn then
        local share = Owned.OffHandShare(class)
        env.offHandCut = function(id) return Scoring.DamageValue(id, scale) * (1 - share) end
        env.partner = function(hand, exclude) return bestPartner(env, hand, exclude) end
        env.offHandScale = Scoring.IsOffHandScale(scale)
    end
    -- don't keep an env made before Pawn was ready
    if usePawn or not scale then envCache[key] = env end
    return env
end

function Owned.Compare(record, info, scale, class, level) return Owned.CompareWith(Owned.Env(scale, class, level), record, info) end

-- cached per record so a redraw only redoes what changed. not while Pawn is still working it out
local function resultsOf(env)
    local owned = Owned.Set()
    if env.resultsFor ~= owned then env.results, env.resultsFor = setmetatable({}, {__mode = "k"}), owned end
    return env.results
end

function Owned.Comparer(scale, class, level)
    local env = Owned.Env(scale, class, level)
    local results = resultsOf(env)
    return function(record, info)
        local cached = results[record]
        if cached and cached.info == info then return cached.result end
        local result = Owned.CompareWith(env, record, info)
        if result.upgradeKnown and not result.provisional or not env.pawnValue then
            results[record] = {info = info, result = result}
        end
        return result
    end
end
