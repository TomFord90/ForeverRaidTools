local _, FRT = ...

local Consumables = {}
FRT.Consumables = Consumables

local Compat = FRT.Compat

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

local CATEGORY_ORDER = {
    "flask", "elixir", "food", "drink", "weapon", "potion", "resist", "scroll", "rune", "bandage", "bomb", "ammo",
}
Consumables.CATEGORY_ORDER = CATEGORY_ORDER

local CATEGORY_LABELS = {
    flask   = { zh = "合剂",   en = "Flask" },
    elixir  = { zh = "药剂",   en = "Elixir" },
    food    = { zh = "食物",   en = "Food" },
    drink   = { zh = "饮料",   en = "Drink" },
    weapon  = { zh = "武器",   en = "Weapon" },
    potion  = { zh = "药水",   en = "Potion" },
    resist  = { zh = "抗性",   en = "Resist" },
    scroll  = { zh = "卷轴",   en = "Scroll" },
    rune    = { zh = "符文",   en = "Rune" },
    bandage = { zh = "绷带",   en = "Bandage" },
    bomb    = { zh = "炸药",   en = "Bomb" },
    ammo    = { zh = "弹药",   en = "Ammo" },
    other   = { zh = "其他",   en = "Other" }, -- fallback label for arbitrary custom ItemIDs only
}

function Consumables.GetCategoryLabel(cat)
    local info = CATEGORY_LABELS[cat or "other"] or CATEGORY_LABELS.other
    return P(info.zh, info.en)
end

