local _, ns = ...
local L = ns.L

local Menu = {}
ns.Menu = Menu

local function insertLink(link)
    if ChatFrameUtil and ChatFrameUtil.InsertLink then return ChatFrameUtil.InsertLink(link) end
    if ChatEdit_InsertLink then return ChatEdit_InsertLink(link) end
end

local function firstSource(row, record, test)
    for _, source in ipairs(row and row.sources or record.sources) do if test(source) then return source end end
    for _, source in ipairs(record.sources) do if test(source) then return source end end
    return nil
end

local function showEntries(root, row, record, id)
    -- only for what FDJ lists itself
    local fdj = firstSource(row, record, function(source) return source.provider == "fdj" and source.dungeon ~= nil end)
    if fdj and ns.DungeonJournal.CanOpenDungeon() then
        root:CreateButton(L["Show in Dungeon Journal"], function()
            ns.DungeonJournal.OpenDungeon(fdj.dungeon, fdj.bossIndex)
        end)
    elseif fdj and id and ns.DungeonJournal.CanOpenItem() then
        root:CreateButton(L["Show in Dungeon Journal"], function() ns.DungeonJournal.OpenItem(id) end)
    end
    local atlas = firstSource(row, record,
                              function(source) return source.provider == "atlasloot" and ns.AtlasLootLists.CanOpen(source) end)
    if atlas then root:CreateButton(L["Show in AtlasLoot"], function() ns.AtlasLootLists.Open(atlas) end) end
    local quest = firstSource(row, record,
                              function(source) return source.questID ~= nil and ns.Questie.CanOpen(source.questID) end)
    if quest then
        root:CreateButton(format(L["Quest in Questie: %s"], quest.questName or quest.section or "?"),
                          function() ns.Questie.Open(quest.questID) end)
    end
end

local MAX_WAYPOINTS = 3
local function waypointEntries(root, row, record)
    local seen, count = {}, 0
    for _, list in ipairs({row and row.sources or {}, record.sources}) do
        for _, source in ipairs(list) do
            for _, target in ipairs(ns.Waypoints.Targets(source)) do
                local key = target.name .. ":" .. target.mapID
                if count < MAX_WAYPOINTS and not seen[key] then
                    seen[key] = true
                    count = count + 1
                    root:CreateButton(format(L["Waypoint: %s"], target.name), function()
                        ns.Waypoints.Go(target)
                    end)
                end
            end
        end
        if count > 0 then return end
    end
end

-- searching needs the auction house open, the shopping list doesn't
local function auctionEntries(root, record, info)
    local AH = ns.Auctionator
    local name = info.name or record.name
    if not name or not AH.Sellable(info) then return end
    if AH.CanSearch() then root:CreateButton(L["Search in Auctionator"], function() AH.Search(name) end) end
    if AH.CanAddToList() then
        root:CreateButton(L["Add to Auctionator shopping list"], function()
            local result = AH.AddToList(name)
            if result == "present" then
                ns.Print(format(L["Already on shopping list \"%s\"."], AH.SHOPPING_LIST))
            elseif result then
                ns.Print(format(L["Added to shopping list \"%s\"."], AH.SHOPPING_LIST))
            else
                ns.Print(L["Auctionator couldn't add it."])
            end
        end)
    end
end

-- a craft's recipe: hovered, its tooltip and where it comes from; clicked, the same kept open
local function recipeEntries(root, row, record, charKey)
    local craft = firstSource(row, record, function(source) return source.kind == "craft" end)
    if not craft then return end
    local item = craft.recipe or ns.ForeverDB.RecipeItem(craft.spell)
    local name, link
    if item then
        name, link = ns.Util.SafeCall(C_Item.GetItemInfo, item)
        if C_Item.RequestLoadItemDataByID and not name then ns.Util.SafeCall(C_Item.RequestLoadItemDataByID, item) end
    end
    if ns.Util.IsSecret(name) or ns.Util.IsSecret(link) then name, link = nil, nil end
    name = name or ns.Crafts.SpellName(craft.spell)
    local function fill(tooltip)
        if item then
            tooltip:SetItemByID(item)
        else
            tooltip:SetText(name or L["Recipe"])
        end
        tooltip:AddLine(ns.Tooltip.SourceText(craft), 1, 1, 1)
        for _, line in ipairs(ns.Tooltip.RecipeLines(ns.RecipeSources(craft, charKey), craft)) do
            tooltip:AddLine(line, 1, 1, 1, true)
        end
    end
    local button = root:CreateButton(name and format(L["Recipe: %s"], name) or L["Recipe"], function()
        ItemRefTooltip:SetOwner(UIParent, "ANCHOR_PRESERVE")
        fill(ItemRefTooltip)
        ItemRefTooltip:Show()
    end)
    if button and button.SetTooltip then button:SetTooltip(function(tooltip) fill(tooltip) end) end
    if type(link) == "string" and link:find("|H", 1, true) then
        root:CreateButton(L["Link recipe to chat"], function() insertLink(link) end)
    end
