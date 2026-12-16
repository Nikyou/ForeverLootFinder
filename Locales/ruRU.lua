-- interface strings in Russian, untranslated ones are commented out
local L = LibStub("AceLocale-3.0"):NewLocale("ForeverLootFinder", "ruRU")
if not L then return end

-- Core.lua
L["Copy your Dungeon Journal favourites: Favourites tab, \"Import FDJ favourites\"."] =
  "Скопируйте избранное Dungeon Journal: вкладка «Избранное», кнопка «Импорт из FDJ»."
L["open the window"] = "открыть окно"
L["open the settings"] = "открыть настройки"
L["move the windows back to the centre"] = "вернуть окна в центр"
L["add an item (link or ID) to favourites"] = "добавить предмет (ссылка или ID) в избранное"
L["all item stats from the client"] = "характеристики всех предметов"
L["Dungeon Journal data"] = "данные Dungeon Journal"
L["Usage: /flf fav <item link or ID>"] = "Использование: /flf fav <ссылка на предмет или ID>"
L["Added to favourites (%s)."] = "Добавлено в избранное (%s)."
L["Unknown command \"%s\"."] = "Неизвестная команда «%s»."
L["Click: loot list"] = "Щелчок — список добычи"
L["Right-click: settings"] = "Правый щелчок — настройки"
L["Toggle the loot list"] = "Показать или скрыть список добычи"
L["Questie data"] = "данные Questie"
L["AtlasLoot and profession data"] = "данные AtlasLoot и профессий"
L["items not loaded, and why"] = "незагруженные предметы и причины"
L["all dumps but stats"] = "все выгрузки, кроме stats"
L["reread the Dungeon Journal, rebuild the lists"] = "перечитать Dungeon Journal и пересобрать списки"
L["Can't read DungeonJournal's loot data. Forever LootFinder may need an update."] =
  "Не удаётся прочитать добычу DungeonJournal. Возможно, нужно обновить Forever LootFinder."
L["That item can't be worn."] = "Этот предмет нельзя надеть."
L["No addon lists where it's from, so it shows only under Favourites."] =
  "Ни один аддон не знает, откуда он, поэтому он виден только в «Избранном»."
L["the selected slot's items with no Pawn value, and why"] =
  "предметы выбранной ячейки без оценки Pawn и почему"
L["Commands (also /foreverlootfinder):"] = "Команды (также /foreverlootfinder):"
L["each addon's state and memory"] = "состояние и память каждого аддона"
L["sets with a version per role: each piece's stats and role"] =
  "комплекты с версией для каждой роли: характеристики и роль каждой части"
L["every item: FLF's score beside Pawn's, and the bonus lines read"] =
  "все предметы: оценка FLF рядом с оценкой Pawn и прочитанные бонусы"

-- Features/Favourites.lua
L["BiS"] = "БиС"
L["Must have"] = "Обязательно"
L["Nice to have"] = "Желательно"
L["The string is empty."] = "Строка пуста."
L["Not a favourites string."] = "Это не строка избранного."
L["The string is damaged."] = "Строка повреждена."
L["Needs a newer Forever LootFinder."] = "Нужна более новая версия Forever LootFinder."
L["%d favourites: %d new, %d tier changed, %d unchanged."] =
  "Избранное: %d. Новых: %d, со сменой приоритета: %d, без изменений: %d."
L["From %s."] = "От: %s."
L["%d new, %d unchanged, %d skipped."] = "Новых: %d, без изменений: %d, пропущено: %d."
L["and %d more"] = "и ещё %d"
L["no ID"] = "нет ID"
L["Skipped:"] = "Пропущено:"

-- Features/Sets.lua

-- Features/Tooltip.lua
L["Quest: %s"] = "Задание: %s"
L["Trash: %s"] = "Трэш: %s"
L["Trash"] = "Трэш"
L["rare"] = "редкий"
L["shared, low chance"] = "общая, малый шанс"
L["unconfirmed"] = "не подтверждено"
L["Horde"] = "Орда"
L["Alliance"] = "Альянс"
L["Drops from: %s"] = "Падает с: %s"
L["%d more (Shift)"] = "ещё %d (Shift)"
L["%s (skill %d)"] = "%s (навык %d)"
L["from level %d"] = "с %d уровня"
L["Source: %s"] = "Источник: %s"
L["Reputation"] = "Репутация"
L["PvP: %s"] = "PvP: %s"
L["PvP"] = "PvP"
L["World event: %s"] = "Игровое событие: %s"
L["World drop: %s"] = "Добыча в мире: %s"
L["World drop"] = "Добыча в мире"
L["Container: %s"] = "Контейнер: %s"
L["in %s"] = "внутри: %s"
L["quest: %s"] = "задание: %s"
L["level %d"] = "уровень %d"
L["level %d–%d"] = "уровни %d–%d"
L["Sold by %d vendors"] = "Продают торговцы: %d"
L["Vendor: %s"] = "Торговец: %s"
L["Dropped by %d creatures"] = "Добыча с существ: %d"
L["Auction: %s"] = "Аукцион: %s"
L["creatures %s"] = "существа: %s"
L["Combine: %s"] = "Собрать: %s"
L["extremely rare"] = "крайне редко"
L["%d Honor"] = "%d чести"
L["Rank %d"] = "Ранг %d"
L["Recipe: sold by %s"] = "Рецепт: продаёт %s"
L["Recipe: from quest %s"] = "Рецепт: из задания %s"
L["Recipe: drops from %s"] = "Рецепт: падает с %s"
L["Recipe: world drop"] = "Рецепт: добыча в мире"
L["%s (skill %d, %s)"] = "%s (навык %d, %s)"
L["Sold by %s"] = "Продаёт %s"
L["Taught by a trainer."] = "Изучается у учителя."
L["No addon lists where the recipe comes from."] = "Ни один аддон не знает, где взять рецепт."
L["+%d%% upgrade"] = "+%d%% улучшение"
L["With: %s"] = "Вместе с: %s"
L["(bank)"] = "(банк)"
L["limited, every %s"] = "ограничено, раз в %s"
L["boss not known yet"] = "босс пока неизвестен"

-- Features/Reminder.lua
L["Favourites in this dungeon"] = "Избранное в этом подземелье"
L["Click to close"] = "Щелчок закрывает окно"

-- Features/DropAlert.lua
L["Favourite dropped (%s)"] = "Выпало избранное (%s)"
L["Favourite dropped: %s (%s)"] = "Выпало избранное: %s (%s)"

-- Features/Dump.lua
L["Ctrl+A, then Ctrl+C to copy."] = "Ctrl+A, затем Ctrl+C — скопировать."
L["Close"] = "Закрыть"
L["Loading items; the dump opens when done."] =
  "Загрузка предметов; выгрузка откроется после."
