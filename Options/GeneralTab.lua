local _, ns = ...
local L = ns.L
local W, Options = ns.Widgets, ns.Options

local controls = {}

local function profile() return ns.addon.db.profile end

local function hiddenItems()
    local items = {}
    local index = ns.GetIndex()
    for key in pairs(ns.addon.db.char.hidden) do
        local record = index and index.byKey[key]
        local name = record and (ns.Items.Info(record).name or record.name) or tostring(key)
        items[#items + 1] = {value = key, text = name}
    end
    table.sort(items, function(a, b) return a.text < b.text end)
    return items
end

local function modes()
    return {{value = "window", text = L["Small window"]}, {value = "chat", text = L["Chat"]}, {value = "off", text = L["Off"]}}
end

local function create(parent)
    local left = W.Column(parent, 0, Options.COLUMN)
    left.title(L["Window"])
    controls.minimap = left.check(L["Minimap button"], function(value) ns.addon:SetMinimapButtonShown(value) end)
    controls.stars = left.check(L["Favourite stars"], function(value)
        profile().stars = value
        ns.FireChange("profile")
    end)

    -- By slot and Favourites always show
    left.title(L["Tabs"])
    controls.tabs = {}
    for _, tab in ipairs({
        {key = "dungeon", label = L["Dungeons"]}, {key = "raids", label = L["Raids"]}, {key = "quests", label = L["Quests"]},
        {key = "crafts", label = L["Professions"]}, {key = "reputation", label = L["Reputation"]},
        {key = "pvp", label = L["PvP"]}, {key = "events", label = L["World events"]}, {key = "sets", label = L["Sets"]},
    }) do
        if tab.key ~= "raids" or ns.Index.RAIDS_OPEN then
            controls.tabs[tab.key] = left.check(format(L["Show the %s tab"], tab.label), function(value)
                profile().tabs[tab.key] = value
                ns.FireChange("profile")
            end)
        end
    end

    local right = W.Column(parent, Options.RIGHT, Options.COLUMN)
    right.title(L["Dungeon reminder"])
    right.help(L["On entering a dungeon: your favourites there and their bosses."], 0)
    controls.reminder = W.Dropdown(parent, 220, modes, function(value) profile().reminder.mode = value end)
    right.place(controls.reminder, 34)

    right.title(L["Drop alert"])
    right.help(L["When a favourite drops: loot window, group roll or chat."], 0)
    controls.toast = right.check(L["On-screen notice"], function(value) profile().dropAlert.toast = value end)
    controls.chat = right.check(L["Chat line"], function(value) profile().dropAlert.chat = value end)
    controls.sound = right.check(L["Sound"], function(value) profile().dropAlert.sound = value end)

    right.title(L["Hidden items"])
    right.help(L["Hidden with \"Hide this item\", this character only."], 0)
    controls.hidden = W.Dropdown(parent, 260, hiddenItems, function(key)
        ns.addon.db.char.hidden[key] = nil
        controls.hidden:SetValue(nil)
        ns.FireChange("filters")
    end, L["Show one again"])
    right.place(controls.hidden, 30)
    local all = W.Button(parent, L["Show all again"], nil, 22, function()
        wipe(ns.addon.db.char.hidden)
        controls.hidden:SetValue(nil)
        ns.FireChange("filters")
    end)
    all:FitWidth()
    right.place(all, 30)
end

local function refresh()
    local p = profile()
    controls.minimap:SetChecked(not p.minimap.hide)
    controls.stars:SetChecked(p.stars)
    for key, box in pairs(controls.tabs) do box:SetChecked(p.tabs[key] ~= false) end
    controls.reminder:SetValue(p.reminder.mode)
    controls.toast:SetChecked(p.dropAlert.toast)
    controls.chat:SetChecked(p.dropAlert.chat)
    controls.sound:SetChecked(p.dropAlert.sound)
    controls.hidden:SetValue(nil)
end

table.insert(ns.OptionsTabs, {key = "general", label = L["General"], Create = create, Refresh = refresh})
