local _, FRT = ...

local Consumables = FRT.Consumables
if not Consumables then return end

local ITEMS = Consumables.ITEMS

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

-- Auto-generated from local WoW Forever (16001) Lycheepedia + Polestar_Codex data.
-- Total entries: 352 (existing live: 85, newly added >=25: 267, tradable: 281, BoP: 71, Forever: 88)

local LEVEL_TIERS = {
    { key = "all",   zh = "全部等级", en = "All Lv" },
    { key = "55-60", zh = "55-60级",  en = "Lv55-60" },
    { key = "45-54", zh = "45-54级",  en = "Lv45-54" },
    { key = "35-44", zh = "35-44级",  en = "Lv35-44" },
    { key = "25-34", zh = "25-34级",  en = "Lv25-34" },
}
Consumables.LEVEL_TIERS = LEVEL_TIERS

local CATALOG_TAGS = {
    { key = "all",     zh = "全部标签",   en = "All Tags",  shortZH = "全部",   shortEN = "All" },
    { key = "raid",    zh = "团本常用",   en = "Raid Core", shortZH = "团本",   shortEN = "Raid" },
    { key = "forever", zh = "无限服新增", en = "Forever",   shortZH = "无限服", shortEN = "Forever" },
    { key = "phys",    zh = "物理输出",   en = "Physical",  shortZH = "物理",   shortEN = "Phys" },
    { key = "caster",  zh = "法系输出",   en = "Caster",    shortZH = "法系",   shortEN = "Caster" },
    { key = "heal",    zh = "治疗相关",   en = "Healer",    shortZH = "治疗",   shortEN = "Heal" },
    { key = "tank",    zh = "坦克/生存",  en = "Tank",      shortZH = "坦/甲",  shortEN = "Tank" },
    { key = "burst",   zh = "爆发/炸药",  en = "Burst",     shortZH = "爆发",   shortEN = "Burst" },
    { key = "mana",    zh = "法力/回蓝",  en = "Mana",      shortZH = "回蓝",   shortEN = "Mana" },
    { key = "hp",      zh = "生命恢复",   en = "Health",    shortZH = "回血",   shortEN = "HP" },
    { key = "resist",  zh = "抗性防护",   en = "Resist",    shortZH = "抗性",   shortEN = "Res" },
    { key = "util",    zh = "功能/解控",  en = "Utility",   shortZH = "功能",   shortEN = "Util" },
    { key = "prof",    zh = "专业相关",   en = "Prof",      shortZH = "专业",   shortEN = "Prof" },
    { key = "class",   zh = "职业限定",   en = "Class",     shortZH = "职业",   shortEN = "Class" },
    { key = "bop",     zh = "拾取绑定",   en = "BoP",       shortZH = "拾绑",   shortEN = "BoP" },
}
Consumables.CATALOG_TAGS = CATALOG_TAGS

local LEVEL_TIER_MAP = {}
for i = 1, #LEVEL_TIERS do LEVEL_TIER_MAP[LEVEL_TIERS[i].key] = LEVEL_TIERS[i] end
local TAG_MAP = {}
for i = 1, #CATALOG_TAGS do TAG_MAP[CATALOG_TAGS[i].key] = CATALOG_TAGS[i] end

function Consumables.GetLevelTierLabel(tierKey)
    local info = LEVEL_TIER_MAP[tierKey or "all"] or LEVEL_TIER_MAP.all
    return P(info.zh, info.en)
end

function Consumables.GetTagLabel(tagKey, short)
    local info = TAG_MAP[tagKey or "all"] or TAG_MAP.all
    if short then return P(info.shortZH, info.shortEN) end
    return P(info.zh, info.en)
end

function Consumables.GetDefaultAddQty(meta)
    if not meta then return 10 end
    local cat = meta.cat
    if cat == "flask" then return 2 end
    if cat == "weapon" then
        if Consumables.IsWeaponOil and Consumables.IsWeaponOil(meta.id) then return 2 end
        return 10
    end
    if cat == "ammo" then return 200 end
    if cat == "food" or cat == "drink" or cat == "bandage" then return 20 end
    if cat == "scroll" or cat == "armor" then return 5 end
    return 10
end