L["Stat dump"] = "Выгрузка характеристик"
L["Dungeon Journal dump"] = "Выгрузка Dungeon Journal"
L["Questie dump"] = "Выгрузка Questie"
L["Crafted items dump"] = "Выгрузка создаваемых предметов"
L["Item data dump"] = "Выгрузка данных предметов"
L["Full dump"] = "Полная выгрузка"
L["DungeonJournal isn't installed."] = "DungeonJournal не установлен."
L["Pawn dump"] = "Дамп Pawn"
L["Status dump"] = "Дамп состояния"
L["Sets dump"] = "Дамп комплектов"
L["Asking the game for %d Tier 0.5 and Tier 1 pieces, the dump opens when they're in."] =
  "Запрашиваю у игры части Tier 0.5 и Tier 1 (%d), дамп откроется, когда они загрузятся."
L["Going through every item, the dump opens when it's done."] =
  "Проверяю все предметы, дамп откроется, когда всё будет готово."
L["Scores dump"] = "Дамп оценок"
L["Usage: /flf dump stats, fdj, questie, crafts, items, pawn, scores, status, sets or all"] =
  "Использование: /flf dump stats, fdj, questie, crafts, items, pawn, scores, status, sets или all"

-- Features/ImportExport.lua
L["Not a Forever LootFinder profile string."] = "Это не строка профиля Forever LootFinder."
L["All display and alert settings"] = "Все настройки отображения и оповещений"
L["Made with Forever LootFinder %s"] = "Создано в Forever LootFinder %s"

-- Options/Options.lua
L["Settings"] = "Настройки"
L["Please confirm"] = "Подтвердите"
L["Export profile"] = "Экспорт профиля"
L["Copy (Ctrl+C) and share."] = "Скопируйте (Ctrl+C) и поделитесь."
L["Import profile"] = "Импорт профиля"
L["Paste a profile string (Ctrl+V)."] = "Вставьте строку профиля (Ctrl+V)."
L["Import"] = "Импорт"
L["Enter a profile name."] = "Введите название профиля."
L["Profile \"%s\" exists. Overwrite?"] = "Профиль «%s» уже есть. Перезаписать?"
L["Overwrite"] = "Перезаписать"
L["Cancel"] = "Отмена"
L["Import into a new profile or over \"%s\"?"] =
  "Импортировать в новый профиль или поверх «%s»?"
L["New profile name"] = "Название нового профиля"
L["Imported"] = "Импорт"
L["Create profile"] = "Создать профиль"
L["Into current"] = "В текущий"
L["Overwrite \"%s\"?"] = "Перезаписать «%s»?"
L["Export favourites"] = "Экспорт избранного"
L["Favourites of %s. Copy (Ctrl+C) and share."] = "Избранное: %s. Скопируйте (Ctrl+C) и поделитесь."
L["Import favourites"] = "Импорт избранного"
L["Paste a favourites string (Ctrl+V) for %s."] = "Вставьте строку избранного (Ctrl+V) для %s."
L["Merge adds new items and keeps your tiers. Overwrite replaces the list."] =
  "«Объединить» добавляет новое и сохраняет приоритеты. «Перезаписать» заменяет список."
L["Merge"] = "Объединить"
L["Nothing new to import."] = "Нечего импортировать."
L["Copy this character's Dungeon Journal favourites as \"Nice to have\"?"] =
  "Скопировать избранное Dungeon Journal этого персонажа как «Желательно»?"
L["Add %s to your favourites? Each slot's best item goes in \"%s\", the rest in \"%s\"."] =
  "Добавить %s в избранное? Лучший предмет каждого слота пойдёт в «%s», остальные — в «%s»."
L["No room for its tiers: delete one first. A character can have %d of its own."] =
  "Нет места для его приоритетов: сначала удалите один. У персонажа может быть не больше %d своих."
L["New tier"] = "Новый приоритет"
L["Couldn't make it: the name is empty or taken, or there are %d already."] =
  "Не получилось: название пустое или занято, или их уже %d."
L["A tier of %s's own. An item can be in several."] =
  "Собственный приоритет персонажа %s. Предмет может быть в нескольких."

-- UI/Labels.lua
L["Head"] = "Голова"
L["Neck"] = "Шея"
L["Shoulder"] = "Плечи"
L["Back"] = "Спина"
L["Chest"] = "Грудь"
L["Wrist"] = "Запястья"
L["Hands"] = "Кисти рук"
L["Waist"] = "Пояс"
L["Legs"] = "Ноги"
L["Feet"] = "Ступни"
L["Finger"] = "Палец"
L["Trinket"] = "Аксессуар"
L["One-hand"] = "Одноручное"
L["Main hand"] = "Правая рука"
L["Two-hand"] = "Двуручное"
L["Off hand"] = "Левая рука"
L["Ranged"] = "Дальний бой"
L["Relic"] = "Реликвия"
L["Cloth"] = "Ткань"
L["Leather"] = "Кожа"
L["Mail"] = "Кольчуга"
L["Plate"] = "Латы"
L["Shield"] = "Щит"
L["Held in off-hand"] = "Левая рука (не оружие)"
L["Libram"] = "Манускрипт"
L["Idol"] = "Идол"
L["Totem"] = "Тотем"
L["One-handed axe"] = "Одноручный топор"
L["Two-handed axe"] = "Двуручный топор"
L["Bow"] = "Лук"
L["Gun"] = "Огнестрельное оружие"
L["One-handed mace"] = "Одноручное дробящее"
L["Two-handed mace"] = "Двуручное дробящее"
L["Polearm"] = "Древковое оружие"
L["One-handed sword"] = "Одноручный меч"
L["Two-handed sword"] = "Двуручный меч"
L["Staff"] = "Посох"
L["Fist weapon"] = "Кистевое оружие"
L["Dagger"] = "Кинжал"
L["Thrown"] = "Метательное оружие"
L["Crossbow"] = "Арбалет"
L["Wand"] = "Жезл"
L["Weapon skill"] = "Владение оружием"
L["Weapon DPS"] = "Урон оружия в секунду"
L["Vendor"] = "Торговец"
L["Creature"] = "Существо"
L["Unlearned"] = "Не изучен"

-- UI/Row.lua
L["Upgrade"] = "Апгрейд"
L["Speed / DPS"] = "Скор. / ДПС"
L["Drop %"] = "Шанс"
L["Source"] = "Источник"
L["+%d more"] = "ещё %d"
L["Unique"] = "Уникальный"
L["new"] = "новый"
L["Name"] = "Название"
L["Unique: already equipped"] = "Уникальный: уже надет"
L["Unique: already owned"] = "Уникальный: уже есть"
L["Slot empty."] = "Ячейка пуста."
L["Pawn (%s): %.1f"] = "Pawn (%s): %.1f"
L["Item data still loading."] = "Данные предмета ещё загружаются."
L["Not in the game data yet"] = "Пока нет в данных игры"
L["Price"] = "Цена"
L["Auction price"] = "Цена на аукционе"
L["No drop chances known yet."] = "Шансы выпадения пока неизвестны."
L["Weapon slots only."] = "Только ячейки оружия."
L["Columns"] = "Столбцы"
L["Click: sort. Right-click: columns."] = "Щелчок — сортировка. Правый щелчок — столбцы."
L["Auction price: %s"] = "Цена на аукционе: %s"
L["Cheapest random-bonus version."] = "Самый дешёвый вариант со случайным бонусом."
L["Last seen at auction %d days ago."] = "Последний раз на аукционе: %d дн. назад."
L["Not seen at auction for 21+ days."] = "Не было на аукционе больше 21 дня."
L["Not on this server: it says the item doesn't exist."] =
  "Нет на этом сервере: он сообщает, что такого предмета нет."
