-- interface strings in English, the keys every translation uses
local L = LibStub("AceLocale-3.0"):NewLocale("ForeverLootFinder", "enUS", true)
if not L then return end

-- Core.lua
L["Copy your Dungeon Journal favourites: Favourites tab, \"Import FDJ favourites\"."] = true
L["open the window"] = true
L["open the settings"] = true
L["move the windows back to the centre"] = true
L["add an item (link or ID) to favourites"] = true
L["all item stats from the client"] = true
L["Dungeon Journal data"] = true
L["Usage: /flf fav <item link or ID>"] = true
L["Added to favourites (%s)."] = true
L["Unknown command \"%s\"."] = true
L["Click: loot list"] = true
L["Right-click: settings"] = true
L["Toggle the loot list"] = true
L["Questie data"] = true
L["AtlasLoot and profession data"] = true
L["items not loaded, and why"] = true
L["all dumps but stats"] = true
L["reread the Dungeon Journal, rebuild the lists"] = true
L["Can't read DungeonJournal's loot data. Forever LootFinder may need an update."] = true
L["That item can't be worn."] = true
L["No addon lists where it's from, so it shows only under Favourites."] = true
L["the selected slot's items with no Pawn value, and why"] = true
L["Commands (also /foreverlootfinder):"] = true
L["each addon's state and memory"] = true
L["sets with a version per role: each piece's stats and role"] = true
L["every item: FLF's score beside Pawn's, and the bonus lines read"] = true
L["AtlasLoot's BiS items: stats, equip lines, FLF's score beside Pawn's"] = true

-- Features/Favourites.lua
L["BiS"] = true
L["Must have"] = true
L["Nice to have"] = true
L["The string is empty."] = true
L["Not a favourites string."] = true
L["The string is damaged."] = true
L["Needs a newer Forever LootFinder."] = true
L["%d favourites: %d new, %d tier changed, %d unchanged."] = true
L["From %s."] = true
L["%d new, %d unchanged, %d skipped."] = true
L["and %d more"] = true
L["no ID"] = true
L["Skipped:"] = true

-- Features/Sets.lua

-- Features/Tooltip.lua
L["Quest: %s"] = true
L["Trash: %s"] = true
L["Trash"] = true
L["rare"] = true
L["shared, low chance"] = true
L["unconfirmed"] = true
L["Horde"] = true
L["Alliance"] = true
L["Drops from: %s"] = true
L["%d more (Shift)"] = true
L["%s (skill %d)"] = true
L["from level %d"] = true
L["Source: %s"] = true
L["Reputation"] = true
L["PvP: %s"] = true
L["PvP"] = true
L["World event: %s"] = true
L["World drop: %s"] = true
L["World drop"] = true
L["Container: %s"] = true
L["in %s"] = true
L["quest: %s"] = true
L["level %d"] = true
L["level %d–%d"] = true
L["Sold by %d vendors"] = true
L["Vendor: %s"] = true
L["Dropped by %d creatures"] = true
L["Auction: %s"] = true
L["creatures %s"] = true
L["Combine: %s"] = true
L["extremely rare"] = true
L["%d Honor"] = true
L["Rank %d"] = true
L["Recipe: sold by %s"] = true
L["Recipe: from quest %s"] = true
L["Recipe: drops from %s"] = true
L["Recipe: world drop"] = true
L["%s (skill %d, %s)"] = true
L["Sold by %s"] = true
L["Taught by a trainer."] = true
L["No addon lists where the recipe comes from."] = true
L["+%d%% upgrade"] = true
L["With: %s"] = true
L["(bank)"] = true
L["limited, every %s"] = true
L["boss not known yet"] = true

-- Features/Reminder.lua
L["Favourites in this dungeon"] = true
L["Click to close"] = true

-- Features/DropAlert.lua
L["Favourite dropped (%s)"] = true
L["Favourite dropped: %s (%s)"] = true