-- WoW Forever (16001) verified consumables catalog
-- Fields: id, nameZH, nameEN, cat, reqProf, reqSkill, reqGoblin, reqClass, ammoType, zoneOnly, noAH, noteZH, noteEN
local ITEMS = {
    -- Flasks (2h, persist through death)
    [13510]  = { id = 13510,  nameZH = "泰坦合剂",         nameEN = "Flask of the Titans",            cat = "flask", noteZH = "+1200生命值(2h)", noteEN = "+1200 HP (2h)" },
    [13511]  = { id = 13511,  nameZH = "精炼智慧合剂",     nameEN = "Flask of Distilled Wisdom",      cat = "flask", noteZH = "+2000法力值(2h)", noteEN = "+2000 Mana (2h)" },
    [13512]  = { id = 13512,  nameZH = "超级能量合剂",     nameEN = "Flask of Supreme Power",         cat = "flask", noteZH = "+150法伤(2h)", noteEN = "+150 SP (2h)" },
    [13513]  = { id = 13513,  nameZH = "多重抗性合剂",     nameEN = "Flask of Chromatic Resistance",  cat = "flask", noteZH = "+25全抗(2h)", noteEN = "+25 All Res (2h)" },
    [274273] = { id = 274273, nameZH = "自然精准合剂",     nameEN = "Flask of Natural Accuracy",      cat = "flask", zoneOnly = "hyjal_deep", noteZH = "+2%命中 +30耐(仅海山/深穴)", noteEN = "+2% Hit +30 Stam (Hyjal/Deep)" },
    [274274] = { id = 274274, nameZH = "自然侵攻合剂",     nameEN = "Flask of Natural Aggression",    cat = "flask", zoneOnly = "hyjal_deep", noteZH = "+2%爆击 +30耐(仅海山/深穴)", noteEN = "+2% Crit +30 Stam (Hyjal/Deep)" },
    [274275] = { id = 274275, nameZH = "自然精确合剂",     nameEN = "Flask of Natural Precision",     cat = "flask", zoneOnly = "hyjal_deep", noteZH = "-2%闪避/招架 +30耐(仅海山/深穴)", noteEN = "-2% Dodge/Parry +30 Stam (Hyjal/Deep)" },
    [274276] = { id = 274276, nameZH = "自然迅捷合剂",     nameEN = "Flask of Natural Swiftness",     cat = "flask", zoneOnly = "hyjal_deep", noteZH = "+2%急速 +30耐(仅海山/深穴)", noteEN = "+2% Haste +30 Stam (Hyjal/Deep)" },

    -- Elixirs (1h, lost on death)
    [250329] = { id = 250329, nameZH = "密集阵药剂",       nameEN = "Elixir of Phalanx",              cat = "elixir", noteZH = "+400生命 +500护甲(1h, 不与牧师耐力冲突)", noteEN = "+400 HP +500 Armor (1h, stacks with Fortitude)" },
    [250351] = { id = 250351, nameZH = "灰熊药剂",         nameEN = "Elixir of the Grizzly",          cat = "elixir", noteZH = "+25力量 +2%爆击(1h)", noteEN = "+25 Str +2% Crit (1h)" },
    [13452]  = { id = 13452,  nameZH = "猫鼬药剂",         nameEN = "Elixir of the Mongoose",         cat = "elixir", noteZH = "+25敏捷 +2%爆击(1h)", noteEN = "+25 Agi +2% Crit (1h)" },
    [9206]   = { id = 9206,   nameZH = "巨人药剂",         nameEN = "Elixir of Giants",               cat = "elixir", noteZH = "+25力量(1h)", noteEN = "+25 Str (1h)" },
    [246948] = { id = 246948, nameZH = "提纯火酒",         nameEN = "Distilled Firewater",            cat = "elixir", statGroup = "elixir_ap_35", noteZH = "+35攻强(炼金版)", noteEN = "+35 AP (Alchemy)" },
    [12820]  = { id = 12820,  nameZH = "冬泉火酒",         nameEN = "Winterfall Firewater",           cat = "elixir", statGroup = "elixir_ap_35", noteZH = "+35攻强(同提纯火酒)", noteEN = "+35 AP" },
    [13454]  = { id = 13454,  nameZH = "强效奥法药剂",     nameEN = "Greater Arcane Elixir",          cat = "elixir", noteZH = "+35法伤(1h)", noteEN = "+35 SP (1h)" },
    [250333] = { id = 250333, nameZH = "强效牧师药剂",     nameEN = "Greater Cleric's Elixir",        cat = "elixir", noteZH = "+40治疗效果(1h)", noteEN = "+40 Healing (1h)" },
    [250341] = { id = 250341, nameZH = "强效魔血药剂",     nameEN = "Greater Mageblood Elixir",       cat = "elixir", noteZH = "+20五回(1h)", noteEN = "+20 MP5 (1h)" },
    [21546]  = { id = 21546,  nameZH = "神圣能量药剂",     nameEN = "Elixir of Holy Power",           cat = "elixir", noteZH = "+40神圣法伤(1h)", noteEN = "+40 Holy SP (1h)" },
    [9264]   = { id = 9264,   nameZH = "暗影之力药剂",     nameEN = "Elixir of Shadow Power",         cat = "elixir", noteZH = "+40暗影法伤(1h)", noteEN = "+40 Shadow SP (1h)" },
    [250343] = { id = 250343, nameZH = "自然能量药剂",     nameEN = "Elixir of Nature Power",         cat = "elixir", noteZH = "+40自然法伤(1h)", noteEN = "+40 Nature SP (1h)" },
    [17708]  = { id = 17708,  nameZH = "冰霜之力药剂",     nameEN = "Elixir of Frost Power",          cat = "elixir", noteZH = "+15冰霜法伤(1h)", noteEN = "+15 Frost SP (1h)" },
    [6373]   = { id = 6373,   nameZH = "火力药剂",         nameEN = "Elixir of Firepower",            cat = "elixir", noteZH = "+10火焰法伤(1h)", noteEN = "+10 Fire SP (1h)" },
    [250337] = { id = 250337, nameZH = "夜枭药剂",         nameEN = "Elixir of the Owl",              cat = "elixir", noteZH = "+25智力 +2%爆击(1h, 与先知/巨鲸互斥)", noteEN = "+25 Int +2% Crit (1h, conflicts with Sages/Whale)" },
    [250338] = { id = 250338, nameZH = "先知药剂",         nameEN = "Elixir of Sages",                cat = "elixir", statGroup = "elixir_spi_crit", noteZH = "+25精神 +2%爆击(1h, 与夜枭互斥)", noteEN = "+25 Spirit +2% Crit (1h, conflicts with Owl)" },
    [250348] = { id = 250348, nameZH = "巨鲸药剂",         nameEN = "Elixir of the Whale",            cat = "elixir", statGroup = "elixir_spi_crit", noteZH = "+25精神 +2%爆击(1h, 与夜枭互斥)", noteEN = "+25 Spirit +2% Crit (1h, conflicts with Owl)" },
    [13445]  = { id = 13445,  nameZH = "超强防御药剂",     nameEN = "Elixir of Superior Defense",     cat = "elixir", noteZH = "+450护甲(1h)", noteEN = "+450 Armor (1h)" },
    [20007]  = { id = 20007,  nameZH = "魔血药剂",         nameEN = "Mageblood Potion",               cat = "elixir", noteZH = "+12五回(1h)", noteEN = "+12 MP5 (1h)" },

    -- Food (grouped by equivalent Well Fed stats on WoW Forever 16001)
    [249870] = { id = 249870, nameZH = "先知茶",           nameEN = "Sage's Tea",                     cat = "food", statGroup = "food_heal_44", noteZH = "+44治疗强度(15分钟)", noteEN = "+44 Healing Power (15m)" },
    [13935]  = { id = 13935,  nameZH = "烤鲑鱼",           nameEN = "Baked Salmon",                   cat = "food", statGroup = "food_sp_45",   noteZH = "顶级法伤食物(Lv45)", noteEN = "Top Spell Damage (Lv45)" },
    [13933]  = { id = 13933,  nameZH = "炖龙虾",           nameEN = "Lobster Stew",                   cat = "food", statGroup = "food_sp_45",   noteZH = "顶级法伤食物(Lv45)", noteEN = "Top Spell Damage (Lv45)" },
    [13931]  = { id = 13931,  nameZH = "夜鳞鱼汤",         nameEN = "Nightfin Soup",                  cat = "food", noteZH = "中级法伤食物(Lv35)", noteEN = "Mid Spell Damage (Lv35)" },
    [274971] = { id = 274971, nameZH = "咸水海鲜炖肉",     nameEN = "Briny Seafood Stew",             cat = "food", noteZH = "法伤食物(200级)", noteEN = "Spell power food (200)" },
    [250068] = { id = 250068, nameZH = "美味海龟肉汤",     nameEN = "Savory Turtle Bisque",           cat = "food", statGroup = "food_stam_20", noteZH = "+20耐力食物", noteEN = "+20 Stamina" },
    [250081] = { id = 250081, nameZH = "蛤蜊扁面条",       nameEN = "Clam Linguine",                  cat = "food", statGroup = "food_stam_20", noteZH = "+20耐力食物", noteEN = "+20 Stamina" },
    [21023]  = { id = 21023,  nameZH = "迪尔格的超美味奇美拉肉片", nameEN = "Dirge's Kickin' Chimaerok Chops", cat = "food", unreleased = true, noteZH = "+25耐力食物(未开放)", noteEN = "+25 Stamina (unreleased)" },
    [286152] = { id = 286152, nameZH = "板鳞鱼",           nameEN = "Scaleplate Fish",                cat = "food", noteZH = "护甲食物", noteEN = "Armor food" },
    [250070] = { id = 250070, nameZH = "熊肉普切塔",       nameEN = "Bear Bruschetta",                cat = "food", statGroup = "food_str_20",  noteZH = "+20力量食物", noteEN = "+20 Strength" },
    [250071] = { id = 250071, nameZH = "冒热气的雄鹿排",   nameEN = "Steaming Venison Steak",         cat = "food", statGroup = "food_str_20",  noteZH = "+20力量食物", noteEN = "+20 Strength" },
    [20452]  = { id = 20452,  nameZH = "沙漠肉丸子",       nameEN = "Smoked Desert Dumplings",        cat = "food", statGroup = "food_str_20",  noteZH = "+20力量食物", noteEN = "+20 Strength" },
    [250069] = { id = 250069, nameZH = "黑椒侧腹肉",       nameEN = "Peppercorn Flank Steak",         cat = "food", statGroup = "food_agi_20",  noteZH = "+20敏捷食物", noteEN = "+20 Agility" },
    [250072] = { id = 250072, nameZH = "迅击肉排",         nameEN = "Swiftstrike Steak",              cat = "food", statGroup = "food_agi_20",  noteZH = "+20敏捷食物", noteEN = "+20 Agility" },
    [13932]  = { id = 13932,  nameZH = "水煮阳鳞鲑鱼",     nameEN = "Poached Sunscale Salmon",        cat = "food", noteZH = "中级攻强食物(Lv35)", noteEN = "Mid Attack Power (Lv35)" },
    [13934]  = { id = 13934,  nameZH = "大鱼片",           nameEN = "Mightfish Steak",                cat = "food", statGroup = "food_ap_40",   noteZH = "+40攻击强度(Lv45)", noteEN = "+40 Attack Power (Lv45)" },
    [13928]  = { id = 13928,  nameZH = "烤鱿鱼",           nameEN = "Grilled Squid",                  cat = "food", statGroup = "food_crit_1",  noteZH = "+1%爆击", noteEN = "+1% Crit" },
    [13929]  = { id = 13929,  nameZH = "烟熏鲈鱼",         nameEN = "Hot Smoked Bass",                cat = "food", statGroup = "food_crit_1",  noteZH = "+1%爆击", noteEN = "+1% Crit" },
    [250066] = { id = 250066, nameZH = "翱翔的潘普洛纳",   nameEN = "Soaring Pamplona",               cat = "food", statGroup = "food_int_20",  noteZH = "+20智力食物", noteEN = "+20 Intellect" },
    [250067] = { id = 250067, nameZH = "蝙蝠肉碎",         nameEN = "Minced Bat Meat",                cat = "food", statGroup = "food_int_20",  noteZH = "+20智力食物", noteEN = "+20 Intellect" },
    [250075] = { id = 250075, nameZH = "史前手撕迅猛龙肉", nameEN = "Prehistoric Pulled Raptor",      cat = "food", statGroup = "food_int_20",  noteZH = "+20智力食物", noteEN = "+20 Intellect" },

    -- Weapon oils / stones / poisons
    [18262]  = { id = 18262,  nameZH = "元素磨刀石",       nameEN = "Elemental Sharpening Stone",     cat = "weapon", noteZH = "+2%爆击(锐器)", noteEN = "+2% Crit (bladed)" },
    [12404]  = { id = 12404,  nameZH = "致密磨刀石",       nameEN = "Dense Sharpening Stone",         cat = "weapon", noteZH = "+8伤害(锐器)", noteEN = "+8 Dmg (bladed)" },
    [12643]  = { id = 12643,  nameZH = "致密平衡石",       nameEN = "Dense Weightstone",              cat = "weapon", noteZH = "+8伤害(钝器)", noteEN = "+8 Dmg (blunt)" },
    [20747]  = { id = 20747,  nameZH = "次级法力之油",     nameEN = "Lesser Mana Oil",                cat = "weapon", noteZH = "+8五回(5次/瓶, 当前版本可用)", noteEN = "+8 MP5 (5 charges, live)" },
    [20750]  = { id = 20750,  nameZH = "巫师之油",         nameEN = "Wizard Oil",                     cat = "weapon", noteZH = "+24法伤(5次/瓶, 当前版本可用)", noteEN = "+24 SP (5 charges, live)" },
    [20746]  = { id = 20746,  nameZH = "次级巫师之油",     nameEN = "Lesser Wizard Oil",              cat = "weapon", noteZH = "+16法伤(5次/瓶)", noteEN = "+16 SP (5 charges)" },
    [20745]  = { id = 20745,  nameZH = "初级法力之油",     nameEN = "Minor Mana Oil",                 cat = "weapon", noteZH = "+4五回(5次/瓶)", noteEN = "+4 MP5 (5 charges)" },
    [20744]  = { id = 20744,  nameZH = "初级巫师之油",     nameEN = "Minor Wizard Oil",               cat = "weapon", noteZH = "+8法伤(5次/瓶)", noteEN = "+8 SP (5 charges)" },
    [20749]  = { id = 20749,  nameZH = "卓越巫师之油",     nameEN = "Brilliant Wizard Oil",           cat = "weapon", unreleased = true, noteZH = "法伤+爆击(未开放/后期)", noteEN = "SP + Crit (unreleased/later)" },
    [20748]  = { id = 20748,  nameZH = "卓越法力之油",     nameEN = "Brilliant Mana Oil",             cat = "weapon", unreleased = true, noteZH = "五回+治疗(未开放/后期)", noteEN = "MP5 + Heal (unreleased/later)" },
    [8928]   = { id = 8928,   nameZH = "速效毒药 VI",      nameEN = "Instant Poison VI",              cat = "weapon", reqClass = "ROGUE", noteZH = "盗贼专用", noteEN = "Rogue only" },
    [20844]  = { id = 20844,  nameZH = "致命毒药 V",       nameEN = "Deadly Poison V",                cat = "weapon", reqClass = "ROGUE", noteZH = "盗贼专用", noteEN = "Rogue only" },
    [234444] = { id = 234444, nameZH = "玄秘毒药 II",      nameEN = "Occult Poison II",               cat = "weapon", reqClass = "ROGUE", noteZH = "盗贼专用", noteEN = "Rogue only" },

    -- Combat / Emergency potions
    [13455]  = { id = 13455,  nameZH = "强效石盾药水",     nameEN = "Greater Stoneshield Potion",     cat = "potion", noteZH = "+2000护甲(2分钟)", noteEN = "+2000 Armor (2m)" },
    [13442]  = { id = 13442,  nameZH = "强效怒气药水",     nameEN = "Mighty Rage Potion",             cat = "potion", reqClass = "WARRIOR", noteZH = "战士专用", noteEN = "Warrior only" },
    [13444]  = { id = 13444,  nameZH = "特效法力药水",     nameEN = "Major Mana Potion",              cat = "potion", noteZH = "回蓝药水", noteEN = "Mana restore" },
    [13446]  = { id = 13446,  nameZH = "特效治疗药水",     nameEN = "Major Healing Potion",           cat = "potion", noteZH = "回血应急", noteEN = "Health restore" },
    [3387]   = { id = 3387,   nameZH = "有限无敌药水",     nameEN = "Limited Invulnerability Potion", cat = "potion", noteZH = "6秒物理免疫", noteEN = "6s physical immune" },
    [20008]  = { id = 20008,  nameZH = "活力行动药水",     nameEN = "Living Action Potion",           cat = "potion", noteZH = "解昏迷/定身", noteEN = "Clear stun/root" },
    [5634]   = { id = 5634,   nameZH = "自由行动药剂",     nameEN = "Free Action Potion",             cat = "potion", noteZH = "30秒免控", noteEN = "30s stun/root immune" },
    [250937] = { id = 250937, nameZH = "特效法术爆破药水", nameEN = "Major Spellblasting Potion",     cat = "potion", noteZH = "法系爆发药水", noteEN = "Caster burst potion" },
    [250943] = { id = 250943, nameZH = "特效狂乱药水",     nameEN = "Major Frenzy Potion",            cat = "potion", noteZH = "物理爆发药水", noteEN = "Physical burst potion" },
    [250949] = { id = 250949, nameZH = "特效修补药水",     nameEN = "Major Mending Potion",           cat = "potion", noteZH = "治疗爆发药水", noteEN = "Healer burst potion" },
    [7676]   = { id = 7676,   nameZH = "菊花茶",           nameEN = "Thistle Tea",                    cat = "potion", reqClass = "ROGUE", noteZH = "盗贼回能", noteEN = "Rogue energy restore" },

    -- Runes
    [20520]  = { id = 20520,  nameZH = "黑暗符文",         nameEN = "Dark Rune",                      cat = "rune", noteZH = "独立2分钟CD回蓝", noteEN = "Separate 2m CD mana" },

    -- Resistance potions
    [13457]  = { id = 13457,  nameZH = "强效火焰防护药水", nameEN = "Greater Fire Protection Potion",   cat = "resist", noteZH = "吸收火焰伤害", noteEN = "Fire shield" },
    [13458]  = { id = 13458,  nameZH = "强效自然防护药水", nameEN = "Greater Nature Protection Potion", cat = "resist", noteZH = "吸收自然伤害", noteEN = "Nature shield" },
    [13459]  = { id = 13459,  nameZH = "强效暗影防护药水", nameEN = "Greater Shadow Protection Potion", cat = "resist", noteZH = "吸收暗影伤害", noteEN = "Shadow shield" },
    [13456]  = { id = 13456,  nameZH = "强效冰霜防护药水", nameEN = "Greater Frost Protection Potion",  cat = "resist", noteZH = "吸收冰霜伤害", noteEN = "Frost shield" },
    [13461]  = { id = 13461,  nameZH = "强效奥术防护药水", nameEN = "Greater Arcane Protection Potion", cat = "resist", noteZH = "吸收奥术伤害", noteEN = "Arcane shield" },

    -- Engineering / Non-engineering bombs (all share explosive cooldown category)
    [10646]  = { id = 10646,  nameZH = "地精工兵炸药",         nameEN = "Goblin Sapper Charge",       cat = "bomb", reqProf = "engineering", reqSkill = 205, noteZH = "需工程学(205), 炸药类共CD", noteEN = "Req. Eng (205), shares explosive CD" },
    [15993]  = { id = 15993,  nameZH = "瑟银手榴弹",           nameEN = "Thorium Grenade",            cat = "bomb", reqProf = "engineering", reqSkill = 260, noteZH = "需工程学(260), 炸药类共CD", noteEN = "Req. Eng (260), shares explosive CD" },
    [18641]  = { id = 18641,  nameZH = "致密炸弹",             nameEN = "Dense Dynamite",             cat = "bomb", reqProf = "engineering", reqSkill = 250, noteZH = "需工程学(250), 炸药类共CD", noteEN = "Req. Eng (250), shares explosive CD" },
    [260814] = { id = 260814, nameZH = "安全型号灵巧炸药",     nameEN = "Safe-Model Sapper Charge",   cat = "bomb", noteZH = "无限服免工程工兵炸药, 炸药类共CD", noteEN = "No eng required, shares explosive CD" },
    [260816] = { id = 260816, nameZH = "简易投掷瑟银手榴弹",   nameEN = "EZ-Thro Thorium Grenade",    cat = "bomb", noteZH = "无限服免工程手榴弹, 炸药类共CD", noteEN = "No eng required, shares explosive CD" },
    [18588]  = { id = 18588,  nameZH = "简易投掷炸弹 II",      nameEN = "EZ-Thro Dynamite II",        cat = "bomb", noteZH = "免工程普通炸弹, 炸药类共CD", noteEN = "No eng required, shares explosive CD" },

    -- Hunter ammunition
    [274387] = { id = 274387, nameZH = "迅捷羽毛箭",       nameEN = "Swiftfeather Arrows",            cat = "ammo", reqClass = "HUNTER", ammoType = "arrow",  noteZH = "弓/弩适用", noteEN = "For Bow / Crossbow" },
    [274388] = { id = 274388, nameZH = "迅捷打击弹",       nameEN = "Swiftstrike Shells",             cat = "ammo", reqClass = "HUNTER", ammoType = "bullet", noteZH = "枪械适用", noteEN = "For Guns" },
    [18042]  = { id = 18042,  nameZH = "瑟银之箭",         nameEN = "Thorium Headed Arrow",           cat = "ammo", reqClass = "HUNTER", ammoType = "arrow",  noteZH = "弓/弩适用(备选)", noteEN = "For Bow / Crossbow" },
    [15997]  = { id = 15997,  nameZH = "瑟银弹",           nameEN = "Thorium Shells",                 cat = "ammo", reqClass = "HUNTER", ammoType = "bullet", noteZH = "枪械适用(备选)", noteEN = "For Guns" },
}
Consumables.ITEMS = ITEMS