L["Maybe not on this server: it never sent the item."] =
  "Возможно, нет на сервере: он так и не прислал данные."
L["binding"] = "привязка"
L["quality"] = "качество"
L["stats"] = "характеристики"
L["weapon speed"] = "скорость оружия"
L["sets only"] = "только комплекты"
L["search"] = "поиск"
L["owned"] = "уже есть"
L["price"] = "цена"
L["drop chance or source"] = "шанс добычи или источник"
L["Your filters hide it elsewhere: %s."] = "В других списках его скрывают ваши фильтры: %s."
L["Above your level filter for now."] = "Пока выше вашего фильтра по уровню."
L["better"] = "лучше"
L["PvP rank"] = "PvP-ранг"
L["reputation"] = "репутация"
L["not an upgrade"] = "не улучшение"
L["Score"] = "Оценка"
L["Pick a scale at the top."] = "Выберите шкалу вверху."
L["Scores count base stats only; the bonus is random."] =
  "Оценка учитывает только базовые характеристики, бонус случаен."
L["Scores don't count set bonuses."] = "Оценка не учитывает бонусы комплекта."
L["Not scored yet."] = "Ещё не оценён."
L["Source unknown: no addon lists where it comes from."] =
  "Источник неизвестен: ни один аддон не знает, откуда этот предмет."
L["You haven't learned its recipe."] = "Рецепт не изучен."
L["Random bonus: which ones it can roll isn't known."] =
  "Случайный бонус: какие могут выпасть, неизвестно."
L["(+%d more)"] = "(и ещё %d)"
L["Random bonuses that fit: %s"] = "Подходящие случайные бонусы: %s"
L["Random bonuses: %s"] = "Случайные бонусы: %s"
L["No off-hand in your bags or bank."] = "В сумках и банке нет предмета для левой руки."
L["No main hand in your bags or bank."] = "В сумках и банке нет оружия для правой руки."
L["Neither worn trinket has anything the scale scores."] =
  "Ни в одном надетом аксессуаре нет ничего, что учитывает шкала."

-- UI/Menu.lua
L["Remove from favourites"] = "Убрать из избранного"
L["Show in Dungeon Journal"] = "Показать в Dungeon Journal"
L["Show whole set"] = "Показать весь комплект"
L["Link to chat"] = "Ссылка в чат"
L["Hide this item"] = "Скрыть этот предмет"
L["Show in AtlasLoot"] = "Показать в AtlasLoot"
L["Quest in Questie: %s"] = "Задание в Questie: %s"
L["Waypoint: %s"] = "Путевая точка: %s"
L["Search in Auctionator"] = "Найти в Auctionator"
L["Add to Auctionator shopping list"] = "В список покупок Auctionator"
L["Already on shopping list \"%s\"."] = "Уже в списке покупок «%s»."
L["Added to shopping list \"%s\"."] = "Добавлено в список покупок «%s»."
L["Auctionator couldn't add it."] = "Auctionator не смог его добавить."
L["New tier..."] = "Новый приоритет..."
L["Recipe"] = "Рецепт"
L["Recipe: %s"] = "Рецепт: %s"
L["Link recipe to chat"] = "Ссылка на рецепт в чат"

-- UI/SetPanel.lua
L["Favourite all pieces"] = "Весь комплект в избранное"
L["Owned"] = "Есть"
L["Source unknown"] = "Источник неизвестен"

-- UI/Filters/FilterBar.lua
L["Attributes"] = "Основные"
L["Spell"] = "Заклинания"
L["Physical"] = "Физические"
L["Defense"] = "Защита"
L["Resistances"] = "Сопротивления"
L["Click: want, exclude, any. Right-click: any."] =
  "Щелчок: нужно, исключить, неважно. Правый щелчок: неважно."
L["Any binding"] = "Любая привязка"
L["Bind on pickup only"] = "Только персональные при поднятии"
L["Bind on equip only"] = "Только персональные при надевании"
L["My level + N"] = "Мой уровень + N"
L["Fixed level"] = "Заданный уровень"
L["Any wanted stat"] = "Любая из нужных"
L["All wanted stats"] = "Все нужные"
L["All dungeons"] = "Все подземелья"
L["None"] = "Ни одного"
L["Armor type"] = "Тип брони"
L["Cloaks, rings, necks and trinkets always show."] =
  "Плащи, кольца, амулеты и аксессуары видны всегда."
L["Weapon type"] = "Тип оружия"
L["Stats"] = "Характеристики"
L["Has a Use or proc effect"] = "Есть эффект «Использование» или прок"
L["Sources"] = "Источники"
L["Rare spawns"] = "Редкие мобы"
L["Trash drops"] = "Трэш"
L["Shared loot (low chance)"] = "Общая добыча (малый шанс)"
L["Unconfirmed drops"] = "Неподтверждённая добыча"
L["Hide the other faction"] = "Скрыть другую фракцию"
L["Max required level"] = "Макс. требуемый уровень"
L["Hide items above this level"] = "Скрыть предметы выше этого уровня"
L["My level"] = "Мой уровень"
L["My level + 5"] = "Мой уровень + 5"
L["Dungeon level"] = "Уровень подземелья"
L["Only dungeons in this level range"] = "Только подземелья этих уровней"
L["Binding"] = "Привязка"
L["BoE items can also be bought or traded."] =
  "Персональные при надевании можно купить или выменять."