-- Features/Dump.lua
L["Ctrl+A, then Ctrl+C to copy."] = true
L["Close"] = true
L["Loading items; the dump opens when done."] = true
L["Stat dump"] = true
L["Dungeon Journal dump"] = true
L["Questie dump"] = true
L["Crafted items dump"] = true
L["Item data dump"] = true
L["Full dump"] = true
L["DungeonJournal isn't installed."] = true
L["Pawn dump"] = true
L["Status dump"] = true
L["Sets dump"] = true
L["Scores dump"] = true
L["Usage: /flf dump stats, fdj, questie, crafts, items, pawn, scores, bis, status, sets or all"] = true

-- Features/ImportExport.lua
L["Not a Forever LootFinder profile string."] = true
L["All display and alert settings"] = true
L["Made with Forever LootFinder %s"] = true

-- Options/Options.lua
L["Settings"] = true
L["Please confirm"] = true
L["Export profile"] = true
L["Copy (Ctrl+C) and share."] = true
L["Import profile"] = true
L["Paste a profile string (Ctrl+V)."] = true
L["Import"] = true
L["Enter a profile name."] = true
L["Profile \"%s\" exists. Overwrite?"] = true
L["Overwrite"] = true
L["Cancel"] = true
L["Import into a new profile or over \"%s\"?"] = true
L["New profile name"] = true
L["Imported"] = true
L["Create profile"] = true
L["Into current"] = true
L["Overwrite \"%s\"?"] = true
L["Export favourites"] = true
L["Favourites of %s. Copy (Ctrl+C) and share."] = true
L["Import favourites"] = true
L["Paste a favourites string (Ctrl+V) for %s."] = true
L["Merge adds new items and keeps your tiers. Overwrite replaces the list."] = true
L["Merge"] = true
L["Nothing new to import."] = true
L["Copy this character's Dungeon Journal favourites as \"Nice to have\"?"] = true
L["Add %s to your favourites? Each slot's best item goes in \"%s\", the rest in \"%s\"."] = true
L["No room for its tiers: delete one first. A character can have %d of its own."] = true
L["New tier"] = true
L["Couldn't make it: the name is empty or taken, or there are %d already."] = true
L["A tier of %s's own. An item can be in several."] = true

-- UI/Labels.lua
L["Head"] = true
L["Neck"] = true
L["Shoulder"] = true
L["Back"] = true
L["Chest"] = true
L["Wrist"] = true
L["Hands"] = true
L["Waist"] = true
L["Legs"] = true
L["Feet"] = true
L["Finger"] = true
L["Trinket"] = true
L["One-hand"] = true
L["Main hand"] = true
L["Two-hand"] = true
L["Off hand"] = true
L["Ranged"] = true
L["Relic"] = true
L["Cloth"] = true
L["Leather"] = true
L["Mail"] = true
L["Plate"] = true
L["Shield"] = true
L["Held in off-hand"] = true
L["Libram"] = true
L["Idol"] = true
L["Totem"] = true
L["One-handed axe"] = true
L["Two-handed axe"] = true
L["Bow"] = true
L["Gun"] = true
L["One-handed mace"] = true
L["Two-handed mace"] = true
L["Polearm"] = true
L["One-handed sword"] = true
L["Two-handed sword"] = true
L["Staff"] = true
L["Fist weapon"] = true
L["Dagger"] = true
L["Thrown"] = true
L["Crossbow"] = true
L["Wand"] = true
L["Weapon skill"] = true
L["Weapon DPS"] = true
L["Vendor"] = true
L["Creature"] = true
L["Unlearned"] = true

