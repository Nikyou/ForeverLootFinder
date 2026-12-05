-- by tier, then by farming place or slot. an item in several tiers shows under each
local _, ns = ...
local L = ns.L
local W, Style = ns.Widgets, ns.Style

local ui = {}
local shown -- nil: the logged-in character

local function charKey() return shown or ns.charKey end

local SLOT_ORDER = {}
for i, slot in ipairs(ns.Index.SLOTS) do SLOT_ORDER[slot] = i end

local function characterItems()
    local items = {}
    for _, entry in ipairs(ns.Favourites.Characters()) do
        local data = entry.data
        local text = ns.Favourites.CharacterLabel(entry.key)
        if data.level then text = text .. " |cff9d9d9d" .. data.level .. "|r" end
        items[#items + 1] = {value = entry.key, text = text}
    end
    return items
end

local function create(parent)
    ui.charLabel = W.Label(parent, L["Character:"], 11, Style.MUTED)
    ui.charLabel:SetPoint("TOPLEFT", 4, -6)
    ui.character = W.Dropdown(parent, 200, characterItems, function(value)
        shown = value ~= ns.charKey and value or nil
        ns.FireChange("filters")
    end)
    ui.character:SetPoint("LEFT", ui.charLabel, "RIGHT", 8, 0)
    ui.add = W.Button(parent, L["Add item"], nil, 22, function(self) ns.AddFavourite.Toggle(self) end)
    ui.add:FitWidth()
    ui.add:SetPoint("LEFT", ui.character, "RIGHT", 12, 0)
    W.AddTooltip(ui.add, function(tooltip)
        tooltip:AddLine(L["Add item"])
        tooltip:AddLine(L["Any wearable item, even one no addon lists. It shows only here."], 1, 1, 1, true)
    end)
    ui.export = W.Button(parent, L["Export"], nil, 22, function() ns.Options:ShowFavouritesExport(charKey()) end)
    ui.export:FitWidth()
    ui.export:SetPoint("LEFT", ui.add, "RIGHT", 4, 0)
    ui.import = W.Button(parent, L["Import"], nil, 22, function() ns.Options:ShowFavouritesImport(charKey()) end)
    ui.import:FitWidth()
    ui.import:SetPoint("LEFT", ui.export, "RIGHT", 4, 0)
    ui.fdj = W.Button(parent, L["Import FDJ favourites"], nil, 22, function() ns.Options:ImportFDJ() end)
    ui.fdj:FitWidth()
    ui.fdj:SetPoint("LEFT", ui.import, "RIGHT", 4, 0)
    W.AddTooltip(ui.fdj, function(tooltip)
        tooltip:AddLine(L["Import FDJ favourites"])
        tooltip:AddLine(L["Copies this character's Dungeon Journal favourites once, as \"Nice to have\"."], 1, 1, 1, true)
    end)
    ui.note = W.Label(parent, "", 11, Style.MUTED)
    ui.note:SetPoint("TOPRIGHT", -4, -10)
    ui.filters = W.CheckBox(parent, "", function(on)
        ns.addon.db.profile.favouritesTab.useFilters = on
        ns.FireChange("filters")
    end)
    ui.filters.Text:SetFontObject("GameFontHighlightSmall")
    ui.filters:SetLabel(L["Use filters"])
    ui.filters:SetPoint("RIGHT", ui.note, "LEFT", -(ui.filters.Text:GetStringWidth() + 16), 0)
    W.AddTooltip(ui.filters, function(tooltip)
        tooltip:AddLine(L["Use filters"])
        tooltip:AddLine(L["Off: every favourite shows, whatever the filters say. The search box still works."], 1, 1, 1, true)
    end)
    ui.group = W.Dropdown(parent, 100,
                          function() return {{value = "place", text = L["Place"]}, {value = "slot", text = L["Slot"]}} end,
                          function(value)
        ns.addon.db.profile.favouritesTab.group = value
        ns.FireChange("view")
    end)
    ui.group:SetPoint("RIGHT", ui.filters, "LEFT", -12, 0)
    ui.groupLabel = W.Label(parent, L["Group:"], 11, Style.MUTED)
    ui.groupLabel:SetPoint("RIGHT", ui.group, "LEFT", -8, 0)
    ui.list = ns.SlotTab.CreateList(parent, function(key) ns.MainWindow.SetSort(key) end)
    ui.list:Place(-34, 0, 0, 0)
end

local function refresh(ctx, kinds)
    local index = ns.GetIndex()
    if not index then return end
    if shown and not ns.addon.db.global.characters[shown] then shown = nil end
    local key = charKey()
    ui.character:SetValue(key, true)
    -- FDJ's list is per character, only readable while logged in on it
    ui.fdj:SetShown(key == ns.charKey and ns.Favourites.HasFDJList())

    local favourites = ns.Favourites.List(key)
    local records, total = {}, 0
    for id in pairs(favourites) do
        total = total + 1
        local record = index.byKey[id]
        if record then records[#records + 1] = record end
    end
    -- a favourite the server doesn't know shows anyway: it was picked on purpose
    ctx = ctx or ns.FilterContext(key)
    local useFilters = ns.addon.db.profile.favouritesTab.useFilters == true
    ui.filters:SetChecked(useFilters)
    local rows
    if useFilters then
        local favCtx = setmetatable({showMissing = true}, {__index = ctx})
        rows = ns.MainWindow.Rows(records, nil, key, favCtx)
    else
        rows = {}
        for _, record in ipairs(records) do
            local info = ns.Items.Info(record)
            local name = ns.Util.Lower(info.name or record.name or "")
            if not ctx.hidden[record.key] and (ctx.search == "" or name:find(ctx.search, 1, true)) then
                local status = info.missing and "missing" or (info.loaded and "pass" or "unknown")
                rows[#rows + 1] = {record = record, info = info, status = status, sources = record.sources}
            end
        end
        ns.MainWindow.PrepareRows(rows, ctx)
    end
    -- never drop a favourite silently, even when no addon lists it any more
    for id in pairs(favourites) do
        if type(id) == "number" and id > 0 and not index.byKey[id] then
            local stub = {key = id, id = id, sources = {}, orphan = true}
            local info = ns.Items.Info(stub)
            local status = info.missing and "missing" or (info.loaded and "pass" or "unknown")
            rows[#rows + 1] = {record = stub, info = info, status = status, sources = {}}
        end
    end
    if (kinds and (kinds.tab or kinds.data or kinds.filters)) or ui.requestedFor ~= key then
        ui.requestedFor = key
        local wanted = {}
        for _, row in ipairs(rows) do wanted[#wanted + 1] = row.record end
        ns.Items.Request(wanted, true)
    end
    local function placeOf(source)
        if not source then return "?", L["Other"], 9999 end
        if source.dungeon then
            local dungeon = index.dungeonByKey[source.dungeon]
            local label = ns.Tooltip.DungeonLabel(source.dungeon, index.dungeonByKey)
            return "d:" .. source.dungeon, label, dungeon and dungeon.order or 999
        end
        if source.kind == "craft" then
            return "c:" .. tostring(source.profession), source.professionName or tostring(source.profession), 3000
        end
        if source.kind == "reputation" then
            return "r:" .. tostring(source.factionID), source.factionName or L["Reputation"], 3100
        end
        if source.kind == "pvp" then return "pvp", L["PvP"], 3200 end
        if source.kind == "event" then
            local name = ns.Holidays.EventName(source) or "?"
            return "e:" .. tostring(source.holiday or name), name, 3300
        end
        if source.kind == "world" then return "world", L["World drop"], 3400 end
        if source.kind == "container" then return "container", L["Containers"], 3450 end
        if source.chainPage then return "chain:" .. source.chainPage, ns.DungeonJournal.DungeonName(source.chainPage), 1900 end
        -- vendors and creatures go with their zone's quests
        if (source.kind == "vendor" or source.kind == "npcDrop") and not source.zoneKey then
            if source.kind == "vendor" then return "many:vendor", L["Sold by many vendors"], 3500 end
            return "many:npcDrop", L["Dropped by many creatures"], 3600
        end
        -- by name: QuestieDB keys zones by area, ATT and ForeverDB by map
        return "q:" .. (source.zoneName and ns.Util.Lower(source.zoneName) or tostring(source.zoneKey)),
               source.zoneName or L["Other quests"], 2000 + (source.reqLevel or source.levelMin or source.npcLevel or 0)
    end
    local bySlot = ns.addon.db.profile.favouritesTab.group == "slot"
    ui.group:SetValue(bySlot and "slot" or "place", true)
    local byTier = {}
    for _, row in ipairs(rows) do
        local place, label, order
        if bySlot then
            local slot = row.info.slot
            place, label, order = slot or "?", slot and ns.Labels.Slot(slot) or L["Other"], SLOT_ORDER[slot] or 99
        else
            place, label, order = placeOf(row.sources[1])
            if row.record.orphan then place, label, order = "orphan", L["No source listed"], 99999 end
        end
        for _, tier in ipairs(ns.Favourites.Keys(favourites[row.record.id])) do
            byTier[tier] = byTier[tier] or {order = {}, groups = {}}
            local entry = byTier[tier]
            if not entry.groups[place] then
                entry.groups[place] = {label = label, order = order, rows = {}}
                entry.order[#entry.order + 1] = entry.groups[place]
            end
            table.insert(entry.groups[place].rows, row)
        end
    end
    local list = {}
    for _, tier in ipairs(ns.Favourites.TiersFor(key)) do
        local entry = byTier[tier.key]
        if entry then
            list[#list + 1] = {
                header = ns.Favourites.IconText(tier.key) .. " " .. ns.Favourites.TierColor(tier.key) .. tier.label .. "|r",
            }
            table.sort(entry.order, function(a, b)
                if a.order ~= b.order then return a.order < b.order end
                return a.label < b.label
            end)
            for _, group in ipairs(entry.order) do
                list[#list + 1] = {header = group.label, indent = 1}
                for _, row in ipairs(group.rows) do
                    -- a copy each: an item in two tiers shows each heading's star
                    local copy = {}
                    for k, v in pairs(row) do copy[k] = v end
                    copy.starTier = tier.key
                    list[#list + 1] = copy
                end
            end
        end
    end
    ui.note:SetText(format(L["%d of %d favourites shown"], #rows, total))
    ns.MainWindow.shownCount = #rows
    local empty = total == 0 and L["No favourites yet. Click an item to add it."] or L["No favourites match the filters."]
    local toTop = (kinds and kinds.tab) or ui.shownKey ~= key
    ui.shownKey = key
    ui.list:SetRows(list, ns.MainWindow.RowOptions(key, nil, ctx), empty, toTop)
end

table.insert(ns.MainTabs, {key = "favourites", label = L["Favourites"], Create = create, Refresh = refresh, CharKey = charKey})