Consumables.FLASK_OPTIONS = {
    { id = 13510,  tagZH = "T",          tagEN = "Tank" },
    { id = 13511,  tagZH = "奶",         tagEN = "Healer" },
    { id = 13512,  tagZH = "法系DPS",    tagEN = "Caster" },
    { id = 13513,  tagZH = "抗性",       tagEN = "Resist" },
    { id = 274273, tagZH = "海山/深穴命中", tagEN = "Hit" },
    { id = 274274, tagZH = "海山/深穴爆击", tagEN = "Crit" },
    { id = 274275, tagZH = "海山/深穴T",  tagEN = "Tank" },
    { id = 274276, tagZH = "海山/深穴急速", tagEN = "Haste" },
}

Consumables.WEAPON_OIL_OPTIONS = {
    { id = 20747, kind = "mana",   isOil = true, tagZH = "+8五回",  tagEN = "+8 MP5" },
    { id = 20750, kind = "wizard", isOil = true, tagZH = "+24法伤", tagEN = "+24 SP" },
    { id = 20746, kind = "wizard", isOil = true, tagZH = "+16法伤", tagEN = "+16 SP" },
    { id = 20745, kind = "mana",   isOil = true, tagZH = "+4五回",  tagEN = "+4 MP5" },
    { id = 20744, kind = "wizard", isOil = true, tagZH = "+8法伤",  tagEN = "+8 SP" },
}
Consumables.OIL_OPTIONS = Consumables.WEAPON_OIL_OPTIONS

Consumables.WEAPON_STONE_OPTIONS = {
    { id = 18262, isOil = false, tagZH = "+2%爆击·锐器", tagEN = "+2% Crit (Bladed)" },
    { id = 12404, isOil = false, tagZH = "+8伤害·锐器",  tagEN = "+8 Dmg (Bladed)" },
    { id = 12643, isOil = false, tagZH = "+8伤害·钝器",  tagEN = "+8 Dmg (Blunt)" },
}

Consumables.AMMO_OPTIONS = {
    { id = 274387, ammoType = "arrow",  tagZH = "弓/弩 · 顶级", tagEN = "Bow/Xbow" },
    { id = 274388, ammoType = "bullet", tagZH = "枪械 · 顶级", tagEN = "Gun" },
    { id = 18042,  ammoType = "arrow",  tagZH = "弓/弩",      tagEN = "Bow/Xbow" },
    { id = 15997,  ammoType = "bullet", tagZH = "枪械",       tagEN = "Gun" },
}

Consumables.MISSING_BUFF_ELIXIRS = {
    { key = "spirit",    itemID = 250338, labelZH = "缺精神 (先知药剂)", labelEN = "No Spirit (Sages)",   badgeZH = "缺精神补剂", badgeEN = "No Spirit", providerClass = "PRIEST" },
    { key = "intellect", itemID = 250337, labelZH = "缺智力 (夜枭药剂)", labelEN = "No Int (Owl)",        badgeZH = "缺智力补剂", badgeEN = "No Int",    providerClass = "MAGE" },
}

Consumables.CRIT_ELIXIR_OPTIONS = {
    { id = 13452,  kind = "phys",   tagZH = "+25敏+2%暴", tagEN = "+25 Agi +2% Crit" },
    { id = 250351, kind = "phys",   tagZH = "+25力+2%暴", tagEN = "+25 Str +2% Crit" },
    { id = 250337, kind = "caster", tagZH = "+25智+2%暴", tagEN = "+25 Int +2% Crit" },
    { id = 250338, kind = "spirit", tagZH = "+25精+2%暴", tagEN = "+25 Spi +2% Crit" },
    { id = 250348, kind = "spirit", tagZH = "+25精+2%暴", tagEN = "+25 Spi +2% Crit" },
}

local CRIT_ELIXIR_LOOKUP = {}
for i = 1, #Consumables.CRIT_ELIXIR_OPTIONS do
    CRIT_ELIXIR_LOOKUP[Consumables.CRIT_ELIXIR_OPTIONS[i].id] = true
end

Consumables.MUTUAL_EXCLUSION_GROUPS = {
    {
        key = "owl_sages",
        labelZH = "夜枭与先知/巨鲸药剂互斥（同时喝会互相顶掉）",
        labelEN = "Elixir of the Owl and Sages/Whale are mutually exclusive",
        items = { [250337] = true, [250338] = true, [250348] = true },
    },
}

function Consumables.GetMutualExclusionGroup(itemID)
    if not itemID then return nil end
    for i = 1, #Consumables.MUTUAL_EXCLUSION_GROUPS do
        local grp = Consumables.MUTUAL_EXCLUSION_GROUPS[i]
        if grp.items and grp.items[itemID] then
            return grp
        end
    end
    return nil
end

function Consumables.FindMutuallyExclusiveConflict(itemID, list)
    if not itemID or type(list) ~= "table" then return nil end
    local grp = Consumables.GetMutualExclusionGroup(itemID)
    if not grp then return nil end
    for i = 1, #list do
        local e = list[i]
        if e and e.enabled ~= false and e.itemID and e.itemID ~= itemID and grp.items[e.itemID] then
            return e.itemID, grp, i
        end
    end
    return nil
end

local OIL_LOOKUP = {}
for i = 1, #Consumables.WEAPON_OIL_OPTIONS do
    OIL_LOOKUP[Consumables.WEAPON_OIL_OPTIONS[i].id] = true
end
-- Legacy unreleased oils remain recognized so saved custom templates can still switch away to live oils
local LEGACY_OIL_LOOKUP = { [20748] = true, [20749] = true }

local STONE_LOOKUP = {}
for i = 1, #Consumables.WEAPON_STONE_OPTIONS do
    STONE_LOOKUP[Consumables.WEAPON_STONE_OPTIONS[i].id] = true
end

local FLASK_LOOKUP = {}
for i = 1, #Consumables.FLASK_OPTIONS do
    FLASK_LOOKUP[Consumables.FLASK_OPTIONS[i].id] = Consumables.FLASK_OPTIONS[i]
end

local HEALER_SPECS = {
    PALADIN_HOLY = true,
    PRIEST_DISC  = true,
    PRIEST_HOLY  = true,
    SHAMAN_REST  = true,
    DRUID_REST   = true,
}