L["Weapon speed"] = "Скорость оружия"
L["Weapons in this speed range (sec)"] = "Оружие с такой скоростью (сек.)"
L["Other items aren't affected."] = "На остальные предметы не влияет."
L["More"] = "Ещё"
L["Only set pieces"] = "Только предметы комплектов"
L["Hide items I own"] = "Скрыть мои предметы"
L["Equipped, bags, and bank once opened."] = "Надетые, в сумках и в банке (после открытия)."
L["Minimum quality"] = "Минимальное качество"
L["Dungeons"] = "Подземелья"
L["%d dungeons"] = "Подземелий: %d"
L["Max required level: off"] = "Макс. требуемый уровень: выкл."
L["Max required level: %d"] = "Макс. требуемый уровень: %d"
L["their level"] = "его уровень"
L["your level"] = "ваш уровень"
L["Max required level: %d (%s + %d)"] = "Макс. требуемый уровень: %d (%s + %d)"
L["no armor"] = "без брони"
L["no weapons"] = "без оружия"
L["%d weapon types"] = "Типов оружия: %d"
L["All of: %s"] = "Все из: %s"
L["Any of: %s"] = "Любая из: %s"
L["Without: %s"] = "Без: %s"
L["no rares"] = "без редких мобов"
L["no trash"] = "без трэша"
L["no shared loot"] = "без общей добычи"
L["with unconfirmed"] = "с неподтверждёнными"
L["both factions"] = "обе фракции"
L["dungeons %d–%d"] = "подземелья %d–%d"
L["BoP only"] = "только БоП"
L["BoE only"] = "только БоЕ"
L["speed %.1f–%.1f"] = "скорость %.1f–%.1f"
L["set pieces"] = "предметы комплектов"
L["Use or proc"] = "«Использование» или прок"
L["%s or better"] = "%s и выше"
L["name has \"%s\""] = "в названии «%s»"
L["not owned"] = "кроме имеющихся"
L["upgrades only"] = "только апгрейды"
L["Equipped, bags, bank and mail (Syndicator)."] = "Надетые, в сумках, банке и на почте (Syndicator)."
L["Dungeon drops"] = "Добыча в подземельях"
L["Dungeon quests"] = "Задания подземелий"
L["Hide done quests"] = "Скрыть выполненные задания"
L["Not if you still have the item."] = "Кроме тех, чья награда ещё у вас."
L["BoP only from my professions"] = "БоП только моих профессий"
L["no dungeon drops"] = "без добычи в подземельях"
L["no dungeon quests"] = "без заданий подземелий"
L["no other quests"] = "без других заданий"
L["no crafted"] = "без создаваемых"
L["with done quests"] = "с выполненными заданиями"
L["Raids and world bosses"] = "Рейды и мировые боссы"
L["Reputation rewards"] = "Награды за репутацию"
L["PvP rewards"] = "Награды PvP"
L["World events"] = "Игровые события"
L["World drops"] = "Добыча в мире"
L["Containers"] = "Контейнеры"
L["no raids"] = "без рейдов"
L["no reputation"] = "без репутации"
L["no PvP"] = "без PvP"
L["no world events"] = "без игровых событий"
L["no world drops"] = "без добычи в мире"
L["no containers"] = "без контейнеров"
L["Hide items for other professions"] = "Скрывать предметы чужих профессий"
L["Like engineering goggles: wearable only with the profession."] =
  "Например, инженерные очки: надеть можно только с профессией."
L["with other professions' items"] = "с предметами чужих профессий"
L["Hide cosmetic items"] = "Скрывать косметические предметы"
L["with cosmetic items"] = "с косметическими предметами"
L["All raids"] = "Все рейды"
L["%d raids"] = "Рейдов: %d"
L["Raids"] = "Рейды"
L["Needs one of these addons:"] = "Нужен один из аддонов:"
L["Places"] = "Места"
L["Quests tied to a raid go with it."] = "Задания, связанные с рейдом, идут вместе с ним."
L["Item"] = "Предмет"
L["Off in Settings, Addons tab."] = "Отключено: настройки, вкладка «Аддоны»."
L["Hide drops rarer than this"] = "Скрывать добычу с шансом ниже"
L["Keep drops with unknown chance"] = "Оставлять с неизвестным шансом"
L["AtlasLoot's chances, per boss. Often unknown for trash and shared loot. Quests and crafts aren't affected."] =
  "Шансы из AtlasLoot, по боссам. У трэша и общей добычи их часто нет. Задания и ремесло не затрагиваются."
L["drop chance %s or more"] = "шанс выпадения от %s"
L["no unknown chances"] = "без неизвестных шансов"
L["Also hides dungeons and quests above this level."] =
  "Также скрывает подземелья и задания выше этого уровня."
L["Turn on \"%s\" first."] = "Сначала включите «%s»."
L["Turn on \"%s\" or \"%s\" first."] = "Сначала включите «%s» или «%s»."
L["Sold by vendors"] = "Продаётся у торговцев"
L["no vendors"] = "без торговцев"
L["Creature drops (outside dungeons)"] = "Добыча с существ (вне подземелий)"
L["no creature drops"] = "без добычи с существ"
L["Max auction price (gold)"] = "Макс. цена на аукционе (золото)"
L["Only items with a price"] = "Только с ценой на аукционе"
L["with an auction price"] = "с ценой на аукционе"
L["Auctionator's prices from your scans. BoP and unpriced items: hidden by the first box, kept by the max price."] =
  "Цены Auctionator по вашим сканированиям. БоП и предметы без цены: первый флажок скрывает, макс. цена оставляет."
L["Only up to my skill"] = "Только до моего навыка"
L["Hide items above my skill"] = "Скрывать предметы выше моего навыка"
L["Only standings I have"] = "Только моё отношение"
L["my standings"] = "моё отношение"
L["Only ranks I have"] = "Только мой ранг"
L["my PvP rank"] = "мой PvP-ранг"
L["Upgrades only"] = "Только улучшения"
L["my battleground standings"] = "моё отношение на полях боя"
L["Always shown in this tab."] = "На этой вкладке показываются всегда."
L["Without them, open a profession window to list its items."] =
  "Без них откройте окно профессии, чтобы увидеть её предметы."
L["World rares"] = "Редкие мобы в мире"
L["no world rares"] = "без редких мобов в мире"
L["BoE crafts"] = "Создаваемые БоЕ"
L["Only from my professions"] = "Только моих профессий"
L["no BoE crafts"] = "без создаваемых БоЕ"
L["Only what I can craft"] = "Только то, что я могу создать"
L["\"%s\" covers this."] = "Это входит в «%s»."
L["Log in on this character once to read its recipes."] =
  "Зайдите этим персонажем, чтобы прочитать его рецепты."
L["only what I can craft"] = "только то, что я могу создать"
L["Unlearned BoP recipes I can learn"] = "Неизученные БоП рецепты, доступные мне"
L["Unlearned BoE recipes I can learn"] = "Неизученные БоЕ рецепты, доступные мне"
L["Unlearned trainer recipes I can learn"] = "Неизученные рецепты у учителя, доступные мне"
L["Hide other professions' BoE"] = "Скрыть БоЕ других профессий"
L["Random bonus must fit"] = "Случайный бонус должен подходить"
L["any random bonus"] = "любой случайный бонус"
L["Same score too"] = "И с той же оценкой"
L["same score too"] = "и с той же оценкой"

-- UI/MainWindow.lua
L["Item level"] = "Уровень предмета"
L["Required level"] = "Требуемый уровень"
L["Drop chance"] = "Шанс выпадения"
L["Quality"] = "Качество"
L["One stat"] = "Одна характеристика"
L["Visible scales"] = "Видимые шкалы"
L["Other scales"] = "Другие шкалы"
L["Search"] = "Поиск"
L["Sort:"] = "Сортировка:"
L["Filters"] = "Фильтры"
L["Reset"] = "Сброс"
L["Reset filters to class defaults"] = "Сбросить фильтры к стандартным для класса"
L["Paused in combat"] = "Пауза: идёт бой"
L["%d items"] = "Предметов: %d"
L["Nothing to list yet."] = "Пока нечего показать."
L["Loading %s items..."] = "Загрузка предметов: %s..."
L["Upgrade %"] = "Апгрейд, %"
L["Scale:"] = "Шкала:"
L["Reread scores (after editing a Pawn scale)"] = "Перечитать оценки (после правки шкалы Pawn)"
L["Scores..."] = "Оценки..."
L["Creature:"] = "Существо:"
L["Creature type"] = "Тип существа"
L["Scores count what gear adds against this creature type."] =
  "Оценки учитывают, что снаряжение дает против этого типа существ."
