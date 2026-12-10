-- ForeverDB (forever-db on CurseForge). read-only. its copy of QuestieDB loses to QuestieDB itself, that one is updated
-- sooner. it's load-on-demand, so it's loaded here when switched on
local _, ns = ...

local ForeverDB = {}
ns.ForeverDB = ForeverDB

local Util = ns.Util
local ADDON, LOCALES = "ForeverDB", "ForeverDB_Locales"
local MAX_EACH = 5 -- more than this make one "many" source, as with QuestieDB
local MANY_SAMPLE, MANY_NPCS, MANY_ZONES = 40, 5, 4
local WORLD_ZONES = 4
-- recipes past this are from a later expansion, the client still has them
local MAX_SKILL = 300
-- Forever's own spells and items start here, a name shared with a classic item goes by it
local FOREVER_SPELL_FIRST, FOREVER_ITEM_FIRST = 1000000, 245000
local RECIPE_CLASS, LEARN_TRIGGER = 9, 6
-- Season of Discovery's creatures, quests and items are still in the data, the same rules as for QuestieDB's
local SOD_NPC_FIRST, SOD_NPC_LAST = 200000, 244999
local SOD_QUEST_FIRST, FOREVER_QUEST_FIRST = 70000, 90000
local SOD_ITEM_FIRST, SOD_ITEM_LAST = 190000, 244999
local DUNGEON_MAP = 4
local CONTINENTS = {[0] = true, [1] = true} -- Eastern Kingdoms and Kalimdor, every other spawn map is an instance
local RARE_RANKS = {[2] = true, [4] = true}
local FACTIONS = {A = "Alliance", H = "Horde"}
local SIDES = {a = "Alliance", h = "Horde"} -- a reputation faction's
local ENGLISH = {enUS = true, enGB = true}

local status = Util.NewStatus("foreverdb", {
    items = 0,
    quests = 0,
    vendors = 0,
    drops = 0,
    chances = 0,
    world = 0,
    crafts = 0,
    trainer = 0,
    implausible = 0,
    sod = 0,
    unused = 0,
    containers = 0,
    reputation = 0,
    pruned = 0,
    ms = 0,
})
local stats = status.counts
local EMPTY = {provider = "foreverdb", entries = {}, areas = {}, instances = {}}
local extra = EMPTY
local recipeItems, recipeOf = {}, {} -- [recipe item] = where it comes from, [spell] = the recipe item that teaches it
local learnedFor -- ATT's state the skill levels came from
local prunedFor -- QuestieDB's list the copies were dropped for, false when there was none

local function data()
    local db = rawget(_G, "ForeverDB")
    if type(db) ~= "table" or type(db.item) ~= "table" or type(db.drop) ~= "table" then return nil end
    return db
end

local function exists(name)
    if not C_AddOns then return false end
    if Util.AddOnLoaded(name) then return true end
    -- switched off in the addon list counts as not there
    local found, _, _, _, reason = Util.SafeCall(C_AddOns.GetAddOnInfo, name)
    return found ~= nil and reason ~= "MISSING" and reason ~= "DISABLED"
end

function ForeverDB.Installed() return data() ~= nil or exists(ADDON) end
function ForeverDB.Enabled() return ns.addon.db.profile.foreverdb ~= false end
function ForeverDB.State() return status.state end
function ForeverDB.Status() return status end
function ForeverDB.Stats() return stats end
function ForeverDB.Entries() return ForeverDB.Enabled() and extra or EMPTY end
function ForeverDB.RecipeItem(spell) return ForeverDB.Enabled() and spell and recipeOf[spell] or nil end
-- it keeps every row QuestieDB has but leaves out the items ATT lists as never implemented: one it knows with no
-- source at all is one of those. nil when it can't tell
function ForeverDB.LeftOut(id)
    local D = ForeverDB.Enabled() and status.state == "done" and data()
    if not D then return nil end
    local row = D.item[id]
    local sold, rewarded, world = D.vend and D.vend[id], D.rew and D.rew[id], D.world and D.world[id]
    return type(row) == "table" and not (D.drop[id] or sold or rewarded or world) or false
end

-- the client's ItemSet table: [set] = its items, [item] = its set. Tier 0.5's role pieces and Forever's newer sets
-- aren't in their own set's list (it has Season of Discovery's copies or items the server doesn't know)
local setItems, setOfItem
local function sets()
    local D = ForeverDB.Enabled() and data()
    if not D then return nil end
    if not setItems then
        setItems, setOfItem = {}, {}
        for id, row in pairs(type(D.iset) == "table" and D.iset or {}) do
            local items = type(row) == "table" and row.items
            if type(id) == "number" and type(items) == "table" and #items > 0 then
                setItems[id] = items
                for _, item in ipairs(items) do if type(item) == "number" then setOfItem[item] = id end end
            end
        end
    end
    return setItems, setOfItem
end

-- the set's size, only when one of ids is in its list: the game's own count once every piece has loaded
function ForeverDB.SetSize(setID, ids)
    local list, setOf = sets()
    if not (list and list[setID]) then return nil end
    for _, id in ipairs(ids) do if setOf[id] == setID then return #list[setID] end end
    return nil
end

