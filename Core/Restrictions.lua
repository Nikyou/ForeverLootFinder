-- patterns are built from the client's own format strings. the English ones are FDJ's tips and the words of the
-- bonus lines, which come from spell texts the client has no format string for. pure Lua
local _, ns = ...

local Restrictions = {}
ns.Restrictions = Restrictions

local Util = ns.Util

Restrictions.GLOBALS = {
    "ITEM_CLASSES_ALLOWED", "ITEM_RACES_ALLOWED", "ITEM_MIN_LEVEL", "ITEM_UNIQUE", "ITEM_UNIQUE_EQUIPPABLE",
    "ITEM_UNIQUE_MULTIPLE", "ITEM_LIMIT_CATEGORY", "ITEM_LIMIT_CATEGORY_MULTIPLE", "ITEM_BIND_ON_PICKUP", "ITEM_BIND_ON_EQUIP",
    "ITEM_BIND_ON_USE", "ITEM_SET_NAME", "ITEM_SET_BONUS", "ITEM_SET_BONUS_GRAY", "ITEM_SPELL_TRIGGER_ONUSE",
    "ITEM_SPELL_TRIGGER_ONPROC", "DAMAGE_TEMPLATE", "DAMAGE_TEMPLATE_WITH_SCHOOL", "SINGLE_DAMAGE_TEMPLATE", "ITEM_REQ_SKILL",
    "ITEM_REQ_REPUTATION", "ITEM_COSMETIC", "ITEM_SPELL_TRIGGER_ONEQUIP",
}