-- UI/Row.lua
L["Upgrade"] = true
L["Speed / DPS"] = true
L["Drop %"] = true
L["Source"] = true
L["+%d more"] = true
L["Unique"] = true
L["new"] = true
L["Name"] = true
L["Unique: already equipped"] = true
L["Unique: already owned"] = true
L["Slot empty."] = true
L["Item data still loading."] = true
L["Not in the game data yet"] = true
L["Price"] = true
L["Auction price"] = true
L["No drop chances known yet."] = true
L["Weapon slots only."] = true
L["Columns"] = true
L["Click: sort. Right-click: columns."] = true
L["Auction price: %s"] = true
L["Cheapest random-bonus version."] = true
L["Last seen at auction %d days ago."] = true
L["Not seen at auction for 21+ days."] = true
L["Not on this server: it says the item doesn't exist."] = true
L["Maybe not on this server: it never sent the item."] = true
L["binding"] = true
L["quality"] = true
L["stats"] = true
L["weapon speed"] = true
L["sets only"] = true
L["search"] = true
L["owned"] = true
L["price"] = true
L["drop chance or source"] = true
L["Your filters hide it elsewhere: %s."] = true
L["Above your level filter for now."] = true
L["better"] = true
L["PvP rank"] = true
L["reputation"] = true
L["not an upgrade"] = true
L["Score"] = true
L["Pick a scale at the top."] = true
L["Scores count base stats only; the bonus is random."] = true
L["Scored with its best bonus: %s."] = true
L["Scored as yours: %s."] = true
L["Scores don't count set bonuses."] = true
L["Not scored yet."] = true
L["Source unknown: no addon lists where it comes from."] = true
L["You haven't learned its recipe."] = true
L["Random bonus: which ones it can roll isn't known."] = true
L["(+%d more)"] = true
L["Random bonuses that fit: %s"] = true
L["Random bonuses: %s"] = true
L["No off-hand in your bags or bank."] = true
L["No main hand in your bags or bank."] = true
L["Neither worn trinket has anything the scale scores."] = true
L["Pawn (%s): %s"] = true
L["Best bonus: %s, %s."] = true

-- UI/Menu.lua
L["Remove from favourites"] = true
L["Show in Dungeon Journal"] = true
L["Show whole set"] = true
L["Link to chat"] = true
L["Hide this item"] = true
L["Show in AtlasLoot"] = true
L["Quest in Questie: %s"] = true
L["Waypoint: %s"] = true
L["Search in Auctionator"] = true
L["Add to Auctionator shopping list"] = true
L["Already on shopping list \"%s\"."] = true
L["Added to shopping list \"%s\"."] = true
L["Auctionator couldn't add it."] = true
L["New tier..."] = true
L["Recipe"] = true
L["Recipe: %s"] = true
L["Link recipe to chat"] = true
L["Don't notify"] = true
L["No dungeon reminder or drop alert for it."] = true
L["For %s, this character only."] = true
L["Skip %s in pairs"] = true
L["Skip in pairs (%s)"] = true

-- UI/SetPanel.lua
L["Favourite all pieces"] = true
L["Owned"] = true
L["Source unknown"] = true

