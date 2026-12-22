-- source, "who wants it" and auction lines on item tooltips
local _, ns = ...
local L = ns.L

local Tooltip = {}
ns.Tooltip = Tooltip

local MAX_SOURCES = 3
local SOURCE_COLOR = {1, 0.82, 0}
local RECIPE_COLOR = {0.85, 0.85, 0.85}
local MUTED = "|cffaaaaaa"
-- tooltip fonts have no star character
Tooltip.STAR_TEXTURE = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"
Tooltip.STAR = "|T" .. Tooltip.STAR_TEXTURE .. ":12:12|t"

local isSecret = ns.Util.IsSecret

local function muted(inner) return " " .. MUTED .. "(" .. inner .. ")|r" end

local function withNotes(text, notes)
    if #notes > 0 then return text .. muted(table.concat(notes, ", ")) end
    return text
end

-- "21%", "0.1%", "0.05%", "<0.01%"
function Tooltip.ChanceText(chance)
    if chance >= 10 then return format("%d%%", math.floor(chance + 0.5)) end
    if chance >= 0.1 then return (format("%.1f", chance):gsub("%.0$", "")) .. "%" end
    if chance >= 0.01 then return (format("%.2f", chance):gsub("0$", "")) .. "%" end
    return "<0.01%"
end

function Tooltip.DungeonLabel(key, dungeonByKey)
    local dungeon = dungeonByKey and dungeonByKey[key]
    -- its provider may be turned off
    local name = (key ~= nil and ns.DungeonJournal.DungeonName(key)) or (dungeon and dungeon.name) or tostring(key or "?")
    if dungeon and dungeon.levelText then return format("%s (%s)", name, (dungeon.levelText:gsub("%-", "–"))) end
    return name
end