local RESISTS = {"ARCANERES", "FIRERES", "FROSTRES", "NATURERES", "SHADOWRES"}
Restrictions.CREATURES = {"BEAST", "DEMON", "DRAGONKIN", "ELEMENTAL", "GIANT", "HUMANOID", "MECHANICAL", "UNDEAD"}
-- "Equip: +%1$d Attack Power against Undead.": the client's own lines for an item's creature type stats
for _, creature in ipairs(Restrictions.CREATURES) do
    for _, stat in ipairs({"AP", "SD"}) do
        Restrictions.GLOBALS[#Restrictions.GLOBALS + 1] = "TOOLTIP_ITEM_STAT_" .. stat .. "_VS_" .. creature .. "_INCREASE"
    end
end

-- equip spells that give more against a creature type or in some areas have no format string: "+30 Attack Power,
-- doubled against Mechanical units.", "This effect is tripled in Forest and Grassland areas.", "Gain an additional 4
-- to all Resistances in ...", "doubled at Night". their words in each language, lower case, from the client's spell texts.
-- areas, times and creatures: a word stem, then its type. stats: the first whose words are all in the text wins; damage and healing
-- with two numbers is healing then damage in every language
Restrictions.BONUS_WORDS = {
    enUS = {
        areas = {
            "forest", "FOREST", "grassland", "GRASSLAND", "snowy", "SNOWY", "mountainous", "MOUNTAINOUS", "desert", "DESERT",
            "wasteland", "WASTELAND", "haunted", "HAUNTED", "volcanic", "VOLCANIC", "swamp", "SWAMP", "marsh", "MARSH",
            "cavernous", "CAVERNOUS", "underground", "UNDERGROUND", "stronghold", "STRONGHOLDS", "on water", "WATER",
        },
        creatures = {
            "undead", "UNDEAD", "demon", "DEMON", "beast", "BEAST", "dragonkin", "DRAGONKIN", "elemental", "ELEMENTAL",
            "humanoid", "HUMANOID", "giant", "GIANT", "mechanical", "MECHANICAL",
        },
        times = {"night", "NIGHT", "the day", "DAY"},
        twice = {"doubled"},
        thrice = {"tripled"},
        more = {" additional "},
        notStat = {"sometimes", "as often"},
        notCreature = {"chance", "physical"},
        per5 = {"per 5 sec"},
        stats = {
            {{"damage", "healing"}, "SPELLDMG", "HEAL"}, {"damage", "SPELLDMG"}, {"healing", "HEAL"},
            {"attack power", "AP", "RAP"}, {"pierc", "SPELLPEN"}, {"resistances", unpack(RESISTS)}, {"mana", "MP5"},
            {"health", "HP5"}, {"spirit", "SPI"}, {"strength", "STR"}, {"intellect", "INT"}, {"critical", "CRITPCT"},
            {"block", "BLOCKPCT"},
        },
    },
    deDE = {
        areas = {
            "wäld", "FOREST", "grünland", "GRASSLAND", "schneereich", "SNOWY", "berg", "MOUNTAINOUS", "wüste", "DESERT",
            "Ödland", "WASTELAND", "heimgesucht", "HAUNTED", "vulkanisch", "VOLCANIC", "sumpf", "SWAMP", "marsch", "MARSH",
            "höhle", "CAVERNOUS", "untergrund", "UNDERGROUND", "festung", "STRONGHOLDS", "dem wasser", "WATER",
        },
        creatures = {
            "untot", "UNDEAD", "dämon", "DEMON", "wildtier", "BEAST", "drachkin", "DRAGONKIN", "elementar", "ELEMENTAL",
            "humanoid", "HUMANOID", "riese", "GIANT", "mechanisch", "MECHANICAL",
        },
        times = {"nacht", "NIGHT", "tages", "DAY"},
        twice = {"verdoppelt"},
        thrice = {"verdreifacht"},
        more = {"zusätzlich"},
        notStat = {"häufig"},
        notCreature = {"chance", "körperlich"},
        per5 = {"alle 5 sek."},
        stats = {
            {{"schaden", "heilung"}, "SPELLDMG", "HEAL"}, {"schaden", "SPELLDMG"}, {"heilung", "HEAL"},
            {"angriffskraft", "AP", "RAP"}, {"durchdring", "SPELLPEN"}, {"widerstände", unpack(RESISTS)}, {"mana", "MP5"},
            {"gesundheit", "HP5"}, {"willenskraft", "SPI"}, {"stärke", "STR"}, {"intelligenz", "INT"}, {"kritisch", "CRITPCT"},
            {"blocken", "BLOCKPCT"},
        },
    },
    frFR = {
        areas = {
            "forêt", "FOREST", "prairie", "GRASSLAND", "enneigée", "SNOWY", "montagneuse", "MOUNTAINOUS", "de désert",
            "DESERT", "zones désertiques", "DESERT", "déserts", "DESERT", "terres désertiques", "WASTELAND", "hantée",
            "HAUNTED", "volcanique", "VOLCANIC", "marécageuse", "SWAMP", "marécageuse", "MARSH", "caverneuse", "CAVERNOUS",
            "souterraine", "UNDERGROUND", "bastions", "STRONGHOLDS", "sur l’eau", "WATER", "sur l'eau", "WATER",
        },
        creatures = {
            "morts-vivants", "UNDEAD", "démon", "DEMON", "bête", "BEAST", "draconien", "DRAGONKIN", "élémentaire",
            "ELEMENTAL", "humanoïde", "HUMANOID", "géant", "GIANT", "mécanique", "MECHANICAL",
        },
        times = {"nuit", "NIGHT", "de jour", "DAY"},
        twice = {"doublé"},
        thrice = {"triplé"},
        more = {", plus "},
        notStat = {"souvent"},
        notCreature = {"chance", "physique"},
        per5 = {"toutes les 5 s"},
        stats = {
            {{"dégâts", "soins"}, "SPELLDMG", "HEAL"}, {"dégâts", "SPELLDMG"}, {"soins", "HEAL"},
            {"puissance d", "AP", "RAP"}, {"pénètr", "SPELLPEN"}, {"résistances", unpack(RESISTS)}, {"mana", "MP5"},
            {"de vie", "HP5"}, {"esprit", "SPI"}, {"force", "STR"}, {"intelligence", "INT"}, {"critique", "CRITPCT"},
            {"bloquer", "BLOCKPCT"},
        },
    },
    esES = {
        areas = {
            "bosque", "FOREST", "pradera", "GRASSLAND", "nevada", "SNOWY", "montañosa", "MOUNTAINOUS", "desértic", "DESERT",
            "desierto", "DESERT", "páramo", "WASTELAND", "encantad", "HAUNTED", "embrujad", "HAUNTED", "volcánica", "VOLCANIC",
            "pantano", "SWAMP", "marisma", "MARSH", "cavern", "CAVERNOUS", "subterráne", "UNDERGROUND", "bastiones",
            "STRONGHOLDS", "fortalezas y ciudades", "STRONGHOLDS", "el agua", "WATER",
        },
        creatures = {
            "no-muerto", "UNDEAD", "demonio", "DEMON", "bestia", "BEAST", "dragonante", "DRAGONKIN", "elemental", "ELEMENTAL",
            "humanoide", "HUMANOID", "gigante", "GIANT", "mecánica", "MECHANICAL",
        },
        times = {"noche", "NIGHT", "de día", "DAY", "el día", "DAY"},
        twice = {"duplica"},
        thrice = {"triplica"},
        more = {" más"},
        notStat = {"a veces", "doble de veces"},
        notCreature = {"posibilidad", "probabilidad", "físic"},
        per5 = {"cada 5 s"},
        stats = {
            {{"daño", "sanación"}, "SPELLDMG", "HEAL"}, {"daño", "SPELLDMG"}, {"sanación", "HEAL"},
            {"poder de ataque", "AP", "RAP"}, {"perfora", "SPELLPEN"}, {"resistencias", unpack(RESISTS)}, {"maná", "MP5"},
            {"salud", "HP5"}, {"espíritu", "SPI"}, {"fuerza", "STR"}, {"intelecto", "INT"}, {"crítico", "CRITPCT"},
            {"bloquear", "BLOCKPCT"},
        },
    },
    ptBR = {
        areas = {
            "floresta", "FOREST", "campina", "GRASSLAND", "nevada", "SNOWY", "montanhosa", "MOUNTAINOUS", "desértic", "DESERT",
            "deserto", "DESERT", "ermas", "WASTELAND", "assombrad", "HAUNTED", "vulcânica", "VOLCANIC", "pântano", "SWAMP",
            "brejo", "MARSH", "cavernosa", "CAVERNOUS", "subterrânea", "UNDERGROUND", "fortalezas", "STRONGHOLDS", "baluartes",
            "STRONGHOLDS", "d'água", "WATER",
        },
        creatures = {
            "mortos-vivos", "UNDEAD", "demônio", "DEMON", "fera", "BEAST", "draconiano", "DRAGONKIN", "elementa", "ELEMENTAL",
            "humanoide", "HUMANOID", "gigante", "GIANT", "mecânic", "MECHANICAL",
        },
        times = {"noite", "NIGHT", "o dia", "DAY"},
        twice = {"dobra"},
        thrice = {"triplica"},
        more = {" mais "},
        notStat = {"às vezes", "frequência"},
        notCreature = {"chance", "físic"},
        per5 = {"a cada 5 s", "por 5 s"},
        stats = {
            {{"dano", "cura"}, "SPELLDMG", "HEAL"}, {"dano", "SPELLDMG"}, {"cura", "HEAL"}, {"poder de ataque", "AP", "RAP"},
            {"perfura", "SPELLPEN"}, {"ignoram", "SPELLPEN"}, {"resistências", unpack(RESISTS)}, {"mana", "MP5"},
            {"vida", "HP5"}, {"espírito", "SPI"}, {"força", "STR"}, {"intelecto", "INT"}, {"crítico", "CRITPCT"},
            {"bloquear", "BLOCKPCT"},
        },
    },
    ruRU = {
        areas = {
            "лес", "FOREST", "поля", "GRASSLAND", "заснежен", "SNOWY", "горн", "MOUNTAINOUS", "пустын",
            "DESERT", "пустош", "WASTELAND", "проклят", "HAUNTED", "вулканич", "VOLCANIC", "болот",
            "SWAMP", "топях", "MARSH", "пещер", "CAVERNOUS", "подземел", "UNDERGROUND", "крепост",
            "STRONGHOLDS", "воде", "WATER",
        },
        creatures = {
            "нежит", "UNDEAD", "демон", "DEMON", "животн", "BEAST", "дракон", "DRAGONKIN",
            "элементал", "ELEMENTAL", "гуманоид", "HUMANOID", "великан", "GIANT", "механизм",
            "MECHANICAL",
        },
        times = {"ночью", "NIGHT", "днем", "DAY", "днём", "DAY"},
        twice = {"удваивается"},
        thrice = {"утраивается"},
        more = {" еще ", " ещё "},
        notStat = {"иногда", "чаще"},
        notCreature = {"вероятност", "физическ"},
        per5 = {"раз в 5 сек"},
        stats = {
            {{"урон", "исцелен"}, "SPELLDMG", "HEAL"}, {"урон", "SPELLDMG"}, {"исцелен", "HEAL"},
            {"сопротивления магии", "SPELLPEN"}, {"виды сопротивления", unpack(RESISTS)},
            {"атаки", "AP", "RAP"}, {"маны", "MP5"}, {"здоровья", "HP5"}, {"дух", "SPI"},
            {"сила повыш", "STR"}, {"интеллект", "INT"}, {"критического удара", "CRITPCT"},
            {"блокирования", "BLOCKPCT"},
        },
    },
    koKR = {
        areas = {
            "숲", "FOREST", "초원", "GRASSLAND", "설원", "SNOWY", "산악", "MOUNTAINOUS", "사막", "DESERT", "황무지",
            "WASTELAND", "원혼", "HAUNTED", "화산", "VOLCANIC", "늪", "SWAMP", "습지", "MARSH", "동굴", "CAVERNOUS",
            "지하", "UNDERGROUND", "요새", "STRONGHOLDS", "물속", "WATER", "물 위", "WATER",
        },
        creatures = {
            "언데드", "UNDEAD", "악마", "DEMON", "야수", "BEAST", "용족", "DRAGONKIN", "정령", "ELEMENTAL",
            "인간형", "HUMANOID", "거인", "GIANT", "기계", "MECHANICAL",
        },
        times = {"밤 시간", "NIGHT", "낮 시간", "DAY"},
        twice = {"2배"},
        thrice = {"3배"},
        more = {"추가로"},
        notStat = {"자주"},
        notCreature = {"확률", "물리"},
        per5 = {"5초마다"},
        stats = {
            {{"피해", "치유량"}, "SPELLDMG", "HEAL"}, {{"공격력", "치유량"}, "SPELLDMG", "HEAL"},
            {"피해", "SPELLDMG"}, {"공격력", "SPELLDMG"}, {"치유량", "HEAL"}, {"전투력", "AP", "RAP"},
            {"관통", "SPELLPEN"}, {"저항력", unpack(RESISTS)}, {"마나", "MP5"}, {"생명력", "HP5"}, {"정신력", "SPI"},
            {"힘이", "STR"}, {"지능", "INT"}, {"치명타", "CRITPCT"}, {"막을", "BLOCKPCT"},
        },
    },
    zhCN = {
        areas = {
            "森林", "FOREST", "草地", "GRASSLAND", "雪地", "SNOWY", "山地", "MOUNTAINOUS", "山区", "MOUNTAINOUS",
            "沙漠", "DESERT", "废土", "WASTELAND", "闹鬼", "HAUNTED", "魂萦", "HAUNTED", "火山", "VOLCANIC", "沼泽",
            "SWAMP", "泥沼", "MARSH", "洞穴", "CAVERNOUS", "地下", "UNDERGROUND", "据点", "STRONGHOLDS", "水中",
            "WATER",
        },
        creatures = {
            "亡灵", "UNDEAD", "恶魔", "DEMON", "野兽", "BEAST", "龙类", "DRAGONKIN", "元素生物", "ELEMENTAL",
            "人形生物", "HUMANOID", "巨人", "GIANT", "机械", "MECHANICAL",
        },
        times = {"夜间", "NIGHT", "白天", "DAY"},
        twice = {"翻倍"},
        thrice = {"三倍"},
        more = {"额外"},
        notStat = {"触发"},
        notCreature = {"几率", "物理"},
        per5 = {"每5秒"},
        stats = {
            {{"伤害", "治疗"}, "SPELLDMG", "HEAL"}, {"伤害", "SPELLDMG"}, {"治疗", "HEAL"}, {"攻击强度", "AP", "RAP"},
            {"穿透", "SPELLPEN"}, {"抗性", unpack(RESISTS)}, {"法力", "MP5"}, {"生命", "HP5"}, {"精神", "SPI"},
            {"力量", "STR"}, {"智力", "INT"}, {"爆击", "CRITPCT"}, {"格挡", "BLOCKPCT"},
        },
    },
    zhTW = {
        areas = {
            "森林", "FOREST", "草地", "GRASSLAND", "雪地", "SNOWY", "山區", "MOUNTAINOUS", "山巒", "MOUNTAINOUS",
            "沙漠", "DESERT", "廢土", "WASTELAND", "鬧鬼", "HAUNTED", "火山", "VOLCANIC", "沼澤", "SWAMP", "沼地",
            "MARSH", "洞穴", "CAVERNOUS", "地底", "UNDERGROUND", "要塞", "STRONGHOLDS", "水中", "WATER", "水上",
            "WATER",
        },
        creatures = {
            "不死", "UNDEAD", "惡魔", "DEMON", "野獸", "BEAST", "龍類", "DRAGONKIN", "元素生物", "ELEMENTAL",
            "人形生物", "HUMANOID", "巨人", "GIANT", "機械", "MECHANICAL",
        },
        times = {"夜間", "NIGHT", "白天", "DAY"},
        twice = {"加倍"},
        thrice = {"三倍"},
        more = {"額外"},
        notStat = {"觸發"},
        notCreature = {"機率", "物理"},
        per5 = {"每5秒"},
        stats = {
            {{"傷害", "治療"}, "SPELLDMG", "HEAL"}, {"傷害", "SPELLDMG"}, {"治療", "HEAL"}, {"攻擊強度", "AP", "RAP"},
            {"穿透", "SPELLPEN"}, {"抗性", unpack(RESISTS)}, {"法力", "MP5"}, {"生命", "HP5"}, {"精神", "SPI"},
            {"力量", "STR"}, {"智力", "INT"}, {"致命一擊", "CRITPCT"}, {"格擋", "BLOCKPCT"},
        },
    },
}

-- equip lines GetItemStats leaves out: crit with melee and ranged attacks or with spells only, hit with ranged weapons or
-- the off hand only. a phrase of each, lower case, from the client's spell texts, then its stat
local PARTS = {
    enUS = {
        "critical strike with melee and ranged attacks", "MCRIT", "critical strike with spells", "SCRIT",
        "hit with ranged weapons", "RHIT", "hit with off hand attacks", "OHHIT",
    },
    deDE = {
        "trefferchance mit nahkampf- und distanzangriffen", "MCRIT", "kritische trefferchance mit zaubern", "SCRIT",
        "trefferchance mit distanzwaffen", "RHIT", "trefferchance mit angriffen mit der schildhand", "OHHIT",
    },
    frFR = {
        "coup critique avec vos attaques en mêlée et à distance", "MCRIT", "coup critique avec vos sorts", "SCRIT",
        "toucher avec les armes à distance", "RHIT", "toucher avec vos attaques à la main gauche", "OHHIT",
    },
    -- esMX's off hand is its own
    esES = {
        "golpe crítico con ataques cuerpo a cuerpo y a distancia", "MCRIT", "golpe crítico con hechizos", "SCRIT",
        "golpear con armas a distancia", "RHIT", "golpear con ataques de mano secundaria", "OHHIT",
        "golpear con ataques con arma de mano izquierda", "OHHIT",
    },
    ptBR = {
        "acertos críticos com ataques corpo a corpo e de longo alcance", "MCRIT", "acertos críticos com feitiços", "SCRIT",
        "acerto com armas de longo alcance", "RHIT", "acertar ataques com a mão secundária", "OHHIT",
    },
    ruRU = {
        "критического удара атак в ближнем и дальнем бою", "MCRIT",
        "критического удара заклинаний", "SCRIT", "попадания в дальнем бою",
        "RHIT", "попадания оружием в левой руке", "OHHIT",
    },
    koKR = {
        "근접 및 원거리 공격의 치명타", "MCRIT", "주문의 치명타", "SCRIT", "원거리 무기의 적중률",
        "RHIT", "보조 장비의 적중률", "OHHIT",
    },
    zhCN = {
        "近战和远程攻击造成爆击", "MCRIT", "法术造成爆击", "SCRIT", "远程武器的命中", "RHIT",
        "副手攻击命中", "OHHIT",
    },
    zhTW = {
        "近戰與遠程攻擊造成致命一擊", "MCRIT", "以法術造成致命一擊", "SCRIT", "遠程武器擊中目標",
        "RHIT", "副手武器攻擊命中", "OHHIT",
    },
}
for locale, words in pairs(PARTS) do Restrictions.BONUS_WORDS[locale].parts = words end
Restrictions.BONUS_WORDS.esMX = Restrictions.BONUS_WORDS.esES

-- FDJ's tip lines are English on every client
Restrictions.ENGLISH = {
    ITEM_CLASSES_ALLOWED = "Classes: %s",
    ITEM_RACES_ALLOWED = "Races: %s",
    ITEM_MIN_LEVEL = "Requires Level %d",
    ITEM_UNIQUE = "Unique",
    ITEM_UNIQUE_EQUIPPABLE = "Unique-Equipped",
    ITEM_UNIQUE_MULTIPLE = "Unique (%d)",
    ITEM_BIND_ON_PICKUP = "Binds when picked up",
    ITEM_BIND_ON_EQUIP = "Binds when equipped",
    ITEM_BIND_ON_USE = "Binds when used",
    ITEM_SET_NAME = "%s (%d/%d)",
    ITEM_SET_BONUS = "Set: %s",
    ITEM_SET_BONUS_GRAY = "(%d) Set: %s",
    ITEM_SPELL_TRIGGER_ONUSE = "Use:",
    ITEM_SPELL_TRIGGER_ONPROC = "Chance on hit:",
    DAMAGE_TEMPLATE = "%s - %s Damage",
    DAMAGE_TEMPLATE_WITH_SCHOOL = "%s - %s %s Damage",
    SINGLE_DAMAGE_TEMPLATE = "%s Damage",
    ITEM_REQ_SKILL = "Requires %s",
    ITEM_REQ_REPUTATION = "Requires %s - %s",
    ITEM_COSMETIC = "Cosmetic",
    ITEM_SPELL_TRIGGER_ONEQUIP = "Equip:",
}

local stripCodes = ns.Util.StripCodes
Restrictions.StripCodes = stripCodes

-- "Classes: %s" -> "^Classes: (.+)$", including the |3 and |4 grammar codes of ruRU
function Restrictions.FormatToPattern(format, anchored)
    if type(format) ~= "string" or format == "" then return nil end
    local out, i, n = {}, 1, #format
    while i <= n do
        local c = format:sub(i, i)
        if c == "%" then
            local spec = format:match("^%%(%d*%$?[%-%d%.]*[sdifg%%])", i)
            if spec == "%" then
                out[#out + 1] = "%%"
                i = i + 2
            elseif spec then
                local kind = spec:sub(-1)
                out[#out + 1] = (kind == "s") and "(.-)" or "([%d%.,]+)"
                i = i + 1 + #spec
            else
                out[#out + 1] = "%%"
                i = i + 1
            end
        elseif c == "|" and format:sub(i + 1, i + 1) == "3" then
            -- |3-6(%s): declined noun
            local close = format:find(")", i, true)
            out[#out + 1] = "(.-)"
            i = close and close + 1 or n + 1
        elseif c == "|" and format:sub(i + 1, i + 1) == "4" then
            -- |4singular:plural; any form will do
            local close = format:find(";", i, true)
            out[#out + 1] = ".-"
            i = close and close + 1 or n + 1
        elseif c:match("[%^%$%(%)%.%[%]%*%+%-%?]") then
            out[#out + 1] = "%" .. c
            i = i + 1
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    local pattern = table.concat(out)
    if pattern:sub(-4) == "(.-)" then pattern = pattern:sub(1, -5) .. "(.+)" end
    if anchored ~= false then pattern = "^" .. pattern .. "$" end
    return pattern
end

local function prefix(text)
    if type(text) ~= "string" or text == "" then return nil end
    return stripCodes(text)
end

-- bonusWords: Restrictions.BONUS_WORDS for the client's language, or nil
function Restrictions.BuildPatterns(G, lineTypes, bonusWords)
    local p = {}
    p.equip, p.bonusWords = prefix(G.ITEM_SPELL_TRIGGER_ONEQUIP), bonusWords
    p.versus = {}
    for _, creature in ipairs(Restrictions.CREATURES) do
        for _, stat in ipairs({"AP", "SD"}) do
            -- not anchored at the end: Seal of the Dawn's line goes on about Scourgestones
            local key = "TOOLTIP_ITEM_STAT_" .. stat .. "_VS_" .. creature .. "_INCREASE"
            local pattern = Restrictions.FormatToPattern(G[key], false)
            if pattern then p.versus[#p.versus + 1] = {pattern = "^" .. pattern, creature = creature, stat = stat} end
        end
    end
    p.classes = Restrictions.FormatToPattern(G.ITEM_CLASSES_ALLOWED)
    p.races = Restrictions.FormatToPattern(G.ITEM_RACES_ALLOWED)
    p.minLevel = Restrictions.FormatToPattern(G.ITEM_MIN_LEVEL)
    -- after the level and reputation lines, they start the same way
    p.reqSkill = Restrictions.FormatToPattern(G.ITEM_REQ_SKILL)
    p.reqReputation = Restrictions.FormatToPattern(G.ITEM_REQ_REPUTATION)
    -- "Requires Knight-Captain" reads like a skill line: the game's own rank names tell them apart
    p.pvpRanks = {}
    for _, name in ipairs(G.PVP_RANKS or {}) do p.pvpRanks[name] = true end
    p.uniqueExact = {}
    for _, key in ipairs({"ITEM_UNIQUE", "ITEM_UNIQUE_EQUIPPABLE"}) do
        if type(G[key]) == "string" then p.uniqueExact[G[key]] = key end
    end
    p.uniquePatterns = {}
    for _, key in ipairs({"ITEM_UNIQUE_MULTIPLE", "ITEM_LIMIT_CATEGORY", "ITEM_LIMIT_CATEGORY_MULTIPLE"}) do
        local pattern = Restrictions.FormatToPattern(G[key])
        if pattern then p.uniquePatterns[#p.uniquePatterns + 1] = pattern end
    end
    p.bop, p.boe, p.bou = G.ITEM_BIND_ON_PICKUP, G.ITEM_BIND_ON_EQUIP, G.ITEM_BIND_ON_USE
    p.cosmetic = G.ITEM_COSMETIC
    p.setName = Restrictions.FormatToPattern(G.ITEM_SET_NAME)
    p.setBonus = Restrictions.FormatToPattern(G.ITEM_SET_BONUS)
    p.setBonusGray = Restrictions.FormatToPattern(G.ITEM_SET_BONUS_GRAY)
    p.use, p.proc = prefix(G.ITEM_SPELL_TRIGGER_ONUSE), prefix(G.ITEM_SPELL_TRIGGER_ONPROC)
    p.damage = {}
    -- school form first, the plain one reads "133 Frost" as the high number
    for _, key in ipairs({"DAMAGE_TEMPLATE_WITH_SCHOOL", "DAMAGE_TEMPLATE", "SINGLE_DAMAGE_TEMPLATE"}) do
        local pattern = Restrictions.FormatToPattern(G[key])
        if pattern then p.damage[#p.damage + 1] = pattern end
    end
    if type(lineTypes) == "table" then
        p.useType, p.procType = lineTypes.ItemSpellTriggerOnUse, lineTypes.ItemSpellTriggerOnProc
    end
    return p
end

-- some languages have their own comma
function Restrictions.SplitList(text)
    local list = {}
    text = text:gsub("\227\128\129", ","):gsub("\239\188\140", ",")
    for part in (text .. ","):gmatch("(.-),") do
        part = part:gsub("^%s+", ""):gsub("%s+$", "")
        if part ~= "" then list[#list + 1] = part end
    end
    return list
end

local function number(text)
    if not text then return nil end
    return tonumber((text:gsub(",", ".")))
end

-- stems: a word, then its type. every type found, sorted
local function found(text, stems)
    local keys, seen = {}, {}
    for i = 1, #stems - 1, 2 do
        local key = stems[i + 1]
        if not seen[key] and text:find(stems[i], 1, true) then
            seen[key] = true
            keys[#keys + 1] = key
        end
    end
    table.sort(keys)
    return #keys > 0 and keys or nil
end

local function anyOf(text, list)
    for _, word in ipairs(list) do
        local at = text:find(word, 1, true)
        if at then return at end
    end
    return nil
end

local function statsIn(text, words)
    for _, entry in ipairs(words.stats) do
        local all = true
        for _, word in ipairs(type(entry[1]) == "table" and entry[1] or {entry[1]}) do
            if not text:find(word, 1, true) then all = false end
        end
        if all then return {unpack(entry, 2)} end
    end
    return nil
end

-- "per 5 sec" and Korean's "2배" aren't amounts
local function numbers(text, words)
    for _, list in ipairs({words.per5, words.twice, words.thrice}) do
        for _, word in ipairs(list) do text = text:gsub(word:gsub("%p", "%%%0"), " ") end
    end
    local list = {}
    for value in text:gmatch("%d+[%.,]?%d*") do list[#list + 1] = number(value) end
    return list
end

-- the sentence a word is in starts after the last ". " or "。" before it
local function sentenceStart(text, at)
    local before = text:sub(1, at - 1)
    return math.max(before:match(".*%.%s()") or 1, before:match(".*\227\128\130()") or 1)
end

-- what an equip line adds against a creature type, in some areas or at a time of day: {kind = "area", "time" or
-- "creature", keys = {"FOREST", "GRASSLAND"}, stats = {SPELLDMG = 16, HEAL = 16}}, or nil. p: from BuildPatterns
function Restrictions.BonusLine(left, p)
    for _, entry in ipairs(p.versus or {}) do
        local amount = number(left:match(entry.pattern))
        if amount then
            local stats = entry.stat == "AP" and {AP = amount, RAP = amount} or {SPELLDMG = amount}
            return {kind = "creature", keys = {entry.creature}, stats = stats}
        end
    end
    local words, equip = p.bonusWords, p.equip
    if not (words and equip and left:sub(1, #equip) == equip) then return nil end
    local text = Util.Lower(left:sub(#equip + 1))
    local kind, keys = "area", found(text, words.areas)
    if not keys then kind, keys = "time", found(text, words.times) end
    if not keys then kind, keys = "creature", found(text, words.creatures) end
    if not keys or anyOf(text, words.notStat or {}) then return nil end
    local stats = {}
    -- a creature named in a proc ("a chance to deal 392 Shadowflame damage against Demons"), with physical attacks or a
    -- percent isn't a stat. area lines keep "chance": crit and block lines say it
    if kind == "creature" and (anyOf(text, words.notCreature or {}) or text:find("%d%s*%%") or text:find("%d\194\160%%")) then
        return nil
    end
    local more = anyOf(text, words.more)
    if more then
        -- the sentence with the extra says what it is: "Grants an additional 18 spell damage against Demons."
        local statKeys = statsIn(text:sub(sentenceStart(text, more)), words) or statsIn(text, words)
        local before = numbers(text:sub(1, more - 1), words)
        local extra = numbers(text:sub(more), words)[1] or before[#before]
        if not (statKeys and extra) then return nil end
        for _, key in ipairs(statKeys) do stats[key] = extra end
        return {kind = kind, keys = keys, stats = stats}
    end
    local times = anyOf(text, words.thrice) and 2 or anyOf(text, words.twice) and 1 or nil
    local statKeys, all = statsIn(text, words), numbers(text, words)
    if not statKeys or #all == 0 then return nil end
    -- "healing by up to 11 and damage by up to 4", doubled or not
    if statKeys[1] == "SPELLDMG" and statKeys[2] == "HEAL" and #all == 2 then
        stats.HEAL, stats.SPELLDMG = all[1] * (times or 1), all[2] * (times or 1)
    else
        for _, key in ipairs(statKeys) do stats[key] = all[1] * (times or 1) end
    end
    return {kind = kind, keys = keys, stats = stats}
end

-- an equip line with a percent of crit or hit for some attacks only: its stat ("MCRIT", "SCRIT", "RHIT", "OHHIT") and
-- the percent, or nil
function Restrictions.PartLine(left, p)
    local words, equip = p.bonusWords, p.equip
    if not (words and words.parts and equip and left:sub(1, #equip) == equip) then return nil end
    local text = Util.Lower(left:sub(#equip + 1))
    for i = 1, #words.parts - 1, 2 do
        if text:find(words.parts[i], 1, true) then
            local amount = numbers(text, words)[1]
            if amount then return words.parts[i + 1], amount end
        end
    end
    return nil
end

-- lines: {{left, right, type}}
function Restrictions.ParseLines(lines, patternSets)
    local out = {setBonuses = {}}
    local inSet = false
    for index, line in ipairs(lines or {}) do
        local left, right = stripCodes(line.leftText), stripCodes(line.rightText)
        for _, p in ipairs(patternSets) do
            if not out.classes and p.classes then
                local list = left:match(p.classes)
                if list then out.classes = Restrictions.SplitList(list) end
            end
            if not out.races and p.races then
                local list = left:match(p.races)
                if list then out.races = Restrictions.SplitList(list) end
            end
            local levelLine = p.minLevel and left:match(p.minLevel)
            if not out.minLevel and levelLine then out.minLevel = number(levelLine) end
            local faction, standing
            if p.reqReputation then faction, standing = left:match(p.reqReputation) end
            if faction and not out.reqReputation then out.reqReputation, out.reqStanding = faction, standing end
            if p.reqSkill and not levelLine and not faction then
                local text = left:match(p.reqSkill)
                if text and p.pvpRanks[text] then
                    out.pvpRank = out.pvpRank or text
                elseif text then
                    -- a second one is a specialisation: "Requires Gnomish Engineer"
                    local name, rank = text:match("^(.-)%s*%((%d+)%)$")
                    local skill = {name = name or text, rank = tonumber(rank)}
                    out.reqSkill = out.reqSkill or skill
                    -- each pattern set reads the line again
                    out.reqSkills = out.reqSkills or {}
                    local seen = false
                    for _, known in ipairs(out.reqSkills) do if known.name == skill.name then seen = true end end
                    if not seen then out.reqSkills[#out.reqSkills + 1] = skill end
                end
            end
            if not out.unique then
                if p.uniqueExact[left] then
                    out.unique = p.uniqueExact[left] == "ITEM_UNIQUE_EQUIPPABLE" and "equipped" or "unique"
                else
                    for _, pattern in ipairs(p.uniquePatterns) do
                        if left:match(pattern) then out.unique = "unique" end
                    end
                end
            end
            if p.cosmetic and left == p.cosmetic then out.cosmetic = true end
            if not out.bind then
                if left == p.bop then
                    out.bind = "BOP"
                elseif left == p.boe then
                    out.bind = "BOE"
                elseif left == p.bou then
                    out.bind = "BOU"
                end
            end
            -- right half of the damage line, the label differs between clients
            if not out.speed and right ~= "" then
                for _, pattern in ipairs(p.damage) do
                    local low, high = left:match(pattern)
                    if low then
                        out.speed = number(right:match("(%d+[%.,]%d+)"))
                        low, high = number(low:match("[%d%.,]+")), high and number(high:match("[%d%.,]+"))
                        if out.speed and out.speed > 0 and low then
                            out.dps = (low + (high or low)) / 2 / out.speed
                            out.minDamage, out.maxDamage = low, high or low
                        end
                        break
                    end
                end
            end
            local part, percent = Restrictions.PartLine(left, p)
            if part then
                out.parts, out.partLines = out.parts or {}, out.partLines or {}
                if not out.partLines[left] then
                    out.partLines[left] = true
                    out.parts[part] = (out.parts[part] or 0) + percent
                end
            end
            -- GetItemStats has the other equip lines
            local bonus = Restrictions.BonusLine(left, p)
            if bonus then
                out.bonuses, out.bonusLines = out.bonuses or {}, out.bonusLines or {}
                if not out.bonusLines[left] then
                    out.bonusLines[left] = true
                    out.bonuses[#out.bonuses + 1] = bonus
                end
            end
            if (p.useType and line.type == p.useType) or (p.use and left:sub(1, #p.use) == p.use) then
                out.hasUse = true
            end
            if (p.procType and line.type == p.procType) or (p.proc and left:sub(1, #p.proc) == p.proc) then
                out.hasProc = true
            end
            if not out.setName and p.setName and index > 1 then
                local name, _, total = left:match(p.setName)
                if name and tonumber(total) then
                    -- "/y" counts the set's pieces the client has loaded so far: 0 is no size yet
                    out.setName, out.setTotal = name, tonumber(total) > 0 and tonumber(total) or nil
                    inSet = true
                end
            end
            if inSet and p.setBonus and (left:match(p.setBonus) or (p.setBonusGray and left:match(p.setBonusGray))) then
                if out.setBonuses[#out.setBonuses] ~= left then out.setBonuses[#out.setBonuses + 1] = left end
            end
        end
    end
    return out
end

function Restrictions.TipLines(tip)
    local lines = {}
    if type(tip) ~= "table" then return lines end
    for _, entry in ipairs(tip) do
        if type(entry) == "string" then
            lines[#lines + 1] = {leftText = entry}
        elseif type(entry) == "table" then
            lines[#lines + 1] = {leftText = entry[1], rightText = entry[2]}
        end
    end
    -- no name line in a tip, so the set line can't be first
    table.insert(lines, 1, {leftText = ""})
    return lines
end

function Restrictions.NameSet(names)
    local set = {}
    for _, name in ipairs(names) do if type(name) == "string" and name ~= "" then set[Util.Lower(name)] = true end end
    return set
end

function Restrictions.ExcludesName(list, nameSet)
    if not list then return false end
    for _, name in ipairs(list) do if nameSet[Util.Lower(name)] then return false end end
    return true
end
