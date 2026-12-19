local _, FRT = ...

local DefaultTemplates = {}
FRT.DefaultTemplates = DefaultTemplates

local function S(specKey) return { kind = "spec", value = specKey } end
local function C(classToken) return { kind = "class", value = classToken } end
local function R(roleKey) return { kind = "role", value = roleKey } end

local function G(titleZH, titleEN, s1, s2, s3, s4, s5)
    return {
        titleZH = titleZH,
        titleEN = titleEN,
        title = titleZH,
        slots = { s1, s2, s3, s4, s5 },
    }
end

-- Verified WoW Forever Raid & Boss Templates
-- Boss names & mechanics sourced directly from installed DBM-Raids-Forever & BigWigs_Forever
local TEMPLATES = {
    -- =========================================================================
    -- The Barrow Deeps (10-man, Map 3052) - 6 Templates
    -- =========================================================================
    {
        id = "tpl_bd_general_prog",
        raidKey = "barrow_deeps",
        size = 10,
        isBuiltin = true,
        nameZH = "深穴 - 通用开荒 (2T 3N 5DPS)",
        nameEN = "Barrow Deeps - General Prog (2T 3H 5DPS)",
        tagZH = "深穴 10人",
        tagEN = "Barrow Deeps 10m",
        mechHintZH = "推荐配置: 1队防骑虔诚+熊T | 2队奶萨回蓝+三治疗高容错",
        mechHintEN = "Tip: G1 Prot Pal Devotion + Bear | G2 Resto Shaman Mana Spring + 3 Healers",
        descZH = "适合深穴开荒与不熟练团队，保留双T、三治疗与全核心增益覆盖。",
        descEN = "Balanced progression setup with 2 tanks, 3 healers, and core raid buff coverage.",
        groups = {
            G("1队 - 坦克近战", "G1 - Tank & Melee", S("PALADIN_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE"), R("MELEE")),
            G("2队 - 治疗法系回蓝", "G2 - Healers & Casters", S("SHAMAN_REST"), S("PRIEST_HOLY"), S("DRUID_REST"), C("WARLOCK"), C("HUNTER")),
        },
    },
    {
        id = "tpl_bd_general_farm",
        raidKey = "barrow_deeps",
        size = 10,
        isBuiltin = true,
        nameZH = "深穴 - 通用速推 (2T 2N 6DPS)",
        nameEN = "Barrow Deeps - Speed Farm (2T 2H 6DPS)",
        tagZH = "深穴 10人",
        tagEN = "Barrow Deeps 10m",
        mechHintZH = "推荐配置: 2奶压榨输出，兼顾祝福/图腾/元素诅咒/破甲",
        mechHintEN = "Tip: 2 healers for faster clears; full blessings, totems, CoE, armor shred",
        descZH = "适合装备成型的深穴伐木团，6输出快速清通前五及后三首领。",
        descEN = "Standard farm composition with 6 DPS for fast Barrow Deeps clears.",
        groups = {
            G("1队 - 坦克近战", "G1 - Tank & Melee", S("PALADIN_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE"), C("HUNTER")),
            G("2队 - 治疗法系回蓝", "G2 - Healers & Casters", S("SHAMAN_REST"), S("PRIEST_HOLY"), C("WARLOCK"), C("MAGE"), R("RANGED")),
        },
    },
    {
        id = "tpl_bd_well",
        raidKey = "barrow_deeps",
        size = 10,
        isBuiltin = true,
        nameZH = "深穴 - 悲伤之井 (4分钟DPS压榨)",
        nameEN = "Barrow Deeps - Well of Sorrow (4m DPS Check)",
        tagZH = "深穴 Boss",
        tagEN = "Barrow Deeps Boss",
        mechHintZH = "机制要点: 4分钟硬狂暴 + 压倒性能量消层 + 召唤眼泪转火",
        mechHintEN = "Mech: Tight 4-min berserk, Power Overwhelming clear, Summon Tears cleave",
        descZH = "采用2T 2N 6高爆发DPS阵容，强化单体压榨与小怪转火速度。",
        descEN = "2T 2H 6 burst DPS setup tuned for the strict 4-minute enrage timer.",
        groups = {
            G("1队 - 坦克物理爆发", "G1 - Tank & Phys Burst", S("PALADIN_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE"), S("HUNTER_MM")),
            G("2队 - 法系爆发回蓝", "G2 - Caster & Mana", S("SHAMAN_REST"), S("PRIEST_HOLY"), C("WARLOCK"), C("MAGE"), R("DPS")),
        },
    },
    {
        id = "tpl_bd_khalith",
        raidKey = "barrow_deeps",
        size = 10,
        isBuiltin = true,
        nameZH = "深穴 - 恐网者卡利斯 (双Boss清毒)",
        nameEN = "Barrow Deeps - Khalith (Dual Boss & Poison)",
        tagZH = "深穴 Boss",
        tagEN = "Barrow Deeps Boss",
        mechHintZH = "机制要点: 双王同血量顺劈 + 毁灭枯萎剧毒驱散",
        mechHintEN = "Mech: Dual boss cleave (Khalith & Arrax) + Ruinous Blight poison dispel",
        descZH = "配置奶萨、奶德与防骑多重解毒，搭配双目标顺劈职业同步压血。",
        descEN = "Heavy poison cleanse coverage (Resto Shaman/Druid/Prot Pal) plus cleave DPS.",
        groups = {
            G("1队 - 双T顺劈", "G1 - Dual Tank & Cleave", S("PALADIN_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE"), C("WARLOCK")),
            G("2队 - 清毒治疗远程", "G2 - Cleanse & Ranged", S("SHAMAN_REST"), S("DRUID_REST"), C("MAGE"), C("HUNTER"), R("DPS")),
        },
    },
    {
        id = "tpl_bd_ravus",
        raidKey = "barrow_deeps",
        size = 10,
        isBuiltin = true,
        nameZH = "深穴 - 双子恋人 拉乌斯与达丽莎",
        nameEN = "Barrow Deeps - Ravus and Darlissa",
        tagZH = "深穴 Boss",
        tagEN = "Barrow Deeps Boss",
        mechHintZH = "机制要点: 双T拉开 + 炸弹点名分散 + 原始吸引拉人",
        mechHintEN = "Mech: Separate 2 tanks, Out With a Bang bombs, Primal Attraction pull-in",
        descZH = "强化远程输出减少炸弹跑位干扰，3治疗保证点名与拉人阶段血线安全。",
        descEN = "Ranged-heavy 2T 3H layout to minimize bomb overlap and stabilize raid HP.",
        groups = {
            G("1队 - 双T机动", "G1 - Dual Tanks", S("WARRIOR_PROT"), S("PALADIN_PROT"), C("ROGUE"), C("HUNTER"), S("PRIEST_SHADOW")),
            G("2队 - 远程治疗组", "G2 - Healers & Ranged", S("SHAMAN_REST"), S("PRIEST_HOLY"), S("DRUID_REST"), C("WARLOCK"), C("MAGE")),
        },
    },
    {
        id = "tpl_bd_sonya_umbrinoth",
        raidKey = "barrow_deeps",
        size = 10,
        isBuiltin = true,
        nameZH = "深穴 - 尾王 索尼娅 / 暗影之王 (高压)",
        nameEN = "Barrow Deeps - Sonya / Umbrinoth (3H Heavy)",
        tagZH = "深穴 Boss",
        tagEN = "Barrow Deeps Boss",
        mechHintZH = "机制要点: 坦克击飞换T / 分摊斩击 | 1队带术士小鬼血之契印",
        mechHintEN = "Mech: Tank knockback / soak | Warlock Blood Pact in Tank group + 3 Healers",
        descZH = "针对后区尾王高压暗影伤害，1队配置术士提供血契耐力并安排三治疗稳血。",
        descEN = "High-survivability 2T 3H layout with Warlock Blood Pact in the tank group.",
        groups = {
            G("1队 - 血契主坦组", "G1 - Tank & Blood Pact", S("WARRIOR_PROT"), S("PALADIN_PROT"), C("WARLOCK"), S("WARRIOR_FURY"), C("ROGUE")),
            G("2队 - 三治疗远程", "G2 - Healers & Ranged", S("SHAMAN_REST"), S("PRIEST_HOLY"), S("DRUID_REST"), C("MAGE"), C("HUNTER")),
        },
    },

    -- =========================================================================
    -- Hyjal Summit (20-man, Map 2981) - 1 General + All 13 Bosses (3337..3349)
    -- =========================================================================
    {
        id = "tpl_hyjal_general",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海加尔峰 - 通用全Buff标准团 (2T 4N 14DPS)",
        nameEN = "Hyjal Summit - General All-Buffs (2T 4H 14DPS)",
        tagZH = "海山 20人",
        tagEN = "Hyjal 20m",
        mechHintZH = "推荐配置: 1队血契虔诚 | 3/4队双奶萨法力之泉覆盖法系与治疗",
        mechHintEN = "Tip: G1 Blood Pact + Devotion | G3/G4 Resto Shamans for Mana Spring",
        descZH = "适用于海山全程通刷与常规开荒，完整覆盖无限服全团增益与小队回蓝。",
        descEN = "Default 20-man Hyjal composition covering all Forever raid buffs and party mana.",
        groups = {
            G("1队 - 坦克血契组", "G1 - Tank & Blood Pact", S("PALADIN_PROT"), S("DRUID_BEAR"), C("WARLOCK"), S("WARRIOR_FURY"), C("ROGUE")),
            G("2队 - 近战物理组", "G2 - Melee & Hunter", S("PALADIN_RET"), S("SHAMAN_ENH"), C("ROGUE"), R("MELEE"), S("HUNTER_MM")),
            G("3队 - 法系回蓝组", "G3 - Casters & Mana", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("WARLOCK"), C("MAGE"), S("PRIEST_SHADOW")),
            G("4队 - 治疗回蓝组", "G4 - Healers & Mana", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), C("HUNTER")),
        },
    },
    {
        id = "tpl_hyjal_01_bandalar",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #1 - 班达拉尔 (驱魔+A小树人)",
        nameEN = "Hyjal #1 - Bandalar, Summit Guardian",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 纠缠根须魔法驱散 + 自然之力小怪AOE + 炸弹跑位",
        mechHintEN = "Mech: Magic dispel Entangling Roots + AoE Force of Nature adds + bombs",
        descZH = "强化牧骑魔法驱散与法术AOE能力，快速清理召唤小树人。",
        descEN = "2T 4H comp favoring magic dispels and strong AoE for summoned adds.",
        groups = {
            G("1队 - 坦克近战", "G1 - Tank & Melee", S("PALADIN_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE"), S("PALADIN_RET")),
            G("2队 - 近战物理", "G2 - Melee & Hunter", S("SHAMAN_ENH"), C("ROGUE"), R("MELEE"), S("HUNTER_MM"), C("HUNTER")),
            G("3队 - AOE法系组", "G3 - AoE Casters", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("MAGE"), C("WARLOCK")),
            G("4队 - 驱魔治疗组", "G4 - Dispel Healers", S("SHAMAN_REST"), S("PRIEST_HOLY"), S("PALADIN_HOLY"), S("DRUID_REST"), C("WARLOCK")),
        },
    },
    {
        id = "tpl_hyjal_02_gloomlurker",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #2 - 老暮暗潜伏者 (击飞换T+转火雾妖)",
        nameEN = "Hyjal #2 - Old Gloomlurker",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 哀嚎重击击飞换T + 速杀雾潜者小怪 + 打断驱散雾气",
        mechHintEN = "Mech: Tank knockback swap + fast switch on Foglurker add + interrupt/purge",
        descZH = "防战+熊T稳健换T，配置多名远程与萨满快速处理雾妖增益。",
        descEN = "2T swap comp with ranged burst and Shaman purge for the Foglurker add.",
        groups = {
            G("1队 - 换T近战组", "G1 - Tank Swap & Melee", S("WARRIOR_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE"), S("PALADIN_RET")),
            G("2队 - 物理打断组", "G2 - Phys & Kicks", S("SHAMAN_ENH"), C("ROGUE"), S("HUNTER_MM"), C("HUNTER"), R("MELEE")),
            G("3队 - 远程转火组", "G3 - Ranged Switch", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("WARLOCK"), S("PRIEST_SHADOW")),
            G("4队 - 治疗回蓝组", "G4 - Healers & Mana", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), C("WARLOCK")),
        },
    },
    {
        id = "tpl_hyjal_03_battalion",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #3 - 迷时军团 (3T+魔诅毒全驱)",
        nameEN = "Hyjal #3 - Time-Lost Battalion (3T)",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 3坦分接三王波次 + 魔法/诅咒/中毒全类型驱散",
        mechHintEN = "Mech: 3 Tanks for Vaelorian/Basaltus/Astraea + Magic/Curse/Poison dispels",
        descZH = "配备3名坦克应对多目标与小怪波次，法德牧骑萨完整覆盖三系驱散。",
        descEN = "3-tank setup covering all dispel types across multi-boss waves.",
        groups = {
            G("1队 - 三坦核心组", "G1 - 3 Tanks Core", S("PALADIN_PROT"), S("WARRIOR_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE")),
            G("2队 - 近战物理组", "G2 - Melee DPS", S("PALADIN_RET"), S("SHAMAN_ENH"), C("ROGUE"), S("HUNTER_MM"), R("MELEE")),
            G("3队 - 解诅咒法系", "G3 - Decurse Casters", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("WARLOCK"), S("PRIEST_SHADOW")),
            G("4队 - 全驱治疗组", "G4 - Dispel Healers", S("SHAMAN_REST"), S("PRIEST_HOLY"), S("PALADIN_HOLY"), S("DRUID_REST"), C("MAGE")),
        },
    },
    {
        id = "tpl_hyjal_04_sylvestris",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #4 - 希尔维斯翠丝与雷魂 (双Boss解诅)",
        nameEN = "Hyjal #4 - Sylvestris & Stormwraith",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 双王坦克重击/撕裂 + 毁灭诅咒驱散 + 弹射分散",
        mechHintEN = "Mech: Dual boss tank hits + Ruination curse dispel + Ricochet spread",
        descZH = "配置法师与德鲁伊保障诅咒秒驱，远程分散输出降低弹射连线伤害。",
        descEN = "2T 4H setup with curse dispel coverage and ranged-friendly spread.",
        groups = {
            G("1队 - 双T近战组", "G1 - Dual Tank & Melee", S("PALADIN_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE"), S("PALADIN_RET")),
            G("2队 - 物理远程组", "G2 - Phys & Hunters", S("SHAMAN_ENH"), S("HUNTER_MM"), C("HUNTER"), R("MELEE"), C("ROGUE")),
            G("3队 - 解诅法系组", "G3 - Decurse Casters", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("WARLOCK"), S("PRIEST_SHADOW")),
            G("4队 - 治疗回蓝组", "G4 - Healers & Mana", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), C("MAGE")),
        },
    },
    {
        id = "tpl_hyjal_05_eclipse",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #5 - 日蚀祭司·阿娜拉 (远程破盾分散)",
        nameEN = "Hyjal #5 - Priestess of the Eclipse",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 坦克月/影炸弹换位 + 星界壁垒破盾爆发 + 星落分散",
        mechHintEN = "Mech: Tank bomb swap + Astral Bulwark shield burn + Starfall spread",
        descZH = "偏向远程爆发职业，减少近战跑位损耗并确保护盾阶段快速击破。",
        descEN = "Ranged-heavy 2T 4H setup for smooth Starfall spread and fast shield burns.",
        groups = {
            G("1队 - 坦克血契组", "G1 - Tank & Blood Pact", S("PALADIN_PROT"), S("DRUID_BEAR"), C("WARLOCK"), S("WARRIOR_FURY"), C("ROGUE")),
            G("2队 - 远程物理组", "G2 - Hunters & Flex", S("HUNTER_MM"), C("HUNTER"), S("SHAMAN_ENH"), S("PALADIN_RET"), R("RANGED")),
            G("3队 - 法系破盾组", "G3 - Caster Burst", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("WARLOCK"), S("PRIEST_SHADOW")),
            G("4队 - 治疗远程组", "G4 - Healers & Ranged", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), C("MAGE")),
        },
    },
    {
        id = "tpl_hyjal_06_alaro",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #6 - 长者敏德雷尔 / 阿洛罗 (3T波次)",
        nameEN = "Hyjal #6 - The Restoration of Ala'ro (3T)",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 3坦分接哨兵与大怪波次 + 双女猎手射线处理",
        mechHintEN = "Mech: 3 Tanks for Sentinel/Big Add waves + 2 Huntresses beam control",
        descZH = "防骑群拉小怪，双副坦稳住女猎手与阶段转换，法系强化AOE效率。",
        descEN = "3-tank wave setup with Prot Paladin AoE tanking and strong caster cleave.",
        groups = {
            G("1队 - 三坦波次组", "G1 - 3 Tanks Waves", S("PALADIN_PROT"), S("WARRIOR_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE")),
            G("2队 - 近战猎人组", "G2 - Melee & Hunter", S("PALADIN_RET"), S("SHAMAN_ENH"), C("ROGUE"), S("HUNTER_MM"), R("MELEE")),
            G("3队 - AOE法系组", "G3 - AoE Casters", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("MAGE"), C("WARLOCK")),
            G("4队 - 治疗回蓝组", "G4 - Healers & Mana", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), C("WARLOCK")),
        },
    },
    {
        id = "tpl_hyjal_07_stillwind",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #7 - 追踪者静风 (双猎人宁神+狂暴)",
        nameEN = "Hyjal #7 - Tracker Stillwind (Tranq)",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 必带2名猎人轮换宁神射击 + 破甲换T + 紧狂暴DPS检定",
        mechHintEN = "Mech: 2 Hunters for Enrage Tranq rotation + Pierce Armor swap + DPS check",
        descZH = "固定预留2个猎人槽位保障激怒秒驱，搭配高输出近战与法系压狂暴线。",
        descEN = "Locks 2 Hunter slots for Enrage Tranq with high-output DPS for berserk.",
        groups = {
            G("1队 - 坦克近战", "G1 - Tank & Melee", S("WARRIOR_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE"), S("PALADIN_RET")),
            G("2队 - 宁神猎人组", "G2 - Tranq Hunters", S("HUNTER_MM"), C("HUNTER"), S("SHAMAN_ENH"), C("ROGUE"), R("DPS")),
            G("3队 - 法系爆发组", "G3 - Caster Burst", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("WARLOCK"), S("PRIEST_SHADOW")),
            G("4队 - 治疗回蓝组", "G4 - Healers & Mana", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), R("DPS")),
        },
    },
    {
        id = "tpl_hyjal_08_decay",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #8 - 腐朽古树 (5治疗高压驱病)",
        nameEN = "Hyjal #8 - Ancient of Decay (5H Disease)",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 5治疗覆盖霉菌病疾病驱散 + 腐化全团爆发抬血",
        mechHintEN = "Mech: 5 Healers for Mycosis disease dispels + Putrefaction raid damage",
        descZH = "牧骑萨齐备保证全团高频驱病，双奶萨治疗链稳定腐化AOE血线。",
        descEN = "5-healer setup prioritizing disease cleanse and heavy AoE healing.",
        groups = {
            G("1队 - 坦克近战", "G1 - Tank & Melee", S("PALADIN_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE"), S("PALADIN_RET")),
            G("2队 - 物理输出组", "G2 - Phys DPS", S("SHAMAN_ENH"), S("HUNTER_MM"), C("ROGUE"), R("MELEE"), R("DPS")),
            G("3队 - 驱病法系组", "G3 - Casters & Mana", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("WARLOCK"), C("MAGE"), S("PRIEST_SHADOW")),
            G("4队 - 驱病治疗组", "G4 - Cleanse Healers", S("SHAMAN_REST"), S("PRIEST_HOLY"), S("PRIEST_DISC"), S("PALADIN_HOLY"), C("HUNTER")),
        },
    },
    {
        id = "tpl_hyjal_09_gharalis",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #9 - 深渊者加拉里斯 (5治疗沸腾尖啸)",
        nameEN = "Hyjal #9 - Gharalis the Abyssal (5H AoE)",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 5治疗应对沸腾尖啸全团DoT + 腐液地面分散 + 坦克流血",
        mechHintEN = "Mech: 5 Healers for Boiling Scream raid DoT + Rotting Spit pool spread",
        descZH = "双奶萨+神牧+奶德+奶骑组合提供极强团刷与坦克流血续航。",
        descEN = "5-healer raid-sustain comp for heavy Boiling Scream AoE DoTs.",
        groups = {
            G("1队 - 坦克血契组", "G1 - Tank & Blood Pact", S("WARRIOR_PROT"), S("DRUID_BEAR"), C("WARLOCK"), S("WARRIOR_FURY"), C("ROGUE")),
            G("2队 - 物理远程组", "G2 - Phys & Hunters", S("PALADIN_RET"), S("SHAMAN_ENH"), S("HUNTER_MM"), C("HUNTER"), R("DPS")),
            G("3队 - 法系治疗A", "G3 - Casters & Shaman", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("WARLOCK"), S("PRIEST_SHADOW")),
            G("4队 - 团刷治疗B", "G4 - Raid Healers", S("SHAMAN_REST"), S("PRIEST_HOLY"), S("DRUID_REST"), S("PALADIN_HOLY"), R("RANGED")),
        },
    },
    {
        id = "tpl_hyjal_10_kathris",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #10 - 卡斯里斯 (打断+解诅+双战栗)",
        nameEN = "Hyjal #10 - Kathris the Haunted (Tremor/Kick)",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 坦克组与治疗组双战栗防恐 + 尖啸打断 + 折磨心智秒解诅",
        mechHintEN = "Mech: Tremor Shaman in Tank & Healer groups + Shriek kicks + Mind decurse",
        descZH = "专门在1队和4队各配1名奶萨插战栗图腾，防止恐惧与心控灭团。",
        descEN = "Dual Tremor Totem placement plus dedicated melee kicks and curse dispels.",
        groups = {
            G("1队 - 战栗坦克组", "G1 - Tank & Tremor", S("WARRIOR_PROT"), S("DRUID_BEAR"), S("SHAMAN_REST"), S("WARRIOR_FURY"), C("ROGUE")),
            G("2队 - 打断近战组", "G2 - Kick Squad", S("SHAMAN_ENH"), C("ROGUE"), S("PALADIN_RET"), S("HUNTER_MM"), R("MELEE")),
            G("3队 - 解诅法系组", "G3 - Decurse Casters", S("DRUID_BALANCE"), C("MAGE"), C("MAGE"), C("WARLOCK"), S("PRIEST_SHADOW")),
            G("4队 - 战栗治疗组", "G4 - Healers & Tremor", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), C("WARLOCK")),
        },
    },
    {
        id = "tpl_hyjal_11_council",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #11 - 荆棘议会 (3T+宁静打断组)",
        nameEN = "Hyjal #11 - Council of Thorns (3T & Kicks)",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 3坦分拉四议会与树人 + 盗贼/狂战/增强萨专门打断宁静",
        mechHintEN = "Mech: 3 Tanks for 4-boss council & Treants + dedicated Tranquility kickers",
        descZH = "高强度多目标议会战，预设3坦与打断小队确保宁静零漏断。",
        descEN = "3-tank council setup with a dedicated interrupt squad for Tranquility.",
        groups = {
            G("1队 - 三坦议会组", "G1 - 3 Tanks Council", S("PALADIN_PROT"), S("WARRIOR_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE")),
            G("2队 - 打断近战组", "G2 - Kick Squad", S("SHAMAN_ENH"), C("ROGUE"), S("PALADIN_RET"), R("MELEE"), S("HUNTER_MM")),
            G("3队 - 法系AOE组", "G3 - Caster Cleave", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("WARLOCK"), S("PRIEST_SHADOW")),
            G("4队 - 治疗回蓝组", "G4 - Healers & Mana", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), C("HUNTER")),
        },
    },
    {
        id = "tpl_hyjal_12_nythus",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #12 - 缚梦者尼苏斯 (梦醒易伤爆发)",
        nameEN = "Hyjal #12 - Nythus the Dreambound",
        tagZH = "海山 Boss",
        tagEN = "Hyjal Boss",
        mechHintZH = "机制要点: 腐朽吐息换T + 速转碎骨藤蔓 + 梦醒易伤窗口开爆发",
        mechHintEN = "Mech: Breath of Decay swap + Crushing Brambles switch + Weakened burn phase",
        descZH = "均衡高爆发阵容，兼顾转火解救被晕队友与易伤阶段极限输出。",
        descEN = "Balanced burst DPS 2T 4H setup for bramble adds and weakened burn windows.",
        groups = {
            G("1队 - 换T近战组", "G1 - Tank Swap & Melee", S("PALADIN_PROT"), S("DRUID_BEAR"), S("WARRIOR_FURY"), C("ROGUE"), S("PALADIN_RET")),
            G("2队 - 物理爆发组", "G2 - Phys Burst", S("SHAMAN_ENH"), S("HUNTER_MM"), C("HUNTER"), C("ROGUE"), R("MELEE")),
            G("3队 - 法系爆发组", "G3 - Caster Burst", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("WARLOCK"), C("MAGE"), S("PRIEST_SHADOW")),
            G("4队 - 治疗回蓝组", "G4 - Healers & Mana", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), C("WARLOCK")),
        },
    },
    {
        id = "tpl_hyjal_13_wildking",
        raidKey = "hyjal",
        size = 20,
        isBuiltin = true,
        nameZH = "海山 #13 - 荒野之王 (尾王 5奶战栗双驱)",
        nameEN = "Hyjal #13 - The Wild King (Final, 5H)",
        tagZH = "海山 尾王",
        tagEN = "Hyjal Final",
        mechHintZH = "机制要点: 1队血契+战栗防恐 | 5治疗覆盖恐惧魔法驱散与毒驱散",
        mechHintEN = "Mech: G1 Blood Pact + Tremor | 5 Healers for magic fear & poison dispels",
        descZH = "海加尔峰最终首领开荒阵容，双奶萨战栗覆盖坦克与治疗组，稳过P2狂野形态。",
        descEN = "Final boss progression setup with dual Tremor Totems and 5 healers for dispels.",
        groups = {
            G("1队 - 血契战栗坦克", "G1 - Tank/BP/Tremor", S("WARRIOR_PROT"), S("DRUID_BEAR"), S("SHAMAN_REST"), C("WARLOCK"), S("WARRIOR_FURY")),
            G("2队 - 近战物理组", "G2 - Melee & Hunter", S("PALADIN_RET"), S("SHAMAN_ENH"), C("ROGUE"), S("HUNTER_MM"), C("ROGUE")),
            G("3队 - 远程风筝法系", "G3 - Ranged Kiting", S("DRUID_BALANCE"), C("MAGE"), C("WARLOCK"), S("PRIEST_SHADOW"), C("HUNTER")),
            G("4队 - 战栗双驱治疗", "G4 - Healers & Tremor", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), R("RANGED")),
        },
    },

    -- =========================================================================
    -- Onyxia's Lair (40-man) - 2 Templates
    -- =========================================================================
    {
        id = "tpl_onyxia_std",
        raidKey = "onyxia",
        size = 40,
        isBuiltin = true,
        nameZH = "奥妮克希亚 - 标准40人团 (3T 9N 28DPS)",
        nameEN = "Onyxia's Lair - Standard 40m (3T 9H 28DPS)",
        tagZH = "奥妮 40人",
        tagEN = "Onyxia 40m",
        mechHintZH = "推荐配置: 1队战栗防恐+血契虔诚 | 猎人/法系主力速过P2上天阶段",
        mechHintEN = "Tip: G1 Tremor + Blood Pact + Devotion | Heavy ranged for fast P2 air phase",
        descZH = "经典40人奥妮克希亚分层模板：主坦防恐、猎人法系集中回蓝、治疗组独立分层。",
        descEN = "Standard 40-man Onyxia layout with MT Tremor/BP, ranged P2 groups, and 9 healers.",
        groups = {
            G("1队 - 主坦防恐血契", "G1 - MT/Tremor/BP", S("WARRIOR_PROT"), S("DRUID_BEAR"), S("PALADIN_PROT"), S("SHAMAN_REST"), C("WARLOCK")),
            G("2队 - 近战A组", "G2 - Melee A", S("WARRIOR_FURY"), S("WARRIOR_FURY"), C("ROGUE"), C("ROGUE"), S("PALADIN_RET")),
            G("3队 - 近战B组", "G3 - Melee B", S("SHAMAN_ENH"), C("ROGUE"), R("MELEE"), R("MELEE"), R("MELEE")),
            G("4队 - 猎人P2主力", "G4 - Hunters (P2)", S("HUNTER_MM"), C("HUNTER"), C("HUNTER"), C("HUNTER"), R("RANGED")),
            G("5队 - 术士回蓝组", "G5 - Warlocks & Mana", S("SHAMAN_REST"), C("WARLOCK"), C("WARLOCK"), C("WARLOCK"), S("PRIEST_SHADOW")),
            G("6队 - 法师回蓝组", "G6 - Mages & Mana", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("MAGE"), C("MAGE")),
            G("7队 - 治疗战栗A", "G7 - Healers A", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST")),
            G("8队 - 治疗远程B", "G8 - Healers B & DPS", S("PRIEST_DISC"), S("PRIEST_HOLY"), S("DRUID_REST"), R("RANGED"), R("RANGED")),
        },
    },
    {
        id = "tpl_onyxia_speed",
        raidKey = "onyxia",
        size = 40,
        isBuiltin = true,
        nameZH = "奥妮克希亚 - 速通压奶团 (2T 8N 30DPS)",
        nameEN = "Onyxia's Lair - Speed 40m (2T 8H 30DPS)",
        tagZH = "奥妮 40人",
        tagEN = "Onyxia 40m",
        mechHintZH = "推荐配置: 2T压血极限30DPS，适合熟练团快速压缩P2深呼吸窗口",
        mechHintEN = "Tip: 2T 8H 30DPS speed layout to push P2 before Deep Breath",
        descZH = "减少坦克与治疗冗余，强化远程与物理爆发压榨上天阶段时间。",
        descEN = "Aggressive 2-tank 8-healer roster optimized for fast P2 transitions.",
        groups = {
            G("1队 - 主坦防恐血契", "G1 - MT/Tremor/BP", S("WARRIOR_PROT"), S("PALADIN_PROT"), S("SHAMAN_REST"), C("WARLOCK"), S("WARRIOR_FURY")),
            G("2队 - 近战A组", "G2 - Melee A", S("WARRIOR_FURY"), C("ROGUE"), C("ROGUE"), S("PALADIN_RET"), S("SHAMAN_ENH")),
            G("3队 - 近战B组", "G3 - Melee B", R("MELEE"), R("MELEE"), R("MELEE"), R("MELEE"), R("DPS")),
            G("4队 - 猎人P2爆发", "G4 - Hunters (P2)", S("HUNTER_MM"), C("HUNTER"), C("HUNTER"), C("HUNTER"), R("RANGED")),
            G("5队 - 术士回蓝组", "G5 - Warlocks & Mana", S("SHAMAN_REST"), C("WARLOCK"), C("WARLOCK"), C("WARLOCK"), S("PRIEST_SHADOW")),
            G("6队 - 法师回蓝组", "G6 - Mages & Mana", S("SHAMAN_REST"), S("DRUID_BALANCE"), C("MAGE"), C("MAGE"), C("MAGE")),
            G("7队 - 治疗战栗组", "G7 - Healers A", S("SHAMAN_REST"), S("PALADIN_HOLY"), S("PRIEST_HOLY"), S("DRUID_REST"), R("RANGED")),
            G("8队 - 治疗远程补位", "G8 - Healers B & DPS", S("PRIEST_DISC"), S("PALADIN_HOLY"), S("DRUID_REST"), R("RANGED"), R("DPS")),
        },
    },
}

