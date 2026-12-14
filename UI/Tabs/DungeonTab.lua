-- Dungeons and Raids, in FDJ's order with AtlasLoot's places after
local _, ns = ...
local L = ns.L

-- FDJ's bosses first, in its order; then AtlasLoot's sections it doesn't have, in AtlasLoot's; then the rest
local AFTER_FDJ, UNNAMED, QUESTS, COMBINED = 1000, 2000, 3000, 4000

-- the card for Tier 1 pieces whose token no addon puts on a boss or in a raid (gloves and legs so far)
local TOKENS = {}

-- FDJ's own trash section, not a chest
local function trashName(place)
    for _, boss in ipairs(place and place.bosses or {}) do if boss.kind == "trash" and not boss.chest then return boss.name end end
    return nil
end

local function bossOrder(place, name, source)
    for _, boss in ipairs(place and place.bosses or {}) do if boss.name == name then return boss.index end end
    local index = source.provider == "atlasloot" and (source.bossIndex or source.alBoss) or nil
    return index and AFTER_FDJ + index or UNNAMED
end

-- trash with no name of its own (AtlasLoot's trash list, creatures) joins FDJ's trash section
local function bossGroup(source, ctx, row)
    if source.kind == "token" then
        local slot = row.info.slot
        return slot or "?", slot and ns.Labels.Slot(slot) or L["Other"], ns.Index.SLOT_ORDER[slot] or 99
    end
    if source.kind == "combine" then return L["Combined"], L["Combined"], COMBINED end
    if source.kind == "quest" then
        local label = format(L["Quest: %s"], source.questName or source.section or "?")
        return label, label, QUESTS
    end
    local place = source.dungeon and ctx and ctx.dungeonByKey and ctx.dungeonByKey[source.dungeon]
    local name = source.bossName or source.section
    if not name and source.kind == "trash" then name = trashName(place) or L["Trash"] end
    local label = ns.DungeonJournal.BossName(name or "?")
    return label, label, bossOrder(place, name, source)
end

local function placeEntries(raids)
    return function(cards, _, ctx, index)
        local list, level = {}, ctx.level
        local hideEmpty = ns.addon.db.profile.dungeonTab.hideEmpty
        for _, dungeon in ipairs(index.dungeons) do
            local card = cards[dungeon.key]
            if (dungeon.raid == true) == raids and (card or not hideEmpty) then
                local info = {dungeon.levelText and (dungeon.levelText:gsub("%-", "–")) or ""}
                if dungeon.incomplete then info[#info + 1] = "|cffff8040" .. L["loot list incomplete"] .. "|r" end
                info[#info + 1] = format(L["%d items"], card and card.items or 0)
                local placeKey = dungeon.key
                local bossIndex = dungeon.bosses and dungeon.bosses[1] and dungeon.bosses[1].index or 1
                list[#list + 1] = {
                    title = ns.DungeonJournal.DungeonName(placeKey),
                    info = table.concat(info, "   "),
                    glow = dungeon.levelMin and level >= dungeon.levelMin and level <= (dungeon.levelMax or dungeon.levelMin),
                    dim = card == nil,
                    -- AtlasLoot's places aren't in the Dungeon Journal
                    onClick = function()
                        if IsShiftKeyDown() then
                            local target = ns.Waypoints.EntranceTarget(placeKey)
                            if target then ns.Waypoints.Go(target) end
                        elseif not dungeon.atlasloot then
                            ns.DungeonJournal.OpenDungeon(placeKey, bossIndex)
                        end
                    end,
                    fillTooltip = function(tooltip)
                        tooltip:AddLine(ns.DungeonJournal.DungeonName(placeKey))
                        if dungeon.atlasloot then
                            tooltip:AddLine(dungeon.raid and L["Raid, from AtlasLoot"] or L["From AtlasLoot"], 1, 1, 1)
                        elseif ns.DungeonJournal.CanOpenDungeon() then
                            tooltip:AddLine(L["Click: open in Dungeon Journal"], 1, 1, 1)
                        end
                        if dungeon.location then tooltip:AddLine(dungeon.location, 1, 1, 1) end
                        if ns.Waypoints.EntranceTarget(placeKey) then
                            tooltip:AddLine(L["Shift-click: waypoint to the entrance"], 0.6, 0.8, 1)
                        end
                    end,
                    groups = card and card.list or {},
                }
            end
        end
        local tokens = raids and cards[TOKENS]
        if tokens then
            list[#list + 1] = {
                title = L["Tier 1 tokens, boss not known yet"],
                info = format(L["%d items"], tokens.items),
                groups = tokens.list,
            }
        end
        return list
    end
end

local function placeSpec(key, label, raids)
    return {
        key = key,
        label = label,
        accept = function(source, ctx)
            if source.kind == "token" then return raids end
            local place = source.dungeon and ctx.dungeonByKey[source.dungeon]
            return place ~= nil and (place.raid == true) == raids
        end,
        card = function(source) return source.dungeon or TOKENS end,
        own = {raids and "raid" or "dungeon"},
        groups = {{key = "boss", label = L["Boss"], group = bossGroup}},
        entries = placeEntries(raids),
    }
end

ns.Cards.Tab(placeSpec("dungeon", L["Dungeons"], false))

local raids = placeSpec("raids", L["Raids"], true)
raids.emptyHint = function(index)
    for _, dungeon in ipairs(index.dungeons) do if dungeon.raid then return nil end end
    return L["Raids need DungeonJournal or AtlasLoot."]
end
ns.Cards.Tab(raids)