local CASTER_SPECS = {
    MAGE_ARCANE   = true,
    MAGE_FIRE     = true,
    MAGE_FROST    = true,
    WARLOCK_AFF   = true,
    WARLOCK_DEMO  = true,
    WARLOCK_DESTRO = true,
    PRIEST_SHADOW = true,
    DRUID_BALANCE = true,
    SHAMAN_ELE    = true,
}

local TANK_SPECS = {
    WARRIOR_PROT = true,
    DRUID_BEAR   = true,
    PALADIN_PROT = true,
    SHAMAN_TANK  = true,
}

function Consumables.IsHealerSpec(specKey)
    return specKey ~= nil and HEALER_SPECS[specKey] == true
end

function Consumables.IsWeaponOil(itemID)
    return itemID ~= nil and (OIL_LOOKUP[itemID] == true or LEGACY_OIL_LOOKUP[itemID] == true)
end

function Consumables.IsWeaponStone(itemID)
    return itemID ~= nil and STONE_LOOKUP[itemID] == true
end

function Consumables.IsWeaponOilOrStone(itemID)
    return Consumables.IsWeaponOil(itemID) or Consumables.IsWeaponStone(itemID)
end

function Consumables.SpecBenefitsFromMissingBuff(specKey, buffKey)
    if not buffKey then return false end
    if buffKey == "spirit" then
        return Consumables.IsHealerSpec(specKey) or (specKey ~= nil and CASTER_SPECS[specKey] == true)
    elseif buffKey == "intellect" then
        if not specKey then return true end
        if specKey:find("^WARRIOR_") or specKey:find("^ROGUE_") or specKey == "DRUID_BEAR" then
            return false
        end
        return true
    end
    return false
end

function Consumables.DetectGroupMissingBuffs()
    local inGroup = (type(_G.IsInGroup) == "function" and _G.IsInGroup()) or false
    local inRaid = (type(_G.IsInRaid) == "function" and _G.IsInRaid()) or false
    if not inGroup and not inRaid then
        return { inGroup = false, hasPriest = false, hasMage = false, missing = {} }
    end

    local hasPriest = false
    local hasMage = false
    local function CheckUnit(u)
        if type(_G.UnitExists) == "function" and _G.UnitExists(u) then
            local _, cls = _G.UnitClass(u)
            if cls == "PRIEST" then hasPriest = true
            elseif cls == "MAGE" then hasMage = true end
        end
    end

    local num = (type(_G.GetNumGroupMembers) == "function" and _G.GetNumGroupMembers()) or 0
    if inRaid then
        for i = 1, num do
            CheckUnit("raid" .. i)
        end
    else
        CheckUnit("player")
        for i = 1, num - 1 do
            CheckUnit("party" .. i)
        end
    end

    return {
        inGroup = true,
        hasPriest = hasPriest,
        hasMage = hasMage,
        missing = {
            spirit = not hasPriest,
            intellect = not hasMage,
        },
    }
end