-- UI/Filters/FilterBar.lua
L["Attributes"] = true
L["Spell"] = true
L["Physical"] = true
L["Defense"] = true
L["Resistances"] = true
L["Click: want, exclude, any. Right-click: any."] = true
L["Any binding"] = true
L["Bind on pickup only"] = true
L["Bind on equip only"] = true
L["My level + N"] = true
L["Fixed level"] = true
L["Any wanted stat"] = true
L["All wanted stats"] = true
L["All dungeons"] = true
L["None"] = true
L["Armor type"] = true
L["Weapon type"] = true
L["Stats"] = true
L["Has a Use or proc effect"] = true
L["Sources"] = true
L["Rare spawns"] = true
L["Trash drops"] = true
L["Shared loot (low chance)"] = true
L["Unconfirmed drops"] = true
L["Hide the other faction"] = true
L["Max required level"] = true
L["Hide items above this level"] = true
L["My level"] = true
L["My level + 5"] = true
L["Dungeon level"] = true
L["Only dungeons in this level range"] = true
L["Binding"] = true
L["BoE items can also be bought or traded."] = true
L["Weapon speed"] = true
L["Weapons in this speed range (sec)"] = true
L["Other items aren't affected."] = true
L["More"] = true
L["Only set pieces"] = true
L["Hide items I own"] = true
L["Equipped, bags, and bank once opened."] = true
L["Minimum quality"] = true
L["Dungeons"] = true
L["%d dungeons"] = true
L["Max required level: off"] = true
L["Max required level: %d"] = true
L["their level"] = true
L["your level"] = true
L["Max required level: %d (%s + %d)"] = true
L["no armor"] = true
L["no weapons"] = true
L["%d weapon types"] = true
L["All of: %s"] = true
L["Any of: %s"] = true
L["Without: %s"] = true
L["no rares"] = true
L["no trash"] = true
L["no shared loot"] = true
L["with unconfirmed"] = true
L["both factions"] = true
L["dungeons %d–%d"] = true
L["BoP only"] = true
L["BoE only"] = true
L["speed %.1f–%.1f"] = true
L["set pieces"] = true
L["Use or proc"] = true
L["%s or better"] = true
L["name has \"%s\""] = true
L["not owned"] = true
L["upgrades only"] = true
L["Equipped, bags, bank and mail (Syndicator)."] = true
L["Dungeon drops"] = true
L["Dungeon quests"] = true
L["Hide done quests"] = true
L["Not if you still have the item."] = true
L["BoP only from my professions"] = true
L["no dungeon drops"] = true
L["no dungeon quests"] = true
L["no other quests"] = true
L["no crafted"] = true
L["with done quests"] = true
L["Raids and world bosses"] = true
L["Reputation rewards"] = true
L["PvP rewards"] = true
L["World events"] = true
L["World drops"] = true
L["Containers"] = true
L["no raids"] = true
L["no reputation"] = true
L["no PvP"] = true
L["no world events"] = true
L["no world drops"] = true
L["no containers"] = true
L["Hide items for other professions"] = true
L["Like engineering goggles: wearable only with the profession."] = true
L["with other professions' items"] = true
L["Hide cosmetic items"] = true
L["with cosmetic items"] = true
L["All raids"] = true
L["%d raids"] = true
L["Raids"] = true
L["Needs one of these addons:"] = true
L["Places"] = true
L["Quests tied to a raid go with it."] = true
L["Item"] = true
L["Off in Settings, Addons tab."] = true
L["Hide drops rarer than this"] = true
L["Keep drops with unknown chance"] = true
L["AtlasLoot's chances, per boss. Often unknown for trash and shared loot. Quests and crafts aren't affected."] = true
L["drop chance %s or more"] = true
L["no unknown chances"] = true
L["Also hides dungeons and quests above this level."] = true
L["Turn on \"%s\" first."] = true
L["Turn on \"%s\" or \"%s\" first."] = true
L["Sold by vendors"] = true
L["no vendors"] = true
L["Creature drops (outside dungeons)"] = true
L["no creature drops"] = true
L["Max auction price (gold)"] = true
L["Only items with a price"] = true
L["with an auction price"] = true
L["Auctionator's prices from your scans. BoP and unpriced items: hidden by the first box, kept by the max price."] = true
L["Only up to my skill"] = true
L["Hide items above my skill"] = true
L["Only standings I have"] = true
L["my standings"] = true
L["Only ranks I have"] = true
L["my PvP rank"] = true
L["Upgrades only"] = true
L["my battleground standings"] = true
L["Always shown in this tab."] = true
L["Without them, open a profession window to list its items."] = true
L["World rares"] = true
L["no world rares"] = true
L["BoE crafts"] = true
L["Only from my professions"] = true
L["no BoE crafts"] = true
L["Only what I can craft"] = true
L["\"%s\" covers this."] = true
L["Log in on this character once to read its recipes."] = true
L["only what I can craft"] = true
L["Unlearned BoP recipes I can learn"] = true
L["Unlearned BoE recipes I can learn"] = true
L["Unlearned trainer recipes I can learn"] = true
L["Hide other professions' BoE"] = true
L["Random bonus must fit"] = true
L["any random bonus"] = true
L["Same score too"] = true
L["same score too"] = true
L["Cloaks"] = true
L["no cloaks"] = true
L["Necks"] = true
L["no necks"] = true
L["Rings"] = true
L["no rings"] = true
L["Trinkets"] = true
L["no trinkets"] = true
L["Other slots"] = true
L["Armor types don't hide these. They always show in By slot, or when picked in a tab's Slot list."] = true
L["no shields"] = true
L["no off-hand items"] = true
L["no librams"] = true
L["no idols"] = true
L["no totems"] = true