function ForeverDB.SetPieces(itemID)
    local list, setOf = sets()
    local items = list and setOf[itemID] and list[setOf[itemID]]
    local first = items and tonumber(items[1])
    if not first or (first >= SOD_ITEM_FIRST and first <= SOD_ITEM_LAST) then return nil end
    return items
end

function ForeverDB.RecipeSources(item)
    local found = ForeverDB.Enabled() and item and recipeItems[item] or nil
    if not found or ns.SourceSwitch("foreverdb", "chances") then return found end
    local drops = {}
    for i, drop in ipairs(found.drops) do drops[i] = {name = drop.name, zone = drop.zone} end
    return {vendors = found.vendors, quests = found.quests, drops = drops, world = found.world}
end

local function list(value)
    if type(value) == "table" then return value end
    return {}
end

-- vlim: [npc] = {[item] = {how many it has, seconds until one more comes back}}. only the time is shown
local function restockOf(D, npcID, item)
    local row = type(D.vlim) == "table" and D.vlim[npcID]
    local limit = type(row) == "table" and row[item]
    local seconds = type(limit) == "table" and tonumber(limit[2])
    return seconds and seconds > 0 and seconds or nil
end

function ForeverDB.Restock(npcID, item)
    local D = ForeverDB.Enabled() and npcID and data()
    return D and restockOf(D, npcID, item) or nil
end

