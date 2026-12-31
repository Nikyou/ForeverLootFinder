#### 1.8.3
##### Changed
* GearQuest scales count Use, chance on hit and when-struck effects the way GearQuest scores them.

#### 1.8.2
##### New
* Right-click a row to stop pairing a shield or weapon you don't use. Each scale keeps its own list in Settings, General.

##### Changed
* At level 60, GearQuest scales use its level 60 weights, so scores match its tooltip.

##### Fixed
* A long list of bosses in the dungeon reminder no longer runs past the edge of its window.

#### 1.8.1
##### New
* Filters: a new "Other slots" section hides cloaks, necks, rings or trinkets outside By slot. Shields, off-hand items and relics moved there too.

##### Changed
* Reset is now a red X on the Filters button, shown only when a filter is changed. It keeps your search.
* Area: Forest and Grassland, Marsh and Swamp, and Cavernous or Underground are one choice each, as items name them.

##### Fixed
* Gear crafted at skill 300, such as the Tier 1 pieces, shows its recipe when forever-db is your only crafting addon.
* Crafted gear no longer lists Season of Discovery recipes or copies that can't be made on Forever.
* Onyxia Scale Cloak and Thorium Leggings show their recipe on the right item.

#### 1.8.0
##### New
* Favourites can skip the dungeon reminder and drop alert: right-click one and tick "Don't notify". It shows faded on the Favourites tab.
* Tiers can be put in any order in Settings > Favourites, each character its own. An item's star takes the colour of its first tier.
* BiS, Must have and Nice to have can be renamed: click their star in Settings > Favourites.

##### Changed
* A left click on an item no longer adds or removes a favourite: use the right-click menu.

#### 1.7.8
##### Changed
* Questie's quests, vendors and drops update when another addon corrects Questie's data, without a reload.
* GearQuest scores show as whole numbers, and Pawn scores in the item list show as many decimals as Pawn does.

##### Fixed
* Ticking or unticking Pawn's "Normalize values" on your scale now changes your worn gear's scores too, so upgrades stay right, and FLF picks it up without reopening its window.
* Scores no longer show 0.1 apart from Pawn's for the same item.

#### 1.7.7
##### Changed
* Scores count "+N Weapon Damage": on a weapon for its own hits, on other gear for the weapons you wear.