-- UI/MainWindow.lua
L["Item level"] = true
L["Required level"] = true
L["Drop chance"] = true
L["Quality"] = true
L["One stat"] = true
L["Visible scales"] = true
L["Other scales"] = true
L["Search"] = true
L["Sort:"] = true
L["Filters"] = true
L["Reset"] = true
L["Reset filters to class defaults"] = true
L["Paused in combat"] = true
L["%d items"] = true
L["Nothing to list yet."] = true
L["Loading %s items..."] = true
L["Upgrade %"] = true
L["Scale:"] = true
L["Reread scores (after editing a Pawn scale)"] = true
L["Scores..."] = true
L["Creature:"] = true
L["Creature type"] = true
L["Scores count what gear adds against this creature type."] = true
L["Area:"] = true
L["Area type"] = true
L["Scores count what gear adds in the kinds of area ticked."] = true
L["%d picked"] = true
L["Time:"] = true
L["Time of day"] = true
L["Scores count what gear adds at this time of day."] = true
L["Beast"] = true
L["Demon"] = true
L["Dragonkin"] = true
L["Elemental"] = true
L["Giant"] = true
L["Humanoid"] = true
L["Mechanical"] = true
L["Undead"] = true
L["Forest and Grassland"] = true
L["Snowy"] = true
L["Mountainous"] = true
L["Desert"] = true
L["Wasteland"] = true
L["Haunted"] = true
L["Volcanic"] = true
L["Marsh and Swamp"] = true
L["Cavernous or Underground"] = true
L["Strongholds and Cities"] = true
L["Water"] = true
L["Day"] = true
L["Night"] = true
-- the creature, area and time dropdowns' first entry: "None", its own key for the translations
L["None (no creature or area)"] = "None"

-- UI/Tabs/SlotTab.lua
L["No items match the filters."] = true
L["By slot"] = true
L["~ Some of these haven't loaded yet, or aren't scored yet. Open the slot to load them."] = true

-- UI/Tabs/DungeonTab.lua
L["All slots"] = true
L["Click: open in Dungeon Journal"] = true
L["Slot:"] = true
L["Group:"] = true
L["Tank"] = true
L["Healer"] = true
L["Caster"] = true
L["Melee"] = true
L["Share"] = true
L["Export or import this character's favourites, or copy its Dungeon Journal favourites once."] = true
L["Slot"] = true
L["Boss"] = true
L["Skill"] = true
L["Standing"] = true
L["Rank and standing"] = true
L["Place"] = true
L["Combine"] = true
L["List view"] = true
L["One card for the whole tab, without the names it's split by."] = true
L["Rows with names, levels and scores instead of icons."] = true
L["loot list incomplete"] = true
L["Raid, from AtlasLoot"] = true
L["Tier 1 tokens, boss not known yet"] = true
L["From AtlasLoot"] = true
L["Shift-click: waypoint to the entrance"] = true
L["Combined"] = true
L["Raids need DungeonJournal or AtlasLoot."] = true

-- UI/Tabs/FavouritesTab.lua
L["Character:"] = true
L["Export"] = true
L["Import FDJ favourites"] = true
L["Copies this character's Dungeon Journal favourites once, as \"Nice to have\"."] = true
L["%d of %d favourites shown"] = true
L["No favourites match the filters."] = true
L["Favourites"] = true
L["Other"] = true
L["Sold by many vendors"] = true
L["Dropped by many creatures"] = true
L["No source listed"] = true
L["Add item"] = true
L["Any wearable item, even one no addon lists. It shows only here."] = true
L["Use filters"] = true
L["Off: every favourite shows, whatever the filters say. The search box still works."] = true
L["No favourites yet. Right-click an item to add it."] = true