L["Area:"] = "Местность:"
L["Area type"] = "Тип местности"
L["Scores count what gear adds in this kind of area."] =
  "Оценки учитывают, что снаряжение дает в такой местности."
L["Beast"] = "Животное"
L["Demon"] = "Демон"
L["Dragonkin"] = "Дракон"
L["Elemental"] = "Элементаль"
L["Giant"] = "Великан"
L["Humanoid"] = "Гуманоид"
L["Mechanical"] = "Механизм"
L["Undead"] = "Нежить"
L["Forest"] = "Леса"
L["Grassland"] = "Поля"
L["Snowy"] = "Заснеженная"
L["Mountainous"] = "Горная"
L["Desert"] = "Пустыня"
L["Wasteland"] = "Пустоши"
L["Haunted"] = "Проклятая"
L["Volcanic"] = "Вулканическая"
L["Swamp"] = "Болота"
L["Marsh"] = "Топи"
L["Cavernous"] = "Пещеры"
L["Underground"] = "Подземелья"
L["Strongholds and Cities"] = "Крепости и города"

-- the creature and area dropdowns' first entry: "None", its own key for the translations
L["None (no creature or area)"] = "Не выбрано"

-- UI/Tabs/SlotTab.lua
L["No items match the filters."] = "Нет предметов под эти фильтры."
L["By slot"] = "По ячейкам"
L["~ Some of these haven't loaded yet, or aren't scored yet. Open the slot to load them."] =
  "~ Часть предметов ещё не загружена или не оценена. Откройте ячейку, чтобы загрузить их."

-- UI/Tabs/DungeonTab.lua
L["All slots"] = "Все ячейки"
L["Click: open in Dungeon Journal"] = "Щелчок — открыть в Dungeon Journal"
L["Slot:"] = "Ячейка:"
L["Group:"] = "Группировка:"
L["Tank"] = "Танк"
L["Healer"] = "Лекарь"
L["Caster"] = "Заклинатель"
L["Melee"] = "Ближний бой"
L["Share"] = "Обмен"
L["Export or import this character's favourites, or copy its Dungeon Journal favourites once."] =
  "Экспорт или импорт избранного этого персонажа, или однократное копирование избранного из Dungeon Journal."
L["Slot"] = "Ячейка"
L["Boss"] = "Босс"
L["Skill"] = "Навык"
L["Standing"] = "Отношение"
L["Rank and standing"] = "Ранг и отношение"
L["Place"] = "Место"
L["Combine"] = "Объединить"
L["List view"] = "Списком"
L["One card for the whole tab, without the names it's split by."] =
  "Одна карточка на всю вкладку, без названий, по которым она делится."
L["Rows with names, levels and scores instead of icons."] =
  "Строки с названиями, уровнями и оценками вместо значков."
L["loot list incomplete"] = "список добычи неполный"
L["Raid, from AtlasLoot"] = "Рейд, из AtlasLoot"
L["Tier 1 tokens, boss not known yet"] = "Жетоны Тир 1, босс пока неизвестен"
L["From AtlasLoot"] = "Из AtlasLoot"
L["Shift-click: waypoint to the entrance"] = "Shift+щелчок: путевая точка ко входу"
L["Combined"] = "Сборные"
L["Raids need DungeonJournal or AtlasLoot."] = "Для рейдов нужен DungeonJournal или AtlasLoot."

-- UI/Tabs/FavouritesTab.lua
L["Character:"] = "Персонаж:"
L["Export"] = "Экспорт"
L["Import FDJ favourites"] = "Импорт из FDJ"
L["Copies this character's Dungeon Journal favourites once, as \"Nice to have\"."] =
  "Однократно копирует избранное Dungeon Journal этого персонажа как «Желательно»."
L["%d of %d favourites shown"] = "Показано избранного: %d из %d"
L["No favourites yet. Click an item to add it."] =
  "Избранного пока нет. Щёлкните предмет, чтобы добавить."
L["No favourites match the filters."] = "Нет избранного под эти фильтры."
L["Favourites"] = "Избранное"
L["Other"] = "Другое"
L["Sold by many vendors"] = "Продают многие торговцы"
L["Dropped by many creatures"] = "Падает со многих существ"
L["No source listed"] = "Источник не указан"
L["Add item"] = "Добавить"
L["Any wearable item, even one no addon lists. It shows only here."] =
  "Любой надеваемый предмет, даже если ни один аддон его не знает. Он будет виден только здесь."
L["Use filters"] = "Учитывать фильтры"
L["Off: every favourite shows, whatever the filters say. The search box still works."] =
  "Выключено: видно всё избранное, что бы ни говорили фильтры. Поиск по-прежнему работает."

-- Options/GeneralTab.lua
L["Rare"] = "Редкий"
L["Shared"] = "Общая"
L["Quest"] = "Задание"
L["Unconfirmed"] = "Не подтверждено"
L["Random bonus"] = "Случайный бонус"
L["Faction"] = "Фракция"
L["Not in game data yet"] = "Нет в данных игры"
L["BoE"] = "БоЕ"
L["Set"] = "Комплект"
L["Window"] = "Окно"
L["Minimap button"] = "Кнопка у миникарты"
L["Favourite stars"] = "Звёзды избранного"
L["Item tooltips"] = "Подсказки предметов"
L["List"] = "Список"
L["Show items still loading (greyed)"] = "Показывать незагруженные (серым)"
L["Random-bonus items pass stat filters"] =
  "Случайный бонус проходит фильтр характеристик"
L["Their base stats differ from the drop."] =
  "Их базовые характеристики не совпадут с добычей."
L["Badges on rows"] = "Метки в строках"
L["Hidden items"] = "Скрытые предметы"
L["Hidden with \"Hide this item\", this character only."] =
  "Скрытые через «Скрыть этот предмет», только этот персонаж."
L["Show one again"] = "Показать снова"
L["Show all again"] = "Показать все снова"
L["General"] = "Общие"
L["Crafted"] = "Создаётся"
L["Professions: mine first"] = "Профессии: сначала мои"
L["Dungeons, Raids: hide empty places"] = "Подземелья, рейды: скрывать пустые"
L["Auction price (Auctionator)"] = "Цена на аукционе (Auctionator)"
L["For when Auctionator's own price lines are off."] = "Если строки цен Auctionator отключены."
L["Empty columns stay hidden. Also: right-click the list header."] =
  "Пустые столбцы скрыты. То же — правым щелчком по заголовку списка."