function DefaultTemplates:RefreshLocale()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    for i = 1, #TEMPLATES do
        local t = TEMPLATES[i]
        t.name = isZH and t.nameZH or t.nameEN
        t.tag = isZH and t.tagZH or t.tagEN
        t.desc = isZH and t.descZH or t.descEN
        t.mechHint = isZH and t.mechHintZH or t.mechHintEN
        for g = 1, #t.groups do
            local grp = t.groups[g]
            grp.title = isZH and grp.titleZH or grp.titleEN
        end
    end
end
DefaultTemplates:RefreshLocale()

function DefaultTemplates:GetAll()
    return TEMPLATES
end

function DefaultTemplates:GetById(id)
    for i = 1, #TEMPLATES do
        if TEMPLATES[i].id == id then
            return TEMPLATES[i]
        end
    end
    return nil
end

function DefaultTemplates:GetBySize(size)
    if not size or size == 0 then return TEMPLATES end
    local out = {}
    for i = 1, #TEMPLATES do
        if TEMPLATES[i].size == size then
            out[#out + 1] = TEMPLATES[i]
        end
    end
    return out
end

function DefaultTemplates:GetByRaid(raidKey, query)
    local q = (query or ""):lower():match("^%s*(.-)%s*$")
    local out = {}
    for i = 1, #TEMPLATES do
        local t = TEMPLATES[i]
        local raidOk = (not raidKey or raidKey == "all" or t.raidKey == raidKey)
        if raidOk then
            if q == "" then
                out[#out + 1] = t
            else
                local hay = ((t.name or "") .. " " .. (t.desc or "") .. " " .. (t.mechHint or "") .. " " .. (t.nameEN or "") .. " " .. (t.nameZH or "")):lower()
                if hay:find(q, 1, true) then
                    out[#out + 1] = t
                end
            end
        end
    end
    return out
end