local CATALOG_ENTRIES = {
    { id=8928, cat="weapon", reqLevel=60, ilvl=60, lvl=60, lvlTier="55-60", bop=true, reqClass="ROGUE", tags={"raid","phys","class","bop"}, nameZH="速效毒药 VI", nameEN="Instant Poison VI", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=20844, cat="weapon", reqLevel=60, ilvl=60, lvl=60, lvlTier="55-60", bop=true, reqClass="ROGUE", tags={"raid","phys","class","bop"}, nameZH="致命毒药 V", nameEN="Deadly Poison V", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=234444, cat="weapon", reqLevel=60, ilvl=60, lvl=60, lvlTier="55-60", bop=true, reqClass="ROGUE", tags={"raid","forever","phys","class","bop"}, nameZH="玄秘毒药 II", nameEN="Occult Poison II", noteZH="无限服 / 拾取绑定 / 盗贼专用", noteEN="Forever / BoP / Rogue only" },
    { id=274387, cat="ammo", reqLevel=60, ilvl=65, lvl=60, lvlTier="55-60", reqClass="HUNTER", ammoType="arrow", tags={"raid","forever","phys","class"}, nameZH="迅捷羽毛箭", nameEN="Swiftfeather Arrows", noteZH="无限服 / 弓/弩箭矢", noteEN="Forever / Bow/Xbow arrows" },
    { id=274388, cat="ammo", reqLevel=60, ilvl=65, lvl=60, lvlTier="55-60", reqClass="HUNTER", ammoType="bullet", tags={"raid","forever","phys","class"}, nameZH="迅捷打击弹", nameEN="Swiftstrike Shells", noteZH="无限服 / 枪械弹药", noteEN="Forever / Gun ammo" },
    { id=16040, cat="bomb", reqLevel=0, ilvl=60, lvl=60, lvlTier="55-60", reqProf="engineering", reqSkill=300, tags={"phys","caster","burst","prof"}, nameZH="奥术炸弹", nameEN="Arcane Bomb", noteZH="需工程300", noteEN="Eng 300" },
    { id=241650, cat="potion", reqLevel=60, ilvl=70, lvl=60, lvlTier="55-60", tags={"forever","heal","mana","hp"}, nameZH="特效褪色的治疗药水", nameEN="Major Discolored Healing Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=14530, cat="bandage", reqLevel=0, ilvl=58, lvl=58, lvlTier="55-60", tags={"heal","mana","hp","prof"}, nameZH="厚符文布绷带", nameEN="Heavy Runecloth Bandage", noteZH="需急救225", noteEN="First Aid 225" },
    { id=19307, cat="bandage", reqLevel=0, ilvl=58, lvl=58, lvlTier="55-60", bop=true, tags={"heal","mana","hp","prof","bop"}, nameZH="奥特兰克厚符文布绷带", nameEN="Alterac Heavy Runecloth Bandage", noteZH="拾取绑定 / 需急救225 / 战场", noteEN="BoP / First Aid 225 / BG" },
    { id=19440, cat="weapon", reqLevel=0, ilvl=58, lvl=58, lvlTier="55-60", reqClass="ROGUE", tags={"phys","util","prof","class"}, nameZH="特效抗毒药剂", nameEN="Powerful Anti-Venom", noteZH="需急救300 / 盗贼专用", noteEN="First Aid 300 / Rogue only" },
    { id=16005, cat="bomb", reqLevel=0, ilvl=57, lvl=57, lvlTier="55-60", reqProf="engineering", reqSkill=285, tags={"phys","burst","prof"}, nameZH="黑铁炸弹", nameEN="Dark Iron Bomb", noteZH="需工程285", noteEN="Eng 285" },
    { id=10922, cat="weapon", reqLevel=56, ilvl=56, lvl=56, lvlTier="55-60", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="致伤毒药 IV", nameEN="Wound Poison IV", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=13377, cat="ammo", reqLevel=56, ilvl=61, lvl=56, lvlTier="55-60", bop=true, reqClass="HUNTER", ammoType="bullet", tags={"phys","class","bop"}, nameZH="迷你炮弹", nameEN="Miniature Cannon Balls", noteZH="拾取绑定 / 枪械弹药", noteEN="BoP / Gun ammo" },
    { id=20520, cat="rune", reqLevel=0, ilvl=55, lvl=55, lvlTier="55-60", tags={"raid","mana"}, nameZH="黑暗符文", nameEN="Dark Rune", noteZH="符文恢复", noteEN="Rune" },
    { id=250329, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"raid","forever","heal","tank","hp"}, nameZH="密集阵药剂", nameEN="Elixir of Phalanx", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250333, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"raid","forever","heal","hp"}, nameZH="强效牧师药剂", nameEN="Greater Cleric's Elixir", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250337, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"raid","forever","phys","caster","heal"}, nameZH="夜枭药剂", nameEN="Elixir of the Owl", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250338, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"raid","forever","phys","caster","heal"}, nameZH="先知药剂", nameEN="Elixir of Sages", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250341, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"raid","forever","caster","mana"}, nameZH="强效魔血药剂", nameEN="Greater Mageblood Elixir", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250343, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"raid","forever","caster"}, nameZH="自然能量药剂", nameEN="Elixir of Nature Power", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250348, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"raid","forever","phys","caster","heal"}, nameZH="巨鲸药剂", nameEN="Elixir of the Whale", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250351, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"raid","forever","phys"}, nameZH="灰熊药剂", nameEN="Elixir of the Grizzly", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250937, cat="potion", reqLevel=55, ilvl=5, lvl=55, lvlTier="55-60", tags={"raid","forever","caster","burst","mana"}, nameZH="特效法术爆破药水", nameEN="Major Spellblasting Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250943, cat="potion", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"raid","forever","phys","burst","mana"}, nameZH="特效狂乱药水", nameEN="Major Frenzy Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250949, cat="potion", reqLevel=55, ilvl=25, lvl=55, lvlTier="55-60", tags={"raid","forever","heal","burst","mana","hp"}, nameZH="特效修补药水", nameEN="Major Mending Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=274273, cat="flask", reqLevel=55, ilvl=60, lvl=55, lvlTier="55-60", tags={"raid","forever","caster","tank"}, nameZH="自然精准合剂", nameEN="Flask of Natural Accuracy", noteZH="无限服 / 合剂(2h)", noteEN="Forever / Flask (2h)" },
    { id=274274, cat="flask", reqLevel=55, ilvl=60, lvl=55, lvlTier="55-60", tags={"raid","forever","phys","caster"}, nameZH="自然侵攻合剂", nameEN="Flask of Natural Aggression", noteZH="无限服 / 合剂(2h)", noteEN="Forever / Flask (2h)" },
    { id=274275, cat="flask", reqLevel=55, ilvl=60, lvl=55, lvlTier="55-60", tags={"raid","forever","caster"}, nameZH="自然精确合剂", nameEN="Flask of Natural Precision", noteZH="无限服 / 合剂(2h)", noteEN="Forever / Flask (2h)" },
    { id=274276, cat="flask", reqLevel=55, ilvl=60, lvl=55, lvlTier="55-60", tags={"raid","forever","caster"}, nameZH="自然迅捷合剂", nameEN="Flask of Natural Swiftness", noteZH="无限服 / 合剂(2h)", noteEN="Forever / Flask (2h)" },
    { id=10309, cat="scroll", reqLevel=55, ilvl=65, lvl=55, lvlTier="55-60", tags={"phys","util"}, nameZH="敏捷卷轴 IV", nameEN="Scroll of Agility IV", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=10310, cat="scroll", reqLevel=55, ilvl=65, lvl=55, lvlTier="55-60", tags={"phys","util"}, nameZH="力量卷轴 IV", nameEN="Scroll of Strength IV", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=18300, cat="drink", reqLevel=55, ilvl=65, lvl=55, lvlTier="55-60", tags={"mana"}, nameZH="海加尔蜜酒", nameEN="Hyjal Nectar", noteZH="回蓝饮料", noteEN="Drink" },
    { id=18594, cat="bomb", reqLevel=0, ilvl=55, lvl=55, lvlTier="55-60", reqProf="engineering", reqSkill=275, tags={"phys","burst","prof"}, nameZH="强力爆盐炸弹", nameEN="Powerful Seaforium Charge", noteZH="需工程275", noteEN="Eng 275" },
    { id=19318, cat="drink", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", bop=true, tags={"mana","bop"}, nameZH="奥特兰克泉水", nameEN="Bottled Alterac Spring Water", noteZH="拾取绑定 / 回蓝饮料 / 战场", noteEN="BoP / Drink / BG" },
    { id=20002, cat="potion", reqLevel=55, ilvl=60, lvl=55, lvlTier="55-60", tags={"mana","hp"}, nameZH="强效昏睡药水", nameEN="Greater Dreamless Sleep Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=227813, cat="potion", reqLevel=55, ilvl=60, lvl=55, lvlTier="55-60", tags={"forever","mana"}, nameZH="可饮用的斯坦索姆圣水", nameEN="Drinkable Stratholme Holy Water", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250328, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"forever"}, nameZH="狡诈药剂", nameEN="Elixir of Cunning", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250335, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"forever","tank"}, nameZH="强效坚韧药剂", nameEN="Elixir of Greater Fortitude", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250336, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"forever"}, nameZH="邪恶恢复药剂", nameEN="Elixir of Wicked Regeneration", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250347, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"forever","heal"}, nameZH="强效精神药剂", nameEN="Elixir of Greater Spirit", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250350, cat="elixir", reqLevel=55, ilvl=55, lvl=55, lvlTier="55-60", tags={"forever","phys"}, nameZH="凶猛药剂", nameEN="Elixir of Ferocity", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=267341, cat="food", reqLevel=55, ilvl=60, lvl=55, lvlTier="55-60", tags={"forever"}, nameZH="甜爪果酱", nameEN="Sweetpaw Jam", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=8985, cat="weapon", reqLevel=54, ilvl=54, lvl=54, lvlTier="45-54", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="致命毒药 IV", nameEN="Deadly Poison IV", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=12654, cat="ammo", reqLevel=54, ilvl=59, lvl=54, lvlTier="45-54", bop=true, reqClass="HUNTER", ammoType="arrow", tags={"phys","class","bop"}, nameZH="末日之击", nameEN="Doomshot", noteZH="拾取绑定 / 弓/弩箭矢", noteEN="BoP / Bow/Xbow arrows" },
    { id=10830, cat="bomb", reqLevel=0, ilvl=53, lvl=53, lvlTier="45-54", bop=true, tags={"phys","burst","bop"}, nameZH="M73破片手榴弹", nameEN="M73 Frag Grenade", noteZH="拾取绑定 / 爆炸物(共CD)", noteEN="BoP / Explosive" },
    { id=20004, cat="elixir", reqLevel=53, ilvl=58, lvl=53, lvlTier="45-54", tags={"hp"}, nameZH="特效巨魔之血药剂", nameEN="Major Troll's Blood Elixir", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=15993, cat="bomb", reqLevel=0, ilvl=52, lvl=52, lvlTier="45-54", reqProf="engineering", tags={"raid","phys","burst","prof"}, nameZH="瑟银手榴弹", nameEN="Thorium Grenade", noteZH="爆炸物(共CD)", noteEN="Explosive" },
    { id=15997, cat="ammo", reqLevel=52, ilvl=57, lvl=52, lvlTier="45-54", reqClass="HUNTER", ammoType="bullet", tags={"raid","phys","class"}, nameZH="瑟银弹", nameEN="Thorium Shells", noteZH="枪械弹药", noteEN="Gun ammo" },
    { id=18042, cat="ammo", reqLevel=52, ilvl=57, lvl=52, lvlTier="45-54", reqClass="HUNTER", ammoType="arrow", tags={"raid","phys","class"}, nameZH="瑟银之箭", nameEN="Thorium Headed Arrow", noteZH="弓/弩箭矢", noteEN="Bow/Xbow arrows" },
    { id=8927, cat="weapon", reqLevel=52, ilvl=52, lvl=52, lvlTier="45-54", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="速效毒药 V", nameEN="Instant Poison V", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=9186, cat="weapon", reqLevel=52, ilvl=52, lvl=52, lvlTier="45-54", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="麻痹毒药 III", nameEN="Mind-numbing Poison III", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=14529, cat="bandage", reqLevel=0, ilvl=52, lvl=52, lvlTier="45-54", tags={"heal","mana","hp","prof"}, nameZH="符文布绷带", nameEN="Runecloth Bandage", noteZH="需急救200", noteEN="First Aid 200" },
    { id=284869, cat="bomb", reqLevel=0, ilvl=52, lvl=52, lvlTier="45-54", tags={"forever","burst"}, nameZH="未圣化的手雷", nameEN="Unsanctified Grenade", noteZH="无限服 / 爆炸物(共CD)", noteEN="Forever / Explosive" },
    { id=19301, cat="food", reqLevel=51, ilvl=60, lvl=51, lvlTier="45-54", bop=true, tags={"bop"}, nameZH="奥特兰克魔法点心", nameEN="Alterac Manna Biscuit", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=19316, cat="ammo", reqLevel=51, ilvl=54, lvl=51, lvlTier="45-54", bop=true, reqClass="HUNTER", ammoType="arrow", tags={"phys","class","bop"}, nameZH="冰线箭矢", nameEN="Ice Threaded Arrow", noteZH="拾取绑定 / 弓/弩箭矢", noteEN="BoP / Bow/Xbow arrows" },
    { id=19317, cat="ammo", reqLevel=51, ilvl=54, lvl=51, lvlTier="45-54", bop=true, reqClass="HUNTER", ammoType="bullet", tags={"phys","class","bop"}, nameZH="冰线枪弹", nameEN="Ice Threaded Bullet", noteZH="拾取绑定 / 枪械弹药", noteEN="BoP / Gun ammo" },
    { id=13510, cat="flask", reqLevel=50, ilvl=60, lvl=50, lvlTier="45-54", tags={"raid","tank","hp"}, nameZH="泰坦合剂", nameEN="Flask of the Titans", noteZH="合剂(2h)", noteEN="Flask (2h)" },
    { id=13511, cat="flask", reqLevel=50, ilvl=60, lvl=50, lvlTier="45-54", tags={"raid","mana","util"}, nameZH="精炼智慧合剂", nameEN="Flask of Distilled Wisdom", noteZH="合剂(2h)", noteEN="Flask (2h)" },
    { id=13512, cat="flask", reqLevel=50, ilvl=60, lvl=50, lvlTier="45-54", tags={"raid","caster"}, nameZH="超级能量合剂", nameEN="Flask of Supreme Power", noteZH="合剂(2h)", noteEN="Flask (2h)" },
    { id=13513, cat="flask", reqLevel=50, ilvl=60, lvl=50, lvlTier="45-54", tags={"raid","resist"}, nameZH="多重抗性合剂", nameEN="Flask of Chromatic Resistance", noteZH="合剂(2h)", noteEN="Flask (2h)" },
    { id=18262, cat="weapon", reqLevel=50, ilvl=60, lvl=50, lvlTier="45-54", tags={"raid","phys"}, nameZH="元素磨刀石", nameEN="Elemental Sharpening Stone", noteZH="武器强化", noteEN="Weapon buff" },
    { id=3776, cat="weapon", reqLevel=50, ilvl=50, lvl=50, lvlTier="45-54", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="致残毒药 II", nameEN="Crippling Poison II", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=10307, cat="scroll", reqLevel=50, ilvl=60, lvl=50, lvlTier="45-54", tags={"tank","util"}, nameZH="耐力卷轴 IV", nameEN="Scroll of Stamina IV", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=10308, cat="scroll", reqLevel=50, ilvl=60, lvl=50, lvlTier="45-54", tags={"caster","util"}, nameZH="智力卷轴 IV", nameEN="Scroll of Intellect IV", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=12662, cat="rune", reqLevel=0, ilvl=50, lvl=50, lvlTier="45-54", bop=true, tags={"mana","bop"}, nameZH="恶魔符文", nameEN="Demonic Rune", noteZH="拾取绑定 / 符文恢复", noteEN="BoP / Rune" },
    { id=13506, cat="flask", reqLevel=50, ilvl=60, lvl=50, lvlTier="45-54", tags={"tank"}, nameZH="石化合剂", nameEN="Flask of Petrification", noteZH="合剂(2h)", noteEN="Flask (2h)" },
    { id=15723, cat="drink", reqLevel=50, ilvl=60, lvl=50, lvlTier="45-54", bop=true, tags={"mana","bop"}, nameZH="糖水茶", nameEN="Tea with Sugar", noteZH="拾取绑定 / 回蓝饮料", noteEN="BoP / Drink" },
    { id=13444, cat="potion", reqLevel=49, ilvl=59, lvl=49, lvlTier="45-54", tags={"raid","mana"}, nameZH="特效法力药水", nameEN="Major Mana Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=9206, cat="elixir", reqLevel=48, ilvl=48, lvl=48, lvlTier="45-54", tags={"raid","phys"}, nameZH="巨人药剂", nameEN="Elixir of Giants", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=13456, cat="resist", reqLevel=48, ilvl=58, lvl=48, lvlTier="45-54", tags={"raid","caster","mana","resist"}, nameZH="强效冰霜防护药水", nameEN="Greater Frost Protection Potion", noteZH="抗性防护药水", noteEN="Resist potion" },
    { id=13457, cat="resist", reqLevel=48, ilvl=58, lvl=48, lvlTier="45-54", tags={"raid","caster","mana","resist"}, nameZH="强效火焰防护药水", nameEN="Greater Fire Protection Potion", noteZH="抗性防护药水", noteEN="Resist potion" },
    { id=13458, cat="resist", reqLevel=48, ilvl=58, lvl=48, lvlTier="45-54", tags={"raid","caster","mana","resist"}, nameZH="强效自然防护药水", nameEN="Greater Nature Protection Potion", noteZH="抗性防护药水", noteEN="Resist potion" },
    { id=13459, cat="resist", reqLevel=48, ilvl=58, lvl=48, lvlTier="45-54", tags={"raid","caster","mana","resist"}, nameZH="强效暗影防护药水", nameEN="Greater Shadow Protection Potion", noteZH="抗性防护药水", noteEN="Resist potion" },
    { id=13461, cat="resist", reqLevel=48, ilvl=58, lvl=48, lvlTier="45-54", tags={"raid","caster","mana","resist"}, nameZH="强效奥术防护药水", nameEN="Greater Arcane Protection Potion", noteZH="抗性防护药水", noteEN="Resist potion" },
    { id=10921, cat="weapon", reqLevel=48, ilvl=48, lvl=48, lvlTier="45-54", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="致伤毒药 III", nameEN="Wound Poison III", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=13460, cat="resist", reqLevel=48, ilvl=58, lvl=48, lvlTier="45-54", tags={"caster","mana","resist"}, nameZH="强效神圣防护药水", nameEN="Greater Holy Protection Potion", noteZH="抗性防护药水", noteEN="Resist potion" },
    { id=13454, cat="elixir", reqLevel=47, ilvl=57, lvl=47, lvlTier="45-54", tags={"raid","caster"}, nameZH="强效奥法药剂", nameEN="Greater Arcane Elixir", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=20008, cat="potion", reqLevel=47, ilvl=57, lvl=47, lvlTier="45-54", tags={"raid","mana","util"}, nameZH="活力行动药水", nameEN="Living Action Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=10562, cat="bomb", reqLevel=0, ilvl=47, lvl=47, lvlTier="45-54", reqProf="engineering", reqSkill=235, tags={"phys","burst","prof"}, nameZH="高爆炸弹", nameEN="Hi-Explosive Bomb", noteZH="需工程235", noteEN="Eng 235" },
    { id=11630, cat="ammo", reqLevel=47, ilvl=52, lvl=47, lvlTier="45-54", reqClass="HUNTER", ammoType="bullet", tags={"phys","class"}, nameZH="石片弹丸", nameEN="Rockshard Pellets", noteZH="枪械弹药", noteEN="Gun ammo" },
    { id=13462, cat="potion", reqLevel=47, ilvl=57, lvl=47, lvlTier="45-54", tags={"mana","util"}, nameZH="净化药水", nameEN="Purification Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=13442, cat="potion", reqLevel=46, ilvl=51, lvl=46, lvlTier="45-54", reqClass="WARRIOR", tags={"raid","phys","burst","mana","class"}, nameZH="强效怒气药水", nameEN="Mighty Rage Potion", noteZH="战士专用", noteEN="Warrior only" },
    { id=13452, cat="elixir", reqLevel=46, ilvl=56, lvl=46, lvlTier="45-54", tags={"raid","phys"}, nameZH="猫鼬药剂", nameEN="Elixir of the Mongoose", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=13455, cat="potion", reqLevel=46, ilvl=56, lvl=46, lvlTier="45-54", tags={"raid","tank","mana"}, nameZH="强效石盾药水", nameEN="Greater Stoneshield Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=8984, cat="weapon", reqLevel=46, ilvl=46, lvl=46, lvlTier="45-54", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="致命毒药 III", nameEN="Deadly Poison III", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=3387, cat="potion", reqLevel=45, ilvl=50, lvl=45, lvlTier="45-54", tags={"raid","mana","util"}, nameZH="有限无敌药水", nameEN="Limited Invulnerability Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=12820, cat="elixir", reqLevel=45, ilvl=50, lvl=45, lvlTier="45-54", tags={"raid","phys","mana"}, nameZH="冬泉火酒", nameEN="Winterfall Firewater", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=13446, cat="potion", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","heal","mana","hp"}, nameZH="特效治疗药水", nameEN="Major Healing Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=13933, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","caster"}, nameZH="炖龙虾", nameEN="Lobster Stew", noteZH="食物补给", noteEN="Food" },
    { id=13934, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","phys","mana"}, nameZH="大鱼片", nameEN="Mightfish Steak", noteZH="食物补给", noteEN="Food" },
    { id=13935, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","caster"}, nameZH="烤鲑鱼", nameEN="Baked Salmon", noteZH="食物补给", noteEN="Food" },
    { id=18641, cat="bomb", reqLevel=0, ilvl=45, lvl=45, lvlTier="45-54", reqProf="engineering", tags={"raid","phys","burst","prof"}, nameZH="致密炸弹", nameEN="Dense Dynamite", noteZH="爆炸物(共CD)", noteEN="Explosive" },
    { id=20452, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","phys"}, nameZH="沙漠肉丸子", nameEN="Smoked Desert Dumplings", noteZH="食物补给", noteEN="Food" },
    { id=246948, cat="elixir", reqLevel=45, ilvl=45, lvl=45, lvlTier="45-54", tags={"raid","forever","phys","mana"}, nameZH="提纯火酒", nameEN="Distilled Firewater", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=249870, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","forever","heal","mana","hp"}, nameZH="先知茶", nameEN="Sage's Tea", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250066, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","forever","caster"}, nameZH="翱翔的潘普洛纳", nameEN="Soaring Pamplona", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250067, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","forever","caster"}, nameZH="蝙蝠肉碎", nameEN="Minced Bat Meat", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250068, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","forever","tank"}, nameZH="美味海龟肉汤", nameEN="Savory Turtle Bisque", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250069, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","forever","phys","mana"}, nameZH="黑椒侧腹肉", nameEN="Peppercorn Flank Steak", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250070, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","forever","phys"}, nameZH="熊肉普切塔", nameEN="Bear Bruschetta", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250071, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","forever","phys","mana"}, nameZH="冒热气的雄鹿排", nameEN="Steaming Venison Steak", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250072, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","forever","phys","mana"}, nameZH="迅击肉排", nameEN="Swiftstrike Steak", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250075, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","forever","phys","caster"}, nameZH="史前手撕迅猛龙肉", nameEN="Prehistoric Pulled Raptor", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250081, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"raid","forever","tank"}, nameZH="蛤蜊扁面条", nameEN="Clam Linguine", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=8766, cat="drink", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"mana"}, nameZH="晨露酒", nameEN="Morning Glory Dew", noteZH="回蓝饮料", noteEN="Drink" },
    { id=8932, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="奥特兰克冷酪", nameEN="Alterac Swiss", noteZH="食物补给 / 战场", noteEN="Food / BG" },
    { id=8948, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="晒干的牛肝菌", nameEN="Dried King Bolete", noteZH="食物补给", noteEN="Food" },
    { id=8950, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="自制樱桃馅饼", nameEN="Homemade Cherry Pie", noteZH="食物补给", noteEN="Food" },
    { id=8952, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="烤鹌鹑", nameEN="Roasted Quail", noteZH="食物补给", noteEN="Food" },
    { id=8953, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="油炸大蕉", nameEN="Deep Fried Plantains", noteZH="食物补给", noteEN="Food" },
    { id=8957, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="刺脊比目鱼", nameEN="Spinefin Halibut", noteZH="食物补给", noteEN="Food" },
    { id=10305, cat="scroll", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"resist","util"}, nameZH="保护卷轴 IV", nameEN="Scroll of Protection IV", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=10306, cat="scroll", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"heal","util"}, nameZH="精神卷轴 IV", nameEN="Scroll of Spirit IV", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=10586, cat="bomb", reqLevel=0, ilvl=45, lvl=45, lvlTier="45-54", reqProf="engineering", reqSkill=225, tags={"phys","burst","prof"}, nameZH="大炸弹", nameEN="The Big One", noteZH="需工程225", noteEN="Eng 225" },
    { id=11415, cat="drink", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"mana"}, nameZH="浆果汁", nameEN="Mixed Berries", noteZH="回蓝饮料", noteEN="Drink" },
    { id=11444, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="野猪肉", nameEN="Grim Guzzler Boar", noteZH="食物补给", noteEN="Food" },
    { id=13453, cat="elixir", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"phys"}, nameZH="蛮力药剂", nameEN="Elixir of Brute Force", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=13724, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="可口的魔法点心", nameEN="Enriched Manna Biscuit", noteZH="食物补给", noteEN="Food" },
    { id=13810, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"caster","bop"}, nameZH="神圣太阳果", nameEN="Blessed Sunfruit", noteZH="拾取绑定 / 食物补给", noteEN="BoP / Food" },
    { id=13813, cat="drink", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"caster","mana","bop"}, nameZH="神圣太阳果汁", nameEN="Blessed Sunfruit Juice", noteZH="拾取绑定 / 回蓝饮料", noteEN="BoP / Drink" },
    { id=13893, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="新鲜的大鱼", nameEN="Large Raw Mightfish", noteZH="食物补给", noteEN="Food" },
    { id=16171, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="杂烩饭", nameEN="Shinsollo", noteZH="食物补给", noteEN="Food" },
    { id=17348, cat="potion", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"heal","hp","bop"}, nameZH="特效治疗药膏", nameEN="Major Healing Draught", noteZH="拾取绑定 / 战斗/恢复药水", noteEN="BoP / Potion" },
    { id=17351, cat="potion", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"mana","hp","bop"}, nameZH="特效法力药膏", nameEN="Major Mana Draught", noteZH="拾取绑定 / 战斗/恢复药水", noteEN="BoP / Potion" },
    { id=18255, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="洛恩塔姆地薯", nameEN="Runn Tum Tuber", noteZH="食物补给", noteEN="Food" },
    { id=19060, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"bop"}, nameZH="战歌峡谷浓缩军粮", nameEN="Warsong Gulch Enriched Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=19066, cat="bandage", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"heal","mana","hp","prof","bop"}, nameZH="战歌峡谷符文布绷带", nameEN="Warsong Gulch Runecloth Bandage", noteZH="拾取绑定 / 需急救225 / 战场", noteEN="BoP / First Aid 225 / BG" },
    { id=19225, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="干蜜饯", nameEN="Deep Fried Candybar", noteZH="食物补给", noteEN="Food" },
    { id=20062, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"bop"}, nameZH="阿拉希盆地浓缩军粮", nameEN="Arathi Basin Enriched Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=20066, cat="bandage", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"heal","mana","hp","prof","bop"}, nameZH="阿拉希盆地符文布绷带", nameEN="Arathi Basin Runecloth Bandage", noteZH="拾取绑定 / 需急救225 / 战场", noteEN="BoP / First Aid 225 / BG" },
    { id=20222, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"bop"}, nameZH="标准军粮浓缩军粮", nameEN="Defiler's Enriched Ration", noteZH="拾取绑定 / 食物补给", noteEN="BoP / Food" },
    { id=20225, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"bop"}, nameZH="高地浓缩军粮", nameEN="Highlander's Enriched Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=20234, cat="bandage", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"heal","mana","hp","prof","bop"}, nameZH="污染者的符文布绷带", nameEN="Defiler's Runecloth Bandage", noteZH="拾取绑定 / 需急救225 / 战场", noteEN="BoP / First Aid 225 / BG" },
    { id=20243, cat="bandage", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"heal","mana","hp","prof","bop"}, nameZH="高地符文布绷带", nameEN="Highlander's Runecloth Bandage", noteZH="拾取绑定 / 需急救225 / 战场", noteEN="BoP / First Aid 225 / BG" },
    { id=21031, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="卷心菜饼", nameEN="Cabbage Kimchi", noteZH="食物补给", noteEN="Food" },
    { id=21033, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="萝卜泡菜饼", nameEN="Radish Kimchi", noteZH="食物补给", noteEN="Food" },
    { id=22324, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={}, nameZH="冬季酸菜", nameEN="Winter Kimchi", noteZH="食物补给", noteEN="Food" },
    { id=23160, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"bop"}, nameZH="友情面包", nameEN="Friendship Bread", noteZH="拾取绑定 / 食物补给", noteEN="BoP / Food" },
    { id=23161, cat="drink", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"mana","bop"}, nameZH="鲜榨柠檬汁", nameEN="Freshly-Squeezed Lemonade", noteZH="拾取绑定 / 回蓝饮料", noteEN="BoP / Drink" },
    { id=249796, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"forever"}, nameZH="海加尔浆果", nameEN="Hyjal Berries", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=249876, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"forever"}, nameZH="邪恶冰沙", nameEN="Wicked Smoothie", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250327, cat="elixir", reqLevel=45, ilvl=45, lvl=45, lvlTier="45-54", tags={"forever","mana"}, nameZH="掠食感知药水", nameEN="Potion of Predatory Senses", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250332, cat="elixir", reqLevel=45, ilvl=45, lvl=45, lvlTier="45-54", tags={"forever","heal"}, nameZH="牧师药剂", nameEN="Cleric's Elixir", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250334, cat="elixir", reqLevel=45, ilvl=45, lvl=45, lvlTier="45-54", tags={"forever","tank"}, nameZH="坚韧药剂", nameEN="Elixir of Fortitude", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250346, cat="elixir", reqLevel=45, ilvl=45, lvl=45, lvlTier="45-54", tags={"forever","heal"}, nameZH="精神药剂", nameEN="Elixir of Spirit", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250349, cat="elixir", reqLevel=45, ilvl=45, lvl=45, lvlTier="45-54", tags={"forever","phys"}, nameZH="力量药剂", nameEN="Elixir of Strength", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250354, cat="elixir", reqLevel=45, ilvl=45, lvl=45, lvlTier="45-54", tags={"forever","caster"}, nameZH="智力药剂", nameEN="Elixir of Intellect", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250936, cat="potion", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"forever","caster","burst","mana"}, nameZH="超强法术爆破药水", nameEN="Superior Spellblasting Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250942, cat="potion", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"forever","phys","burst","mana"}, nameZH="超强狂乱药水", nameEN="Superior Frenzy Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250948, cat="potion", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"forever","heal","burst","mana"}, nameZH="超强修补药水", nameEN="Superior Mender's Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250951, cat="potion", reqLevel=45, ilvl=5, lvl=45, lvlTier="45-54", tags={"forever","mana"}, nameZH="腐蚀烟雾药水", nameEN="Caustic Smog Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=272055, cat="food", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"forever","bop"}, nameZH="暗矛群岛浓缩军粮", nameEN="Darkspear Islands Enriched Ration", noteZH="无限服 / 拾取绑定 / 战场", noteEN="Forever / BoP / BG" },
    { id=272058, cat="bandage", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", bop=true, tags={"forever","heal","mana","hp","prof","bop"}, nameZH="暗矛群岛符文布绷带", nameEN="Darkspear Islands Runecloth Bandage", noteZH="无限服 / 拾取绑定 / 需急救225 / 战场", noteEN="Forever / BoP / First Aid 225 / BG" },
    { id=285359, cat="drink", reqLevel=45, ilvl=55, lvl=45, lvlTier="45-54", tags={"forever","mana"}, nameZH="温热苹果汁", nameEN="Warm Apple Juice", noteZH="无限服 / 回蓝饮料", noteEN="Forever / Drink" },
    { id=8926, cat="weapon", reqLevel=44, ilvl=44, lvl=44, lvlTier="35-44", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="速效毒药 IV", nameEN="Instant Poison IV", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=10513, cat="ammo", reqLevel=44, ilvl=49, lvl=44, lvlTier="35-44", reqClass="HUNTER", ammoType="bullet", tags={"phys","class"}, nameZH="秘银螺旋弹", nameEN="Mithril Gyro-Shot", noteZH="枪械弹药", noteEN="Gun ammo" },
    { id=13445, cat="elixir", reqLevel=43, ilvl=53, lvl=43, lvlTier="35-44", tags={"raid","tank"}, nameZH="超强防御药剂", nameEN="Elixir of Superior Defense", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=4394, cat="bomb", reqLevel=0, ilvl=43, lvl=43, lvlTier="35-44", reqProf="engineering", reqSkill=190, tags={"phys","burst","prof"}, nameZH="重磅铁制炸弹", nameEN="Big Iron Bomb", noteZH="需工程190", noteEN="Eng 190" },
    { id=10514, cat="bomb", reqLevel=0, ilvl=43, lvl=43, lvlTier="35-44", reqProf="engineering", reqSkill=205, tags={"phys","burst","prof"}, nameZH="秘银破片炸弹", nameEN="Mithril Frag Bomb", noteZH="需工程205", noteEN="Eng 205" },
    { id=10646, cat="bomb", reqLevel=0, ilvl=41, lvl=41, lvlTier="35-44", reqProf="engineering", tags={"raid","burst","prof"}, nameZH="地精工兵炸药", nameEN="Goblin Sapper Charge", noteZH="爆炸物(共CD)", noteEN="Explosive" },
    { id=13443, cat="potion", reqLevel=41, ilvl=51, lvl=41, lvlTier="35-44", tags={"mana"}, nameZH="超强法力药水", nameEN="Superior Mana Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=18841, cat="potion", reqLevel=41, ilvl=51, lvl=41, lvlTier="35-44", bop=true, tags={"mana","bop"}, nameZH="作战法力药水", nameEN="Combat Mana Potion", noteZH="拾取绑定 / 战斗/恢复药水", noteEN="BoP / Potion" },
    { id=9264, cat="elixir", reqLevel=40, ilvl=50, lvl=40, lvlTier="35-44", tags={"raid","caster"}, nameZH="暗影之力药剂", nameEN="Elixir of Shadow Power", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=20007, cat="elixir", reqLevel=40, ilvl=50, lvl=40, lvlTier="35-44", tags={"raid","caster","mana"}, nameZH="魔血药剂", nameEN="Mageblood Potion", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=20747, cat="weapon", reqLevel=40, ilvl=50, lvl=40, lvlTier="35-44", tags={"raid","heal","mana"}, nameZH="次级法力之油", nameEN="Lesser Mana Oil", noteZH="武器强化", noteEN="Weapon buff" },
    { id=20750, cat="weapon", reqLevel=40, ilvl=50, lvl=40, lvlTier="35-44", tags={"raid","caster"}, nameZH="巫师之油", nameEN="Wizard Oil", noteZH="武器强化", noteEN="Weapon buff" },
    { id=21546, cat="elixir", reqLevel=40, ilvl=50, lvl=40, lvlTier="35-44", tags={"raid","caster"}, nameZH="神圣能量药剂", nameEN="Elixir of Holy Power", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=4398, cat="bomb", reqLevel=0, ilvl=40, lvl=40, lvlTier="35-44", reqProf="engineering", reqSkill=200, tags={"phys","burst","prof"}, nameZH="大型爆盐炸弹", nameEN="Large Seaforium Charge", noteZH="需工程200", noteEN="Eng 200" },
    { id=4425, cat="scroll", reqLevel=40, ilvl=50, lvl=40, lvlTier="35-44", tags={"phys","util"}, nameZH="敏捷卷轴 III", nameEN="Scroll of Agility III", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=4426, cat="scroll", reqLevel=40, ilvl=50, lvl=40, lvlTier="35-44", tags={"phys","util"}, nameZH="力量卷轴 III", nameEN="Scroll of Strength III", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=9224, cat="elixir", reqLevel=40, ilvl=50, lvl=40, lvlTier="35-44", tags={"phys","mana"}, nameZH="屠魔药水", nameEN="Potion of Demon Slaying", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=9233, cat="elixir", reqLevel=40, ilvl=50, lvl=40, lvlTier="35-44", tags={"hp","util"}, nameZH="侦测恶魔饮剂", nameEN="Draught of Detect Demon", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=10920, cat="weapon", reqLevel=40, ilvl=40, lvl=40, lvlTier="35-44", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="致伤毒药 II", nameEN="Wound Poison II", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=11284, cat="ammo", reqLevel=40, ilvl=45, lvl=40, lvlTier="35-44", reqClass="HUNTER", ammoType="bullet", tags={"phys","tank","class"}, nameZH="精准弹丸", nameEN="Accurate Slugs", noteZH="枪械弹药", noteEN="Gun ammo" },
    { id=11285, cat="ammo", reqLevel=40, ilvl=45, lvl=40, lvlTier="35-44", reqClass="HUNTER", ammoType="arrow", tags={"phys","class"}, nameZH="锯齿箭", nameEN="Jagged Arrow", noteZH="弓/弩箭矢", noteEN="Bow/Xbow arrows" },
    { id=16971, cat="food", reqLevel=40, ilvl=45, lvl=40, lvlTier="35-44", tags={}, nameZH="蚌肉大餐", nameEN="Clamlette Surprise", noteZH="食物补给", noteEN="Food" },
    { id=250954, cat="potion", reqLevel=40, ilvl=55, lvl=40, lvlTier="35-44", tags={"forever","mana"}, nameZH="元素清除药水", nameEN="Potion of Elemental Purging", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250955, cat="potion", reqLevel=40, ilvl=55, lvl=40, lvlTier="35-44", tags={"forever","phys","mana"}, nameZH="屠兽药水", nameEN="Potion of Beast Slaying", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=4395, cat="bomb", reqLevel=0, ilvl=39, lvl=39, lvlTier="35-44", reqProf="engineering", reqSkill=195, tags={"burst","prof"}, nameZH="地精暗雷", nameEN="Goblin Land Mine", noteZH="需工程195", noteEN="Eng 195" },
    { id=2893, cat="weapon", reqLevel=38, ilvl=38, lvl=38, lvlTier="35-44", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="致命毒药 II", nameEN="Deadly Poison II", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=6951, cat="weapon", reqLevel=38, ilvl=38, lvl=38, lvlTier="35-44", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="麻痹毒药 II", nameEN="Mind-numbing Poison II", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=9088, cat="elixir", reqLevel=38, ilvl=48, lvl=38, lvlTier="35-44", tags={}, nameZH="阿尔萨斯的礼物", nameEN="Gift of Arthas", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=9187, cat="elixir", reqLevel=38, ilvl=48, lvl=38, lvlTier="35-44", tags={"phys"}, nameZH="强效敏捷药剂", nameEN="Elixir of Greater Agility", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=9197, cat="elixir", reqLevel=38, ilvl=48, lvl=38, lvlTier="35-44", tags={"hp"}, nameZH="梦境饮剂", nameEN="Draught of Dream Vision", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=13447, cat="elixir", reqLevel=38, ilvl=44, lvl=38, lvlTier="35-44", tags={"heal"}, nameZH="先知药剂", nameEN="Elixir of the Sages", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=9155, cat="elixir", reqLevel=37, ilvl=47, lvl=37, lvlTier="35-44", tags={"caster"}, nameZH="奥法药剂", nameEN="Arcane Elixir", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=9172, cat="potion", reqLevel=37, ilvl=47, lvl=37, lvlTier="35-44", tags={"mana","util"}, nameZH="隐形药水", nameEN="Invisibility Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=9179, cat="elixir", reqLevel=37, ilvl=47, lvl=37, lvlTier="35-44", tags={"caster"}, nameZH="强效聪颖药剂", nameEN="Elixir of Greater Intellect", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=10512, cat="ammo", reqLevel=37, ilvl=42, lvl=37, lvlTier="35-44", reqClass="HUNTER", ammoType="bullet", tags={"phys","class"}, nameZH="高速秘银弹头", nameEN="Hi-Impact Mithril Slugs", noteZH="枪械弹药", noteEN="Gun ammo" },
    { id=10579, cat="ammo", reqLevel=37, ilvl=42, lvl=37, lvlTier="35-44", reqClass="HUNTER", ammoType="arrow", tags={"phys","class"}, nameZH="爆炸箭", nameEN="Explosive Arrow", noteZH="弓/弩箭矢", noteEN="Bow/Xbow arrows" },
    { id=3465, cat="ammo", reqLevel=0, ilvl=36, lvl=36, lvlTier="35-44", reqClass="HUNTER", ammoType="bullet", tags={"phys","burst","class"}, nameZH="爆破弹药", nameEN="Exploding Shot", noteZH="枪械弹药", noteEN="Gun ammo" },
    { id=6950, cat="weapon", reqLevel=36, ilvl=36, lvl=36, lvlTier="35-44", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="速效毒药 III", nameEN="Instant Poison III", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=9154, cat="elixir", reqLevel=36, ilvl=46, lvl=36, lvlTier="35-44", tags={"hp","util"}, nameZH="侦测亡灵饮剂", nameEN="Draught of Detect Undead", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=12404, cat="weapon", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"raid","phys"}, nameZH="致密磨刀石", nameEN="Dense Sharpening Stone", noteZH="武器强化", noteEN="Weapon buff" },
    { id=12643, cat="weapon", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"raid","phys"}, nameZH="致密平衡石", nameEN="Dense Weightstone", noteZH="武器强化", noteEN="Weapon buff" },
    { id=13928, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"raid","phys"}, nameZH="烤鱿鱼", nameEN="Grilled Squid", noteZH="食物补给", noteEN="Food" },
    { id=13929, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"raid","phys"}, nameZH="烟熏鲈鱼", nameEN="Hot Smoked Bass", noteZH="食物补给", noteEN="Food" },
    { id=13931, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"raid","caster"}, nameZH="夜鳞鱼汤", nameEN="Nightfin Soup", noteZH="食物补给", noteEN="Food" },
    { id=13932, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"raid","phys","mana"}, nameZH="水煮阳鳞鲑鱼", nameEN="Poached Sunscale Salmon", noteZH="食物补给", noteEN="Food" },
    { id=286152, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"raid","forever","tank"}, nameZH="板鳞鱼", nameEN="Scaleplate Fish", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=1645, cat="drink", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"mana"}, nameZH="草莓汁", nameEN="Moonberry Juice", noteZH="回蓝饮料", noteEN="Drink" },
    { id=3464, cat="ammo", reqLevel=0, ilvl=35, lvl=35, lvlTier="35-44", reqClass="HUNTER", ammoType="arrow", tags={"phys","caster","class"}, nameZH="火焰之箭", nameEN="Feathered Arrow", noteZH="弓/弩箭矢", noteEN="Bow/Xbow arrows" },
    { id=3927, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="陈年干酪", nameEN="Fine Aged Cheddar", noteZH="食物补给", noteEN="Food" },
    { id=3928, cat="potion", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"heal","mana","hp"}, nameZH="超强治疗药水", nameEN="Superior Healing Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=4390, cat="bomb", reqLevel=0, ilvl=35, lvl=35, lvlTier="35-44", reqProf="engineering", reqSkill=175, tags={"burst","prof"}, nameZH="铁皮手雷", nameEN="Iron Grenade", noteZH="需工程175", noteEN="Eng 175" },
    { id=4419, cat="scroll", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"caster","util"}, nameZH="智力卷轴 III", nameEN="Scroll of Intellect III", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=4422, cat="scroll", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"tank","util"}, nameZH="耐力卷轴 III", nameEN="Scroll of Stamina III", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=4599, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"mana"}, nameZH="熏肉", nameEN="Cured Ham Steak", noteZH="食物补给", noteEN="Food" },
    { id=4601, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="软香蕉面包", nameEN="Soft Banana Bread", noteZH="食物补给", noteEN="Food" },
    { id=4602, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="饱满的南瓜", nameEN="Moon Harvest Pumpkin", noteZH="食物补给", noteEN="Food" },
    { id=4608, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="新鲜的黑蘑菇", nameEN="Raw Black Truffle", noteZH="食物补给", noteEN="Food" },
    { id=6807, cat="food", reqLevel=0, ilvl=35, lvl=35, lvlTier="35-44", tags={}, nameZH="炖青蛙腿", nameEN="Frog Leg Stew", noteZH="食物补给", noteEN="Food" },
    { id=6887, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="斑点黄尾鱼", nameEN="Spotted Yellowtail", noteZH="食物补给", noteEN="Food" },
    { id=8529, cat="elixir", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"util","bop"}, nameZH="诺格弗格药剂", nameEN="Noggenfogger Elixir", noteZH="拾取绑定 / 药剂(1h)", noteEN="BoP / Elixir (1h)" },
    { id=9144, cat="potion", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"mana"}, nameZH="野葡萄药水", nameEN="Wildvine Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=9399, cat="ammo", reqLevel=35, ilvl=40, lvl=35, lvlTier="35-44", reqClass="HUNTER", ammoType="arrow", tags={"phys","tank","class"}, nameZH="精准之箭", nameEN="Precision Arrow", noteZH="弓/弩箭矢", noteEN="Bow/Xbow arrows" },
    { id=9681, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="烤蟹腿", nameEN="Grilled King Crawler Legs", noteZH="食物补给", noteEN="Food" },
    { id=10507, cat="bomb", reqLevel=0, ilvl=35, lvl=35, lvlTier="35-44", reqProf="engineering", reqSkill=175, tags={"phys","burst","prof"}, nameZH="实心炸弹", nameEN="Solid Dynamite", noteZH="需工程175", noteEN="Eng 175" },
    { id=12190, cat="potion", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"mana","hp"}, nameZH="昏睡药水", nameEN="Dreamless Sleep Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=12212, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="丛林大杂烩", nameEN="Jungle Stew", noteZH="食物补给", noteEN="Food" },
    { id=12218, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="超级煎蛋卷", nameEN="Monster Omelet", noteZH="食物补给", noteEN="Food" },
    { id=13755, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="新鲜的冬鱿鱼", nameEN="Raw Winter Squid", noteZH="食物补给", noteEN="Food" },
    { id=13927, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="煮熟的光滑大鱼", nameEN="Cooked Glossy Mightfish", noteZH="食物补给", noteEN="Food" },
    { id=13930, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="油炸红腮鱼", nameEN="Filet of Redgill", noteZH="食物补给", noteEN="Food" },
    { id=16168, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="天堂桃", nameEN="Heaven Peach", noteZH="食物补给", noteEN="Food" },
    { id=16766, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="安德麦蚌肉杂烩", nameEN="Undermine Clam Chowder", noteZH="食物补给", noteEN="Food" },
    { id=17222, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"heal"}, nameZH="蜘蛛肉肠", nameEN="Spider Sausage", noteZH="食物补给", noteEN="Food" },
    { id=17349, cat="potion", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"heal","hp","bop"}, nameZH="超强治疗药膏", nameEN="Superior Healing Draught", noteZH="拾取绑定 / 战斗/恢复药水", noteEN="BoP / Potion" },
    { id=17352, cat="potion", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"mana","hp","bop"}, nameZH="超强法力药膏", nameEN="Superior Mana Draught", noteZH="拾取绑定 / 战斗/恢复药水", noteEN="BoP / Potion" },
    { id=17408, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="香辣牛肉干", nameEN="Spicy Beefstick", noteZH="食物补给", noteEN="Food" },
    { id=18045, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"mana"}, nameZH="嫩狼肉排", nameEN="Tender Wolf Steak", noteZH="食物补给", noteEN="Food" },
    { id=18254, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="洛恩塔姆薯块", nameEN="Runn Tum Tuber Surprise", noteZH="食物补给", noteEN="Food" },
    { id=18294, cat="elixir", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"mana","hp","util"}, nameZH="强效水下呼吸饮剂", nameEN="Draught of Greater Water Breathing", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=18839, cat="potion", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"heal","mana","hp","bop"}, nameZH="作战治疗药水", nameEN="Combat Healing Potion", noteZH="拾取绑定 / 战斗/恢复药水", noteEN="BoP / Potion" },
    { id=19061, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"bop"}, nameZH="战歌峡谷标准军粮", nameEN="Warsong Gulch Iron Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=19067, cat="bandage", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"heal","hp","prof","bop"}, nameZH="战歌峡谷魔纹布绷带", nameEN="Warsong Gulch Mageweave Bandage", noteZH="拾取绑定 / 需急救175 / 战场", noteEN="BoP / First Aid 175 / BG" },
    { id=19300, cat="drink", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"mana"}, nameZH="冬泉之水", nameEN="Bottled Winterspring Water", noteZH="回蓝饮料", noteEN="Drink" },
    { id=19306, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="脆青蛙肉", nameEN="Crunchy Frog", noteZH="食物补给", noteEN="Food" },
    { id=20064, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"bop"}, nameZH="阿拉希盆地标准军粮", nameEN="Arathi Basin Iron Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=20065, cat="bandage", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"heal","hp","prof","bop"}, nameZH="阿拉希盆地魔纹布绷带", nameEN="Arathi Basin Mageweave Bandage", noteZH="拾取绑定 / 需急救175 / 战场", noteEN="BoP / First Aid 175 / BG" },
    { id=20224, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"bop"}, nameZH="污染者标准军粮", nameEN="Defiler's Iron Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=20227, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"bop"}, nameZH="高地标准军粮", nameEN="Highlander's Iron Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=20232, cat="bandage", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"heal","hp","prof","bop"}, nameZH="污染者的魔纹布绷带", nameEN="Defiler's Mageweave Bandage", noteZH="拾取绑定 / 需急救175 / 战场", noteEN="BoP / First Aid 175 / BG" },
    { id=20237, cat="bandage", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"heal","hp","prof","bop"}, nameZH="高地魔纹布绷带", nameEN="Highlander's Mageweave Bandage", noteZH="拾取绑定 / 需急救175 / 战场", noteEN="BoP / First Aid 175 / BG" },
    { id=21030, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="达纳苏斯酸菜饼", nameEN="Darnassus Kimchi Pie", noteZH="食物补给", noteEN="Food" },
    { id=21552, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={}, nameZH="条纹黄尾鱼", nameEN="Striped Yellowtail", noteZH="食物补给", noteEN="Food" },
    { id=247242, cat="potion", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"forever","heal","mana","hp"}, nameZH="超强透明治疗药水", nameEN="Superior Discolored Healing Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=249869, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"forever","mana"}, nameZH="艳阳茶", nameEN="Sunny Tea", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=249875, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"forever"}, nameZH="辛辣冰沙", nameEN="Spicy Smoothie", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250065, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"forever"}, nameZH="美味雄鹿小汉堡", nameEN="Savory Stag Sliders", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250076, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"forever","phys"}, nameZH="迅猛龙肉卷", nameEN="Raptor Rouladen", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250935, cat="potion", reqLevel=35, ilvl=55, lvl=35, lvlTier="35-44", tags={"forever","caster","burst","mana"}, nameZH="强效法术爆破药水", nameEN="Greater Spellblasting Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250941, cat="potion", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"forever","phys","burst","mana"}, nameZH="强效狂乱药水", nameEN="Greater Frenzy Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250947, cat="potion", reqLevel=35, ilvl=25, lvl=35, lvlTier="35-44", tags={"forever","heal","burst","mana"}, nameZH="强效修补药水", nameEN="Greater Mender's Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250953, cat="potion", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", tags={"forever","mana"}, nameZH="龙火药水", nameEN="Dragonfire Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=272054, cat="food", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"forever","bop"}, nameZH="暗矛群岛标准军粮", nameEN="Darkspear Islands Iron Ration", noteZH="无限服 / 拾取绑定 / 战场", noteEN="Forever / BoP / BG" },
    { id=272057, cat="bandage", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"forever","heal","hp","prof","bop"}, nameZH="暗矛群岛魔纹布绷带", nameEN="Darkspear Islands Mageweave Bandage", noteZH="无限服 / 拾取绑定 / 需急救175 / 战场", noteEN="Forever / BoP / First Aid 175 / BG" },
    { id=274935, cat="potion", reqLevel=35, ilvl=45, lvl=35, lvlTier="35-44", bop=true, tags={"forever","bop"}, nameZH="泰莎的补药", nameEN="Tessa's Tonic", noteZH="无限服 / 拾取绑定", noteEN="Forever / BoP" },
    { id=4380, cat="bomb", reqLevel=0, ilvl=33, lvl=33, lvlTier="25-34", reqProf="engineering", reqSkill=140, tags={"phys","burst","prof"}, nameZH="重磅青铜炸弹", nameEN="Big Bronze Bomb", noteZH="需工程140", noteEN="Eng 140" },
    { id=4623, cat="potion", reqLevel=33, ilvl=43, lvl=33, lvlTier="25-34", tags={"tank","mana"}, nameZH="次级石盾药水", nameEN="Lesser Stoneshield Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=216619, cat="food", reqLevel=0, ilvl=33, lvl=33, lvlTier="25-34", bop=true, tags={"forever","bop"}, nameZH="混调干果", nameEN="Student Fodder", noteZH="无限服 / 拾取绑定", noteEN="Forever / BoP" },
    { id=9030, cat="potion", reqLevel=32, ilvl=42, lvl=32, lvlTier="25-34", tags={"util"}, nameZH="滋补药剂", nameEN="Restorative Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=9036, cat="resist", reqLevel=32, ilvl=42, lvl=32, lvlTier="25-34", tags={"mana","resist"}, nameZH="抗魔药水", nameEN="Magic Resistance Potion", noteZH="抗性防护药水", noteEN="Resist potion" },
    { id=10918, cat="weapon", reqLevel=32, ilvl=32, lvl=32, lvlTier="25-34", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="致伤毒药", nameEN="Wound Poison", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=6149, cat="potion", reqLevel=31, ilvl=41, lvl=31, lvlTier="25-34", tags={"mana"}, nameZH="强效法力药水", nameEN="Greater Mana Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=8956, cat="weapon", reqLevel=31, ilvl=41, lvl=31, lvlTier="25-34", tags={}, nameZH="献祭之油", nameEN="Oil of Immolation", noteZH="武器强化", noteEN="Weapon buff" },
    { id=18588, cat="bomb", reqLevel=30, ilvl=40, lvl=30, lvlTier="25-34", tags={"raid","phys","burst"}, nameZH="简易投掷炸弹 II", nameEN="EZ-Thro Dynamite II", noteZH="爆炸物(共CD)", noteEN="Explosive" },
    { id=20746, cat="weapon", reqLevel=30, ilvl=40, lvl=30, lvlTier="25-34", tags={"raid","caster"}, nameZH="次级巫师之油", nameEN="Lesser Wizard Oil", noteZH="武器强化", noteEN="Weapon buff" },
    { id=2892, cat="weapon", reqLevel=30, ilvl=30, lvl=30, lvlTier="25-34", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="致命毒药", nameEN="Deadly Poison", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=3829, cat="weapon", reqLevel=30, ilvl=40, lvl=30, lvlTier="25-34", tags={"caster"}, nameZH="冰霜之油", nameEN="Frost Oil", noteZH="武器强化", noteEN="Weapon buff" },
    { id=4378, cat="bomb", reqLevel=0, ilvl=30, lvl=30, lvlTier="25-34", reqProf="engineering", reqSkill=125, tags={"burst","prof"}, nameZH="烈性炸药", nameEN="Heavy Dynamite", noteZH="需工程125", noteEN="Eng 125" },
    { id=4384, cat="bomb", reqLevel=0, ilvl=30, lvl=30, lvlTier="25-34", reqProf="engineering", reqSkill=150, tags={"burst","prof"}, nameZH="自爆绵羊", nameEN="Explosive Sheep", noteZH="需工程150", noteEN="Eng 150" },
    { id=4421, cat="scroll", reqLevel=30, ilvl=40, lvl=30, lvlTier="25-34", tags={"resist","util"}, nameZH="保护卷轴 III", nameEN="Scroll of Protection III", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=4424, cat="scroll", reqLevel=30, ilvl=40, lvl=30, lvlTier="25-34", tags={"heal","util"}, nameZH="精神卷轴 III", nameEN="Scroll of Spirit III", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=8069, cat="ammo", reqLevel=30, ilvl=35, lvl=30, lvlTier="25-34", reqClass="HUNTER", ammoType="bullet", tags={"phys","class"}, nameZH="精制实心弹丸", nameEN="Crafted Solid Shot", noteZH="枪械弹药", noteEN="Gun ammo" },
    { id=10592, cat="elixir", reqLevel=30, ilvl=40, lvl=30, lvlTier="25-34", tags={"hp","util"}, nameZH="猫眼饮剂", nameEN="Catseye Draught", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=21217, cat="food", reqLevel=30, ilvl=55, lvl=30, lvlTier="25-34", tags={"heal"}, nameZH="美味鼠尾鱼", nameEN="Sagefish Delight", noteZH="食物补给", noteEN="Food" },
    { id=250950, cat="potion", reqLevel=30, ilvl=55, lvl=30, lvlTier="25-34", tags={"forever","mana"}, nameZH="毒血药水", nameEN="Potion of Venomous Blood", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=3828, cat="elixir", reqLevel=29, ilvl=39, lvl=29, lvlTier="25-34", tags={"hp","util"}, nameZH="侦测次级隐形饮剂", nameEN="Draught of Detect Lesser Invisibility", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=4374, cat="bomb", reqLevel=0, ilvl=29, lvl=29, lvlTier="25-34", reqProf="engineering", reqSkill=120, tags={"phys","burst","prof"}, nameZH="小型青铜炸弹", nameEN="Small Bronze Bomb", noteZH="需工程120", noteEN="Eng 120" },
    { id=8951, cat="elixir", reqLevel=29, ilvl=39, lvl=29, lvlTier="25-34", tags={"tank"}, nameZH="防御药剂", nameEN="Elixir of Defense", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=17708, cat="elixir", reqLevel=28, ilvl=38, lvl=28, lvlTier="25-34", tags={"raid","caster"}, nameZH="冰霜之力药剂", nameEN="Elixir of Frost Power", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=6050, cat="resist", reqLevel=28, ilvl=38, lvl=28, lvlTier="25-34", tags={"caster","mana","resist"}, nameZH="冰霜防护药水", nameEN="Frost Protection Potion", noteZH="抗性防护药水", noteEN="Resist potion" },
    { id=6052, cat="resist", reqLevel=28, ilvl=38, lvl=28, lvlTier="25-34", tags={"caster","mana","resist"}, nameZH="自然防护药水", nameEN="Nature Protection Potion", noteZH="抗性防护药水", noteEN="Resist potion" },
    { id=6949, cat="weapon", reqLevel=28, ilvl=28, lvl=28, lvlTier="25-34", bop=true, reqClass="ROGUE", tags={"phys","class","bop"}, nameZH="速效毒药 II", nameEN="Instant Poison II", noteZH="拾取绑定 / 盗贼专用", noteEN="BoP / Rogue only" },
    { id=4852, cat="bomb", reqLevel=27, ilvl=37, lvl=27, lvlTier="25-34", tags={"burst"}, nameZH="闪光雷", nameEN="Flash Bomb", noteZH="爆炸物(共CD)", noteEN="Explosive" },
    { id=8949, cat="elixir", reqLevel=27, ilvl=37, lvl=27, lvlTier="25-34", tags={"phys"}, nameZH="敏捷药剂", nameEN="Elixir of Agility", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=3826, cat="elixir", reqLevel=26, ilvl=36, lvl=26, lvlTier="25-34", tags={"hp"}, nameZH="巨魔之血药剂", nameEN="Troll's Blood Elixir", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=4370, cat="bomb", reqLevel=0, ilvl=26, lvl=26, lvlTier="25-34", reqProf="engineering", reqSkill=105, tags={"phys","burst","prof"}, nameZH="大型铜壳炸弹", nameEN="Large Copper Bomb", noteZH="需工程105", noteEN="Eng 105" },
    { id=6453, cat="weapon", reqLevel=0, ilvl=26, lvl=26, lvlTier="25-34", reqClass="ROGUE", tags={"phys","util","class"}, nameZH="强力抗毒药剂", nameEN="Strong Anti-Venom", noteZH="盗贼专用", noteEN="Rogue only" },
    { id=274971, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"raid","forever","caster","mana"}, nameZH="咸水海鲜炖肉", nameEN="Briny Seafood Stew", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=1477, cat="scroll", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"phys","util"}, nameZH="敏捷卷轴 II", nameEN="Scroll of Agility II", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=1707, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="暴风城奶酪", nameEN="Stormwind Brie", noteZH="食物补给", noteEN="Food" },
    { id=1708, cat="drink", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"mana"}, nameZH="蜂蜜饮料", nameEN="Sweet Nectar", noteZH="回蓝饮料", noteEN="Drink" },
    { id=2289, cat="scroll", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"phys","util"}, nameZH="力量卷轴 II", nameEN="Scroll of Strength II", noteZH="属性增益卷轴", noteEN="Stat scroll" },
    { id=3030, cat="ammo", reqLevel=25, ilvl=30, lvl=25, lvlTier="25-34", reqClass="HUNTER", ammoType="arrow", tags={"phys","class"}, nameZH="锐锋箭", nameEN="Razor Arrow", noteZH="弓/弩箭矢", noteEN="Bow/Xbow arrows" },
    { id=3033, cat="ammo", reqLevel=25, ilvl=30, lvl=25, lvlTier="25-34", reqClass="HUNTER", ammoType="bullet", tags={"phys","class"}, nameZH="实心子弹", nameEN="Solid Shot", noteZH="枪械弹药", noteEN="Gun ammo" },
    { id=3728, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"mana"}, nameZH="香烤狮肉", nameEN="Tasty Lion Steak", noteZH="食物补给", noteEN="Food" },
    { id=3771, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="野猪火腿", nameEN="Wild Hog Shank", noteZH="食物补给", noteEN="Food" },
    { id=3825, cat="elixir", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"tank"}, nameZH="次级坚韧药剂", nameEN="Elixir of Lesser Fortitude", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=4457, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="烧烤秃鹰翅膀", nameEN="Barbecued Buzzard Wing", noteZH="食物补给", noteEN="Food" },
    { id=4539, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="金皮苹果", nameEN="Goldenbark Apple", noteZH="食物补给", noteEN="Food" },
    { id=4544, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="莫高雷香料面包", nameEN="Mulgore Spice Bread", noteZH="食物补给", noteEN="Food" },
    { id=4594, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="石鳞鳕鱼", nameEN="Rockscale Cod", noteZH="食物补给", noteEN="Food" },
    { id=4600, cat="drink", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"mana"}, nameZH="樱桃酒", nameEN="Cherry Grog", noteZH="回蓝饮料", noteEN="Drink" },
    { id=4607, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="美味的洞穴菇", nameEN="Delicious Cave Mold", noteZH="食物补给", noteEN="Food" },
    { id=4791, cat="drink", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"mana"}, nameZH="魔法水", nameEN="Enchanted Water", noteZH="回蓝饮料", noteEN="Drink" },
    { id=5633, cat="potion", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", reqClass="WARRIOR", tags={"phys","burst","mana","class"}, nameZH="暴怒药水", nameEN="Great Rage Potion", noteZH="战士专用", noteEN="Warrior only" },
    { id=6038, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="烧烤巨蚌", nameEN="Giant Clam Scorcho", noteZH="食物补给", noteEN="Food" },
    { id=7964, cat="weapon", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"phys"}, nameZH="坚固的磨刀石", nameEN="Solid Sharpening Stone", noteZH="武器强化", noteEN="Weapon buff" },
    { id=7965, cat="weapon", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"phys"}, nameZH="坚固的平衡石", nameEN="Solid Weightstone", noteZH="武器强化", noteEN="Weapon buff" },
    { id=8364, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="秘银冠鳟", nameEN="Mithril Head Trout", noteZH="食物补给", noteEN="Food" },
    { id=10841, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"mana"}, nameZH="金棘茶", nameEN="Goldthorn Tea", noteZH="食物补给", noteEN="Food" },
    { id=12215, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="科多肉杂烩", nameEN="Heavy Kodo Stew", noteZH="食物补给", noteEN="Food" },
    { id=12216, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="辣椒蟹肉", nameEN="Spiced Chili Crab", noteZH="食物补给", noteEN="Food" },
    { id=12217, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="龙息红椒", nameEN="Dragonbreath Chili", noteZH="食物补给", noteEN="Food" },
    { id=13546, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="血肚鱼", nameEN="Bloodbelly Fish", noteZH="食物补给", noteEN="Food" },
    { id=13851, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="热狼排", nameEN="Hot Wolf Ribs", noteZH="食物补给", noteEN="Food" },
    { id=16169, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="粗米糕", nameEN="Wild Ricecake", noteZH="食物补给", noteEN="Food" },
    { id=17407, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="格拉库的自制肉饼", nameEN="Graccu's Homemade Meat Pie", noteZH="食物补给", noteEN="Food" },
    { id=19062, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", bop=true, tags={"bop"}, nameZH="战歌峡谷野战军粮", nameEN="Warsong Gulch Field Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=19068, cat="bandage", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", bop=true, tags={"heal","hp","prof","bop"}, nameZH="战歌峡谷丝质绷带", nameEN="Warsong Gulch Silk Bandage", noteZH="拾取绑定 / 需急救125 / 战场", noteEN="BoP / First Aid 125 / BG" },
    { id=19224, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="红色鸡翅", nameEN="Red Hot Wings", noteZH="食物补给", noteEN="Food" },
    { id=20063, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", bop=true, tags={"bop"}, nameZH="阿拉希盆地野战军粮", nameEN="Arathi Basin Field Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=20067, cat="bandage", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", bop=true, tags={"heal","hp","prof","bop"}, nameZH="阿拉希盆地丝质绷带", nameEN="Arathi Basin Silk Bandage", noteZH="拾取绑定 / 需急救125 / 战场", noteEN="BoP / First Aid 125 / BG" },
    { id=20074, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={}, nameZH="鳄鱼炖肉", nameEN="Heavy Crocolisk Stew", noteZH="食物补给", noteEN="Food" },
    { id=20223, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", bop=true, tags={"bop"}, nameZH="污染者野战军粮", nameEN="Defiler's Field Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=20226, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", bop=true, tags={"bop"}, nameZH="高地野战军粮", nameEN="Highlander's Field Ration", noteZH="拾取绑定 / 食物补给 / 战场", noteEN="BoP / Food / BG" },
    { id=20235, cat="bandage", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", bop=true, tags={"heal","hp","prof","bop"}, nameZH="污染者的丝质绷带", nameEN="Defiler's Silk Bandage", noteZH="拾取绑定 / 需急救125 / 战场", noteEN="BoP / First Aid 125 / BG" },
    { id=20244, cat="bandage", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", bop=true, tags={"heal","hp","prof","bop"}, nameZH="高地丝质绷带", nameEN="Highlander's Silk Bandage", noteZH="拾取绑定 / 需急救125 / 战场", noteEN="BoP / First Aid 125 / BG" },
    { id=249868, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"forever","mana"}, nameZH="急救茶", nameEN="Triage Tea", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=249874, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"forever"}, nameZH="钙化冰沙", nameEN="Calcified Smoothie", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250073, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"forever","phys"}, nameZH="狂暴迅猛龙肋排", nameEN="Raging Raptor Ribs", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250074, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"forever"}, nameZH="熊胸肉", nameEN="Bear Brisket", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250078, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", tags={"forever"}, nameZH="巨型炒蛋", nameEN="Giant Scrambled Eggs", noteZH="无限服 / 食物补给", noteEN="Forever / Food" },
    { id=250331, cat="elixir", reqLevel=25, ilvl=25, lvl=25, lvlTier="25-34", tags={"forever","heal"}, nameZH="次级牧师药剂", nameEN="Lesser Cleric's Elixir", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250340, cat="elixir", reqLevel=25, ilvl=25, lvl=25, lvlTier="25-34", tags={"forever","caster","mana"}, nameZH="次级魔血药剂", nameEN="Lesser Mageblood Elixir", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250342, cat="elixir", reqLevel=25, ilvl=25, lvl=25, lvlTier="25-34", tags={"forever","caster"}, nameZH="次级奥法药剂", nameEN="Lesser Arcane Elixir", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250345, cat="elixir", reqLevel=25, ilvl=25, lvl=25, lvlTier="25-34", tags={"forever","heal"}, nameZH="次级精神药剂", nameEN="Elixir of Lesser Spirit", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250353, cat="elixir", reqLevel=25, ilvl=25, lvl=25, lvlTier="25-34", tags={"forever","caster"}, nameZH="次级智力药剂", nameEN="Elixir of Lesser Intellect", noteZH="无限服 / 药剂(1h)", noteEN="Forever / Elixir (1h)" },
    { id=250934, cat="potion", reqLevel=25, ilvl=5, lvl=25, lvlTier="25-34", tags={"forever","caster","burst","mana"}, nameZH="法术爆破药水", nameEN="Spellblasting Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250940, cat="potion", reqLevel=25, ilvl=55, lvl=25, lvlTier="25-34", tags={"forever","phys","burst","mana"}, nameZH="狂乱药水", nameEN="Frenzy Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=250946, cat="potion", reqLevel=25, ilvl=5, lvl=25, lvlTier="25-34", tags={"forever","heal","burst","mana"}, nameZH="修补药水", nameEN="Mender's Potion", noteZH="无限服 / 战斗/恢复药水", noteEN="Forever / Potion" },
    { id=272053, cat="food", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", bop=true, tags={"forever","bop"}, nameZH="暗矛群岛野战军粮", nameEN="Darkspear Islands Field Ration", noteZH="无限服 / 拾取绑定 / 战场", noteEN="Forever / BoP / BG" },
    { id=272056, cat="bandage", reqLevel=25, ilvl=35, lvl=25, lvlTier="25-34", bop=true, tags={"forever","heal","hp","prof","bop"}, nameZH="暗矛群岛丝质绷带", nameEN="Darkspear Islands Silk Bandage", noteZH="无限服 / 拾取绑定 / 需急救125 / 战场", noteEN="Forever / BoP / First Aid 125 / BG" },
    { id=5634, cat="potion", reqLevel=20, ilvl=30, lvl=20, lvlTier="25-34", tags={"raid","util"}, nameZH="自由行动药剂", nameEN="Free Action Potion", noteZH="战斗/恢复药水", noteEN="Potion" },
    { id=20745, cat="weapon", reqLevel=20, ilvl=30, lvl=20, lvlTier="25-34", tags={"raid","heal","mana"}, nameZH="初级法力之油", nameEN="Minor Mana Oil", noteZH="武器强化", noteEN="Weapon buff" },
    { id=6373, cat="elixir", reqLevel=18, ilvl=28, lvl=18, lvlTier="25-34", tags={"raid","caster"}, nameZH="火力药剂", nameEN="Elixir of Firepower", noteZH="药剂(1h)", noteEN="Elixir (1h)" },
    { id=7676, cat="potion", reqLevel=5, ilvl=15, lvl=5, lvlTier="25-34", reqClass="ROGUE", tags={"raid","mana","class"}, nameZH="菊花茶", nameEN="Thistle Tea", noteZH="盗贼专用", noteEN="Rogue only" },
    { id=20744, cat="weapon", reqLevel=5, ilvl=15, lvl=5, lvlTier="25-34", tags={"raid","caster"}, nameZH="初级巫师之油", nameEN="Minor Wizard Oil", noteZH="武器强化", noteEN="Weapon buff" },
    { id=260814, cat="bomb", reqLevel=1, ilvl=50, lvl=1, lvlTier="25-34", tags={"raid","forever","burst"}, nameZH="安全型号灵巧炸药", nameEN="Safe-Model Sapper Charge", noteZH="无限服 / 爆炸物(共CD)", noteEN="Forever / Explosive" },
    { id=260816, cat="bomb", reqLevel=1, ilvl=57, lvl=1, lvlTier="25-34", tags={"raid","forever","phys","burst"}, nameZH="简易投掷瑟银手榴弹", nameEN="EZ-Thro Thorium Grenade", noteZH="无限服 / 爆炸物(共CD)", noteEN="Forever / Explosive" },
}

-- Merge catalog metadata into Consumables.ITEMS without overwriting existing curated fields
for i = 1, #CATALOG_ENTRIES do
    local e = CATALOG_ENTRIES[i]
    local cur = ITEMS[e.id]
    if cur then
        cur.reqLevel = e.reqLevel
        cur.ilvl = e.ilvl
        cur.lvl = e.lvl
        cur.lvlTier = e.lvlTier
        cur.bop = e.bop and true or false
        cur.tags = e.tags
    else
        ITEMS[e.id] = e
    end
end

local CATALOG_INDEX = { all = {}, byCat = {}, byTier = {}, byTag = {}, haystack = {}, counts = { total = 0, tradable = 0, bop = 0, byCat = {}, byTier = {}, byTag = {} } }
Consumables.CATALOG_INDEX = CATALOG_INDEX

local function HasTag(meta, tagKey)
    local tags = meta.tags
    if not tags then return false end
    for i = 1, #tags do
        if tags[i] == tagKey then return true end
    end
    return false
end
Consumables.ItemHasTag = HasTag

function Consumables.RebuildCatalogIndex()
    local catIdx = {}
    local order = Consumables.CATEGORY_ORDER or {}
    for i = 1, #order do catIdx[order[i]] = i end

    local all = {}
    local byCat, byTier, byTag, haystack = {}, {}, {}, {}
    local counts = { total = 0, tradable = 0, bop = 0, byCat = {}, byTier = {}, byTag = {} }

    for _, meta in pairs(ITEMS) do
        if not meta.unreleased and meta.cat ~= "armor" and meta.cat ~= "other" then
            all[#all + 1] = meta
        end
    end

    table.sort(all, function(a, b)
        local la, lb = a.lvl or 0, b.lvl or 0
        if la ~= lb then return la > lb end
        local ra = HasTag(a, "raid") and 1 or 0
        local rb = HasTag(b, "raid") and 1 or 0
        if ra ~= rb then return ra > rb end
        local ca = catIdx[a.cat] or 99
        local cb = catIdx[b.cat] or 99
        if ca ~= cb then return ca < cb end
        return a.id < b.id
    end)

    for i = 1, #all do
        local meta = all[i]
        local cat = meta.cat or "other"
        local tier = meta.lvlTier or "25-34"
        counts.total = counts.total + 1
        if meta.bop then counts.bop = counts.bop + 1 else counts.tradable = counts.tradable + 1 end

        local cList = byCat[cat]
        if not cList then cList = {}; byCat[cat] = cList end
        cList[#cList + 1] = meta
        counts.byCat[cat] = #cList

        local tList = byTier[tier]
        if not tList then tList = {}; byTier[tier] = tList end
        tList[#tList + 1] = meta
        counts.byTier[tier] = #tList

        local parts = {
            tostring(meta.id),
            meta.nameZH or "",
            meta.nameEN or "",
            meta.noteZH or "",
            meta.noteEN or "",
            Consumables.GetCategoryLabel(cat),
            "lv" .. tostring(meta.lvl or 0),
        }
        if meta.tags then
            for j = 1, #meta.tags do
                local tk = meta.tags[j]
                local tagList = byTag[tk]
                if not tagList then tagList = {}; byTag[tk] = tagList end
                tagList[#tagList + 1] = meta
                counts.byTag[tk] = #tagList
                local ti = TAG_MAP[tk]
                if ti then
                    parts[#parts + 1] = ti.zh
                    parts[#parts + 1] = ti.shortZH
                    parts[#parts + 1] = ti.en
                end
            end
        end
        haystack[meta.id] = table.concat(parts, " "):lower()
    end

    CATALOG_INDEX.all = all
    CATALOG_INDEX.byCat = byCat
    CATALOG_INDEX.byTier = byTier
    CATALOG_INDEX.byTag = byTag
    CATALOG_INDEX.haystack = haystack
    CATALOG_INDEX.counts = counts
    return counts
end

function Consumables.GetCatalogStats()
    return CATALOG_INDEX.counts
end

function Consumables.GetCatalogList(filterCat, searchText, opts)
    opts = opts or {}
    local cat = (filterCat and filterCat ~= "" and filterCat ~= "all") and filterCat or nil
    local tier = (opts.lvlTier and opts.lvlTier ~= "" and opts.lvlTier ~= "all") and opts.lvlTier or nil
    local tag = (opts.tag and opts.tag ~= "" and opts.tag ~= "all") and opts.tag or nil
    local hideBoP = opts.hideBoP and true or false

    -- Pick smallest pre-indexed bucket first
    local src = CATALOG_INDEX.all
    if tag then
        local b = CATALOG_INDEX.byTag[tag]
        if b and #b < #src then src = b end
    end
    if cat then
        local b = CATALOG_INDEX.byCat[cat]
        if b and #b < #src then src = b end
    end
    if tier then
        local b = CATALOG_INDEX.byTier[tier]
        if b and #b < #src then src = b end
    end

    local tokens = {}
    local q = (searchText or ""):lower():match("^%s*(.-)%s*$")
    if q and q ~= "" then
        for tok in q:gmatch("%S+") do
            tokens[#tokens + 1] = tok
        end
    end

    local out = {}
    local haystack = CATALOG_INDEX.haystack
    for i = 1, #src do
        local meta = src[i]
        local ok = true
        if cat and meta.cat ~= cat then ok = false end
        if ok and tier and meta.lvlTier ~= tier then ok = false end
        if ok and tag and not HasTag(meta, tag) then ok = false end
        if ok and hideBoP and meta.bop then ok = false end
        if ok and #tokens > 0 then
            local hay = haystack[meta.id] or ""
            local liveName = Consumables.GetItemName(meta.id):lower()
            for j = 1, #tokens do
                local tk = tokens[j]
                if not hay:find(tk, 1, true) and not liveName:find(tk, 1, true) then
                    ok = false
                    break
                end
            end
        end
        if ok then
            out[#out + 1] = meta
        end
    end
    return out
end

Consumables.RebuildCatalogIndex()
