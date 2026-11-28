local _, ns = ...
local L = ns.L
local W, Options = ns.Widgets, ns.Options

local QUESTIE_TEAM = "Aero, Logon, Muehe, TheCrux (BreakBB), Drejjmit, Dyaxler, Cheeq, TechnoHunter, Yttrium"

local function addons()
    return {
        {
            name = "DungeonJournal (ForeverDungeonJournal)",
            by = format(L["By %s"], "Exehn"),
            use = L["Dungeon loot, bosses, quests and PvP rewards."],
        }, {
            name = format(L["%s (comes with %s)"], "QuestieDB", "Questie"),
            by = format(L["By the Questie team: %s and others"], QUESTIE_TEAM),
            use = L["Quest rewards, vendors and creature drops."],
        }, {
            name = "AtlasLoot Classic Forever",
            by = format(L["By %s"], "sliccer"),
            use = L["Raids, crafted gear, reputation, PvP and event rewards, drop chances."],
        }, {
            name = "ALL THE THINGS",
            by = format(L["By %s and the ATT team"], "Crieve"),
            use = L["Dungeon loot, quests, vendors, crafts, reputation, PvP and event rewards."],
        }, {name = "forever-db", by = format(L["By %s"], "fatedfr"), use = L["Crafts, quest rewards, vendors and drop chances."]},
        {name = "SkillUp Forever", by = format(L["By %s"], "cjber"), use = L["The skill each recipe needs on Forever."]},
        {name = "Pawn", by = format(L["By %s"], "Vger"), use = L["Item scores and upgrades."]},
        {name = "GearQuest Forever", by = format(L["By %s"], "weber8210"), use = L["Stat weights for each class and spec."]}, {
            name = format(L["%s (comes with %s)"], "Syndicator", "Baganator"),
            by = format(L["By %s"], "plusmouse"),
            use = L["Items in bags, bank and mail across characters."],
        },
        {name = "Auctionator", by = format(L["By %s"], "plusmouse, Borjamacare"), use = L["Auction prices and shopping lists."]},
        {name = "Attune", by = format(L["By %s"], "CixiDelmont"), use = L["Quest rewards from Wowhead's Forever pages."]},
        {name = "SilverDragon", by = format(L["By %s"], "Kemayo"), use = L["Rare creatures and their loot."]},
    }
end

local function create(parent)
    local head = W.Column(parent, 0, Options.RIGHT + Options.COLUMN)
    head.title(ns.TITLE)
    head.label(format(L["Made by %s"], "Nikyou"))
    head.help(L["It reads its data from these addons. Thanks to their authors!"], 0)
    local list = addons()
    local half = math.ceil(#list / 2)
    local left = W.Column(parent, 0, Options.COLUMN)
    local right = W.Column(parent, Options.RIGHT, Options.COLUMN)
    local function below() return head.y + 6 end
    left.top, right.top = below, below
    for i, addon in ipairs(list) do
        local col = i <= half and left or right
        col.title(addon.name)
        col.label(addon.by)
        col.help(addon.use, 0)
    end
end

table.insert(ns.OptionsTabs, {key = "credits", label = L["Credits"], Create = create})