-- Options/GeneralTab.lua
L["Rare"] = true
L["Shared"] = true
L["Quest"] = true
L["Unconfirmed"] = true
L["Random bonus"] = true
L["Faction"] = true
L["Not in game data yet"] = true
L["BoE"] = true
L["Set"] = true
L["Window"] = true
L["Minimap button"] = true
L["Favourite stars"] = true
L["Item tooltips"] = true
L["List"] = true
L["Show items still loading (greyed)"] = true
L["Random-bonus items pass stat filters"] = true
L["Their base stats differ from the drop."] = true
L["Badges on rows"] = true
L["Hidden items"] = true
L["Hidden with \"Hide this item\", this character only."] = true
L["Show one again"] = true
L["Show all again"] = true
L["General"] = true
L["Crafted"] = true
L["Professions: mine first"] = true
L["Dungeons, Raids: hide empty places"] = true
L["Auction price (Auctionator)"] = true
L["For when Auctionator's own price lines are off."] = true
L["Empty columns stay hidden. Also: right-click the list header."] = true
L["Source on all item tooltips"] = true
L["LootFinder's windows always show it."] = true
L["Show items not on this server"] = true
L["Greyed. Missing favourites always show."] = true
L["Favourite tier"] = true
L["Other characters' favourites"] = true
L["Skipped in pairs"] = true
L["Never shown beside another item in \"With:\" or counted in its upgrade. This character only."] = true
L["Shift-click an item, or type its ID and press Enter."] = true

-- Options/AlertsTab.lua
L["Small window"] = true
L["Chat"] = true
L["Off"] = true
L["Dungeon reminder"] = true
L["On entering a dungeon: your favourites there and their bosses."] = true
L["Drop alert"] = true
L["When a favourite drops: loot window, group roll or chat."] = true
L["On-screen notice"] = true
L["Chat line"] = true
L["Sound"] = true

-- Options/FavouritesTab.lua
L["%s (%s %d, %d favourites)"] = true
L["Tiers"] = true
L["From the Dungeon Journal"] = true
L["Characters"] = true
L["Delete character"] = true
L["Delete %s and their favourites?"] = true
L["Delete"] = true
L["Characters are added on login. The current one can't be deleted."] = true
L["Share"] = true
L["The selected character's favourites and tiers, as a string."] = true
L["It has no lists for your class yet."] = true
L["AtlasLoot BiS lists"] = true
L["Makes two tiers for a list, its BiS and its Nice to have: each slot's best item goes in the first, the rest in the second. Nothing is imported until you click."] =
  true
L["Import BiS list"] = true
L["Delete the tier \"%s\"? Its items stay in their other tiers, or stop being favourites."] = true
L["Colour"] = true
L["Adding"] = true
L["Click: rename it or choose an icon"] = true
L["GearQuest guide lists"] = true
L["The Wowhead Forever guide's gear for a spec. Its first pick in each slot starts as \"BiS\", the rest as \"Nice to have\": change any before adding."] =
  true
L["Choose items..."] = true
L["Move down"] = true
L["Move up"] = true
L["BiS, Must have and Nice to have are every character's, the rest the selected one's own. An item can be in several: right-click it. The first of its tiers colours its star."] =
  true
L["New favourites go in this tier:"] = true

-- Options/ProfilesTab.lua
L["Current profile"] = true
L["Profiles hold display and alert settings. Filters and favourites are per character."] = true
L["New profile"] = true
L["Create"] = true
L["Copy from"] = true
L["Copies another profile into this one."] = true
L["Overwrite the current profile with \"%s\"?"] = true
L["Copy"] = true
L["Select a profile"] = true
L["Delete a profile"] = true
L["Delete the profile \"%s\"?"] = true
L["Reset current profile"] = true
L["Reset this profile?"] = true
L["Share this profile as a string. Import asks before replacing."] = true
L["Profiles"] = true

-- Modules/AtlasLoot/Crafts.lua
L["Blacksmithing"] = true
L["Leatherworking"] = true
L["Tailoring"] = true
L["Engineering"] = true
L["Enchanting"] = true
L["Alchemy"] = true
L["Jewelcrafting"] = true
L["Cooking"] = true
L["First Aid"] = true
L["Mining"] = true
L["Herbalism"] = true
L["Skinning"] = true
L["Fishing"] = true

-- UI/Tabs/QuestTab.lua
L["Other quests"] = true
L["%d quests"] = true
L["Install Questie for quests outside dungeons."] = true
L["Reading Questie..."] = true
L["Quests"] = true
L["%s (done)"] = true