L["Source on all item tooltips"] = "Источник во всех подсказках предметов"
L["LootFinder's windows always show it."] = "В окнах LootFinder он есть всегда."
L["Show items not on this server"] = "Показывать отсутствующие на сервере"
L["Greyed. Missing favourites always show."] = "Серым. Избранные видны всегда."
L["Favourite tier"] = "Уровень избранного"
L["Other characters' favourites"] = "Избранное других персонажей"

-- Options/AlertsTab.lua
L["Small window"] = "Небольшое окно"
L["Chat"] = "Чат"
L["Off"] = "Выкл."
L["Dungeon reminder"] = "Напоминание в подземелье"
L["On entering a dungeon: your favourites there and their bosses."] =
  "При входе в подземелье: ваше избранное там и его боссы."
L["Drop alert"] = "Оповещение о добыче"
L["When a favourite drops: loot window, group roll or chat."] =
  "Когда выпадает избранное: окно добычи, розыгрыш или чат."
L["On-screen notice"] = "Уведомление на экране"
L["Chat line"] = "Строка в чате"
L["Sound"] = "Звук"

-- Options/FavouritesTab.lua
L["%s (%s %d, %d favourites)"] = "%s (%s %d, избранных: %d)"
L["Tiers"] = "Приоритеты"
L["From the Dungeon Journal"] = "Из Dungeon Journal"
L["Characters"] = "Персонажи"
L["Delete character"] = "Удалить персонажа"
L["Delete %s and their favourites?"] = "Удалить %s и его избранное?"
L["Delete"] = "Удалить"
L["Characters are added on login. The current one can't be deleted."] =
  "Персонажи добавляются при входе. Текущего удалить нельзя."
L["Share"] = "Обмен"
L["The selected character's favourites and tiers, as a string."] =
  "Избранное и приоритеты выбранного персонажа в виде строки."
L["Click adds items with this tier:"] = "Щелчок добавляет с приоритетом:"
L["It has no lists for your class yet."] = "Для вашего класса списков пока нет."
L["AtlasLoot BiS lists"] = "Списки БиС из AtlasLoot"
L["Makes two tiers for a list, its BiS and its Nice to have: each slot's best item goes in the first, the rest in the second. Nothing is imported until you click."] =
  "Создаёт для списка два приоритета, его «БиС» и «Желательно»: лучший предмет каждого слота идёт в первый, остальные — во второй. Без нажатия ничего не импортируется."
L["Import BiS list"] = "Импорт списка БиС"
L["Delete the tier \"%s\"? Its items stay in their other tiers, or stop being favourites."] =
  "Удалить приоритет «%s»? Его предметы останутся в других приоритетах или уйдут из избранного."
L["Colour"] = "Цвет"
L["BiS, Must have and Nice to have are every character's, the rest the selected one's own. An item can be in several: right-click it."] =
  "«БиС», «Обязательно» и «Желательно» есть у всех персонажей, остальные — только у выбранного. Предмет может быть в нескольких: щёлкните по нему правой кнопкой."
L["Adding"] = "Добавление"
L["Click: choose an icon"] = "Щелчок — выбрать значок"
L["Click: rename it or choose an icon"] = "Щелчок — переименовать или выбрать значок"
L["GearQuest guide lists"] = "Списки из гайда GearQuest"
L["The Wowhead Forever guide's gear for a spec. Its first pick in each slot starts as \"BiS\", the rest as \"Nice to have\": change any before adding."] =
  "Снаряжение специализации из гайда Wowhead Forever. Первый вариант в каждом слоте сначала стоит как «БиС», остальные как «Желательно»: перед добавлением можно поменять любой."
L["Choose items..."] = "Выбрать предметы..."

-- Options/ProfilesTab.lua
L["Current profile"] = "Текущий профиль"
L["Profiles hold display and alert settings. Filters and favourites are per character."] =
  "Профили хранят настройки вида и оповещений. Фильтры и избранное у каждого персонажа свои."
L["New profile"] = "Новый профиль"
L["Create"] = "Создать"
L["Copy from"] = "Скопировать из"
L["Copies another profile into this one."] = "Копирует другой профиль в текущий."
L["Overwrite the current profile with \"%s\"?"] =
  "Перезаписать текущий профиль профилем «%s»?"
L["Copy"] = "Скопировать"
L["Select a profile"] = "Выберите профиль"
L["Delete a profile"] = "Удалить профиль"
L["Delete the profile \"%s\"?"] = "Удалить профиль «%s»?"
L["Reset current profile"] = "Сбросить текущий профиль"
L["Reset this profile?"] = "Сбросить этот профиль?"
L["Share this profile as a string. Import asks before replacing."] =
  "Поделиться профилем через строку. Импорт спросит перед заменой."
L["Profiles"] = "Профили"

-- Modules/AtlasLoot/Crafts.lua
L["Blacksmithing"] = "Кузнечное дело"
L["Leatherworking"] = "Кожевничество"
L["Tailoring"] = "Портняжное дело"
L["Engineering"] = "Инженерное дело"
L["Enchanting"] = "Наложение чар"
L["Alchemy"] = "Алхимия"
L["Jewelcrafting"] = "Ювелирное дело"
L["Cooking"] = "Кулинария"
L["First Aid"] = "Первая помощь"
L["Mining"] = "Горное дело"
L["Herbalism"] = "Травничество"
L["Skinning"] = "Снятие шкур"
L["Fishing"] = "Рыбная ловля"

-- UI/Tabs/QuestTab.lua
L["Other quests"] = "Другие задания"
L["%d quests"] = "Заданий: %d"
L["Install Questie for quests outside dungeons."] =
  "Установите Questie для заданий вне подземелий."
L["Reading Questie..."] = "Чтение Questie..."
L["Quests"] = "Задания"
L["%s (done)"] = "%s (выполнено)"

-- UI/Tabs/CraftTab.lua
L["Apprentice (1–74)"] = "Ученик (1–74)"
L["Journeyman (75–149)"] = "Подмастерье (75–149)"
L["Expert (150–224)"] = "Умелец (150–224)"
L["Artisan (225–299)"] = "Искусник (225–299)"
L["Master (300+)"] = "Мастер (300+)"
L["Skill unknown"] = "Навык неизвестен"
L["your skill %d"] = "ваш навык %d"
L["Learned (skill %d)."] = "Изучена (навык %d)."
L["Not learned: the filter hides its BoP items."] =
  "Не изучена: фильтр скрывает её БоП-предметы."
L["Professions"] = "Профессии"
L["Install forever-db for all crafted items, or open your professions once."] =
  "Установите forever-db для всех предметов ремесла или откройте свои профессии."

-- Options/AddonsTab.lua
L["Waiting to load..."] = "Ожидание загрузки..."
L["Reading..."] = "Чтение..."
L["Loaded, but no data found. See /flf dump questie or crafts."] =
  "Загружено, но данных нет. См. /flf dump questie или crafts."