##### Fixed
* The drop alert shows the item in its quality colour.
* Scores count crit for melee and ranged attacks or for spells only (Blackhand's Breadth, Eye of the Beast), ranged hit and off-hand hit, by how much your scale values attacks and spells.

#### 1.7.6
##### New
* The Favourites tab shows icons, a card per tier. Tick List view for the rows.
* Scores can count gear that gives more at Night, by Day or on Water: pick the time in the new Time dropdown and tick Water under Area.

##### Changed
* Area takes several kinds at once, as a place can be forest, mountainous and snowy.
* With GearQuest, items with a random bonus ("of the Owl") score with their best bonus for your scale; a copy you own scores as it is.
* Importing an AtlasLoot BiS list makes two tiers: BiS with each slot's best item, Nice to have with the rest.
* Characters can have up to 100 tiers of their own, up from 12.
* The dungeon reminder and the drop alert skip favourites you already have.

##### Fixed
* Tier 1 pieces show only your class's token quest.
* GearQuest 1.5 scores count resistances and spell penetration again.
* Quel'Serrar's quest shows only for warriors and paladins.
* Items in the dungeon reminder show in their quality colour, not white.

#### 1.7.5
##### Changed
* The Sets tab shows raid pieces even with "Raids and world bosses" off, like the Raids tab, so Tier 1 sets are whole.

##### Fixed
* Hyjal Summit no longer shows AtlasLoot's list of items with no known boss as if it were a boss.
* Weapon scores no longer come out a tenth off.

#### 1.7.4
##### New
* The Raids tab has a card for Tier 1 pieces whose token no boss is known to drop yet, like the gloves and legs.

##### Changed
* Tier 1 sets show their spec beside the name, like Tier 0.5 sets.
* The Sets tab and set window no longer show a piece count, and item tooltips no longer repeat the set line.

##### Fixed
* Tier 1 sets show as one set each in the Sets tab, instead of splitting off a piece as another spec.

#### 1.7.3
##### New
* Tier 1 pieces are listed under the raid boss that drops their token, with the token's name and drop chance, and the quest that turns the token into the piece. Pieces whose token no boss is known to drop yet are listed too.

#### 1.7.2
##### Fixed
* Raid items that DungeonJournal lists without an item ID no longer show twice when another addon knows them.
* On Russian clients, sorting by name ignores capital letters, and an item's class or race list is matched whatever its capitals.

#### 1.7.1
##### New
* Waypoints to quest givers, vendors and dungeon entrances work without Questie, from forever-db.

##### Changed
* Very rare drop chances show down to 0.01%, like "0.05%", instead of "<0.1%".

##### Fixed
* Some items' extra stats in an area or against a creature type, like doubled spell power in Snowy areas, count in their score again.

#### 1.7.0
##### New
* Raids are back with Forever's own: Barrow Deeps, Hyjal Summit and Onyxia's Lair, with their loot from DungeonJournal, AtlasLoot and forever-db. Classic's raids and world bosses stay hidden.
* Reputation rewards from forever-db with the standing they need, Forever's new faction vendors included.
* Vendors that have only a few of an item say so in the tooltip, with how often one comes back: "limited, every 4 h". Recipe vendors too.
* Trainer recipes show which trainer rank teaches them, like "skill 165, Expert", or the specialisation they need.
* "Strongholds and Cities" in the Area list, for gear that does more there.

##### Changed
* Grouped by boss, the Dungeons and Raids tabs list the bosses in DungeonJournal's order, with trash and quests after them.

##### Fixed
* Quest rewards that a vendor also sells, like Tier 0.5 gloves, no longer get past the level limit before you can do the quest.
* With the latest AtlasLoot, its dungeon loot and drop chances were missing and its new raids showed up as dungeons.
* Trash drops only AtlasLoot or forever-db know now go in the same Trash group as DungeonJournal's, not a second one.
* With a creature type or area picked, items whose effect only happens sometimes, like Soulrip Staff, no longer score it as extra spell damage.

#### 1.6.2
##### New
* Tier 0.5 pieces show which step of DungeonJournal's Tier 0.5 quest chain gives them, and the box they come in. On the Sets tab each role's version is its own set, with its talent tree's name and icon.
* Gear from containers: a quest or vendor that gives a box says so, and gear found only in boxes like gift bags or fish is listed, with a "Containers" filter.
* The card tabs can group items by slot, put a whole tab on one card ("Combine") and show rows instead of icons ("List view"). Favourites can go by slot under each tier.

##### Fixed
* "Unlearned BoP/BoE recipes I can learn" go by the recipe itself: patterns you can trade under BoE, patterns that bind under BoP. Trainer recipes have their own box.
* Resizing the window could suddenly make it very wide.
* The Sets tab could show a wrong piece count, like "6 of 2 pieces".

#### 1.6.1
##### New
* Weapons are scored as a pair: beside a two-hander, a one-hander or off-hand counts your best item for the other hand from bags or bank.
* "Upgrades only" can also show items with the same score.

##### Changed
* Upgrades follow Pawn 2.14.11: a worn item the scale gives nothing for, like a "Use:" trinket, no longer makes everything for that slot an upgrade.

##### Fixed
* On Pawn's "Rogue: Off Hand" scale, a fast but weak dagger showed as an upgrade over your main-hand weapon.
* Items less than half a percent better showed an upgrade arrow and "+0% upgrade".
* The item you wear had no LootFinder score when comparing, and could show as an upgrade over your other ring or trinket.
* With Syndicator, bank items didn't count as owned until you opened the bank.

#### 1.6.0
##### New
* Pick a creature type and an area beside the scale: scores then count gear that's stronger against Undead, in Forest areas and the like.
* Scores on every item's tooltip, like Pawn's (Settings > Display).
* Crafted gear: "Only what I can craft" from your learned recipes, a "BoE crafts" filter and a mark on learned recipes. Specialisations like Armorsmith count in the skill filters. Right-click a crafted item for its recipe and where to get it.
* Choose which of each addon's lists LootFinder uses on the Addons tab, forever-db's mostly Classic drop chances too.
* A "World rares" filter.
* Add GearQuest Forever's guide gear for your spec to your favourites.
* Gear you wear or own is tinted on every tab.

##### Changed
* LootFinder scores Pawn's scales itself: faster, and Forever's hit and crit count for casters too. Pawn's own numbers are an option in Settings > Display.
* With GearQuest Forever, random-bonus items pass the stat filters only when a bonus they can roll fits.
* Lists show right away after an update and catch up as you look.

##### Fixed
* Random-bonus gear you wear or carry showed without its bonus.
* Gear and vendors that aren't in Forever showed up as sources.
* Filters greyed out without Questie or AtlasLoot even when another addon lists the items.
* A "0" card on the Professions tab.
* Items that aren't on the server flashed up in the lists for a moment after every reload.

#### 1.5.2
##### New
* Marks in the corners of item icons on the Dungeons, Quests and other card tabs: an upgrade arrow, a quest mark for items a quest gives, and owned, BoE and set piece marks. Pick what goes in each corner on the new Icons settings page, along with the icon and text size and which items fade.
* Favourite tiers of your own for each character, named and coloured as you like. Any tier, BiS and the others too, can show an icon of your choice instead of the star. An item can be in several tiers at once: right-click it to tick them.

##### Changed
* A new look for the settings window: pages listed on the left, every addon on a card of its own, and alerts now on the General page.
* The Favourites tab shows every favourite whatever the filters say. Tick "Use filters" on the tab to filter it again.

##### Fixed
* GearQuest scores counting ranged attack power for classes other than hunters.
* Dungeon cards still saying the loot list is incomplete after DungeonJournal dropped that note.

#### 1.5.1
##### New
* Crafted gear shows where to get its recipe: who sells it, the quest that gives it, or what drops it and where.
* Remembers the gear and recipes sold by every vendor your characters visit, so vendors the addons don't list yet show too. You can turn it off on the Addons tab.

#### 1.5.0
##### New
* SkillUp Forever support: crafted gear shows the skill its recipe needs on Forever.
* GearQuest Forever support: its stat weights for every spec are scales next to Pawn's, and work without Pawn.
* Prices for items you buy, in gold or the currency you pay with (Tarnished Undermine Reals, Darkmoon Faire tickets).
* PvP rewards from every battleground, Darkspear Islands included, plus Forever's Premier gear, rank rewards and rank 14 weapons, with their Honor and Mark costs.
* "Only standings I have" under PvP rewards: hides battleground rewards your standing can't buy yet.

##### Changed
* The PvP tab has a card per battleground and one for Honor & Ranks, grouped by the standing or rank each item needs.
* Holiday rewards show under their holiday on the World events tab.
* The Sets tab and the set window show every piece of a set, marking pieces with no known source.
* With Questie, quests that were never in the game or were removed are hidden.
* Raids and world bosses are hidden until Forever opens its raids: the addons only have classic's loot for them.
* The Dungeons, Quests, Professions, Reputation, PvP and World events tabs always list their own items, whatever that source's filter says.

##### Fixed
* Battleground reputation rewards showing under Reputation instead of PvP.
* Some quests missing, holiday quests among them.
* AtlasLoot's world events and world epics missing since 1.4.3.
* AtlasLoot's dungeon quest rewards showing as trash drops on non-English clients.
* Drops showing a second time in the wrong wing of Dire Maul, Scarlet Monastery, Blackrock Spire or Stratholme.
* Classic rank 14 weapons and insignia showing on the PvP tab next to Forever's own.
* With ALL THE THINGS, split dungeons showing as extra cards named by a number, and bosses named "?".
* Greyed-out filters and settings not saying why when you hover them.

#### 1.4.3
* Items the addons list more than once are now merged, so unticking a source really hides them. Dungeon and raid loot no longer also shows as a creature drop outside dungeons, and a world drop is one "World drop" line instead of also a few creatures.
* PvP, reputation and world event rewards show as one line, with the vendor that sells them, the creatures that drop them and the quest that gives them. Unticking "PvP rewards" now hides Grand Marshal's gear, and unticking "Raids and world bosses" hides Ouro's Larvae of the Great Worm.
* "PvP rewards" and "Reputation rewards" work without AtlasLoot: an item that needs a PvP rank or a reputation counts as one, whoever sells or gives it.
* New filters "Only ranks I have" and "Only standings I have", under PvP and reputation rewards: hide what your rank or reputation doesn't let you buy yet. Off by default.
* New filter "Hide items above my skill", under "Hide items for other professions": goggles that need 225 Engineering no longer show at 100.
* New filter "Only up to my skill", under "BoP only from my professions": hides BoP crafts whose recipe needs more skill than you have.
* Fixed the profession filters doing nothing on a character with no professions.
* Fixed world epics showing as world events, and AtlasLoot's world events (Darkmoon Faire, Lunar Festival and the rest) missing.

#### 1.4.2
* Uses much less memory: the item list is built once all addons have been read, not again after each one. The item list no longer copies what the other addons give it, and each item's data is smaller.
* forever-db's copy of Questie's data is dropped where Questie already has it.

#### 1.4.1
* Trinkets and rings no longer stay greyed as "Pawn hasn't scored it yet" while you wear one with nothing Pawn can score, like a "Use:" trinket or a plain ring. Anything Pawn scores now shows as "better" than it.
* The developers' test items, like "Ring of Uber Resists (TEST)", no longer show.

#### 1.4.0
* What you're wearing always shows in its slot, even with no known source, filtered out, or with "Pawn upgrades only" ticked.
* ALL THE THINGS and forever-db support: Forever's own crafted gear, more quest rewards and vendors, and drop chances for creatures. Each one only fills what the other addons miss.
* forever-db now comes with Forever Loot Finder when you install it with the CurseForge app.
* Professions: every recipe shows what it makes even before you learn it, and with ALL THE THINGS the skill it's learned at on Forever.

#### 1.3.0
* New Sets tab: a card per item set your character can wear, its pieces by slot and where each one comes from. It can be hidden under Settings > Addons.
* Items with nothing saved from earlier sessions load first, before the ones already shown from the cache.
* "Pawn upgrades only" with a two-hander equipped: off-hands no longer stay greyed as "still loading".
* A greyed row's tooltip now says whether the item is still loading or Pawn just hasn't scored it yet.
* Fixed items staying greyed without a Pawn value until you hovered them, and "Pawn values..." blinking in the status line without end.

#### 1.2.0
* Fixed the game slowing down while items load: items were asked for again and again when the game had already dropped them, and Pawn did the same for items it scored.
* Items are asked for at the server's pace, so far fewer end up with no answer.
* Only what you're looking at is loaded: the selected slot, the open tab or your favourites. Everything else shows what was saved last time, Pawn scores included, until you open it.
* Dungeon drop chances now come from DungeonJournal (2.0.11 or later), measured on Forever. AtlasLoot's fill in where it has none.
* "Extremely rare" drops show their real chance too.

#### 1.1.0
* Fixed item data being loaded over and over after it had finished. This slowed the game down.
* Items load faster, and what's on screen comes first: the selected slot, or the cards of the Dungeons, Raids, Quests and other tabs from the top down.
* "Pawn upgrades only": the other slots' counts are now exact once Pawn has scored their items, and the slot you just left no longer turns back to "~".

#### 1.0.0
Addon release.