-- UI/Tabs/CraftTab.lua
L["Apprentice (1–74)"] = true
L["Journeyman (75–149)"] = true
L["Expert (150–224)"] = true
L["Artisan (225–299)"] = true
L["Master (300+)"] = true
L["Skill unknown"] = true
L["your skill %d"] = true
L["Learned (skill %d)."] = true
L["Not learned: the filter hides its BoP items."] = true
L["Professions"] = true
L["Install forever-db for all crafted items, or open your professions once."] = true

-- Options/AddonsTab.lua
L["Waiting to load..."] = true
L["Reading..."] = true
L["Loaded, but no data found. See /flf dump questie or crafts."] = true
L["Not installed."] = true
L["In use."] = true
L["Addons"] = true
L["Profession window"] = true
L["Dungeon and raid drops"] = true
L["Quest rewards"] = true
L["Crafted items"] = true
L["Knows your gear, bags, bank and mail across sessions. Without it, the bank counts once opened."] = true
L["Crafts, raid and world boss loot, reputation, PvP and event rewards."] = true
L["When addons overlap"] = true
L["Same item, same place (dungeon, quest, profession): the first addon's entry wins."] = true
L["%d crafted, %d other items."] = true
L["Tabs"] = true
L["Show the %s tab"] = true
L["%s (default)"] = true
L["Vendors"] = true
L["Creature drops"] = true
L["Questie's database: quest rewards, vendor goods and creature drops."] = true
L["Waypoints"] = true
L["Auto (TomTom, else map pin)"] = true
L["Game map pin"] = true
L["This client has no map pins."] = true
L["Right-click an item for a waypoint to its source. Shift-click a dungeon name for its entrance."] = true
L["%d quest rewards, %d vendor, %d creature sources."] = true
L["In use: TomTom."] = true
L["In use: the game's map pin."] = true
L["Not available: install TomTom."] = true
L["Price column, sort, filters and shopping list. Prices are from your scans."] = true
L["In use: %d of %d sellable items priced."] = true
L["In use: %d dungeons."] = true
L["Quest rewards from Wowhead's Forever pages. QuestieDB and DungeonJournal come first."] = true
L["Rares and their loot. DungeonJournal and QuestieDB come first."] = true
L["%d quests, %d rewards."] = true
L["%d rares, %d items."] = true
L["Dungeon loot, quests, vendors, crafts, reputation, PvP and event rewards. Fills what the others miss, and gives recipes their skill level on Forever."] =
  true
L["Links every recipe to what it makes, Forever's own included. Creature drops get their chance, mostly Classic's."] = true
L["%d sources, %d places."] = true
L["%d crafts, %d quest rewards, %d vendor and %d creature sources."] = true
L["%d crafts, %d recipe skills."] = true
L["The main source: Forever's dungeons, bosses, dungeon quests and PvP rewards."] = true
L["Gives recipes the skill they need on Forever. For trainer recipes ALL THE THINGS comes first."] = true
L["Vendors you visit"] = true
L["Gear and recipes from every vendor your characters open, for the vendors the addons miss."] = true
L["%d vendors, %d gear items, %d recipes."] = true
L["Drop chances"] = true

-- UI/Tabs/SourceTabs.lua
L["Needs AtlasLoot or ALL THE THINGS."] = true
L["Needs DungeonJournal, AtlasLoot or ALL THE THINGS."] = true

-- Modules/Questie.lua
L["%s (entrance)"] = true
L["Darkmoon Faire"] = true
L["Lunar Festival"] = true
L["Love is in the Air"] = true
L["Noblegarden"] = true
L["Children's Week"] = true
L["Midsummer Fire Festival"] = true
L["Harvest Festival"] = true
L["Hallow's End"] = true
L["Feast of Winter Veil"] = true

-- Modules/Waypoints.lua
L["Waypoint set: %s"] = true

-- UI/Filters/FilterSummary.lua
L["auction price up to %s"] = true