L["Not installed."] = "Не установлен."
L["In use."] = "Используется."
L["Addons"] = "Аддоны"
L["Profession window"] = "Окно профессии"
L["Dungeon and raid drops"] = "Добыча в подземельях и рейдах"
L["Quest rewards"] = "Награды за задания"
L["Crafted items"] = "Создаваемые предметы"
L["Knows your gear, bags, bank and mail across sessions. Without it, the bank counts once opened."] =
  "Знает экипировку, сумки, банк и почту между сессиями. Без него банк учитывается после открытия."
L["Crafts, raid and world boss loot, reputation, PvP and event rewards."] =
  "Ремесло, добыча рейдов и мировых боссов, награды за репутацию, PvP и события."
L["When addons overlap"] = "При совпадении аддонов"
L["Same item, same place (dungeon, quest, profession): the first addon's entry wins."] =
  "Один предмет в одном месте (подземелье, задание, профессия): остаётся запись первого аддона."
L["%d crafted, %d other items."] = "Ремесло: %d, другое: %d."
L["Tabs"] = "Вкладки"
L["Show the %s tab"] = "Показывать вкладку «%s»"
L["%s (default)"] = "%s (по умолчанию)"
L["Vendors"] = "Торговцы"
L["Creature drops"] = "Добыча с существ"
L["Questie's database: quest rewards, vendor goods and creature drops."] =
  "База Questie: награды за задания, товары торговцев и добыча с существ."
L["Waypoints"] = "Путевые точки"
L["Auto (TomTom, else map pin)"] = "Авто (TomTom, иначе метка на карте)"
L["Game map pin"] = "Метка на карте игры"
L["This client has no map pins."] = "В этом клиенте нет меток на карте."
L["Right-click an item for a waypoint to its source. Shift-click a dungeon name for its entrance."] =
  "Правый щелчок по предмету — путевая точка к источнику. Shift+щелчок по названию подземелья — ко входу."
L["%d quest rewards, %d vendor, %d creature sources."] =
  "Наград за задания: %d, торговцев: %d, существ: %d."
L["In use: TomTom."] = "Используется TomTom."
L["In use: the game's map pin."] = "Используется метка на карте игры."
L["Not available: install TomTom."] = "Недоступно: установите TomTom."
L["Price column, sort, filters and shopping list. Prices are from your scans."] =
  "Столбец «Цена», сортировка, фильтры и список покупок. Цены — из ваших сканирований."
L["In use: %d of %d sellable items priced."] = "Используется: цена у %d из %d продаваемых."
L["In use: %d dungeons."] = "Используется: подземелий: %d."
L["Quest rewards from Wowhead's Forever pages. QuestieDB and DungeonJournal come first."] =
  "Награды за задания со страниц Wowhead для Forever. QuestieDB и DungeonJournal важнее."
L["Rares and their loot. DungeonJournal and QuestieDB come first."] =
  "Редкие существа и их добыча. DungeonJournal и QuestieDB важнее."
L["%d quests, %d rewards."] = "Заданий: %d, наград: %d."
L["%d rares, %d items."] = "Редких: %d, предметов: %d."
L["Dungeon loot, quests, vendors, crafts, reputation, PvP and event rewards. Fills what the others miss, and gives recipes their skill level on Forever."] =
  "Добыча подземелий, задания, торговцы, ремесло, награды за репутацию, PvP и события. Дополняет то, чего нет у других, и даёт рецептам их уровень навыка в Forever."
L["Links every recipe to what it makes, Forever's own included. Creature drops get their chance, mostly Classic's."] =
  "Связывает каждый рецепт с тем, что он создаёт, включая рецепты Forever. Добыча с существ получает шанс, в основном из Classic."
L["%d sources, %d places."] = "Источников: %d, мест: %d."
L["%d crafts, %d quest rewards, %d vendor and %d creature sources."] =
  "Ремесло: %d, награды заданий: %d, торговцы: %d, существа: %d."
L["%d crafts, %d recipe skills."] = "Ремесло: %d, навыки рецептов: %d."
L["The main source: Forever's dungeons, bosses, dungeon quests and PvP rewards."] =
  "Главный источник: подземелья Forever, боссы, задания подземелий и награды PvP."
L["Gives recipes the skill they need on Forever. For trainer recipes ALL THE THINGS comes first."] =
  "Даёт рецептам навык, нужный на Forever. Для рецептов у учителей ALL THE THINGS в приоритете."
L["Vendors you visit"] = "Посещённые торговцы"
L["Gear and recipes from every vendor your characters open, for the vendors the addons miss."] =
  "Снаряжение и рецепты всех торговцев, у которых были ваши персонажи, — для торговцев, которых нет в аддонах."
L["%d vendors, %d gear items, %d recipes."] = "Торговцы: %d, снаряжение: %d, рецепты: %d."
L["Drop chances"] = "Шансы добычи"

-- UI/Tabs/SourceTabs.lua
L["Needs AtlasLoot or ALL THE THINGS."] = "Нужен AtlasLoot или ALL THE THINGS."
L["Needs DungeonJournal, AtlasLoot or ALL THE THINGS."] = "Нужен DungeonJournal, AtlasLoot или ALL THE THINGS."

-- Modules/Questie.lua
L["%s (entrance)"] = "%s (вход)"
L["Darkmoon Faire"] = "Ярмарка Новолуния"
L["Lunar Festival"] = "Лунный фестиваль"
L["Love is in the Air"] = "Любовная лихорадка"
L["Noblegarden"] = "Сад чудес"
L["Children's Week"] = "Детская неделя"
L["Midsummer Fire Festival"] = "Огненный солнцеворот"
L["Harvest Festival"] = "Неделя урожая"
L["Hallow's End"] = "Тыквовин"
L["Feast of Winter Veil"] = "Зимний Покров"

-- Modules/Waypoints.lua
L["Waypoint set: %s"] = "Путевая точка: %s"

-- UI/Filters/FilterSummary.lua
L["auction price up to %s"] = "цена на аукционе до %s"

-- Options/CreditsTab.lua
L["By %s"] = "Автор: %s"
L["%s (comes with %s)"] = "%s (входит в %s)"
L["By the Questie team: %s and others"] = "Команда Questie: %s и другие"
L["Quest rewards, vendors and creature drops."] =
  "Награды за задания, торговцы и добыча с существ."
L["Raids, crafted gear, reputation, PvP and event rewards, drop chances."] =
  "Рейды, созданные предметы, награды за репутацию, PvP и события, шансы выпадения."
L["Item scores and upgrades."] = "Оценки предметов и улучшения."
L["Items in bags, bank and mail across characters."] =
  "Предметы в сумках, банке и почте всех персонажей."
L["Auction prices and shopping lists."] = "Цены аукциона и списки покупок."
L["Made by %s"] = "Автор аддона: %s"
L["It reads its data from these addons. Thanks to their authors!"] =
  "Данные берутся из этих аддонов. Спасибо их авторам!"