local function npcEntries(out, id, kind, npcIDs, chances, npcOf, zoneName)
    if #npcIDs == 0 then return 0 end
    if #npcIDs <= MAX_EACH then
        for _, npcID in ipairs(npcIDs) do
            local info = npcOf(npcID)
            local entry = {
                id = id,
                kind = kind,
                npcID = npcID,
                npcName = info.name,
                npcs = {npcID},
                zone = info.zone,
                zoneKey = info.zone,
                zoneName = info.zone and zoneName(info.zone),
                instance = info.instance,
            }
            if kind == "vendor" then
                entry.faction, entry.npcLevel = info.faction, info.maxLevel
            else
                entry.levelMin, entry.levelMax, entry.rare = info.minLevel, info.maxLevel, info.rare or nil
                entry.chance = chances and chances[npcID]
            end
            out[#out + 1] = entry
        end
        return #npcIDs
    end
    local entry = {id = id, kind = kind, many = true, count = #npcIDs, npcs = {}, zones = {}}
    local zoneSet, zoneCount, names = {}, 0, {}
    local instance
    for i = 1, math.min(#npcIDs, MANY_SAMPLE) do
        local info = npcOf(npcIDs[i])
        -- the one instance those with one spawn in, Index weighs the rest by their zones
        if info.instance and instance == nil then
            instance = info.instance
        elseif info.instance and info.instance ~= instance then
            instance = false
        end
        if #entry.npcs < MANY_NPCS then entry.npcs[#entry.npcs + 1] = npcIDs[i] end
        if #names < 3 then names[#names + 1] = info.name end
        if info.minLevel and (not entry.levelMin or info.minLevel < entry.levelMin) then entry.levelMin = info.minLevel end
        if info.maxLevel and (not entry.levelMax or info.maxLevel > entry.levelMax) then entry.levelMax = info.maxLevel end
        if info.zone and not zoneSet[info.zone] then
            zoneSet[info.zone] = true
            zoneCount = zoneCount + 1
            local name = zoneName(info.zone)
            if name and #entry.zones < MANY_ZONES then entry.zones[#entry.zones + 1] = name end
        end
    end
    if kind == "npcDrop" and zoneCount >= WORLD_ZONES then
        out[#out + 1] = {id = id, kind = "world", worldDrop = true, levelMin = entry.levelMin, levelMax = entry.levelMax}
        return 1
    end
    entry.moreZones = zoneCount > #entry.zones or nil
    if zoneCount == 1 then
        local zone = next(zoneSet)
        entry.zone, entry.zoneKey, entry.zoneName = zone, zone, zoneName(zone)
    end
    if instance then entry.instance = instance end
    entry.mobs = table.concat(names, ", ") .. (#npcIDs > #names and ", ..." or "")
    out[#out + 1] = entry
    return 1
end

-- "Pattern: Black Whelp Tunic" makes Black Whelp Tunic
local function madeName(recipeName)
    if type(recipeName) ~= "string" then return nil end
    local name = recipeName:match("^[^:]+:%s*(.+)$")
    return name and name:lower() or nil
end

-- a name two items share: the one from the same era as the spell, then the lowest ID
local function pick(ids, spell)
    if not ids then return nil end
    if #ids == 1 then return ids[1] end
    local forever = spell >= FOREVER_SPELL_FIRST
    local best
    for _, id in ipairs(ids) do if (id >= FOREVER_ITEM_FIRST) == forever and (not best or id < best) then best = id end end
    if best then return best end
    for _, id in ipairs(ids) do if not best or id < best then best = id end end
    return best
end

-- pure, for tests: opt holds the client and FDJ lookups. localItems is nil on an English client
function ForeverDB.Read(D, opt)
    local out, counts = {}, {
        items = 0,
        quests = 0,
        vendors = 0,
        drops = 0,
        chances = 0,
        world = 0,
        crafts = 0,
        trainer = 0,
        implausible = 0,
        sod = 0,
        unused = 0,
        containers = 0,
        reputation = 0,
    }
    local checkpoint = opt.checkpoint or function() end
    local areas, instances = {}, {}
    local mapDungeon = {}
    local function zoneOfMap(map)
        if mapDungeon[map] == nil then
            local info = D.umap and D.umap[map]
            local key = false
            if type(info) == "table" and info[3] == DUNGEON_MAP then
                key = opt.dungeonOf(opt.mapName(map) or info[1]) or (info[1] and opt.dungeonOf(info[1])) or false
                if key then areas["m" .. map] = key end
            end
            mapDungeon[map] = key
        end
        return "m" .. map
    end
    local function zoneName(zone)
        local map = tonumber(zone:match("^m(%d+)$"))
        if map then
            local info = D.umap and D.umap[map]
            return opt.mapName(map) or (type(info) == "table" and info[1]) or nil
        end
        return opt.zoneName(tonumber(zone:match("^zone:(%d+)$")))
    end

    -- spw has the instance map of a dungeon creature's spawn. spm often has none for it, or the zone outside
    local function instanceOf(id)
        for _, spawn in ipairs(list(D.spw and D.spw["c" .. id])) do
            local map = type(spawn) == "table" and tonumber(spawn[1])
            if map and not CONTINENTS[map] then
                if instances[map] == nil then
                    local keys = opt.instancePlaces and opt.instancePlaces(map)
                    instances[map] = type(keys) == "table" and keys[1] and keys or false
                end
                return map
            end
        end
        return nil
    end

    local npcCache = {}
    local function npcOf(id)
        local info = npcCache[id]
        if info then return info end
        local row = D.npc[id]
        row = type(row) == "table" and row or {}
        local low, high = tonumber(row[3]), tonumber(row[4])
        local map
        for key in pairs(list(D.spm and D.spm["c" .. id])) do
            if type(key) == "number" and (not map or key < map) then map = key end
        end
        local side = D.nfac and D.nfac[id]
        info = {
            name = opt.npcName(id) or row[1] or ("#" .. id),
            minLevel = low and low > 0 and low or nil,
            maxLevel = high and high > 0 and high or nil,
            rare = RARE_RANKS[row[5]] == true,
            faction = FACTIONS[side],
            zone = map and zoneOfMap(map) or nil,
            instance = instanceOf(id),
        }
        npcCache[id] = info
        return info
    end

    local questCache = {}
    local function questOf(id)
        local info = questCache[id]
        if info ~= nil then return info or nil end
        local row = D.quest[id]
        if type(row) ~= "table" then
            questCache[id] = false
            return nil
        end
        local extraRow = list(D.qx and D.qx[id])
        local races, classes, zone = tonumber(extraRow[1]), tonumber(extraRow[2]), tonumber(extraRow[11])
        zone = zone and zone > 0 and zone or nil
        info = {
            questID = id,
            questName = opt.questName(id) or row[1],
            questLevel = tonumber(row[2]) and row[2] > 0 and row[2] or nil,
            reqLevel = tonumber(row[3]) and row[3] > 0 and row[3] or nil,
            raceMask = races and races > 0 and races or nil,
            classMask = classes and classes > 0 and classes or nil,
            zoneKey = zone and ("zone:" .. zone) or "zone:other",
            zoneName = zone and opt.zoneName(zone) or nil,
        }
        questCache[id] = info
        return info
    end

    local foreverNpcs = {}
    for _, field in ipairs({"qg", "qe"}) do
        for questID, givers in pairs(D[field] or {}) do
            if type(questID) == "number" and questID >= FOREVER_QUEST_FIRST then
                for _, giver in ipairs(list(givers)) do
                    local npc = type(giver) == "string" and tonumber(giver:match("^c(%d+)$"))
                    if npc then foreverNpcs[npc] = true end
                end
            end
        end
    end
    -- an item from SoD's range only counts from a creature a Forever quest uses. the server databases still list
    -- creatures Blizzard took out, named "[UNUSED] Shikar"
    local function keepNpc(npcID, sodItem)
        local row = D.npc[npcID]
        if type(row) == "table" and type(row[1]) == "string" and row[1]:sub(1, 1) == "[" then
            counts.unused = counts.unused + 1
            return false
        end
        if foreverNpcs[npcID] or (not sodItem and (npcID < SOD_NPC_FIRST or npcID > SOD_NPC_LAST)) then return true end
        counts.sod = counts.sod + 1
        return false
    end

    local function boxName(box)
        local row = D.item[box]
        return opt.localItems and opt.localItems[box] or type(row) == "table" and row[1] or nil
    end
    -- idrop: [item] = {box, chance, ...}. a box a quest gives makes the item that quest's reward, one a vendor sells
    -- that vendor's, both naming the box. the rest (lockboxes, fish, gift bags) are one container line
    local function containers(id, sodItem)
        local row = list(D.idrop and D.idrop[id])
        local boxes = {}
        for i = 1, #row - 1, 2 do
            local box, rate = row[i], row[i + 1]
            local boxRow = type(box) == "number" and D.item[box]
            if type(boxRow) == "table" and not (opt.testItem and opt.testItem(boxRow[1])) then
                local named = {id = box, name = boxName(box), chance = type(rate) == "number" and rate > 0 and rate / 100 or nil}
                local given = false
                for _, questID in ipairs(list(D.rew[box])) do
                    local sodQuest = type(questID) == "number" and questID >= SOD_QUEST_FIRST and questID < FOREVER_QUEST_FIRST
                    local quest = type(questID) == "number" and not (sodItem and sodQuest) and questOf(questID)
                    if quest then
                        local entry = {id = id, kind = "zoneQuest", box = named}
                        for key, value in pairs(quest) do entry[key] = value end
                        out[#out + 1] = entry
                        given = true
                    end
                end
                local vendors = {}
                for _, npcID in ipairs(list(D.vend[box])) do
                    if type(npcID) == "number" and keepNpc(npcID, sodItem) then vendors[#vendors + 1] = npcID end
                end
                local first = #out + 1
                if npcEntries(out, id, "vendor", vendors, nil, npcOf, zoneName) > 0 then given = true end
                for j = first, #out do out[j].box = named end
                if given then
                    counts.containers = counts.containers + 1
                else
                    boxes[#boxes + 1] = named
                end
            end
        end
        if #boxes == 0 then return end
        table.sort(boxes, function(a, b) return (a.chance or 0) > (b.chance or 0) end)
        out[#out + 1] = {id = id, kind = "container", boxes = boxes}
        counts.containers = counts.containers + 1
    end

    -- repitem: [faction] = {[standing] = items}, standings from 0 (Hated). the battlegrounds' are PvP rewards, the
    -- PvP readers have those
    local needs = {}
    for factionID, standings in pairs(D.repitem or {}) do
        if type(factionID) == "number" and type(standings) == "table" and not ns.Index.PVP_FACTIONS[factionID] then
            for standing, items in pairs(standings) do
                for _, item in ipairs(type(standing) == "number" and list(items) or {}) do
                    needs[item] = {factionID, standing + 1}
                end
            end
        end
    end
    local function reputation(id)
        local need = needs[id]
        if not need then return end
        local info = D.rfaci and D.rfaci[need[1]]
        out[#out + 1] = {
            id = id,
            kind = "reputation",
            factionID = need[1],
            standing = need[2],
            faction = type(info) == "table" and SIDES[info[1]] or nil,
        }
        counts.reputation = counts.reputation + 1
    end

    local byName = {} -- English, lowercased: gear only
    local gear = {}
    local recipes = {} -- [spell] = recipe item
    for id, row in pairs(D.item) do
        if type(id) == "number" and type(row) == "table" then
            if row[5] == RECIPE_CLASS then
                for _, effect in ipairs(list(D.ieff and D.ieff[id])) do
                    if type(effect) == "table" and effect[2] == LEARN_TRIGGER and type(effect[1]) == "number" then
                        recipes[effect[1]] = recipes[effect[1]] or id
                    end
                end
            elseif opt.equippable(id) and not (opt.testItem and opt.testItem(row[1])) then
                counts.items = counts.items + 1
                gear[id] = true
                if type(row[1]) == "string" then
                    local key = row[1]:lower()
                    byName[key] = byName[key] or {}
                    table.insert(byName[key], id)
                end
                local sodItem = id >= SOD_ITEM_FIRST and id <= SOD_ITEM_LAST
                for _, questID in ipairs(list(D.rew[id])) do
                    local sodQuest = type(questID) == "number" and questID >= SOD_QUEST_FIRST and questID < FOREVER_QUEST_FIRST
                    if sodItem and sodQuest then counts.sod = counts.sod + 1 end
                    local quest = type(questID) == "number" and not (sodItem and sodQuest) and questOf(questID)
                    if quest then
                        local entry = {id = id, kind = "zoneQuest"}
                        for key, value in pairs(quest) do entry[key] = value end
                        out[#out + 1] = entry
                        counts.quests = counts.quests + 1
                    end
                end
                local vendors = {}
                for _, npcID in ipairs(list(D.vend[id])) do
                    if type(npcID) == "number" and keepNpc(npcID, sodItem) then vendors[#vendors + 1] = npcID end
                end
                local first = #out + 1
                counts.vendors = counts.vendors + npcEntries(out, id, "vendor", vendors, nil, npcOf, zoneName)
                for i = first, #out do if out[i].npcID then out[i].restock = restockOf(D, out[i].npcID, id) end end
                local drops, chances = {}, {}
                local dropRow = list(D.drop[id])
                for i = 1, #dropRow - 1, 2 do
                    local npcID, rate = dropRow[i], dropRow[i + 1]
                    if type(npcID) == "number" and keepNpc(npcID, sodItem) then
                        if opt.implausible and opt.implausible(npcOf(npcID), row[3], row[4]) then
                            counts.implausible = counts.implausible + 1
                        else
                            drops[#drops + 1] = npcID
                            -- hundredths of a percent, 0 when unknown
                            if type(rate) == "number" and rate > 0 then
                                chances[npcID] = rate / 100
                                counts.chances = counts.chances + 1
                            end
                        end
                    end
                end
                counts.drops = counts.drops + npcEntries(out, id, "npcDrop", drops, chances, npcOf, zoneName)
                local level = D.world and D.world[id]
                if type(level) == "number" then
                    out[#out + 1] = {id = id, kind = "world", worldDrop = true, levelMin = level > 0 and level or nil}
                    counts.world = counts.world + 1
                end
                containers(id, sodItem)
                if not sodItem then reputation(id) end
            end
        end
        checkpoint()
    end

    -- trainer: [npc] = {t = 2 for professions, need = a specialisation, s = {[spell] = {cost, skill, skill value, level}}}.
    -- a spell there may be the one that teaches the recipe (tspell's learn). the lowest skill any trainer asks, and
    -- the specialisation when every trainer of it needs one
    local trained
    local function trainedFor(spell)
        if not trained then
            trained = {}
            for _, row in pairs(D.trainer or {}) do
                if type(row) == "table" and row.t == 2 and type(row.s) == "table" then
                    local need = opt.isSpec and opt.isSpec(row.need) and row.need or false
                    for teach, info in pairs(row.s) do
                        local taught = D.tspell and type(D.tspell[teach]) == "table" and D.tspell[teach].learn or teach
                        local value = type(info) == "table" and tonumber(info[3])
                        local seen = trained[taught]
                        if not seen then
                            trained[taught] = {value = value, need = need}
                        else
                            if value and (not seen.value or value < seen.value) then seen.value = value end
                            if seen.need ~= need then seen.need = false end
                        end
                    end
                end
            end
        end
        return trained[spell]
    end

    local function craft(spell, id, recipe)
        local skillRow = list(list(D.sla[spell])[1])
        local entry = {
            id = id,
            kind = "craft",
            profession = skillRow[1],
            skill = tonumber(skillRow[3]),
            spell = spell,
            recipe = recipe,
            -- no recipe item teaches it
            trainer = not recipe or nil,
        }
        local taught = not recipe and trainedFor(spell)
        if taught then entry.trainerSkill, entry.spec = taught.value, taught.need or nil end
        out[#out + 1] = entry
        counts.crafts = counts.crafts + 1
    end
    local function craftable(spell)
        local skillRow = list(list(D.sla and D.sla[spell])[1])
        local skill = tonumber(skillRow[3])
        return opt.professions[skillRow[1]] and (not skill or skill <= MAX_SKILL)
    end
    -- a dungeon creature's map is often the zone outside, or none
    local function placeOf(info)
        return info.instance and opt.instanceName and opt.instanceName(info.instance) or info.zone and zoneName(info.zone)
    end

    -- a recipe item's vendors, quests and likeliest droppers, with the side or races each is for
    local function recipeFrom(item)
        local sodItem = item >= SOD_ITEM_FIRST and item <= SOD_ITEM_LAST
        local found, sold = {vendors = {}, quests = {}, drops = {}}, {}
        for _, npcID in ipairs(list(D.vend[item])) do
            if type(npcID) == "number" and keepNpc(npcID, sodItem) then
                local info = npcOf(npcID)
                sold[npcID] = true
                found.vendors[#found.vendors + 1] = {
                    name = info.name,
                    zone = placeOf(info),
                    faction = info.faction,
                    restock = restockOf(D, npcID, item),
                }
            end
        end
        for _, questID in ipairs(list(D.rew[item])) do
            local sodQuest = type(questID) == "number" and questID >= SOD_QUEST_FIRST and questID < FOREVER_QUEST_FIRST
            local quest = type(questID) == "number" and not (sodItem and sodQuest) and questOf(questID)
            if quest then
                found.quests[#found.quests + 1] = {
                    questID = questID,
                    title = quest.questName,
                    raceMask = quest.raceMask,
                    classMask = quest.classMask,
                }
            end
        end
        local dropRow = list(D.drop[item])
        for i = 1, #dropRow - 1, 2 do
            local npcID, rate = dropRow[i], dropRow[i + 1]
            -- its vendors are among the droppers too, with no chance
            if type(npcID) == "number" and not sold[npcID] and keepNpc(npcID, sodItem) then
                local info = npcOf(npcID)
                found.drops[#found.drops + 1] = {
                    name = info.name,
                    zone = placeOf(info),
                    chance = type(rate) == "number" and rate > 0 and rate / 100 or nil,
                }
            end
        end
        table.sort(found.drops, function(a, b) return (a.chance or 0) > (b.chance or 0) end)
        for i = #found.drops, MAX_EACH + 1, -1 do found.drops[i] = nil end
        found.world = type(D.world and D.world[item]) == "number" or nil
        if #found.vendors + #found.quests + #found.drops == 0 and not found.world then return nil end
        return found
    end

    local made = {}
    for spell, recipe in pairs(recipes) do
        local recipeRow = D.item[recipe]
        local id = craftable(spell) and pick(byName[madeName(recipeRow and recipeRow[1])], spell)
        if id then
            made[spell] = true
            craft(spell, id, recipe)
        end
        checkpoint()
    end
    local byItem, bySpell = {}, {}
    for spell in pairs(made) do
        local item = recipes[spell]
        bySpell[spell] = item
        if byItem[item] == nil then byItem[item] = recipeFrom(item) or false end
        checkpoint()
    end
    -- trainers teach the rest: the spell has the item's name, in the client's language. the locale lists every item,
    -- potions and leather too, so only the gear byName has
    local names = byName
    if opt.localItems then
        names = {}
        for id, name in pairs(opt.localItems) do
            if gear[id] and type(name) == "string" then
                local key = (opt.lower or string.lower)(name)
                names[key] = names[key] or {}
                table.insert(names[key], id)
            end
        end
    end
    gear = nil
    if opt.spellName then
        for spell in pairs(D.sla or {}) do
            if type(spell) == "number" and not made[spell] and craftable(spell) then
                local name = opt.spellName(spell)
                local id = name and pick(names[(opt.lower or string.lower)(name)], spell)
                if id then
                    craft(spell, id, nil)
                    counts.trainer = counts.trainer + 1
                end
            end
            checkpoint()
        end
    end
    for map, keys in pairs(instances) do if not keys then instances[map] = nil end end
    return out, counts, areas, instances, byItem, bySpell
end

-- the client's language, from ForeverDB_Locales when it's loaded
local function localeTable()
    if ENGLISH[GetLocale()] then return nil end
    local locales = rawget(_G, "ForeverDBLocale")
    local loc = type(locales) == "table" and type(locales.loc) == "table" and locales.loc[GetLocale()]
    return type(loc) == "table" and loc or nil
end

-- the client names only the factions the character can meet, not the other side's battleground one
function ForeverDB.FactionName(id)
    local loc = ForeverDB.Enabled() and localeTable()
    local name = loc and type(loc.faction) == "table" and loc.faction[id]
    return type(name) == "string" and name or nil
end

-- the client's name, else its own in the client's language; its English table only on an English client
local function factionName(D, id)
    local name = Util.FactionName(id) or ForeverDB.FactionName(id)
    if name then return name end
    name = ENGLISH[GetLocale()] and type(D.rfac) == "table" and D.rfac[id]
    return type(name) == "string" and name or nil
end

local zoneNames = {}
local function zoneName(zone)
    if not zone then return nil end
    if zoneNames[zone] == nil then
        local name = C_Map and Util.SafeCall(C_Map.GetAreaInfo, zone)
        zoneNames[zone] = type(name) == "string" and not Util.IsSecret(name) and name ~= "" and name or false
    end
    return zoneNames[zone] or nil
end

local function mapName(map)
    local info = C_Map and C_Map.GetMapInfo and Util.SafeCall(C_Map.GetMapInfo, map)
    local name = type(info) == "table" and info.name
    return type(name) == "string" and not Util.IsSecret(name) and name ~= "" and name or nil
end

local function realZoneText(map)
    local get = rawget(_G, "GetRealZoneText")
    local name = type(get) == "function" and Util.SafeCall(get, map)
    if type(name) ~= "string" or Util.IsSecret(name) or name == "" then return nil end
    return name
end

-- FDJ knows its dungeons' instance IDs and the wings that share one. the client's name ("Deadmines") for the rest
local function instancePlaces(map)
    local keys = Util.SafeCall(ns.DungeonJournal.MatchInstance, map, realZoneText(map))
    return type(keys) == "table" and keys or nil
end

-- wings share one instance: the whole dungeon's name, as the client gives it
local function instanceName(map)
    local keys = instancePlaces(map)
    if keys and #keys == 1 then return ns.DungeonJournal.DungeonName(keys[1]) or realZoneText(map) end
    return realZoneText(map)
end

local function dungeonOf(name)
    local found = name and ns.DungeonJournal.MatchInstance(nil, name)
    return found and found[1] or nil
end

local function spellName(spell)
    local name
    if C_Spell and C_Spell.GetSpellName then
        name = Util.SafeCall(C_Spell.GetSpellName, spell)
    else
        name = Util.SafeCall(rawget(_G, "GetSpellInfo"), spell)
    end
    return type(name) == "string" and not Util.IsSecret(name) and name ~= "" and name or nil
end

local professions = {}
for id in pairs(ns.Crafts.BY_ID) do professions[id] = true end

local function read()
    local db = data()
    if not db then
        status.state = "nodata"
        return
    end
    status.state, status.error = "scanning", nil
    local loc = localeTable()
    local found, counts, areas, instances, items, spells
    Util.RunSliced(function(checkpoint)
        found, counts, areas, instances, items, spells = ForeverDB.Read(db, {
            equippable = Util.Equippable,
            npcName = function(id) return loc and type(loc.npc) == "table" and loc.npc[id] or nil end,
            questName = function(id) return loc and type(loc.quest) == "table" and loc.quest[id] or nil end,
            zoneName = zoneName,
            mapName = mapName,
            instancePlaces = instancePlaces,
            instanceName = instanceName,
            dungeonOf = dungeonOf,
            spellName = (ENGLISH[GetLocale()] or loc) and spellName or nil,
            localItems = loc and type(loc.item) == "table" and loc.item or nil,
            lower = Util.Lower,
            professions = professions,
            isSpec = function(spell) return ns.Crafts.SPECS[spell] ~= nil end,
            testItem = ns.Index.TestItem,
            implausible = ns.Questie.ImplausibleDrop,
            checkpoint = checkpoint,
        })
    end, function(ok, err, ms)
        if not ok then
            status.error = tostring(err)
            ns.ReportError(err)
        end
        stats.ms, status.ms = ms, ms
        if found then
            for key, value in pairs(counts) do stats[key] = value end
            stats.pruned, prunedFor = 0, nil
            local factions = {}
            for _, entry in ipairs(found) do
                if entry.profession then entry.professionName = ns.Crafts.Name(entry.profession) end
                if entry.spec then entry.specName = ns.Crafts.SpellName(entry.spec) end
                if entry.factionID then
                    if factions[entry.factionID] == nil then
                        factions[entry.factionID] = factionName(db, entry.factionID) or false
                    end
                    entry.factionName = factions[entry.factionID] or nil
                end
            end
            extra = {provider = "foreverdb", entries = found, areas = areas, instances = instances}
            recipeItems, recipeOf = items or {}, spells or {}
            learnedFor = nil
        end
        status.state = found and #found > 0 and "done" or "nodata"
        ns.RebuildIndex()
    end)
end

-- its copy of QuestieDB would lose every overlap to QuestieDB itself, so those entries go once QuestieDB's are in. a
-- creature drop with a chance stays: QuestieDB's entry takes the chance from it, a vendor's limited stock the same
local load
local function key(entry)
    if entry.kind == "zoneQuest" then return entry.questID and (entry.id .. "q" .. entry.questID) end
    if entry.kind == "vendor" or entry.kind == "npcDrop" then
        if entry.many then return entry.id .. entry.kind .. "many" end
        return entry.npcID and (entry.id .. entry.kind .. entry.npcID)
    end
    if entry.kind == "world" then return entry.id .. "world" end
    return nil
end

function ForeverDB.Prune()
    if status.state ~= "done" then return end
    local questie = ns.Questie.Enabled() and ns.Questie.State() == "done" and ns.Questie.Entries() or false
    if prunedFor == questie then return end
    -- pruned for another list: QuestieDB was switched off or its kinds changed, read again
    if prunedFor then
        prunedFor = nil
        return load()
    end
    prunedFor = questie
    if not questie then return end
    local have = {}
    for _, entry in ipairs(questie) do
        local k = key(entry)
        if k then have[k] = true end
    end
    local kept = {}
    for _, entry in ipairs(extra.entries) do
        local k = not (entry.chance or entry.restock) and key(entry)
        if k and have[k] then
            stats.pruned = stats.pruned + 1
        else
            kept[#kept + 1] = entry
        end
    end
    extra = {provider = "foreverdb", entries = kept, areas = extra.areas, instances = extra.instances}
end

-- SkillUp and ATT know the skill each recipe is learned at on Forever, ForeverDB only when it turns yellow
function ForeverDB.ApplySkills()
    local learned = ns.ATT.State() .. tostring(ns.ATT.Enabled()) .. ns.SkillUp.State() .. tostring(ns.SkillUp.Enabled())
    if learnedFor == learned then return end
    learnedFor = learned
    for _, entry in ipairs(extra.entries) do
        if entry.kind == "craft" and entry.spell then
            entry.yellow = entry.yellow or entry.skill
            entry.skill = ns.SkillUp.LearnedAt(entry.spell) or entry.yellow
        end
    end
end

function load()
    if ns.inCombat then return C_Timer.After(2, load) end
    if not data() then Util.SafeCall(C_AddOns.LoadAddOn, ADDON) end
    if not ENGLISH[GetLocale()] and ns.addon.db.profile.foreverdbLocales ~= false and exists(LOCALES)
      and not Util.AddOnLoaded(LOCALES) then Util.SafeCall(C_AddOns.LoadAddOn, LOCALES) end
    ns.Guard(read)
end

-- straight away, still behind the loading screen
function ForeverDB.Init()
    if not (ForeverDB.Installed() and ForeverDB.Enabled()) then
        status.state = "off"
        return
    end
    status.state = "waiting"
    load()
end

function ForeverDB.SetEnabled(value)
    ns.addon.db.profile.foreverdb = value and true or false
    if value and status.state == "off" then ForeverDB.Init() end
    ns.RebuildIndex()
end

function ForeverDB.Loaded() return data() ~= nil end

-- places for waypoints when QuestieDB has none: spm in map units of 0-1000, else spw's world spots placed with umaa
-- (the client's UiMapAssignment: map, continent, area, the 0-1 corners, then world x, y, z low and high)
local MAX_SPOTS = 50
local CONTINENT_MAP, ZONE_MAP = 2, 3
local mapRects
local function rects(D)
    if mapRects then return mapRects end
    mapRects = {}
    for _, row in pairs(list(D.umaa)) do
        row = list(row)
        local map = row[1]
        local info = type(map) == "number" and D.umap and D.umap[map]
        local whole = type(info) == "table" and row[4] == 0 and row[5] == 0 and row[6] == 1 and row[7] == 1
        local minX, minY, maxX, maxY = tonumber(row[8]), tonumber(row[9]), tonumber(row[11]), tonumber(row[12])
        if whole and not mapRects[map] and minX and minY and maxX and maxY and maxX > minX and maxY > minY then
            mapRects[map] = {continent = row[2], kind = info[3], minX = minX, minY = minY, maxX = maxX, maxY = maxY}
        end
    end
    return mapRects
end

-- world x runs north, y west: map x is from the east edge, map y from the north edge
local function onMap(rect, wx, wy) return (rect.maxY - wy) / (rect.maxY - rect.minY), (rect.maxX - wx) / (rect.maxX - rect.minX) end
local function inside(rect, wx, wy) return rect and wx >= rect.minX and wx <= rect.maxX and wy >= rect.minY and wy <= rect.maxY end

-- zone rectangles overlap at the borders: the client says whose ground it is, else the smallest one
local function worldSpot(D, continent, wx, wy)
    local all = rects(D)
    local whole, zone, size
    for map, rect in pairs(all) do
        if rect.continent == continent and inside(rect, wx, wy) then
            if rect.kind == CONTINENT_MAP then
                whole = map
            elseif rect.kind == ZONE_MAP then
                local area = (rect.maxX - rect.minX) * (rect.maxY - rect.minY)
                if not size or area < size then zone, size = map, area end
            end
        end
    end
    if whole and C_Map and C_Map.GetMapInfoAtPosition then
        local found = Util.SafeCall(C_Map.GetMapInfoAtPosition, whole, onMap(all[whole], wx, wy))
        local id = type(found) == "table" and found.mapID
        if type(id) == "number" and not Util.IsSecret(id) and all[id] and all[id].continent == continent
          and inside(all[id], wx, wy) then zone = id end
    end
    if not zone then return nil end
    local x, y = onMap(all[zone], wx, wy)
    return zone, x, y
end

local function entrancesOf(D, area)
    local row = D.dng and D.dng[area]
    if type(row) ~= "table" then return nil end
    local out = {}
    for i = 3, #row do
        local spots = list(row[i])
        for j = 1, #spots - 2, 3 do
            local map, x, y = spots[j], spots[j + 1], spots[j + 2]
            if type(map) == "number" and type(x) == "number" and type(y) == "number" then
                out[#out + 1] = {mapID = map, x = x / 1000, y = y / 1000}
            end
        end
    end
    if #out == 0 then return nil end
    return out, type(row[1]) == "string" and row[1] or nil
end

function ForeverDB.DungeonEntrances(area)
    local D = ForeverDB.Enabled() and data()
    if not D then return nil end
    return entrancesOf(D, area)
end

-- a place's entrance by its name, the client's zone name or forever-db's English one
local entranceNames
function ForeverDB.EntrancesNamed(name)
    local D = ForeverDB.Enabled() and data()
    local squash = ns.AtlasLootLists and ns.AtlasLootLists.Squash
    local wanted = D and squash and squash(name)
    if not wanted then return nil end
    if not entranceNames then
        entranceNames = {}
        for area, row in pairs(list(D.dng)) do
            for _, text in ipairs({zoneName(area) or "", type(row) == "table" and row[1] or ""}) do
                local k = squash(text)
                if k then
                    entranceNames[k] = entranceNames[k] or {}
                    table.insert(entranceNames[k], area)
                end
            end
        end
    end
    local out = {}
    for _, area in ipairs(entranceNames[wanted] or {}) do
        for _, point in ipairs(entrancesOf(D, area) or {}) do out[#out + 1] = point end
    end
    return #out > 0 and out or nil
end

function ForeverDB.Starters(questID)
    local D = ForeverDB.Enabled() and data()
    local out = {}
    for _, ref in ipairs(list(D and D.qg and D.qg[questID])) do
        local kind, id
        if type(ref) == "string" then kind, id = ref:match("^([co])(%d+)$") end
        if kind then out[#out + 1] = {kind = kind == "o" and "Object" or "Npc", id = tonumber(id)} end
    end
    return out
end

-- like QuestieDB's: map points with the name, one inside a dungeon its entrance
local locations = {}
function ForeverDB.Locations(kind, id)
    local D = ForeverDB.Enabled() and type(id) == "number" and data()
    if not D then return {} end
    local ref = (kind == "Object" and "o" or "c") .. id
    if locations[ref] then return locations[ref] end
    local field = kind == "Object" and "obj" or "npc"
    local loc = localeTable()
    local row = D[field] and D[field][id]
    local name = loc and type(loc[field]) == "table" and loc[field][id] or type(row) == "table" and row[1]
    name = type(name) == "string" and name or ("#" .. id)
    local out = {}
    for _, area in ipairs(list(D.ind and D.ind[ref])) do
        local points, dungeon = entrancesOf(D, area)
        local label = format(ns.L["%s (entrance)"], zoneName(area) or dungeon or "?")
        for _, point in ipairs(points or {}) do
            out[#out + 1] = {mapID = point.mapID, x = point.x, y = point.y, name = label}
        end
    end
    if #out == 0 then
        for map, spots in pairs(list(D.spm and D.spm[ref])) do
            spots = list(spots)
            for i = 1, #spots - 1, 2 do
                local x, y = spots[i], spots[i + 1]
                if #out < MAX_SPOTS and type(map) == "number" and type(x) == "number" and type(y) == "number" then
                    out[#out + 1] = {mapID = map, x = x / 1000, y = y / 1000, name = name}
                end
            end
        end
    end
    if #out == 0 then
        -- {continent, x, y, x, y...}; an instance's spawns are no help outside
        for _, spawn in ipairs(list(D.spw and D.spw[ref])) do
            spawn = list(spawn)
            if CONTINENTS[spawn[1]] then
                for i = 2, #spawn - 1, 2 do
                    local map, x, y
                    if #out < MAX_SPOTS and type(spawn[i]) == "number" and type(spawn[i + 1]) == "number" then
                        map, x, y = worldSpot(D, spawn[1], spawn[i], spawn[i + 1])
                    end
                    if map then out[#out + 1] = {mapID = map, x = x, y = y, name = name} end
                end
            end
        end
    end
    locations[ref] = out
    return out
end