function Consumables.GetRowSwitchOptions(itemID, specKey)
    local meta = itemID and ITEMS[itemID]
    if not meta then return nil end

    if meta.cat == "flask" then
        local order
        if Consumables.IsHealerSpec(specKey) then
            order = { 274276, 13511, 13510, 13513 }
        elseif specKey == "PALADIN_PROT" then
            order = { 13510, 274275, 13512, 13511, 274276, 13513 }
        elseif specKey and TANK_SPECS[specKey] then
            order = { 274275, 13510, 274274, 274273, 13513 }
        elseif specKey and CASTER_SPECS[specKey] then
            order = { 13512, 274274, 274276, 274273, 13511, 13510, 13513 }
        elseif specKey == "PALADIN_RET" then
            order = { 274274, 274273, 13512, 13510, 13513 }
        elseif specKey then
            -- Physical DPS (Warrior, Rogue, Cat, Hunter, Enh Shaman)
            order = { 274274, 274273, 274276, 13510, 13513 }
        end
        if order then
            local out = {}
            for i = 1, #order do
                local opt = FLASK_LOOKUP[order[i]]
                if opt then out[#out + 1] = opt end
            end
            return "flask", out
        end
        return "flask", Consumables.FLASK_OPTIONS
    end

    if Consumables.IsWeaponOil(itemID) then
        local preferMana = Consumables.IsHealerSpec(specKey)
        local out = {}
        local firstKind = preferMana and "mana" or "wizard"
        for i = 1, #Consumables.WEAPON_OIL_OPTIONS do
            local opt = Consumables.WEAPON_OIL_OPTIONS[i]
            if opt.kind == firstKind then out[#out + 1] = opt end
        end
        for i = 1, #Consumables.WEAPON_OIL_OPTIONS do
            local opt = Consumables.WEAPON_OIL_OPTIONS[i]
            if opt.kind ~= firstKind then out[#out + 1] = opt end
        end
        return "oil", out
    end

    if Consumables.IsWeaponStone(itemID) then
        return "stone", Consumables.WEAPON_STONE_OPTIONS
    end

    if CRIT_ELIXIR_LOOKUP[itemID] then
        local isCasterOrHealer = Consumables.IsHealerSpec(specKey) or (specKey ~= nil and CASTER_SPECS[specKey] == true) or (specKey == "PALADIN_PROT")
        local out = {}
        for i = 1, #Consumables.CRIT_ELIXIR_OPTIONS do
            local opt = Consumables.CRIT_ELIXIR_OPTIONS[i]
            local match = isCasterOrHealer and (opt.kind == "caster" or opt.kind == "spirit") or (opt.kind == "phys")
            if match then out[#out + 1] = opt end
        end
        for i = 1, #Consumables.CRIT_ELIXIR_OPTIONS do
            local opt = Consumables.CRIT_ELIXIR_OPTIONS[i]
            local match = isCasterOrHealer and (opt.kind == "caster" or opt.kind == "spirit") or (opt.kind == "phys")
            if not match then out[#out + 1] = opt end
        end
        return "crit_elixir", out
    end

    if meta.cat == "ammo" then
        local wType = (Consumables.GetPlayerClass() == "HUNTER") and Consumables.GetPlayerRangedWeaponType() or "unknown"
        local out = {}
        local rest = {}
        for i = 1, #Consumables.AMMO_OPTIONS do
            local opt = Consumables.AMMO_OPTIONS[i]
            if (wType == "arrow" or wType == "bullet") and opt.ammoType == wType then
                out[#out + 1] = {
                    id = opt.id,
                    ammoType = opt.ammoType,
                    tagZH = (opt.tagZH or "") .. " · 匹配当前武器",
                    tagEN = (opt.tagEN or "") .. " (Equipped)",
                }
            else
                rest[#rest + 1] = opt
            end
        end
        for i = 1, #rest do out[#out + 1] = rest[i] end
        return "ammo", out
    end

    return nil
end

local STAT_GROUPS = {
    food_heal_44    = { labelZH = "+44治疗强度食物", labelEN = "+44 Healing Food",       items = { 249870 } },
    food_sp_45      = { labelZH = "顶级法伤食物(Lv45)", labelEN = "Top Spell Power Food (Lv45)", items = { 13935, 13933 } },
    food_stam_20    = { labelZH = "+20耐力食物",     labelEN = "+20 Stamina Food",       items = { 250068, 250081 } },
    food_str_20     = { labelZH = "+20力量食物",     labelEN = "+20 Strength Food",      items = { 250070, 250071, 20452 } },
    food_agi_20     = { labelZH = "+20敏捷食物",     labelEN = "+20 Agility Food",       items = { 250069, 250072 } },
    food_ap_40      = { labelZH = "+40攻击强度食物(Lv45)", labelEN = "+40 AP Food (Lv45)", items = { 13934 } },
    food_crit_1     = { labelZH = "+1%爆击食物",     labelEN = "+1% Crit Food",          items = { 13928, 13929 } },
    food_int_20     = { labelZH = "+20智力食物",     labelEN = "+20 Intellect Food",     items = { 250066, 250067, 250075 } },
    elixir_ap_35    = { labelZH = "+35攻强药剂",     labelEN = "+35 AP Elixir",          items = { 246948, 12820 } },
    elixir_spi_crit = { labelZH = "+25精神+2%爆击药剂", labelEN = "+25 Spi/+2% Crit Elixir", items = { 250338, 250348 } },
}
Consumables.STAT_GROUPS = STAT_GROUPS

function Consumables.GetEquivalentItems(itemID)
    local meta = itemID and ITEMS[itemID]
    if not meta or not meta.statGroup then return {} end
    local grp = STAT_GROUPS[meta.statGroup]
    if not grp or type(grp.items) ~= "table" then return {} end
    local out = {}
    for i = 1, #grp.items do
        local peerID = grp.items[i]
        if peerID ~= itemID then
            out[#out + 1] = peerID
        end
    end
    return out
end

local function ResolveReqLevel(id)
    local m = id and ITEMS[id]
    local req = m and (tonumber(m.reqLevel) or 0) or 0
    if req <= 0 and id and type(_G.GetItemInfo) == "function" then
        local ok, _, _, _, _, minLevel = pcall(_G.GetItemInfo, id)
        if ok and type(minLevel) == "number" and minLevel > 0 then
            req = minLevel
        end
    end
    return req
end

function Consumables.FindCheaperEquivalent(itemID, currentUnitPrice, getPriceFn)
    if not itemID or not currentUnitPrice or currentUnitPrice <= 0 or type(getPriceFn) ~= "function" then
        return nil
    end
    local meta = ITEMS[itemID]
    if not meta or not meta.statGroup then return nil end
    local grp = STAT_GROUPS[meta.statGroup]
    if not grp or type(grp.items) ~= "table" then return nil end

    local metaReq = ResolveReqLevel(itemID)
    local bestAlt = nil
    for i = 1, #grp.items do
        local peerID = grp.items[i]
        local peerMeta = ITEMS[peerID]
        if peerID ~= itemID and not (peerMeta and peerMeta.unreleased) then
            local peerReq = ResolveReqLevel(peerID)
            -- Never downgrade to a lower required-level consumable
            if not (metaReq > 0 and peerReq < metaReq) then
                local p = getPriceFn(peerID)
                if p and p.unitPrice and p.unitPrice > 0 then
                    local hasStock = (p.available == nil or p.available > 0)
                    if hasStock and p.unitPrice < currentUnitPrice then
                        local savePerUnit = currentUnitPrice - p.unitPrice
                        local savePct = math.floor((savePerUnit / currentUnitPrice) * 100 + 0.5)
                        if savePerUnit >= 100 or savePct >= 5 then
                            if not bestAlt or p.unitPrice < bestAlt.unitPrice then
                                bestAlt = {
                                    itemID = peerID,
                                    name = Consumables.GetItemName(peerID),
                                    unitPrice = p.unitPrice,
                                    savePerUnit = savePerUnit,
                                    savePct = savePct,
                                    groupLabel = P(grp.labelZH, grp.labelEN),
                                    available = p.available,
                                }
                            end
                        end
                    end
                end
            end
        end
    end
    return bestAlt
end

function Consumables.GetItemMeta(itemID)
    return itemID and ITEMS[itemID] or nil
end

function Consumables.GetItemName(itemID)
    if not itemID then return "?" end
    if _G.C_Item and type(_G.C_Item.GetItemNameByID) == "function" then
        local ok, nm = pcall(_G.C_Item.GetItemNameByID, itemID)
        if ok and type(nm) == "string" and nm ~= "" then return nm end
    end
    local meta = ITEMS[itemID]
    if meta then return P(meta.nameZH, meta.nameEN) end
    if type(_G.GetItemInfo) == "function" then
        local ok, nm = pcall(_G.GetItemInfo, itemID)
        if ok and type(nm) == "string" and nm ~= "" then return nm end
    end
    return "#" .. tostring(itemID)
end

function Consumables.GetItemIcon(itemID)
    if not itemID then return 134400 end
    if _G.C_Item and type(_G.C_Item.GetItemIconByID) == "function" then
        local ok, icon = pcall(_G.C_Item.GetItemIconByID, itemID)
        if ok and icon then return icon end
    end
    return 134400
end

-- Persisted bank inventory scanning (WoW Forever CharacterBankTab_1..9 + Classic fallback)
Consumables.isBankOpen = false
Consumables._bankScanPending = false

local function GetBankBagIDs()
    local ids = {}
    local seen = {}
    local function Push(v)
        if type(v) == "number" and not seen[v] then
            seen[v] = true
            ids[#ids + 1] = v
        end
    end

    local bi = _G.Enum and _G.Enum.BagIndex
    if bi then
        for i = 1, 9 do
            Push(bi["CharacterBankTab_" .. i])
        end
        Push(bi.Bank)
        Push(bi.Reagentbank)
        for i = 1, 7 do
            Push(bi["BankBag_" .. i])
        end
    end
    Push(-1)
    Push(-3)
    for id = 5, 11 do
        Push(id)
    end
    return ids
end

function Consumables:ScanBankNow()
    if not (_G.C_Container and type(_G.C_Container.GetContainerNumSlots) == "function"
        and type(_G.C_Container.GetContainerItemInfo) == "function") then
        return false
    end

    local bagIDs = GetBankBagIDs()
    local items = {}
    local scannedSlots = 0

    for i = 1, #bagIDs do
        local bagID = bagIDs[i]
        local okN, numSlots = pcall(_G.C_Container.GetContainerNumSlots, bagID)
        if okN and type(numSlots) == "number" and numSlots > 0 then
            scannedSlots = scannedSlots + numSlots
            for slot = 1, numSlots do
                local okI, info = pcall(_G.C_Container.GetContainerItemInfo, bagID, slot)
                if okI and info and info.itemID then
                    local cnt = tonumber(info.stackCount) or 1
                    items[info.itemID] = (items[info.itemID] or 0) + cnt
                end
            end
        end
    end

    if scannedSlots > 0 and FRT.DB and FRT.DB.char and FRT.DB.char.prep then
        local cache = FRT.DB.char.prep.bankCache
        if type(cache) ~= "table" then
            cache = { items = {}, updatedAt = 0 }
            FRT.DB.char.prep.bankCache = cache
        end
        cache.items = items
        cache.updatedAt = Compat.EpochNow()
        FRT:FireCallback("FRT_PREP_BANK_UPDATED")
        return true
    end
    return false
end

function Consumables:Init()
    local BANKER_TYPE = (_G.Enum and _G.Enum.PlayerInteractionType and _G.Enum.PlayerInteractionType.Banker) or 8

    local function ScheduleBankScan()
        if self._bankScanPending then return end
        self._bankScanPending = true
        _G.C_Timer.After(0.25, function()
            self._bankScanPending = false
            if self.isBankOpen then
                self:ScanBankNow()
            end
        end)
    end

    local function OnBankOpened()
        self.isBankOpen = true
        self:ScanBankNow()
        ScheduleBankScan()
    end

    local function OnBankClosed()
        if self.isBankOpen then
            self:ScanBankNow()
        end
        self.isBankOpen = false
    end

    FRT:RegisterEvent("BANKFRAME_OPENED", OnBankOpened)
    FRT:RegisterEvent("BANKFRAME_CLOSED", OnBankClosed)
    FRT:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(_, interactionType)
        if interactionType == BANKER_TYPE then
            OnBankOpened()
        end
    end)
    FRT:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(_, interactionType)
        if interactionType == BANKER_TYPE then
            OnBankClosed()
        end
    end)
    FRT:RegisterEvent("PLAYERBANKSLOTS_CHANGED", function()
        if self.isBankOpen then ScheduleBankScan() end
    end)
    FRT:RegisterEvent("BANK_TABS_CHANGED", function()
        if self.isBankOpen then ScheduleBankScan() end
    end)
    FRT:RegisterEvent("BAG_UPDATE_DELAYED", function()
        if self.isBankOpen then ScheduleBankScan() end
    end)
end

function Consumables.GetStockInfo(itemID)
    local bag = 0
    if itemID then
        if _G.C_Item and type(_G.C_Item.GetItemCount) == "function" then
            local ok, cnt = pcall(_G.C_Item.GetItemCount, itemID, false, false)
            if ok and type(cnt) == "number" then bag = cnt end
        elseif type(_G.GetItemCount) == "function" then
            local ok, cnt = pcall(_G.GetItemCount, itemID, false, false)
            if ok and type(cnt) == "number" then bag = cnt end
        end
    end

    local bankCache = FRT.DB and FRT.DB.char and FRT.DB.char.prep and FRT.DB.char.prep.bankCache
    local updatedAt = (bankCache and tonumber(bankCache.updatedAt)) or 0
    local hasBankCache = (updatedAt > 0)
    local bank = 0
    if hasBankCache and itemID and type(bankCache.items) == "table" then
        bank = tonumber(bankCache.items[itemID]) or 0
    end

    return {
        bag = bag,
        bank = bank,
        total = bag + bank,
        hasBankCache = hasBankCache,
        bankUpdatedAt = updatedAt,
    }
end

function Consumables.GetOwnedCount(itemID)
    return Consumables.GetStockInfo(itemID).total
end

function Consumables.GetEffectiveStockInfo(itemID)
    local base = Consumables.GetStockInfo(itemID)
    local equivBag, equivBank, equivTotal = 0, 0, 0
    local equivDetails = {}
    local peers = Consumables.GetEquivalentItems(itemID)
    for i = 1, #peers do
        local peerID = peers[i]
        local peerMeta = ITEMS[peerID]
        if not (peerMeta and peerMeta.unreleased) then
            local ps = Consumables.GetStockInfo(peerID)
            if ps.total > 0 then
                equivBag = equivBag + ps.bag
                equivBank = equivBank + ps.bank
                equivTotal = equivTotal + ps.total
                equivDetails[#equivDetails + 1] = {
                    itemID = peerID,
                    name = Consumables.GetItemName(peerID),
                    bag = ps.bag,
                    bank = ps.bank,
                    total = ps.total,
                }
            end
        end
    end
    return {
        bag = base.bag + equivBag,
        bank = base.bank + equivBank,
        total = base.total + equivTotal,
        selfBag = base.bag,
        selfBank = base.bank,
        selfTotal = base.total,
        equivBag = equivBag,
        equivBank = equivBank,
        equivTotal = equivTotal,
        equivDetails = equivDetails,
        hasBankCache = base.hasBankCache,
        bankUpdatedAt = base.bankUpdatedAt,
    }
end

function Consumables.GetEffectiveOwnedCount(itemID)
    return Consumables.GetEffectiveStockInfo(itemID).total
end

function Consumables.GetCatalogList(filterCat, searchText)
    local out = {}
    local q = (searchText or ""):lower()
    for _, meta in pairs(ITEMS) do
        if not meta.unreleased and (not filterCat or filterCat == "all" or meta.cat == filterCat) then
            local nm = Consumables.GetItemName(meta.id)
            local hit = (q == "")
                or tostring(meta.id):find(q, 1, true)
                or nm:lower():find(q, 1, true)
                or (meta.nameZH and meta.nameZH:lower():find(q, 1, true))
                or (meta.nameEN and meta.nameEN:lower():find(q, 1, true))
                or (meta.noteZH and meta.noteZH:lower():find(q, 1, true))
            if hit then
                out[#out + 1] = meta
            end
        end
    end
    local catIdx = {}
    for i, c in ipairs(CATEGORY_ORDER) do catIdx[c] = i end
    table.sort(out, function(a, b)
        local ca = catIdx[a.cat] or 99
        local cb = catIdx[b.cat] or 99
        if ca ~= cb then return ca < cb end
        return a.id < b.id
    end)
    return out
end

-- Quantity tiers (user confirmed: previous prog = farm, new prog = elixir 20, food 40)
local TIERS = {
    farm = {
        key = "farm",
        labelZH = "速通/伐木",
        labelEN = "Farm",
        flask = 2,
        elixir = 6,
        food = 20,
        oil = 2,
        stone = 8,
        stone_dw = 16,
        potion_main = 20,
        potion_burst = 10,
        potion_emerg = 5,
        rune = 10,
        resist = 5,
        ammo = 2400,
        tea = 20,
        poison = 30,
        bomb_sapper = 10,
        bomb_grenade = 15,
    },
    prog = {
        key = "prog",
        labelZH = "开荒",
        labelEN = "Progression",
        flask = 3,
        elixir = 20,
        food = 40,
        oil = 3,
        stone = 12,
        stone_dw = 24,
        potion_main = 30,
        potion_burst = 20,
        potion_emerg = 8,
        rune = 15,
        resist = 10,
        ammo = 3600,
        tea = 30,
        poison = 40,
        bomb_sapper = 20,
        bomb_grenade = 25,
    },
}
Consumables.TIERS = TIERS

local RAIDS = {
    { key = "hyjal",   labelZH = "海加尔峰",   labelEN = "Hyjal" },
    { key = "deep",    labelZH = "深穴",       labelEN = "Barrow Deeps" },
    { key = "onyxia",  labelZH = "奥妮克希亚", labelEN = "Onyxia" },
    { key = "general", labelZH = "通用团本",   labelEN = "General" },
}
Consumables.RAIDS = RAIDS

function Consumables.GetRaidLabel(raidKey)
    for i = 1, #RAIDS do
        if RAIDS[i].key == raidKey then
            return P(RAIDS[i].labelZH, RAIDS[i].labelEN)
        end
    end
    return P("通用团本", "General")
end

-- Character context detectors
local function IsSpellKnownSafe(spellID)
    if _G.C_SpellBook and type(_G.C_SpellBook.IsSpellKnown) == "function" then
        local ok, known = pcall(_G.C_SpellBook.IsSpellKnown, spellID)
        if ok and known then return true end
    end
    if type(_G.IsSpellKnown) == "function" then
        local ok, known = pcall(_G.IsSpellKnown, spellID)
        if ok and known then return true end
    end
    if type(_G.IsPlayerSpell) == "function" then
        local ok, known = pcall(_G.IsPlayerSpell, spellID)
        if ok and known then return true end
    end
    return false
end

function Consumables.GetPlayerEngineering()
    local res = { hasEng = false, skill = 0, maxSkill = 0, isGoblin = false }
    if type(_G.GetProfessions) == "function" and type(_G.GetProfessionInfo) == "function" then
        local ok, p1, p2, p3, p4, p5 = pcall(_G.GetProfessions)
        if ok then
            local slots = { p1, p2, p3, p4, p5 }
            for i = 1, 5 do
                local idx = slots[i]
                if idx then
                    local okI, name, _, rank, maxRank, _, _, skillLine = pcall(_G.GetProfessionInfo, idx)
                    if okI and (skillLine == 202 or (type(name) == "string" and (name:find("工程") or name:lower():find("engineering")))) then
                        res.hasEng = true
                        res.skill = tonumber(rank) or 0
                        res.maxSkill = tonumber(maxRank) or 0
                        break
                    end
                end
            end
        end
    elseif type(_G.GetNumSkillLines) == "function" and type(_G.GetSkillLineInfo) == "function" then
        local okN, num = pcall(_G.GetNumSkillLines)
        if okN and type(num) == "number" then
            for i = 1, num do
                local okL, name, isHeader, _, rank, _, _, maxRank = pcall(_G.GetSkillLineInfo, i)
                if okL and not isHeader and type(name) == "string"
                    and (name:find("工程") or name:lower():find("engineering")) then
                    res.hasEng = true
                    res.skill = tonumber(rank) or 0
                    res.maxSkill = tonumber(maxRank) or 0
                    break
                end
            end
        end
    end
    if res.hasEng then
        res.isGoblin = IsSpellKnownSafe(20222)
    end
    return res
end

function Consumables.GetPlayerRangedWeaponType()
    if type(_G.GetInventoryItemID) ~= "function" then
        return "unknown", nil, nil
    end
    local itemID = _G.GetInventoryItemID("player", 18) -- INVSLOT_RANGED
    if not itemID then
        return "none", nil, nil
    end
    local name = Consumables.GetItemName(itemID)
    if _G.C_Item and type(_G.C_Item.GetItemInfoInstant) == "function" then
        local ok, _, _, _, _, _, classID, subClassID = pcall(_G.C_Item.GetItemInfoInstant, itemID)
        if ok and classID == 2 then
            if subClassID == 3 then
                return "bullet", name, itemID -- Gun
            elseif subClassID == 2 or subClassID == 18 then
                return "arrow", name, itemID  -- Bow or Crossbow
            end
        end
    end
    return "unknown", name, itemID
end

function Consumables.GetPlayerClass()
    if type(_G.UnitClass) == "function" then
        local _, cls = _G.UnitClass("player")
        return cls
    end
    return nil
end

function Consumables.GetCurrentPlayerSpecKey()
    if FRT.TalentScanner and type(FRT.TalentScanner.GetPlayerSpecKey) == "function" then
        local ok, key = pcall(FRT.TalentScanner.GetPlayerSpecKey, FRT.TalentScanner)
        if ok and key and FRT.SpecRules and FRT.SpecRules.SPECS and FRT.SpecRules.SPECS[key] then
            return key
        end
    end
    local cls = Consumables.GetPlayerClass()
    if cls and FRT.SpecRules and type(FRT.SpecRules.GetSpecsForClass) == "function" then
        local list = FRT.SpecRules.GetSpecsForClass(cls)
        if list and list[1] then
            return list[1].key
        end
    end
    return "WARRIOR_FURY"
end

-- Build 29-spec recommendation entries
local function Add(list, seen, itemID, qty, enabled)
    if not itemID or not qty or qty <= 0 or seen[itemID] then return end
    seen[itemID] = true
    list[#list + 1] = {
        itemID = itemID,
        qty = math.floor(qty),
        enabled = (enabled ~= false),
    }
end

function Consumables.BuildSpecEntries(specKey, tierKey, raidKey, opts)
    opts = opts or {}
    local t = TIERS[tierKey] or TIERS.farm
    raidKey = raidKey or "hyjal"
    local isNaturalRaid = (raidKey == "hyjal" or raidKey == "deep")
    local list = {}
    local seen = {}

    local weaponBuffAdded = false
    local function Flask(naturalId, classicId)
        if opts.flaskOverride == "none" then
            return
        elseif type(opts.flaskOverride) == "number" then
            Add(list, seen, opts.flaskOverride, t.flask, true)
        else
            Add(list, seen, isNaturalRaid and naturalId or classicId, t.flask, true)
        end
    end

    local function WeaponBuff(defaultId, defaultQty)
        weaponBuffAdded = true
        if opts.oilOverride == "none" then
            return
        elseif type(opts.oilOverride) == "number" then
            local q = Consumables.IsWeaponOil(opts.oilOverride) and t.oil or (defaultQty or t.stone)
            if Consumables.IsWeaponOil(defaultId) and not Consumables.IsWeaponOil(opts.oilOverride) then
                q = t.stone
            end
            Add(list, seen, opts.oilOverride, q, true)
        else
            Add(list, seen, defaultId, defaultQty, true)
        end
    end

    -- 1. Tanks
    if specKey == "WARRIOR_PROT" then
        Flask(274275, 13510)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13452, t.elixir, true)
        Add(list, seen, 9206, t.elixir, true)
        Add(list, seen, 246948, t.elixir, true)
        Add(list, seen, 250068, t.food, true)
        WeaponBuff(18262, t.stone)
        Add(list, seen, 13455, t.potion_main, true)
        Add(list, seen, 13442, t.potion_burst, true)
        Add(list, seen, 13446, t.potion_emerg, true)
        Add(list, seen, 3387, t.potion_emerg, true)
    elseif specKey == "DRUID_BEAR" then
        Flask(274275, 13510)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13452, t.elixir, true)
        Add(list, seen, 9206, t.elixir, true)
        Add(list, seen, 246948, t.elixir, true)
        Add(list, seen, 250068, t.food, true)
        Add(list, seen, 13455, t.potion_main, true)
        Add(list, seen, 250943, t.potion_burst, true)
        Add(list, seen, 13446, t.potion_emerg, true)
    elseif specKey == "PALADIN_PROT" then
        Flask(13510, 13510)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 250337, t.elixir, true)
        Add(list, seen, 13454, t.elixir, true)
        Add(list, seen, 21546, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        Add(list, seen, 13935, t.food, true)
        WeaponBuff(20750, t.oil)
        Add(list, seen, 13455, t.potion_main, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)
        Add(list, seen, 250937, t.potion_burst, true)
    elseif specKey == "SHAMAN_TANK" then
        Flask(274275, 13510)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13452, t.elixir, true)
        Add(list, seen, 9206, t.elixir, true)
        Add(list, seen, 246948, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        Add(list, seen, 250068, t.food, true)
        Add(list, seen, 13455, t.potion_main, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)
        Add(list, seen, 13446, t.potion_emerg, true)

    -- 2. Healers
    elseif specKey == "PALADIN_HOLY" or specKey == "PRIEST_DISC" or specKey == "PRIEST_HOLY"
        or specKey == "SHAMAN_REST" or specKey == "DRUID_REST" then
        Flask(274276, 13511)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 250333, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        if specKey == "PALADIN_HOLY" or specKey == "SHAMAN_REST" then
            Add(list, seen, 250337, t.elixir, true)
        else
            Add(list, seen, 250338, t.elixir, true)
        end
        Add(list, seen, 249870, t.food, true)
        WeaponBuff(20747, t.oil)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)
        Add(list, seen, 250949, t.potion_burst, true)
        Add(list, seen, 3387, t.potion_emerg, true)

    -- 3. Melee Physical DPS
    elseif specKey == "WARRIOR_FURY" or specKey == "WARRIOR_ARMS" then
        Flask(274274, 13510)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13452, t.elixir, true)
        Add(list, seen, 9206, t.elixir, true)
        Add(list, seen, 246948, t.elixir, true)
        Add(list, seen, 250070, t.food, true)
        WeaponBuff(18262, (specKey == "WARRIOR_FURY") and t.stone_dw or t.stone)
        Add(list, seen, 13442, t.potion_main, true)
        Add(list, seen, 250943, t.potion_burst, true)
        Add(list, seen, 3387, t.potion_emerg, true)
    elseif specKey == "ROGUE_COMBAT" or specKey == "ROGUE_ASSA" or specKey == "ROGUE_SUB" then
        Flask(274274, 13510)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13452, t.elixir, true)
        Add(list, seen, 246948, t.elixir, true)
        Add(list, seen, 9206, t.elixir, true)
        Add(list, seen, 250069, t.food, true)
        Add(list, seen, 8928, t.poison, true)
        Add(list, seen, 20844, t.poison, true)
        Add(list, seen, 7676, t.tea, true)
        Add(list, seen, 250943, t.potion_main, true)
        Add(list, seen, 3387, t.potion_emerg, true)
    elseif specKey == "DRUID_CAT" then
        Flask(274274, 13510)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13452, t.elixir, true)
        Add(list, seen, 9206, t.elixir, true)
        Add(list, seen, 246948, t.elixir, true)
        Add(list, seen, 250069, t.food, true)
        Add(list, seen, 250943, t.potion_burst, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)
    elseif specKey == "PALADIN_RET" then
        Flask(274274, 13512)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13452, t.elixir, true)
        Add(list, seen, 9206, t.elixir, true)
        Add(list, seen, 246948, t.elixir, true)
        Add(list, seen, 21546, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        Add(list, seen, 250070, t.food, true)
        WeaponBuff(18262, t.stone)
        Add(list, seen, 250943, t.potion_burst, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)
    elseif specKey == "SHAMAN_ENH" then
        Flask(274274, 13510)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13452, t.elixir, true)
        Add(list, seen, 9206, t.elixir, true)
        Add(list, seen, 246948, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        Add(list, seen, 250070, t.food, true)
        Add(list, seen, 250943, t.potion_burst, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)

    -- 4. Hunters (Bow/Crossbow vs Gun auto-detection)
    elseif specKey == "HUNTER_BM" or specKey == "HUNTER_MM" or specKey == "HUNTER_SURV" then
        Flask(274274, 13510)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13452, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        if specKey == "HUNTER_SURV" then
            Add(list, seen, 246948, t.elixir, true)
        end
        Add(list, seen, 250069, t.food, true)

        local ammoMode = opts.ammoOverride or "auto"
        local ammoID = 274387
        if ammoMode == "bullet" then
            ammoID = 274388
        elseif ammoMode == "arrow" then
            ammoID = 274387
        else
            if Consumables.GetPlayerClass() == "HUNTER" then
                local wType = Consumables.GetPlayerRangedWeaponType()
                if wType == "bullet" then
                    ammoID = 274388
                end
            end
        end
        Add(list, seen, ammoID, t.ammo, true)

        Add(list, seen, 250943, t.potion_burst, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)

    -- 5. Casters
    elseif specKey == "MAGE_ARCANE" then
        Flask(274276, 13512)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13454, t.elixir, true)
        Add(list, seen, 250337, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        Add(list, seen, 13935, t.food, true)
        WeaponBuff(20750, t.oil)
        Add(list, seen, 250937, t.potion_burst, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)
    elseif specKey == "MAGE_FIRE" then
        Flask(274274, 13512)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13454, t.elixir, true)
        Add(list, seen, 6373, t.elixir, true)
        Add(list, seen, 250337, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        Add(list, seen, 13935, t.food, true)
        WeaponBuff(20750, t.oil)
        Add(list, seen, 250937, t.potion_burst, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)
    elseif specKey == "MAGE_FROST" then
        Flask(274276, 13512)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13454, t.elixir, true)
        Add(list, seen, 17708, t.elixir, true)
        Add(list, seen, 250337, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        Add(list, seen, 13935, t.food, true)
        WeaponBuff(20750, t.oil)
        Add(list, seen, 250937, t.potion_burst, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)
    elseif specKey == "WARLOCK_AFF" or specKey == "WARLOCK_DEMO" or specKey == "WARLOCK_DESTRO" then
        Flask(274274, 13512)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13454, t.elixir, true)
        Add(list, seen, 9264, t.elixir, true)
        Add(list, seen, 250337, t.elixir, true)
        Add(list, seen, 13935, t.food, true)
        WeaponBuff(20750, t.oil)
        Add(list, seen, 250937, t.potion_main, true)
        Add(list, seen, 13446, t.potion_emerg, true)
        Add(list, seen, 3387, t.potion_emerg, true)
    elseif specKey == "PRIEST_SHADOW" then
        Flask(274276, 13512)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13454, t.elixir, true)
        Add(list, seen, 9264, t.elixir, true)
        Add(list, seen, 250337, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        Add(list, seen, 13935, t.food, true)
        WeaponBuff(20750, t.oil)
        Add(list, seen, 250937, t.potion_burst, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)
    elseif specKey == "DRUID_BALANCE" or specKey == "SHAMAN_ELE" then
        Flask(274274, 13512)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 13454, t.elixir, true)
        Add(list, seen, 250343, t.elixir, true)
        Add(list, seen, 250337, t.elixir, true)
        Add(list, seen, 250341, t.elixir, true)
        Add(list, seen, 13935, t.food, true)
        WeaponBuff(20750, t.oil)
        Add(list, seen, 250937, t.potion_burst, true)
        Add(list, seen, 13444, t.potion_main, true)
        Add(list, seen, 20520, t.rune, true)
    else
        -- Safe fallback
        Flask(274274, 13510)
        Add(list, seen, 250329, t.elixir, true)
        Add(list, seen, 250068, t.food, true)
        Add(list, seen, 13446, t.potion_emerg, true)
    end

    if not weaponBuffAdded and type(opts.oilOverride) == "number" then
        local q = Consumables.IsWeaponOil(opts.oilOverride) and t.oil or t.stone
        Add(list, seen, opts.oilOverride, q, true)
    end

    -- Raid-specific resist potions
    if raidKey == "onyxia" then
        Add(list, seen, 13457, t.resist, true)
    elseif raidKey == "hyjal" then
        Add(list, seen, 13457, t.resist, true)
        Add(list, seen, 13459, t.resist, true)
        Add(list, seen, 13458, t.resist, false)
    elseif raidKey == "deep" then
        Add(list, seen, 13458, t.resist, true)
        Add(list, seen, 13459, t.resist, true)
    end

    -- Engineering / Non-engineering bombs: Tank/DPS only, single best bomb (all share explosive CD)
    if opts.includeBombs ~= false and not Consumables.IsHealerSpec(specKey) then
        local eng = opts.engInfo or Consumables.GetPlayerEngineering()
        if eng.hasEng and eng.skill >= 205 then
            Add(list, seen, 10646, t.bomb_sapper, true)
        else
            Add(list, seen, 260814, t.bomb_sapper, true)
        end
    end

    -- Missing Raid Buff Elixirs (10-man / short-roster top-tier replacements)
    if type(opts.missingBuffs) == "table" then
        for i = 1, #Consumables.MISSING_BUFF_ELIXIRS do
            local def = Consumables.MISSING_BUFF_ELIXIRS[i]
            if opts.missingBuffs[def.key] and not seen[def.itemID] and not Consumables.FindMutuallyExclusiveConflict(def.itemID, list) then
                seen[def.itemID] = true
                list[#list + 1] = {
                    itemID = def.itemID,
                    qty = math.floor(t.elixir),
                    enabled = true,
                    missingBuffTag = def.key,
                }
            end
        end
    end

    return list