-- " (quest: Name, from level 60)" for a list entry that's also a quest reward
function Tooltip.ViaQuestNote(source)
    if not source.viaQuests then return "" end
    local parts = {format(L["quest: %s"], source.viaQuestName or "?")}
    if source.reqLevel then parts[#parts + 1] = format(L["from level %d"], source.reqLevel) end
    return muted(table.concat(parts, ", "))
end

local function iconText(icon, count)
    if icon == nil or isSecret(icon) then return tostring(count) end
    return format("%d |T%s:0|t", count, tostring(icon))
end

-- coins for gold, the item's or currency's icon with the count for the rest
function Tooltip.PriceText(price)
    if type(price) ~= "table" then return nil end
    local parts = {}
    local currencies = rawget(_G, "C_CurrencyInfo")
    for _, cost in ipairs(price) do
        if cost.money then
            local coins = currencies and ns.Util.SafeCall(currencies.GetCoinTextureString, cost.money)
            parts[#parts + 1] = type(coins) == "string" and not isSecret(coins) and coins or format("%dc", cost.money)
        elseif cost.item then
            local icon = C_Item and select(5, ns.Util.SafeCall(C_Item.GetItemInfoInstant, cost.item))
            parts[#parts + 1] = iconText(icon, cost.count or 1)
        elseif cost.currency then
            local info = currencies and ns.Util.SafeCall(currencies.GetCurrencyInfo, cost.currency)
            parts[#parts + 1] = iconText(type(info) == "table" and info.iconFileID or nil, cost.count or 1)
        elseif cost.honor then
            parts[#parts + 1] = format(L["%d Honor"], cost.honor)
        end
    end
    return #parts > 0 and table.concat(parts, " ") or nil
end

-- FDJ's or the client's battleground name, else the list's own section
function Tooltip.PvPName(source) return ns.DungeonJournal.BattlegroundName(source.pvpKey) or source.section end

-- rank: the client's PVP_RANK_ number (5 to 18), its name for that side (0 Horde, 1 Alliance)
function Tooltip.RankName(rank, faction)
    local name = faction and rawget(_G, "PVP_RANK_" .. rank .. "_" .. (faction == "Horde" and 0 or 1))
    if type(name) == "string" and name ~= "" and not isSecret(name) then return name end
    return format(L["Rank %d"], rank - 4)
end

local function withPrice(text, source)
    local price = Tooltip.PriceText(source.price)
    return price and (text .. "  " .. price) or text
end

local function zonesText(source)
    if source.zones and #source.zones > 0 then return table.concat(source.zones, ", ") .. (source.moreZones and ", ..." or "") end
    return source.zoneName
end

local function levelText(low, high)
    if not low then return nil end
    if not high or high == low then return format(L["level %d"], low) end
    return format(L["level %d–%d"], low, high)
end

-- the client's name once it has the box, else the addon's English one
local function boxName(box)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(box.id)
    if type(name) ~= "string" or isSecret(name) or name == "" then name = box.name end
    -- FDJ has no name for a token no boss drops yet: the next tooltip gets the client's
    if not name and C_Item and C_Item.RequestLoadItemDataByID then ns.Util.SafeCall(C_Item.RequestLoadItemDataByID, box.id) end
    return name or ("#" .. tostring(box.id))
end

-- "in Treat Bag, 2.4%"
local function boxNote(box)
    local text = format(L["in %s"], boxName(box))
    return box.chance and (text .. ", " .. Tooltip.ChanceText(box.chance)) or text
end

-- "4 h", "2 h 30 m", "7 d" in the client's own short units
local function duration(seconds)
    local function unit(name, fallback, value)
        local text = rawget(_G, name)
        return format(type(text) == "string" and text or fallback, value)
    end
    if seconds % 86400 == 0 then return unit("DAY_ONELETTER_ABBR", "%d d", seconds / 86400) end
    local hours, minutes = math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)
    if hours == 0 then return unit("MINUTE_ONELETTER_ABBR", "%d m", minutes) end
    local text = unit("HOUR_ONELETTER_ABBR", "%d h", hours)
    if minutes > 0 then text = text .. " " .. unit("MINUTE_ONELETTER_ABBR", "%d m", minutes) end
    return text
end

-- a vendor that has only a few, one more back every so often
function Tooltip.StockNote(restock) return format(L["limited, every %s"], duration(restock)) end

local function stockText(row)
    if not row.restock then return "" end
    return muted(Tooltip.StockNote(row.restock))
end

-- the trainer rank that teaches a recipe, the client's word for it: up to skill 75 Apprentice, 150 Journeyman, 225
-- Expert, then Artisan (so for every gear trainer recipe forever-db knows a rank for, 169 of them, 2026-12-08). the
-- skill a trainer asks, else the recipe's
local RANKS = {{75, "APPRENTICE"}, {150, "JOURNEYMAN"}, {225, "EXPERT"}, {math.huge, "ARTISAN"}}
local function trainerRank(source)
    local skill = source.trainerSkill or source.skill
    if not skill then return nil end
    for _, rank in ipairs(RANKS) do
        if skill <= rank[1] then
            local word = rawget(_G, rank[2])
            return type(word) == "string" and word ~= "" and word or nil
        end
    end
end

local MAX_BOXES = 2

local function npcText(source, withDungeon)
    local text, notes = nil, {}
    if source.kind == "vendor" then
        text = source.many and format(L["Sold by %d vendors"], source.count or 0)
                 or (source.npcName and format(L["Vendor: %s"], source.npcName)) or L["Vendor"]
        if source.faction then notes[#notes + 1] = source.faction == "Horde" and L["Horde"] or L["Alliance"] end
        if source.box then notes[#notes + 1] = boxNote(source.box) end
        if source.restock then notes[#notes + 1] = Tooltip.StockNote(source.restock) end
    else
        text = source.many and format(L["Dropped by %d creatures"], source.count or 0)
                 or format(L["Drops from: %s"], source.npcName or "?")
        if source.rare then notes[#notes + 1] = L["rare"] end
        notes[#notes + 1] = levelText(source.levelMin, source.levelMax)
    end
    text = withNotes(text, notes)
    text = withPrice(text, source)
    local where = zonesText(source)
    if withDungeon == false or not where then return text end
    return text .. " — " .. where
end

-- these say what they are, no "Drops from" label needed
Tooltip.SELF_LABELLED = {vendor = true, npcDrop = true, container = true}

function Tooltip.SourceText(source, dungeonByKey, withDungeon)
    if source.kind == "vendor" or source.kind == "npcDrop" then return npcText(source, withDungeon) end
    if source.kind == "craft" then
        local name, spec = source.professionName or tostring(source.profession), source.specName
        if not spec and source.trainer then spec = trainerRank(source) end
        if spec and source.skill then return format(L["%s (skill %d, %s)"], name, source.skill, spec) end
        if spec then return format("%s (%s)", name, spec) end
        return source.skill and format(L["%s (skill %d)"], name, source.skill) or name
    end
    if source.kind == "reputation" then
        local name = source.factionName or L["Reputation"]
        local text = source.standing and format("%s: %s", name, ns.AtlasLootLists.StandingName(source.standing)) or name
        return withPrice(text, source) .. Tooltip.ViaQuestNote(source)
    end
    if source.kind == "pvp" then
        local name = Tooltip.PvPName(source)
        local text = name and format(L["PvP: %s"], name) or L["PvP"]
        local notes = {}
        if source.standing then notes[#notes + 1] = ns.AtlasLootLists.StandingName(source.standing) end
        if source.pvpRank then notes[#notes + 1] = Tooltip.RankName(source.pvpRank, source.faction) end
        if source.faction then notes[#notes + 1] = source.faction == "Horde" and L["Horde"] or L["Alliance"] end
        return withPrice(withNotes(text, notes), source) .. Tooltip.ViaQuestNote(source)
    end
    if source.kind == "event" then
        local name = ns.Holidays.EventName(source) or "?"
        return withPrice(format(L["World event: %s"], name), source) .. Tooltip.ViaQuestNote(source)
    end
    if source.kind == "world" then
        local text = source.section and format(L["World drop: %s"], source.section) or L["World drop"]
        local level = levelText(source.levelMin, source.levelMax)
        -- the creatures' levels, not a requirement
        if level then text = text .. muted(format(L["creatures %s"], level)) end
        return text .. Tooltip.ViaQuestNote(source)
    end
    if source.kind == "zoneQuest" then
        local text = format(L["Quest: %s"], source.questName or "?")
        local notes = {}
        if source.reqLevel then notes[#notes + 1] = format(L["from level %d"], source.reqLevel) end
        if source.box then notes[#notes + 1] = boxNote(source.box) end
        text = withNotes(text, notes)
        local where = source.chainPage and ns.DungeonJournal.DungeonName(source.chainPage) or source.zoneName
        if withDungeon == false or not where then return text end
        return text .. " — " .. where
    end
    -- a raid token no addon has a boss for yet
    if source.kind == "token" then return withNotes(boxName(source.token), {L["boss not known yet"]}) end
    if source.kind == "container" then
        local names = {}
        for i = 1, math.min(#source.boxes, MAX_BOXES) do
            local box = source.boxes[i]
            names[i] = boxName(box) .. (box.chance and muted(Tooltip.ChanceText(box.chance)) or "")
        end
        local text = format(L["Container: %s"], table.concat(names, ", "))
        if #source.boxes > MAX_BOXES then text = text .. format(" +%d", #source.boxes - MAX_BOXES) end
        return text
    end
    local where
    if source.kind == "combine" then
        local parts = {}
        for _, part in ipairs(source.parts or {}) do
            local text = part.name or "?"
            if part.bossName then text = text .. muted(ns.DungeonJournal.BossName(part.bossName)) end
            parts[#parts + 1] = text
        end
        where = format(L["Combine: %s"], table.concat(parts, " + "))
        if withDungeon == false or source.dungeon == nil then return where end
        return where .. " — " .. Tooltip.DungeonLabel(source.dungeon, dungeonByKey)
    elseif source.kind == "quest" then
        where = format(L["Quest: %s"], source.questName or source.section or "?")
    elseif source.kind == "trash" then
        local mobs = source.mobs and source.mobs ~= "" and source.mobs or nil
        where = mobs and format(L["Trash: %s"], mobs) or L["Trash"]
    else
        where = ns.DungeonJournal.BossName(source.bossName or "?") or "?"
    end
    local notes = {}
    if source.token then notes[#notes + 1] = boxName(source.token) end
    if source.kind == "rare" then notes[#notes + 1] = L["rare"] end
    if source.kind == "shared" then notes[#notes + 1] = L["shared, low chance"] end
    if source.kind == "probable" then notes[#notes + 1] = L["unconfirmed"] end
    if source.sourceTip and source.sourceTip ~= source.bossName then notes[#notes + 1] = source.sourceTip end
    if source.faction then notes[#notes + 1] = source.faction == "Horde" and L["Horde"] or L["Alliance"] end
    if source.rareDrop then notes[#notes + 1] = L["extremely rare"] end
    -- without a real number FDJ's note says it all
    if source.chance and not (source.chanceGuess and not source.chanceFrom) then
        notes[#notes + 1] = Tooltip.ChanceText(source.chance)
    end
    where = withNotes(where, notes)
    if withDungeon == false or source.dungeon == nil then return where end
    return where .. " — " .. Tooltip.DungeonLabel(source.dungeon, dungeonByKey)
end

local function usable(list, named)
    local out = {}
    for _, row in ipairs(type(list) == "table" and list or {}) do
        if type(row) == "table" and row.usable ~= false and type(row[named]) == "string" then out[#out + 1] = row end
    end
    return out
end

local function withZone(text, row)
    if type(row.zone) == "string" and row.zone ~= "" then return text .. " — " .. row.zone end
    return text
end

local function dropText(label, drop)
    local chance = tonumber(drop.chance)
    if chance then label = label .. muted(Tooltip.ChanceText(chance)) end
    return withZone(label, drop)
end

-- where a craft's recipe item comes from: a vendor, else a quest, else the likeliest drop. SkillUp marks what your
-- side can't get, the others' come already sorted out
function Tooltip.RecipeText(found)
    if type(found) ~= "table" then return nil end
    local vendor = usable(found.vendors, "name")[1]
    if vendor then return withZone(format(L["Recipe: sold by %s"], vendor.name) .. stockText(vendor), vendor) end
    local quest = usable(found.quests, "title")[1]
    if quest then return format(L["Recipe: from quest %s"], quest.title) end
    local best
    for _, drop in ipairs(usable(found.drops, "name")) do
        if not best or (tonumber(drop.chance) or 0) > (tonumber(best.chance) or 0) then best = drop end
    end
    if best then return dropText(format(L["Recipe: drops from %s"], best.name), best) end
    if found.world then return L["Recipe: world drop"] end
    return nil
end

-- every place a craft's recipe comes from, for the row menu's recipe entry
local MAX_RECIPE_LINES = 5
function Tooltip.RecipeLines(found, craft)
    local lines = {}
    local function add(list, text)
        for i, row in ipairs(list) do if i <= MAX_RECIPE_LINES then lines[#lines + 1] = text(row) end end
    end
    if type(found) == "table" then
        add(usable(found.vendors, "name"),
            function(vendor) return withZone(format(L["Sold by %s"], vendor.name) .. stockText(vendor), vendor) end)
        add(usable(found.quests, "title"), function(quest) return format(L["Quest: %s"], quest.title) end)
        local drops = usable(found.drops, "name")
        table.sort(drops, function(a, b) return (tonumber(a.chance) or 0) > (tonumber(b.chance) or 0) end)
        add(drops, function(drop) return dropText(format(L["Drops from: %s"], drop.name), drop) end)
        if found.world then lines[#lines + 1] = L["World drop"] end
    end
    if #lines == 0 then
        lines[1] = craft and craft.trainer and L["Taught by a trainer."] or L["No addon lists where the recipe comes from."]
    end
    return lines
end

-- each faction's or race's copy of a quest makes one line
local MERGED_DROP = {"faction", "zoneKey", "zoneName", "dungeon", "questLevel"}
function Tooltip.MergeQuests(sources)
    local out, byName, copies
    for i, source in ipairs(sources) do
        local name = ns.Index.IsQuest(source) and type(source.questName) == "string" and source.questName:lower()
        local first = name and byName and byName[name]
        if first then
            if not out then
                out = {}
                for j = 1, i - 1 do out[j] = sources[j] end
            end
            copies = copies or {}
            local merged = copies[first]
            if not merged then
                merged = ns.Index.Flat(out[first])
                merged.questIDs, merged.merged = {out[first].questID}, 1
                copies[first] = merged
                out[first] = merged
            end
            merged.merged = merged.merged + 1
            if source.questID then merged.questIDs[#merged.questIDs + 1] = source.questID end
            if source.reqLevel and (not merged.reqLevel or source.reqLevel < merged.reqLevel) then
                merged.reqLevel = source.reqLevel
            end
            for _, field in ipairs(MERGED_DROP) do if merged[field] ~= source[field] then merged[field] = nil end end
        else
            if out then out[#out + 1] = source end
            if name then
                byName = byName or {}
                byName[name] = out and #out or i
            end
        end
    end
    return out or sources
end

-- pure. opts.showAll: Shift is down
function Tooltip.Lines(record, dungeonByKey, opts)
    local lines = {}
    local sources = opts.sources or record.sources
    -- FDJ's line already covers its own loot and quests, not its PvP rewards, its Tier 0.5 page or a token's pieces
    if opts.fdjLineOn then
        local rest = {}
        for _, source in ipairs(sources) do
            -- AtlasLoot's and ATT's own places aren't FDJ's
            local place = source.dungeon and tostring(source.dungeon)
            local fdjQuest = source.kind == "quest" and place and not place:find("^al:") and not place:find("^att:")
            local fdjLoot = source.provider == "fdj" and source.kind ~= "pvp" and not source.chainPage and not source.token
            if source.kind == "probable" or not (fdjLoot or fdjQuest) then rest[#rest + 1] = source end
        end
        sources = rest
    end
    sources = Tooltip.MergeQuests(sources)
    if opts.showSource and #sources > 0 then
        local limit = opts.showAll and #sources or math.min(#sources, MAX_SOURCES)
        local label = L["Drops from: %s"]
        for i = 1, limit do if not ns.Index.DROP_KINDS[sources[i].kind] then label = L["Source: %s"] end end
        for i = 1, limit do
            local text = Tooltip.SourceText(sources[i], dungeonByKey)
            if i > 1 then
                text = "    " .. text
            elseif not Tooltip.SELF_LABELLED[sources[i].kind] then
                text = format(label, text)
            end
            lines[#lines + 1] = {text = text, color = SOURCE_COLOR}
            local recipe =
              opts.recipeSources and sources[i].kind == "craft" and Tooltip.RecipeText(opts.recipeSources(sources[i]))
            if recipe then lines[#lines + 1] = {text = "        " .. recipe, color = RECIPE_COLOR} end
        end
        if limit < #sources then
            lines[#lines + 1] = {text = "    " .. format(L["%d more (Shift)"], #sources - limit), color = {0.6, 0.6, 0.6}}
        end
    end
    -- off by default, Auctionator has its own line
    if opts.auction then lines[#lines + 1] = {text = format(L["Auction: %s"], opts.auction), color = {1, 1, 1}} end
    if opts.showFavourite and opts.who then
        local tiers = {}
        for key in pairs(opts.who) do
            local tier = ns.Favourites.Tier(key)
            if tier then tiers[#tiers + 1] = tier end
        end
        table.sort(tiers, function(a, b) return a.order < b.order end)
        for _, tier in ipairs(tiers) do
            local names = opts.who[tier.key]
            local text = ns.Favourites.IconText(tier.key) .. " " .. tier.label
            -- just your own tier needs no name
            if #names > 0 then text = text .. " — " .. table.concat(names, ", ") end
            lines[#lines + 1] = {text = text, color = tier.color}
        end
    end
    return lines
end

-- a tier with an empty list is yours alone
function Tooltip.WhoNames(who, myKey, others, nameOf)
    local out = {}
    for tier, keys in pairs(who) do
        local names, mine = {}, false
        for _, key in ipairs(keys) do
            if key == myKey then mine = true end
            if others then names[#names + 1] = nameOf(key) end
        end
        if others or mine then
            if not others or (mine and #keys == 1) then names = {} end
            out[tier] = names
        end
    end
    return out
end

local function whoNames(id)
    local others = ns.addon.db.profile.tooltip.otherChars == true
    return Tooltip.WhoNames(ns.Favourites.Who(id), ns.charKey, others, ns.Favourites.CharacterName)
end

local function auctionText(record)
    local price = ns.Auctionator.ForRecord(record, ns.Items.Info(record))
    return price and ns.Auctionator.Text(price, true) or nil
end

-- own: set for FLF's windows. noItem: FDJ adds nothing there
function Tooltip.Add(tooltip, record, own)
    local profile = ns.addon.db.profile
    local index = ns.GetIndex()
    local showSource = own ~= nil or profile.tooltip.allItems == true
    local lines = Tooltip.Lines(record, index and index.dungeonByKey, {
        sources = showSource and (own and own.sources or ns.DoableSources(record.sources, own and own.charKey)) or nil,
        showSource = showSource,
        fdjLineOn = not (own and own.noItem) and ns.DungeonJournal.ItemSourceLineOn(),
        showAll = IsShiftKeyDown(),
        recipeSources = function(craft) return ns.RecipeSources(craft, own and own.charKey) end,
        showFavourite = profile.tooltip.favourite and record.id and record.id > 0,
        who = record.id and record.id > 0 and whoNames(record.id) or nil,
        auction = profile.tooltip.auction and auctionText(record) or nil,
    })
    for _, line in ipairs(lines) do tooltip:AddLine(line.text, line.color[1], line.color[2], line.color[3], true) end
    return #lines
end

local owners = setmetatable({}, {__mode = "k"})
function Tooltip.SetOwn(owner, own) owners[owner] = own end

-- icon and name in its quality's colour, a random bonus's name too. link: the copy meant, else the item's own
function Tooltip.ItemText(id, link)
    if type(link) ~= "string" or isSecret(link) then link = select(2, C_Item.GetItemInfo(id)) end
    local color, name
    if type(link) == "string" and not isSecret(link) then color, name = link:match("^(|c.-)|H.-|h%[(.-)%]|h") end
    if not name then name = ns.Items.Info({key = id, id = id}).name or ("item:" .. id) end
    local text = (color or "|cffffffff") .. name .. "|r"
    local icon = select(5, ns.Util.SafeCall(C_Item.GetItemInfoInstant, id))
    if icon then text = "|T" .. icon .. ":0|t " .. text end
    return text
end

-- the carried item for the other hand beside a two-hander worn, and what the pair is worth. score: the pair's, as
-- the line above prints it
function Tooltip.WithText(compare, score)
    local item = compare and compare.partner
    if not item then return nil end
    local text = Tooltip.ItemText(item.id, item.link) .. "  " .. score
    if item.where == "bank" then text = text .. " " .. L["(bank)"] end
    return format(L["With: %s"], text)
end

-- never chosen: on with Pawn only, so a player without it doesn't get a GearQuest line on every item
function Tooltip.ScoresOn()
    local scores = ns.addon.db.profile.tooltip.scores
    if scores == nil then return ns.Pawn.IsInstalled() end
    return scores == true
end

-- "FLF Enhancement: 200 (215)": FLF's score and, when it differs, the one with the creature type and area picked.
-- beside Pawn's lines only where the numbers aren't Pawn's. {text, right} each, right for Pawn's numbers on the right.
-- link: the copy shown, scored as it is when it has a random bonus. worn: the copy worn, never its own upgrade
function Tooltip.ScoreLines(id, info, link, worn)
    local settings = ns.addon.db.profile.tooltip
    local Pawn, Scoring = ns.Pawn, ns.Scoring
    if not (Tooltip.ScoresOn() and info and info.slot and Scoring.IsReady()) then return {} end
    local copy = ns.Util.RandomBonus(link) and ns.Util.WithoutEnchant(link) or nil
    local shown = Pawn.ShownScales(id, copy)
    local pawnValues, scales = {}, {}
    for _, entry in ipairs(shown or {}) do pawnValues[entry.scale] = entry.value end
    if shown and settings.scoresWithPawn then
        for _, entry in ipairs(shown) do scales[#scales + 1] = entry.scale end
    elseif ns.ActiveScale() then
        scales[1] = ns.ActiveScale()
    end
    local pawnSettings = Pawn.TooltipSettings()
    -- Pawn prints tostring(value) through its format: 11.6499999 shows as 11.7, not 11.6
    local numberFormat = "%." .. (pawnSettings and pawnSettings.digits or 1) .. "f"
    local function shown(value) return format(numberFormat, tostring(value)) end
    local character = ns.Character()
    local withOn = settings.withPartner ~= false
    local lines = {}
    for _, scale in ipairs(scales) do
        local base = copy and Scoring.LinkValue(id, copy, scale) or Scoring.ScoreNow(id, scale)
        local bonus = Scoring.Bonus(id, scale)
        -- the weapons worn and the talents: part of the item's own score here, Pawn never counts them
        base = (type(base) == "number" and base or 0) + Scoring.CharacterValue(id, scale)
        local text = shown(base)
        local pawnValue = pawnValues[scale]
        -- FLF keeps two decimals, so a hundredth apart is the same score
        local differs = pawnValue == nil or math.abs(base - pawnValue) >= 0.01 and shown(pawnValue) ~= text
        local showUpgrade = not pawnSettings or pawnSettings.upgrades
        local compare
        if not worn and (showUpgrade or withOn) then
            compare = ns.Owned.Compare({id = id}, info, scale, character.class, character.level)
        end
        local with = withOn and compare and compare.partner
                       and Tooltip.WithText(compare, Scoring.Color(scale) .. shown(compare.pairValue) .. "|r")
        -- beside a two-hander Pawn has no upgrade for it: the pair's score is FLF's alone, so its line shows
        local paired = with and settings.pairAlways ~= false
        if (base > 0 or bonus ~= 0) and (differs or bonus ~= 0 or paired) then
            if bonus ~= 0 then text = text .. " (" .. shown(base + bonus) .. ")" end
            local line = Scoring.Color(scale) .. "FLF " .. Scoring.TooltipLabel(scale) .. ":  " .. text
            if showUpgrade and compare then
                local upgrade = compare.unique ~= "equipped" and compare.upgrade
                if upgrade and upgrade > ns.Owned.MIN_UPGRADE then
                    local annotation = pawnSettings and pawnSettings.upgradeFormat
                    if annotation then
                        line = format(annotation, line, 100 * upgrade, "")
                    else
                        line = line .. "  |cff00ff00" .. format(L["+%d%% upgrade"], math.floor(100 * upgrade + 0.5)) .. "|r"
                    end
                end
            end
            local left, right = line, nil
            if pawnSettings and pawnSettings.alignRight then
                -- Pawn splits its own the same way, at the last ": "
                local at = line:match(".*():  ")
                if at then left, right = line:sub(1, at - 1), line:sub(1, 10) .. line:sub(at + 3) end
            end
            lines[#lines + 1] = {text = left, right = right}
            if with then lines[#lines + 1] = {text = "  " .. with} end
        end
    end
    return lines
end

-- Pawn adds its lines in hooks on the tooltip's setters, after the game's own lines and the post-calls. FLF's score
-- lines wait for hooks of their own set after Pawn's, so they come last as Pawn's do; a frame later when the tooltip is
-- refreshed without a setter
local SETTERS = {
    "SetBagItem", "SetBuybackItem", "SetHyperlink", "SetInboxItem", "SetInventoryItem", "SetItemByID", "SetItemKey",
    "SetLootItem", "SetLootRollItem", "SetMerchantItem", "SetQuestItem", "SetQuestLogItem", "SetSendMailItem",
    "SetTradePlayerItem", "SetTradeTargetItem", "SetTradeSkillItem", "SetRecipeResultItem",
}
-- the tooltips beside an item that show what's worn, each pair filled by its first one
local COMPARE = {{"ShoppingTooltip1", "ShoppingTooltip2"}, {"ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2"}}
local pendingScores = setmetatable({}, {__mode = "k"})
local settersHooked = false
local scalesChecked = 0

local function isCompare(tooltip)
    for _, pair in ipairs(COMPARE) do if tooltip == rawget(_G, pair[1]) or tooltip == rawget(_G, pair[2]) then return true end end
    return false
end

local function addScores(tooltip, worn)
    local id = pendingScores[tooltip]
    if not id then return end
    pendingScores[tooltip] = nil
    if not tooltip:IsShown() then return end
    local _, link
    local util = rawget(_G, "TooltipUtil")
    if tooltip.GetItem then
        _, link = tooltip:GetItem()
    elseif util and util.GetDisplayedItem then
        -- Forever's comparison tooltips have no GetItem
        _, link = util.GetDisplayedItem(tooltip)
    end
    if isSecret(link) then link = nil end
    -- Pawn has no event for an edited scale, and its window can be open beside FLF's
    if GetTime() - scalesChecked > 1 then
        scalesChecked = GetTime()
        if ns.Scoring.CheckScales() then ns.FireChange("pawn") end
    end
    local lines = Tooltip.ScoreLines(id, ns.Items.Info({key = id, id = id}, true), link, worn)
    for _, line in ipairs(lines) do
        if line.right then
            tooltip:AddDoubleLine(line.text, line.right)
        else
            tooltip:AddLine(line.text)
        end
    end
    if #lines > 0 then tooltip:Show() end
end

-- SetInventoryItem also shows the bank's slots
local function wornSlot(unit, slot) return unit == "player" and type(slot) == "number" and slot >= 1 and slot <= 19 end

local function hookSetters()
    settersHooked = true
    for _, tooltip in ipairs({GameTooltip, ItemRefTooltip}) do
        for _, name in ipairs(SETTERS) do
            if type(tooltip[name]) == "function" then
                hooksecurefunc(tooltip, name,
                               function(self, ...)
                    ns.Guard(addScores, self, name == "SetInventoryItem" and wornSlot(...))
                end)
            end
        end
    end
    -- Classic's compare tooltips are set through SetCompareItem, newer clients' through ProcessInfo
    for _, pair in ipairs(COMPARE) do
        local first, second = rawget(_G, pair[1]), rawget(_G, pair[2])
        for _, tooltip in ipairs({first, second}) do
            if type(tooltip) == "table" and type(tooltip.ProcessInfo) == "function" then
                hooksecurefunc(tooltip, "ProcessInfo", function(self) ns.Guard(addScores, self, true) end)
            end
        end
        if type(first) == "table" and type(first.SetCompareItem) == "function" then
            hooksecurefunc(first, "SetCompareItem", function()
                ns.Guard(addScores, first, true)
                if second then ns.Guard(addScores, second, true) end
            end)
        end
    end
end

-- Pawn and FDJ scan items on hidden tooltips of their own
local function onItemTooltip(tooltip, data)
    local compare = isCompare(tooltip)
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip and not compare then return end
    if type(data) ~= "table" or isSecret(data) then return end
    local id = data.id
    if isSecret(id) or type(id) ~= "number" then return end
    local owner = tooltip.GetOwner and tooltip:GetOwner()
    local own = owner and owners[owner] or nil
    -- FLF's window has its score on the row's own lines
    if not own and id > 0 and Tooltip.ScoresOn() then
        -- hooked once Pawn has hooked, or ours would run first
        if not settersHooked and (ns.Pawn.IsReady() or not ns.Pawn.IsInstalled()) then hookSetters() end
        pendingScores[tooltip] = id
        C_Timer.After(0, function() ns.Guard(addScores, tooltip, compare) end)
    end
    -- the worn item beside: Pawn's and FLF's score lines only
    if compare then return end
    local index = ns.GetIndex()
    local record = index and index.byKey[id]
    if not record then
        -- a favourite no addon lists still gets its tier line
        if not (index and next(ns.Favourites.Who(id))) then return end
        record = {key = id, id = id, sources = {}}
    end
    Tooltip.Add(tooltip, record, own)
end

function Tooltip.Enable()
    if not (TooltipDataProcessor and Enum and Enum.TooltipDataType) then return end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item,
                                            function(tooltip, data) ns.Guard(onItemTooltip, tooltip, data) end)
end