L["Credits"] = "Благодарности"
L["Quest rewards from Wowhead's Forever pages."] =
  "Награды за задания со страниц Wowhead для Forever."
L["Rare creatures and their loot."] = "Редкие существа и их добыча."
L["Dungeon loot, bosses, quests and PvP rewards."] =
  "Добыча, боссы, задания подземелий и награды PvP."
L["By %s and the ATT team"] = "Автор: %s и команда ATT"
L["Dungeon loot, quests, vendors, crafts, reputation, PvP and event rewards."] =
  "Добыча подземелий, задания, торговцы, ремесло, награды за репутацию, PvP и события."
L["Crafts, quest rewards, vendors and drop chances."] =
  "Ремесло, награды за задания, торговцы и шансы выпадения."
L["The skill each recipe needs on Forever."] = "Навык, нужный каждому рецепту на Forever."
L["Stat weights for each class and spec."] =
  "Веса характеристик для каждого класса и специализации."

-- Modules/AtlasLoot/BiS.lua
L["%s, phase %d"] = "%s, фаза %d"

-- UI/AddFavourite.lua
L["%s added (%s)."] = "%s добавлен (%s)."
L["No known source: it shows only here."] = "Источник неизвестен, он виден только здесь."
L["no source"] = "без источника"
L["Nothing found. Try a link (Shift-click the item) or its ID."] =
  "Ничего не найдено. Попробуйте ссылку (Shift-клик по предмету) или ID."
L["Add a favourite"] = "Добавить в избранное"
L["Item name, ID, or Shift-click an item."] = "Название, ID или Shift-клик по предмету."
L["SoD only"] = "только SoD"
L["unlikely drop"] = "сомнительный дроп"
L["removed quest"] = "удалённое задание"
L["not on this server"] = "нет на сервере"
L["Hidden by LootFinder: %s."] = "Скрыт LootFinder: %s."
L["You can still add it."] = "Его всё равно можно добавить."

-- Modules/Attune.lua
L["Quest %d"] = "Задание %d"

-- UI/Tabs/SetsTab.lua
L["Sets"] = "Комплекты"
L["No set pieces match the filters."] = "Нет предметов комплектов под эти фильтры."

-- Core/Holidays.lua
L["Stranglethorn Fishing Extravaganza"] = "Рыбомания Тернистой долины"

-- Modules/DungeonJournal.lua
L["Honor & Ranks"] = "Честь и звания"

-- Options/DisplayTab.lua
L["Display"] = "Отображение"
L["Items you have"] = "Ваши предметы"
L["Tint what I'm wearing"] = "Подсвечивать надетое"
L["Tint what I own"] = "Подсвечивать имеющееся"
L["On every tab. Owned: bags, bank and, with Syndicator, mail."] =
  "На всех вкладках. Имеющееся: сумки, банк и, с Syndicator, почта."
L["Scores, like Pawn's"] = "Оценки, как у Pawn"
L["In brackets: with the creature and area picked."] =
  "В скобках: с выбранными существом и местностью."
L["Only where Pawn shows scores"] = "Только где Pawn показывает оценки"
L["Each of Pawn's scales, where the number differs from Pawn's."] =
  "Каждая шкала Pawn, если число отличается от его числа."
L["Scores"] = "Оценки"
L["Pawn's own numbers"] = "Числа самого Pawn"
L["Off: LootFinder works out Pawn's scales itself. Faster, and Forever's hit and crit count for spells too."] =
  "Выкл.: LootFinder сам считает шкалы Pawn. Быстрее, и меткость и крит Forever учитываются и для заклинаний."
L["Item for the other hand"] = "Предмет для другой руки"
L["Beside a two-hander: \"With:\" under a one-hander's or off-hand's score, the best item for the other hand from your bags or bank and the pair's score."] =
  "Рядом с двуручным оружием: «Вместе с:» под оценкой одноручного оружия или предмета для левой руки — лучший предмет для другой руки из сумок или банка и оценка пары."
L["Also where the score is Pawn's"] = "И там, где оценка совпадает с Pawn"
L["Pawn shows no upgrade for these beside a two-hander."] =
  "Pawn не показывает для них улучшение рядом с двуручным оружием."

-- UI/Marks.lua
L["Upgrade arrow"] = "Стрелка улучшения"
L["Favourite star"] = "Звезда избранного"
L["Quest mark"] = "Знак задания"
L["Set piece"] = "Часть комплекта"
L["Recipe not learned"] = "Рецепт не изучен"
L["Recipe learned"] = "Рецепт изучен"

-- Options/IconsTab.lua
L["Icon corners"] = "Углы значков"
L["Marks on the item icons of the card tabs: Dungeons, Quests, Professions and the rest. By slot is a list and has none."] =
  "Метки на значках предметов во вкладках с карточками: «Подземелья», «Задания», «Профессии» и другие. «По ячейкам» — список, там их нет."
L["Click a mark to pick it up, then click in a corner's list to put it there, or anywhere else to take it off. A corner shows the first mark in its list that the item has."] =
  "Щёлкните метку, чтобы взять её, затем щёлкните по списку угла, чтобы положить туда, или в другом месте, чтобы убрать. В углу видна первая метка из списка, которая есть у предмета."
L["Add a mark"] = "Добавить метку"
L["Default corners"] = "Углы по умолчанию"
L["Upgrade arrow: an upgrade for the scale picked at the top. Not shown while \"Upgrades only\" is on, every item there is one."] =
  "Стрелка улучшения: улучшение по шкале, выбранной вверху. Не видна, пока включено «Только улучшения»: там улучшение — каждый предмет."
L["Quest mark: a quest gives the item there. Not shown on the Quests tab."] =
  "Знак задания: предмет даёт задание в этом месте. Не виден во вкладке «Задания»."
L["Icons"] = "Значки"
L["Look"] = "Вид"
L["Fade items still loading or not on this server"] =
  "Бледные: ещё загружаются или нет на этом сервере"
L["Sets: fade pieces your filters hide elsewhere"] =
  "Комплекты: бледные части, которые фильтры скрывают в других местах"
L["Sets: red for pieces above your level filter"] =
  "Комплекты: красные части выше вашего фильтра по уровню"
L["Quality colour border"] = "Рамка цвета качества"
L["Size"] = "Размер"
L["Icon size"] = "Размер значков"
L["Text size"] = "Размер текста"
L["Default sizes"] = "Размеры по умолчанию"

-- Options/IconPicker.lua
L["Tier name:"] = "Название приоритета:"
L["Search:"] = "Поиск:"
L["Default star"] = "Звезда по умолчанию"

-- UI/GuidePicker.lua
L["Don't add"] = "Не добавлять"
L["%d added, %d already there."] = "Добавлено: %d, уже было: %d."
L["Add to favourites"] = "Добавить в избранное"
L["%d items from the Wowhead Forever guide. Pick a tier for each, or leave it out."] =
  "Предметов из гайда Wowhead Forever: %d. Выберите приоритет для каждого или не добавляйте его."
L["Mixed"] = "Разные"