end

-- on the scale picked: the item shown beside this one in "With:", and this one if it can be shown beside others
local function pairEntries(root, row, record, info, id)
    local scale = ns.ActiveScale()
    if not scale then return end
    local Owned = ns.Owned
    local character = ns.Character()
    local compare = row and row.compare or Owned.Compare(record, info, scale, character.class, character.level)
    local partner = compare and compare.partner
    local own = id and (Owned.SkipsPair(scale, id) or Owned.Where(id)) and Owned.CanPair(id)
    if not (partner or own) then return end
    local scaleName = ns.Scoring.Color(scale) .. ns.Scoring.Label(scale) .. "|r"
    local function tip(tooltip) tooltip:AddLine(format(L["For %s, this character only."], scaleName), 1, 1, 1, true) end
    root:CreateDivider()
    if partner then
        local text = format(L["Skip %s in pairs"], ns.Tooltip.ItemText(partner.id, partner.link))
        local button = root:CreateButton(text, function() Owned.SetSkipPair(scale, partner.id, true) end)
        if button and button.SetTooltip then button:SetTooltip(tip) end
    end
    if own then
        local function isSkipped() return Owned.SkipsPair(scale, id) end
        local box = root:CreateCheckbox(format(L["Skip in pairs (%s)"], scaleName), isSkipped,
                                        function() Owned.SetSkipPair(scale, id, not isSkipped()) end)
        if box and box.SetTooltip then box:SetTooltip(tip) end
    end
end

-- charKey: an alt picked on the Favourites tab
function Menu.Row(owner, record, row, charKey)
    local info = ns.Items.Info(record)
    local id = record.id and record.id > 0 and record.id or nil
    ns.Widgets.ContextMenu(owner, function(_, root)
        root:CreateTitle(info.name or record.name or "?")
        if id then
            local function isTier(tier) return ns.Favourites.Has(id, tier, charKey) end
            local function setTier(tier) ns.Favourites.SetTier(id, tier, not isTier(tier), charKey) end
            local tiers = ns.Favourites.TiersFor(charKey)
            -- a long list goes in a submenu that scrolls, the menu's other lines stay in reach
            local menu = root
            if #tiers > 15 then
                menu = root:CreateButton(L["Tiers"])
                menu:SetScrollMode(400)
            end
            for _, tier in ipairs(tiers) do
                menu:CreateCheckbox(ns.Favourites.TierColor(tier.key) .. tier.label .. "|r", isTier, setTier, tier.key)
            end
            root:CreateButton(L["New tier..."], function() ns.Options:NewTier(charKey, id) end)
            if ns.Favourites.Get(id, charKey) then
                local function isQuiet() return ns.Favourites.Quiet(id, charKey) end
                local quiet = root:CreateCheckbox(L["Don't notify"], isQuiet,
                                                  function() ns.Favourites.SetQuiet(id, not isQuiet(), charKey) end)
                if quiet and quiet.SetTooltip then
                    quiet:SetTooltip(function(tooltip)
                        tooltip:AddLine(L["No dungeon reminder or drop alert for it."], 1, 1, 1, true)
                    end)
                end
                root:CreateButton(L["Remove from favourites"], function() ns.Favourites.Set(id, nil, charKey) end)
            end
            root:CreateDivider()
        end
        showEntries(root, row, record, id)
        recipeEntries(root, row, record, charKey)
        waypointEntries(root, row, record)
        auctionEntries(root, record, info)
        if info.setID or info.setName then root:CreateButton(L["Show whole set"], function() ns.SetPanel.Show(record) end) end
        local link = ns.Items.Link(record)
        if link and link:find("|H", 1, true) then root:CreateButton(L["Link to chat"], function() insertLink(link) end) end
        root:CreateButton(L["Hide this item"], function()
            ns.addon.db.char.hidden[record.key] = true
            ns.FireChange("filters")
        end)
        -- the bags and bank are the logged-in character's
        if not charKey or charKey == ns.charKey then pairEntries(root, row, record, info, id) end
    end)
end