-- Options/CreditsTab.lua
L["By %s"] = true
L["%s (comes with %s)"] = true
L["By the Questie team: %s and others"] = true
L["Quest rewards, vendors and creature drops."] = true
L["Raids, crafted gear, reputation, PvP and event rewards, drop chances."] = true
L["Item scores and upgrades."] = true
L["Items in bags, bank and mail across characters."] = true
L["Auction prices and shopping lists."] = true
L["Made by %s"] = true
L["It reads its data from these addons. Thanks to their authors!"] = true
L["Credits"] = true
L["Quest rewards from Wowhead's Forever pages."] = true
L["Rare creatures and their loot."] = true
L["Dungeon loot, bosses, quests and PvP rewards."] = true
L["By %s and the ATT team"] = true
L["Dungeon loot, quests, vendors, crafts, reputation, PvP and event rewards."] = true
L["Crafts, quest rewards, vendors and drop chances."] = true
L["The skill each recipe needs on Forever."] = true
L["Stat weights for each class and spec."] = true

-- Modules/AtlasLoot/BiS.lua
L["%s, phase %d"] = true

-- UI/AddFavourite.lua
L["%s added (%s)."] = true
L["No known source: it shows only here."] = true
L["no source"] = true
L["Nothing found. Try a link (Shift-click the item) or its ID."] = true
L["Add a favourite"] = true
L["Item name, ID, or Shift-click an item."] = true
L["SoD only"] = true
L["unlikely drop"] = true
L["removed quest"] = true
L["not on this server"] = true
L["Hidden by LootFinder: %s."] = true
L["You can still add it."] = true

-- Modules/Attune.lua
L["Quest %d"] = true

-- UI/Tabs/SetsTab.lua
L["Sets"] = true
L["No set pieces match the filters."] = true

-- Core/Holidays.lua
L["Stranglethorn Fishing Extravaganza"] = true

-- Modules/DungeonJournal.lua
L["Honor & Ranks"] = true

-- Options/DisplayTab.lua
L["Display"] = true
L["Items you have"] = true
L["Tint what I'm wearing"] = true
L["Tint what I own"] = true
L["On every tab. Owned: bags, bank and, with Syndicator, mail."] = true
L["Scores, like Pawn's"] = true
L["In brackets: with the creature, areas and time picked."] = true
L["Only where Pawn shows scores"] = true
L["Each of Pawn's scales, where the number differs from Pawn's."] = true
L["Scores"] = true
L["Pawn's own numbers"] = true
L["Off: LootFinder works out Pawn's scales itself. Faster, and Forever's hit and crit count for spells too."] = true
L["Item for the other hand"] = true
L["Beside a two-hander: \"With:\" under a one-hander's or off-hand's score, the best item for the other hand from your bags or bank and the pair's score."] =
  true
L["Also where the score is Pawn's"] = true
L["Pawn shows no upgrade for these beside a two-hander."] = true

-- UI/Marks.lua
L["Upgrade arrow"] = true
L["Favourite star"] = true
L["Quest mark"] = true
L["Set piece"] = true
L["Recipe not learned"] = true
L["Recipe learned"] = true

-- Options/IconsTab.lua
L["Icon corners"] = true
L["Marks on the item icons of the card tabs: Dungeons, Quests, Professions and the rest. By slot is a list and has none."] = true
L["Click a mark to pick it up, then click in a corner's list to put it there, or anywhere else to take it off. A corner shows the first mark in its list that the item has."] =
  true
L["Add a mark"] = true
L["Default corners"] = true
L["Upgrade arrow: an upgrade for the scale picked at the top. Not shown while \"Upgrades only\" is on, every item there is one."] =
  true
L["Quest mark: a quest gives the item there. Not shown on the Quests tab."] = true
L["Icons"] = true
L["Look"] = true
L["Fade items still loading or not on this server"] = true
L["Sets: fade pieces your filters hide elsewhere"] = true
L["Sets: red for pieces above your level filter"] = true
L["Quality colour border"] = true
L["Size"] = true
L["Icon size"] = true
L["Text size"] = true
L["Default sizes"] = true

-- Options/IconPicker.lua
L["Tier name:"] = true
L["Search:"] = true
L["Default star"] = true

-- UI/GuidePicker.lua
L["Don't add"] = true
L["%d added, %d already there."] = true
L["Add to favourites"] = true
L["%d items from the Wowhead Forever guide. Pick a tier for each, or leave it out."] = true
L["Mixed"] = true