end

-- Check inline restriction badges for a row (fast, O(1) per row)
function Consumables.GetItemRowWarnings(itemID, ctx)
    ctx = ctx or {}
    local meta = ITEMS[itemID]
    if not meta then return nil end

    local eng = ctx.engInfo or Consumables.GetPlayerEngineering()
    local playerClass = ctx.playerClass or Consumables.GetPlayerClass()
    local tags = {}

    if meta.reqProf == "engineering" then
        local req = meta.reqSkill or 1
        if not eng.hasEng then
            tags[#tags + 1] = P("需工程", "Req Eng")
        elseif eng.skill < req then
            tags[#tags + 1] = P("需工程" .. req, "Eng " .. req)
        end
    end

    if meta.ammoType and playerClass == "HUNTER" then
        local wType = ctx.rangedType or Consumables.GetPlayerRangedWeaponType()
        if wType == "none" then
            tags[#tags + 1] = P("未装远程", "No Ranged")
        elseif (wType == "bullet" and meta.ammoType == "arrow")
            or (wType == "arrow" and meta.ammoType == "bullet") then
            tags[#tags + 1] = P("弹药不符", "Wrong Ammo")
        end
    end

    if meta.reqClass and playerClass and playerClass ~= meta.reqClass then
        tags[#tags + 1] = P("职业不符", "Wrong Class")
    end

    if meta.zoneOnly == "hyjal_deep" and ctx.raidKey == "onyxia" then
        tags[#tags + 1] = P("仅海山/深穴", "Hyjal/Deep")
    end

    if ctx.workingList and ctx.entryEnabled ~= false and Consumables.FindMutuallyExclusiveConflict(itemID, ctx.workingList) then
        tags[#tags + 1] = P("互斥会顶掉", "Conflicts")
    end

    if #tags == 0 then return nil end
    return table.concat(tags, "/")
end

-- Comprehensive purchase restriction & risk evaluator
-- Returns blocks (hard stop), warnings (require user confirmation modal)
function Consumables.EvaluatePurchaseRestrictions(itemID, buyQty, ctx)
    ctx = ctx or {}
    local blocks = {}
    local warnings = {}

    local function AddBlock(code, zh, en)
        blocks[#blocks + 1] = { code = code, msg = P(zh, en) }
    end
    local function AddWarn(code, zh, en)
        warnings[#warnings + 1] = { code = code, msg = P(zh, en) }
    end

    -- Hard blocks
    if ctx.isAHOpen == false then
        AddBlock("NO_AH", "请先打开拍卖行界面后再进行购买。", "Please open the Auction House first.")
    end
    if ctx.availableQty ~= nil and ctx.availableQty <= 0 then
        AddBlock("NO_STOCK_AH", "当前拍卖行该物品无在售库存。", "No listings available on the AH right now.")
    end
    local playerMoney = (type(_G.GetMoney) == "function") and (_G.GetMoney() or 0) or 0
    if ctx.liveTotalPrice and ctx.liveTotalPrice > playerMoney then
        AddBlock("NO_GOLD", "当前金币不足以支付此次购买。", "Not enough gold for this purchase.")
    end

    -- Soft warnings -> Confirmation modal
    local meta = ITEMS[itemID]
    local eng = ctx.engInfo or Consumables.GetPlayerEngineering()
    local playerClass = ctx.playerClass or Consumables.GetPlayerClass()
    local playerLevel = (type(_G.UnitLevel) == "function") and (_G.UnitLevel("player") or 60) or 60

    if meta then
        if meta.reqProf == "engineering" then
            local req = meta.reqSkill or 1
            if not eng.hasEng then
                AddWarn("NOT_ENGINEER",
                    "此物品需要工程学 (" .. req .. ")，你当前未学习工程学。",
                    "Requires Engineering (" .. req .. "). You do not have Engineering.")
            elseif eng.skill < req then
                AddWarn("NOT_ENGINEER",
                    "此物品需要工程学 " .. req .. "，你当前仅 " .. eng.skill .. "。",
                    "Requires Engineering " .. req .. " (current: " .. eng.skill .. ").")
            end
        end

        if meta.ammoType and playerClass == "HUNTER" then
            local wType, wName = Consumables.GetPlayerRangedWeaponType()
            if wType == "none" then
                AddWarn("AMMO_WEAPON_MISMATCH",
                    "当前未装备远程武器，无法确认弹药类型是否匹配。",
                    "No ranged weapon equipped to verify ammo type.")
            elseif wType == "bullet" and meta.ammoType == "arrow" then
                AddWarn("AMMO_WEAPON_MISMATCH",
                    "你当前装备的是枪械(" .. (wName or "枪") .. ")，但准备购买弓箭。",
                    "You have a Gun equipped (" .. (wName or "Gun") .. ") but are buying Arrows.")
            elseif wType == "arrow" and meta.ammoType == "bullet" then
                AddWarn("AMMO_WEAPON_MISMATCH",
                    "你当前装备的是弓/弩(" .. (wName or "弓/弩") .. ")，但准备购买子弹。",
                    "You have a Bow/Crossbow equipped (" .. (wName or "Bow") .. ") but are buying Bullets.")
            end
        end

        if meta.reqClass and playerClass and playerClass ~= meta.reqClass then
            local reqClsName = Compat.GetClassName(meta.reqClass) or meta.reqClass
            AddWarn("CLASS_MISMATCH",
                "此物品仅限 " .. reqClsName .. " 使用，与当前角色职业不同。",
                "Restricted to " .. reqClsName .. ", which does not match your class.")
        end

        if meta.zoneOnly == "hyjal_deep" and ctx.raidKey == "onyxia" then
            AddWarn("NATURAL_FLASK_ZONE",
                "自然合剂的 2% 强化效果仅在海加尔峰与深穴内生效，奥妮克希亚巢穴不触发。",
                "Natural Flask 2% bonus only works in Hyjal and Barrow Deeps (not Onyxia).")
        end

        if playerClass == "SHAMAN" and (meta.id == 18262 or meta.id == 12404 or meta.id == 12643) then
            AddWarn("CLASS_SHAMAN_IMBUE",
                "萨满自带武器附魔(风怒/火舌/石化)会覆盖磨刀石/平衡石效果。",
                "Shaman weapon imbues override sharpening stones and weightstones.")
        end
    end

    -- Note: Phalanx/Owl/Sages/Whale are default core elixirs regardless of raid buffs
    if ctx.workingList then
        local conflictID = Consumables.FindMutuallyExclusiveConflict(itemID, ctx.workingList)
        if conflictID then
            AddWarn("MUTUAL_EXCLUSION_CONFLICT",
                "【" .. Consumables.GetItemName(itemID) .. "】与清单中已勾选的【" .. Consumables.GetItemName(conflictID) .. "】互斥，同时使用会互相顶掉，请只保留一种。",
                "[" .. Consumables.GetItemName(itemID) .. "] conflicts with checked [" .. Consumables.GetItemName(conflictID) .. "] and they overwrite each other.")
        end
    end

    -- Class mismatch when buying for an alt / other spec template
    if ctx.templateClass and playerClass and ctx.templateClass ~= playerClass then
        local tplClsName = Compat.GetClassName(ctx.templateClass) or ctx.templateClass
        AddWarn("SPEC_DIFF_CLASS",
            "当前查看的是 " .. tplClsName .. " 的清单，与当前登录角色职业不同（若为小号采购可忽略）。",
            "Viewing a " .. tplClsName .. " preset on a different class (safe to ignore for alts).")
    end

    -- Item min level check
    if type(_G.GetItemInfo) == "function" then
        local ok, _, _, _, _, minLevel = pcall(_G.GetItemInfo, itemID)
        if ok and type(minLevel) == "number" and minLevel > playerLevel then
            AddWarn("LEVEL_TOO_LOW",
                "此物品需要角色等级 " .. minLevel .. "（当前 " .. playerLevel .. " 级）。",
                "Requires character level " .. minLevel .. " (current: " .. playerLevel .. ").")
        end
    end

    -- AH partial stock
    if ctx.availableQty and ctx.availableQty > 0 and buyQty and ctx.availableQty < buyQty then
        AddWarn("PARTIAL_STOCK_AH",
            "拍卖行当前仅剩 " .. ctx.availableQty .. " 个，少于计划购买数 " .. buyQty .. "。",
            "AH only has " .. ctx.availableQty .. " listed (less than requested " .. buyQty .. ").")
    end

    -- Price spike protection (live vs preview)
    local spikePct = tonumber(ctx.spikeThresholdPct) or 30
    if ctx.previewUnitPrice and ctx.previewUnitPrice > 0 and ctx.liveUnitPrice and ctx.liveUnitPrice > 0 then
        local limit = ctx.previewUnitPrice * (1 + spikePct / 100)
        if ctx.liveUnitPrice > limit then
            local pct = math.floor(((ctx.liveUnitPrice - ctx.previewUnitPrice) / ctx.previewUnitPrice) * 100 + 0.5)
            AddWarn("PRICE_SPIKE",
                "实时单价较预览价上涨了 " .. pct .. "%（超过风控阈值 " .. spikePct .. "%），请核实后购买。",
                "Live unit price is " .. pct .. "% higher than preview (threshold: " .. spikePct .. "%).")
        end
    end

    -- Historical baseline abnormal price protection (anti-scalp)
    if ctx.baselinePrice and ctx.baselinePrice > 0 and ctx.liveUnitPrice and ctx.liveUnitPrice > 0 then
        local bLimit = ctx.baselinePrice * (1 + spikePct / 100)
        if ctx.liveUnitPrice > bLimit then
            local bPct = math.floor(((ctx.liveUnitPrice - ctx.baselinePrice) / ctx.baselinePrice) * 100 + 0.5)
            local bTxt = ctx.baselineText or (tostring(math.floor(ctx.baselinePrice / 10000)) .. "g")
            local lTxt = ctx.liveUnitText or (tostring(math.floor(ctx.liveUnitPrice / 10000)) .. "g")
            AddWarn("ABNORMAL_VS_BASELINE",
                "当前单价(" .. lTxt .. ")较历史参考价(" .. bTxt .. ")偏高 " .. bPct .. "%，超过阈值 " .. spikePct .. "%，请谨防高价黑单。",
                "Unit price (" .. lTxt .. ") is " .. bPct .. "% above historical baseline (" .. bTxt .. ", threshold: " .. spikePct .. "%).")
        end
    end

    -- Cheaper equivalent-stat item reminder
    if ctx.cheaperAlt and ctx.cheaperAlt.itemID then
        local alt = ctx.cheaperAlt
        local aTxt = alt.unitText or (tostring(math.floor((alt.unitPrice or 0) / 10000)) .. "g")
        AddWarn("CHEAPER_EQUIVALENT",
            "同属性「" .. (alt.groupLabel or "") .. "」中有更低价选择：【" .. (alt.name or "?") .. "】单价 " .. aTxt .. "（便宜约 " .. tostring(alt.savePct or 0) .. "%）。",
            "Cheaper equivalent (" .. (alt.groupLabel or "") .. "): [" .. (alt.name or "?") .. "] at " .. aTxt .. " (" .. tostring(alt.savePct or 0) .. "% lower).")
    end

    -- Wide spread across orderbook
    if ctx.minUnitPrice and ctx.minUnitPrice > 0 and ctx.maxUnitPrice and ctx.maxUnitPrice >= ctx.minUnitPrice * 1.5 then
        AddWarn("WIDE_PRICE_SPREAD",
            "本次扫货跨档位价差超过 50%（低价已被买空，后续单价明显偏高）。",
            "Price varies by more than 50% across the selected listings.")
    end

    -- Already stocked / direct buy reminder
    if ctx.buyMode == "direct" then
        if ctx.ownedQty and ctx.ownedQty > 0 then
            AddWarn("DIRECT_BUY_WITH_STOCK",
                "当前为「直接买」模式：背包与银行已有 " .. ctx.ownedQty .. " 个，仍将全额购买 " .. tostring(buyQty) .. " 个。",
                "Direct Buy mode: you already own " .. ctx.ownedQty .. ", and will still buy " .. tostring(buyQty) .. ".")
        end
    elseif ctx.targetQty and ctx.ownedQty and ctx.ownedQty >= ctx.targetQty then
        AddWarn("OVERBUY_STOCK",
            "背包与银行已有 " .. ctx.ownedQty .. " 个，已达到或超过目标数量 " .. ctx.targetQty .. "。",
            "You already own " .. ctx.ownedQty .. " (target: " .. ctx.targetQty .. ").")
    end

    -- High total spend warning
    local highGold = tonumber(ctx.highSpendGold) or 200
    if ctx.liveTotalPrice and highGold > 0 and ctx.liveTotalPrice >= highGold * 10000 then
        AddWarn("HIGH_SPEND",
            "本单总金额超过风险提醒上限 (" .. highGold .. "金)，请再次确认。",
            "Total spend exceeds confirmation threshold (" .. highGold .. "g).")
    end

    return blocks, warnings
end
