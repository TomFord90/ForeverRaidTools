local _, FRT = ...

local SpecRules = {}
FRT.SpecRules = SpecRules

local Compat = FRT.Compat

-- Verified WoW Forever (Camelot / WOW_PROJECT_ID == 18) talent group IDs
-- Ground truth verified from EllesmereUI/Libs/LibSpecialization & DungeonsForeverClass
SpecRules.CLASS_GROUPS = {
    DRUID   = { { id = 11328, nameZH = "平衡", nameEN = "Balance" },     { id = 11347, nameZH = "野性", nameEN = "Feral" },       { id = 11340, nameZH = "恢复", nameEN = "Restoration" } },
    HUNTER  = { { id = 11372, nameZH = "兽王", nameEN = "BM" },          { id = 11371, nameZH = "射击", nameEN = "MM" },          { id = 11370, nameZH = "生存", nameEN = "Survival" } },
    MAGE    = { { id = 11582, nameZH = "奥术", nameEN = "Arcane" },      { id = 11594, nameZH = "火焰", nameEN = "Fire" },        { id = 11601, nameZH = "冰霜", nameEN = "Frost" } },
    PALADIN = { { id = 11486, nameZH = "神圣", nameEN = "Holy" },        { id = 11541, nameZH = "防护", nameEN = "Protection" },  { id = 11559, nameZH = "惩戒", nameEN = "Retribution" } },
    PRIEST  = { { id = 11608, nameZH = "戒律", nameEN = "Discipline" },  { id = 11615, nameZH = "神圣", nameEN = "Holy" },        { id = 11622, nameZH = "暗影", nameEN = "Shadow" } },
    ROGUE   = { { id = 11580, nameZH = "刺杀", nameEN = "Assassination" },{ id = 11573, nameZH = "战斗", nameEN = "Combat" },      { id = 11572, nameZH = "敏锐", nameEN = "Subtlety" } },
    SHAMAN  = { { id = 11326, nameZH = "元素", nameEN = "Elemental" },   { id = 11363, nameZH = "增强", nameEN = "Enhancement" }, { id = 11362, nameZH = "恢复", nameEN = "Restoration" } },
    WARLOCK = { { id = 11629, nameZH = "痛苦", nameEN = "Affliction" },  { id = 11636, nameZH = "恶魔", nameEN = "Demonology" },  { id = 11637, nameZH = "毁灭", nameEN = "Destruction" } },
    WARRIOR = { { id = 11650, nameZH = "武器", nameEN = "Arms" },        { id = 11657, nameZH = "狂暴", nameEN = "Fury" },        { id = 11670, nameZH = "防护", nameEN = "Protection" } },
}

-- Verified signature talent SpellIDs for Forever hybrid/tank disambiguation
SpecRules.SIGNATURE_SPELLS = {
    NATURAL_REACTION    = 417051, -- 自然反射 (max 5): Bear Tank
    SHREDDING_ATTACKS   = 16966,  -- 撕碎攻击 (max 3): Cat DPS
    WARRIOR_DEFIANCE    = 12792,  -- 挑衅 (max 3)
    WARRIOR_LAST_STAND  = 12975,  -- 破釜沉舟 (max 1)
    WARRIOR_SHIELD_SLAM = 23922,  -- 盾牌猛击 (max 1)
    PALADIN_HOLY_SHIELD = 20925,  -- 神圣之盾 (max 1)
    PALADIN_IMP_RF      = 20468,  -- 强化正义之怒 (max 3)
    SHAMAN_ANTICIPATION = 16254,  -- 预知 (max 3)
    SHAMAN_TOUGHNESS    = 16252,  -- 坚韧 (max 5)
    SHAMAN_SPIRIT_WEAP  = 16268,  -- 灵魂武器 (max 1)
}

SpecRules.WATCHED_SPELL_IDS = {
    [417051] = true,
    [16966]  = true,
    [12792]  = true,
    [12975]  = true,
    [23922]  = true,
    [20925]  = true,
    [20468]  = true,
    [16254]  = true,
    [16252]  = true,
    [16268]  = true,
}

SpecRules.SIGNATURE_SPELL_NAMES = {
    [417051] = { zh = "自然反射",     en = "Natural Reaction" },
    [16966]  = { zh = "撕碎攻击",     en = "Shredding Attacks" },
    [12792]  = { zh = "挑衅",         en = "Defiance" },
    [12975]  = { zh = "破釜沉舟",     en = "Last Stand" },
    [23922]  = { zh = "盾牌猛击",     en = "Shield Slam" },
    [20925]  = { zh = "神圣之盾",     en = "Holy Shield" },
    [20468]  = { zh = "强化正义之怒", en = "Improved Righteous Fury" },
    [16254]  = { zh = "预知",         en = "Anticipation" },
    [16252]  = { zh = "坚韧",         en = "Toughness" },
    [16268]  = { zh = "灵魂武器",     en = "Spirit Weapons" },
}

function SpecRules.GetSpellDisplayName(spellID)
    local sid = tonumber(spellID)
    if sid then
        if _G.C_Spell and type(_G.C_Spell.GetSpellName) == "function" then
            local ok, nm = pcall(_G.C_Spell.GetSpellName, sid)
            nm = ok and Compat.SafeValue(nm)
            if type(nm) == "string" and nm ~= "" then
                return nm
            end
        end
        if type(_G.GetSpellInfo) == "function" then
            local ok, nm = pcall(_G.GetSpellInfo, sid)
            nm = ok and Compat.SafeValue(nm)
            if type(nm) == "string" and nm ~= "" then
                return nm
            end
        end
        local info = SpecRules.SIGNATURE_SPELL_NAMES[sid]
        if info then
            local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
            return isZH and info.zh or info.en
        end
    end
    return (FRT.Locale and FRT.Locale:Pick("未知天赋", "Unknown Talent")) or "Unknown Talent"
end

SpecRules.AURA_HINTS = {
    [5487]  = { class = "DRUID",   specKey = "DRUID_BEAR",    labelZH = "熊形态",     labelEN = "Bear Form" },
    [9634]  = { class = "DRUID",   specKey = "DRUID_BEAR",    labelZH = "巨熊形态",   labelEN = "Dire Bear Form" },
    [24858] = { class = "DRUID",   specKey = "DRUID_BALANCE", labelZH = "枭兽形态",   labelEN = "Moonkin Form" },
    [25780] = { class = "PALADIN", specKey = "PALADIN_PROT",  labelZH = "正义之怒",   labelEN = "Righteous Fury" },
    [15473] = { class = "PRIEST",  specKey = "PRIEST_SHADOW", labelZH = "暗影形态",   labelEN = "Shadowform" },
}

-- Complete spec metadata (29 spec keys across 9 classes)
SpecRules.SPECS = {
    DRUID_BALANCE = { key = "DRUID_BALANCE", class = "DRUID", groupID = 11328, nameZH = "鸟德", shortZH = "鸟德", nameEN = "Balance", shortEN = "Bal", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Spell_Nature_ForceOfNature" },
    DRUID_BEAR    = { key = "DRUID_BEAR",    class = "DRUID", groupID = 11347, nameZH = "熊T",  shortZH = "熊T",  nameEN = "Bear Tank", shortEN = "Bear", role = "TANK", position = "MELEE", icon = "Interface\\Icons\\Ability_Racial_BearForm" },
    DRUID_CAT     = { key = "DRUID_CAT",     class = "DRUID", groupID = 11347, nameZH = "猫德", shortZH = "猫德", nameEN = "Cat DPS", shortEN = "Cat", role = "DAMAGER", position = "MELEE", icon = "Interface\\Icons\\Ability_Druid_CatForm" },
    DRUID_REST    = { key = "DRUID_REST",    class = "DRUID", groupID = 11340, nameZH = "奶德", shortZH = "奶德", nameEN = "Resto Druid", shortEN = "RDruid", role = "HEALER", position = "RANGED", icon = "Interface\\Icons\\Spell_Nature_HealingTouch" },

    WARRIOR_ARMS  = { key = "WARRIOR_ARMS",  class = "WARRIOR", groupID = 11650, nameZH = "武器战", shortZH = "武器", nameEN = "Arms War", shortEN = "Arms", role = "DAMAGER", position = "MELEE", icon = "Interface\\Icons\\Ability_Rogue_Eviscerate" },
    WARRIOR_FURY  = { key = "WARRIOR_FURY",  class = "WARRIOR", groupID = 11657, nameZH = "狂暴战", shortZH = "狂暴", nameEN = "Fury War", shortEN = "Fury", role = "DAMAGER", position = "MELEE", icon = "Interface\\Icons\\Ability_Warrior_InnerRage" },
    WARRIOR_PROT  = { key = "WARRIOR_PROT",  class = "WARRIOR", groupID = 11670, nameZH = "防战",   shortZH = "防战", nameEN = "Prot War", shortEN = "ProtW", role = "TANK", position = "MELEE", icon = "Interface\\Icons\\INV_Shield_06" },

    PALADIN_HOLY  = { key = "PALADIN_HOLY",  class = "PALADIN", groupID = 11486, nameZH = "奶骑",   shortZH = "奶骑", nameEN = "Holy Pal", shortEN = "HPal", role = "HEALER", position = "RANGED", icon = "Interface\\Icons\\Spell_Holy_HolyBolt" },
    PALADIN_PROT  = { key = "PALADIN_PROT",  class = "PALADIN", groupID = 11541, nameZH = "防骑",   shortZH = "防骑", nameEN = "Prot Pal", shortEN = "PPal", role = "TANK", position = "MELEE", icon = "Interface\\Icons\\Spell_Holy_DevotionAura" },
    PALADIN_RET   = { key = "PALADIN_RET",   class = "PALADIN", groupID = 11559, nameZH = "惩戒骑", shortZH = "惩戒", nameEN = "Ret Pal", shortEN = "Ret", role = "DAMAGER", position = "MELEE", icon = "Interface\\Icons\\Spell_Holy_AuraOfLight" },

    PRIEST_DISC   = { key = "PRIEST_DISC",   class = "PRIEST", groupID = 11608, nameZH = "戒律牧", shortZH = "戒律", nameEN = "Disc Priest", shortEN = "Disc", role = "HEALER", position = "RANGED", icon = "Interface\\Icons\\Spell_Holy_WordFortitude" },
    PRIEST_HOLY   = { key = "PRIEST_HOLY",   class = "PRIEST", groupID = 11615, nameZH = "神牧",   shortZH = "神牧", nameEN = "Holy Priest", shortEN = "HPri", role = "HEALER", position = "RANGED", icon = "Interface\\Icons\\Spell_Holy_GuardianSpirit" },
    PRIEST_SHADOW = { key = "PRIEST_SHADOW", class = "PRIEST", groupID = 11622, nameZH = "暗牧",   shortZH = "暗牧", nameEN = "Shadow", shortEN = "SPri", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Spell_Shadow_Shadowform" },

    SHAMAN_ELE    = { key = "SHAMAN_ELE",    class = "SHAMAN", groupID = 11326, nameZH = "元素萨", shortZH = "元素", nameEN = "Ele Shaman", shortEN = "Ele", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Spell_Nature_Lightning" },
    SHAMAN_ENH    = { key = "SHAMAN_ENH",    class = "SHAMAN", groupID = 11363, nameZH = "增强萨", shortZH = "增强", nameEN = "Enh Shaman", shortEN = "Enh", role = "DAMAGER", position = "MELEE", icon = "Interface\\Icons\\Spell_Nature_LightningShield" },
    SHAMAN_TANK   = { key = "SHAMAN_TANK",   class = "SHAMAN", groupID = 11363, nameZH = "萨满T",  shortZH = "萨T",  nameEN = "Shaman Tank", shortEN = "ShaT", role = "TANK", position = "MELEE", icon = "Interface\\Icons\\Spell_Nature_SkinofEarth" },
    SHAMAN_REST   = { key = "SHAMAN_REST",   class = "SHAMAN", groupID = 11362, nameZH = "奶萨",   shortZH = "奶萨", nameEN = "Resto Shaman", shortEN = "RSha", role = "HEALER", position = "RANGED", icon = "Interface\\Icons\\Spell_Nature_MagicImmunity" },

    ROGUE_ASSA    = { key = "ROGUE_ASSA",    class = "ROGUE", groupID = 11580, nameZH = "刺杀贼", shortZH = "刺杀", nameEN = "Assa Rogue", shortEN = "Assa", role = "DAMAGER", position = "MELEE", icon = "Interface\\Icons\\Ability_Rogue_Eviscerate" },
    ROGUE_COMBAT  = { key = "ROGUE_COMBAT",  class = "ROGUE", groupID = 11573, nameZH = "战斗贼", shortZH = "战斗", nameEN = "Combat Rogue", shortEN = "Cbt", role = "DAMAGER", position = "MELEE", icon = "Interface\\Icons\\Ability_BackStab" },
    ROGUE_SUB     = { key = "ROGUE_SUB",     class = "ROGUE", groupID = 11572, nameZH = "敏锐贼", shortZH = "敏锐", nameEN = "Sub Rogue", shortEN = "Sub", role = "DAMAGER", position = "MELEE", icon = "Interface\\Icons\\Ability_Stealth" },

    HUNTER_BM     = { key = "HUNTER_BM",     class = "HUNTER", groupID = 11372, nameZH = "兽王猎", shortZH = "兽王", nameEN = "BM Hunter", shortEN = "BM", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Ability_Hunter_BeastTaming" },
    HUNTER_MM     = { key = "HUNTER_MM",     class = "HUNTER", groupID = 11371, nameZH = "射击猎", shortZH = "射击", nameEN = "MM Hunter", shortEN = "MM", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Ability_Marksmanship" },
    HUNTER_SURV   = { key = "HUNTER_SURV",   class = "HUNTER", groupID = 11370, nameZH = "生存猎", shortZH = "生存", nameEN = "Surv Hunter", shortEN = "Surv", role = "DAMAGER", position = "MELEE", icon = "Interface\\Icons\\Ability_Hunter_SwiftStrike" },

    MAGE_ARCANE   = { key = "MAGE_ARCANE",   class = "MAGE", groupID = 11582, nameZH = "奥法", shortZH = "奥法", nameEN = "Arcane Mage", shortEN = "Arc", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Spell_Holy_MagicalSentry" },
    MAGE_FIRE     = { key = "MAGE_FIRE",     class = "MAGE", groupID = 11594, nameZH = "火法", shortZH = "火法", nameEN = "Fire Mage", shortEN = "Fire", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Spell_Fire_FireBolt02" },
    MAGE_FROST    = { key = "MAGE_FROST",    class = "MAGE", groupID = 11601, nameZH = "冰法", shortZH = "冰法", nameEN = "Frost Mage", shortEN = "Frost", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Spell_Frost_FrostBolt02" },

    WARLOCK_AFF    = { key = "WARLOCK_AFF",    class = "WARLOCK", groupID = 11629, nameZH = "痛苦术", shortZH = "痛苦", nameEN = "Aff Lock", shortEN = "Aff", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Spell_Shadow_DeathCoil" },
    WARLOCK_DEMO   = { key = "WARLOCK_DEMO",   class = "WARLOCK", groupID = 11636, nameZH = "恶魔术", shortZH = "恶魔", nameEN = "Demo Lock", shortEN = "Demo", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Spell_Shadow_Metamorphosis" },
    WARLOCK_DESTRO = { key = "WARLOCK_DESTRO", class = "WARLOCK", groupID = 11637, nameZH = "毁灭术", shortZH = "毁灭", nameEN = "Destro Lock", shortEN = "Dest", role = "DAMAGER", position = "RANGED", icon = "Interface\\Icons\\Spell_Shadow_RainOfFire" },
}

SpecRules.SPEC_ORDER = {
    "WARRIOR_PROT", "PALADIN_PROT", "DRUID_BEAR", "SHAMAN_TANK",
    "PALADIN_HOLY", "PRIEST_DISC", "PRIEST_HOLY", "SHAMAN_REST", "DRUID_REST",
    "WARRIOR_FURY", "WARRIOR_ARMS", "PALADIN_RET", "ROGUE_COMBAT", "ROGUE_ASSA", "ROGUE_SUB", "SHAMAN_ENH", "DRUID_CAT",
    "HUNTER_BM", "HUNTER_MM", "HUNTER_SURV",
    "MAGE_ARCANE", "MAGE_FIRE", "MAGE_FROST",
    "WARLOCK_AFF", "WARLOCK_DEMO", "WARLOCK_DESTRO",
    "PRIEST_SHADOW", "DRUID_BALANCE", "SHAMAN_ELE",
}

SpecRules.ROLES = {
    TANK   = { key = "TANK",   nameZH = "任意坦克", shortZH = "坦克", nameEN = "Any Tank",   shortEN = "Tank",   color = "ff60a5fa", icon = "Interface\\Icons\\INV_Shield_06" },
    HEALER = { key = "HEALER", nameZH = "任意治疗", shortZH = "治疗", nameEN = "Any Healer", shortEN = "Healer", color = "ff4ade80", icon = "Interface\\Icons\\Spell_Holy_FlashHeal" },
    MELEE  = { key = "MELEE",  nameZH = "任意近战", shortZH = "近战", nameEN = "Any Melee",  shortEN = "Melee",  color = "fff87171", icon = "Interface\\Icons\\INV_Sword_04" },
    RANGED = { key = "RANGED", nameZH = "任意远程", shortZH = "远程", nameEN = "Any Ranged", shortEN = "Ranged", color = "ffc084fc", icon = "Interface\\Icons\\Spell_Fire_FlameBolt" },
    DPS    = { key = "DPS",    nameZH = "任意输出", shortZH = "DPS",  nameEN = "Any DPS",    shortEN = "DPS",    color = "fffb923c", icon = "Interface\\Icons\\Ability_DualWield" },
}

SpecRules.ROLE_ORDER = { "TANK", "HEALER", "MELEE", "RANGED", "DPS" }

function SpecRules.RefreshLocale()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    for _, list in pairs(SpecRules.CLASS_GROUPS) do
        for i = 1, #list do
            list[i].name = isZH and list[i].nameZH or list[i].nameEN
        end
    end
    for _, info in pairs(SpecRules.SPECS) do
        info.name = isZH and info.nameZH or info.nameEN
        info.shortName = isZH and info.shortZH or info.shortEN
    end
    for _, r in pairs(SpecRules.ROLES) do
        r.name = isZH and r.nameZH or r.nameEN
        r.shortName = isZH and r.shortZH or r.shortEN
    end
    for _, h in pairs(SpecRules.AURA_HINTS) do
        h.label = isZH and h.labelZH or h.labelEN
    end
end
SpecRules.RefreshLocale()

local GROUP_TO_SPEC = {}
for specKey, info in pairs(SpecRules.SPECS) do
    if info.key ~= "DRUID_CAT" and info.key ~= "SHAMAN_TANK" then
        GROUP_TO_SPEC[info.groupID] = specKey
    end
end

function SpecRules.GetSpecInfo(specKey)
    return specKey and SpecRules.SPECS[specKey] or nil
end

function SpecRules.GetSpecName(specKey)
    local info = specKey and SpecRules.SPECS[specKey]
    if info then return info.name end
    return (FRT.Locale and FRT.Locale:Pick("未知专精", "Unknown Spec")) or "Unknown Spec"
end

function SpecRules.GetRoleInfo(roleKey)
    return roleKey and SpecRules.ROLES[roleKey] or nil
end

function SpecRules.GetSpecsForClass(classToken)
    local list = {}
    for _, key in ipairs(SpecRules.SPEC_ORDER) do
        local info = SpecRules.SPECS[key]
        if info.class == classToken then
            list[#list + 1] = info
        end
    end
    return list
end

function SpecRules.FormatSlotLabel(slot)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local emptyLbl = isZH and "空槽位" or "Empty Slot"
    if type(slot) ~= "table" or not slot.kind then
        return emptyLbl, "ff666666"
    end
    if slot.kind == "spec" then
        local info = SpecRules.SPECS[slot.value]
        if info then
            local _, _, _, hex = Compat.GetClassColor(info.class)
            return info.name, hex
        end
        return tostring(slot.label or slot.value), "ffcccccc"
    elseif slot.kind == "class" then
        local _, _, _, hex = Compat.GetClassColor(slot.value)
        local short = Compat.CLASS_SHORT[slot.value] or ""
        local name = Compat.GetClassName(slot.value)
        if short ~= "" then
            return name .. "(" .. short .. ")", hex
        end
        return name, hex
    elseif slot.kind == "role" then
        local info = SpecRules.ROLES[slot.value]
        if info then
            return info.name, info.color
        end
        return tostring(slot.label or slot.value), "ffcccccc"
    elseif slot.kind == "player" then
        return tostring(slot.value or slot.label or (isZH and "玩家" or "Player")), "ffe6eaf2"
    end
    return emptyLbl, "ff666666"
end

function SpecRules.BuildTreeSummary(classToken, groupPoints)
    local groups = classToken and SpecRules.CLASS_GROUPS[classToken]
    if not groups or type(groupPoints) ~= "table" then return "" end
    local p1 = groupPoints[groups[1].id] or 0
    local p2 = groupPoints[groups[2].id] or 0
    local p3 = groupPoints[groups[3].id] or 0
    return p1 .. "/" .. p2 .. "/" .. p3
end

local function GetPrimaryGroup(classToken, groupPoints)
    local groups = classToken and SpecRules.CLASS_GROUPS[classToken]
    if not groups or type(groupPoints) ~= "table" then return nil, 0, 0 end
    local bestGroupID, bestPts, totalPts = nil, 0, 0
    for i = 1, #groups do
        local gid = groups[i].id
        local pts = tonumber(groupPoints[gid]) or 0
        totalPts = totalPts + pts
        if pts > bestPts then
            bestPts = pts
            bestGroupID = gid
        end
    end
    return bestGroupID, bestPts, totalPts
end

local function RoleFallback(classToken, assignedRole)
    if assignedRole == "TANK" then
        if classToken == "DRUID" then return "DRUID_BEAR" end
        if classToken == "PALADIN" then return "PALADIN_PROT" end
        if classToken == "WARRIOR" then return "WARRIOR_PROT" end
        if classToken == "SHAMAN" then return "SHAMAN_TANK" end
    elseif assignedRole == "HEALER" then
        if classToken == "DRUID" then return "DRUID_REST" end
        if classToken == "PALADIN" then return "PALADIN_HOLY" end
        if classToken == "PRIEST" then return "PRIEST_HOLY" end
        if classToken == "SHAMAN" then return "SHAMAN_REST" end
    elseif assignedRole == "DAMAGER" then
        if classToken == "DRUID" then return "DRUID_CAT" end
        if classToken == "PALADIN" then return "PALADIN_RET" end
        if classToken == "WARRIOR" then return "WARRIOR_FURY" end
        if classToken == "PRIEST" then return "PRIEST_SHADOW" end
        if classToken == "SHAMAN" then return "SHAMAN_ENH" end
        if classToken == "ROGUE" then return "ROGUE_COMBAT" end
        if classToken == "HUNTER" then return "HUNTER_MM" end
        if classToken == "MAGE" then return "MAGE_FROST" end
        if classToken == "WARLOCK" then return "WARLOCK_DEMO" end
    end
    return nil
end

local function MakeResult(specKey, source, sourceLabel, detailText, treeSummary, extraTag)
    local info = specKey and SpecRules.SPECS[specKey]
    if not info then return nil end
    return {
        specKey = info.key,
        class = info.class,
        name = extraTag and (info.name .. " " .. extraTag) or info.name,
        shortName = info.shortName,
        role = info.role,
        position = info.position,
        icon = info.icon,
        source = source,
        sourceLabel = sourceLabel,
        detailText = detailText or "",
        treeSummary = treeSummary or "",
    }
end

function SpecRules.EvaluateSpec(classToken, groupPoints, spellRanks, assignedRole, auraHints, settings, talentSource)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    settings = settings or (FRT.DB and FRT.DB.global and FRT.DB.global.specRules) or {}
    spellRanks = spellRanks or {}
    local treeSummary = SpecRules.BuildTreeSummary(classToken, groupPoints)
    local primaryGroupID, bestPts, totalPts = GetPrimaryGroup(classToken, groupPoints)
    local tSrc = talentSource or "talent"
    local tBadge = (tSrc == "comm") and (isZH and "自报" or "Comm") or (isZH and "天赋" or "Talent")

    if type(settings.customRules) == "table" and totalPts > 0 then
        for i = 1, #settings.customRules do
            local rule = settings.customRules[i]
            local sid = tonumber(rule.spellID)
            local minR = tonumber(rule.minRank) or 1
            local targetInfo = rule.specKey and SpecRules.SPECS[rule.specKey]
            if sid and targetInfo and targetInfo.class == classToken then
                local r = tonumber(spellRanks[sid]) or 0
                if r >= minR then
                    local note = (rule.note and rule.note ~= "") and rule.note or ((isZH and "规则:" or "Rule:") .. sid .. " " .. r)
                    return MakeResult(rule.specKey, tSrc, tBadge, note, treeSummary)
                end
            end
        end
    end

    if primaryGroupID and bestPts > 0 then
        local SIG = SpecRules.SIGNATURE_SPELLS

        if classToken == "DRUID" and primaryGroupID == 11347 then
            local nrRank = tonumber(spellRanks[SIG.NATURAL_REACTION]) or 0
            local nrMin = tonumber(settings.bearNaturalReactionMinRank) or 5
            local shRank = tonumber(spellRanks[SIG.SHREDDING_ATTACKS]) or 0
            local shMin = tonumber(settings.catShreddingMinRank) or 3

            if nrRank >= nrMin then
                return MakeResult("DRUID_BEAR", tSrc, tBadge, (isZH and "自然反射 " or "Natural Reaction ") .. nrRank .. "/5", treeSummary)
            elseif shRank >= shMin then
                return MakeResult("DRUID_CAT", tSrc, tBadge, (isZH and "撕碎攻击 " or "Shredding Attacks ") .. shRank .. "/3", treeSummary)
            elseif settings.useRoleFallback ~= false and assignedRole == "TANK" then
                return MakeResult("DRUID_BEAR", tSrc, tBadge .. (isZH and "+职责" or "+Role"), (isZH and "职责:坦克" or "Role: Tank"), treeSummary)
            elseif settings.useRoleFallback ~= false and assignedRole == "DAMAGER" then
                return MakeResult("DRUID_CAT", tSrc, tBadge .. (isZH and "+职责" or "+Role"), (isZH and "职责:DPS" or "Role: DPS"), treeSummary)
            else
                return MakeResult("DRUID_BEAR", tSrc, tBadge, (isZH and "野性 " or "Feral ") .. treeSummary, treeSummary)
            end
        end

        if classToken == "WARRIOR" and (primaryGroupID == 11650 or primaryGroupID == 11657) and settings.detectFuryProtWarrior ~= false then
            local protPts = tonumber(groupPoints[11670]) or 0
            local minProt = tonumber(settings.furyProtMinProtPoints) or 15
            local defRank = tonumber(spellRanks[SIG.WARRIOR_DEFIANCE]) or 0
            local lsRank = tonumber(spellRanks[SIG.WARRIOR_LAST_STAND]) or 0
            local ssRank = tonumber(spellRanks[SIG.WARRIOR_SHIELD_SLAM]) or 0
            if protPts >= minProt and (defRank >= 3 or lsRank >= 1 or ssRank >= 1) then
                return MakeResult("WARRIOR_PROT", tSrc, tBadge, (isZH and "防护" or "Prot ") .. protPts, treeSummary, isZH and "狂暴T" or "FuryProt")
            end
        end

        if classToken == "PALADIN" and primaryGroupID ~= 11541 and settings.detectHybridProtPaladin ~= false then
            local protPts = tonumber(groupPoints[11541]) or 0
            local minProt = tonumber(settings.hybridProtMinPoints) or 15
            local hsRank = tonumber(spellRanks[SIG.PALADIN_HOLY_SHIELD]) or 0
            local irfRank = tonumber(spellRanks[SIG.PALADIN_IMP_RF]) or 0
            if hsRank >= 1 or (irfRank >= 3 and protPts >= minProt) then
                return MakeResult("PALADIN_PROT", tSrc, tBadge, (isZH and "防护" or "Prot ") .. protPts, treeSummary, isZH and "混合" or "Hybrid")
            end
        end

        if classToken == "SHAMAN" and primaryGroupID == 11363 and settings.detectShamanTank ~= false then
            local antRank = tonumber(spellRanks[SIG.SHAMAN_ANTICIPATION]) or 0
            local tghRank = tonumber(spellRanks[SIG.SHAMAN_TOUGHNESS]) or 0
            local swRank = tonumber(spellRanks[SIG.SHAMAN_SPIRIT_WEAP]) or 0
            if (antRank >= 3 and tghRank >= 5 and swRank >= 1) then
                return MakeResult("SHAMAN_TANK", tSrc, tBadge, isZH and "预知3/坚韧5/灵魂武器" or "Anticipation/Toughness/SpiritW", treeSummary)
            elseif assignedRole == "TANK" then
                return MakeResult("SHAMAN_TANK", tSrc, tBadge .. (isZH and "+职责" or "+Role"), (isZH and "增强 · 职责T" or "Enh - Role: Tank"), treeSummary)
            end
        end

        local specKey = GROUP_TO_SPEC[primaryGroupID]
        if specKey then
            return MakeResult(specKey, tSrc, tBadge, treeSummary, treeSummary)
        end
    end

    if settings.useAuraHints ~= false and type(auraHints) == "table" then
        for i = 1, #auraHints do
            local hint = auraHints[i]
            if hint and hint.class == classToken and hint.specKey then
                return MakeResult(hint.specKey, "aura", isZH and "光环推测" or "Aura", hint.label or (isZH and "光环" or "Aura"), treeSummary)
            end
        end
    end

    if settings.useRoleFallback ~= false and assignedRole and assignedRole ~= "NONE" then
        local fbSpec = RoleFallback(classToken, assignedRole)
        if fbSpec then
            local roleTxt = (assignedRole == "TANK" and (isZH and "坦克" or "Tank"))
                or (assignedRole == "HEALER" and (isZH and "治疗" or "Healer"))
                or "DPS"
            return MakeResult(fbSpec, "role", isZH and "职责兜底" or "Role", (isZH and "职责:" or "Role: ") .. roleTxt, treeSummary)
        end
    end

    local fallbackPos = "MELEE"
    if classToken == "MAGE" or classToken == "WARLOCK" or classToken == "PRIEST" or classToken == "HUNTER" then
        fallbackPos = "RANGED"
    end
    return {
        specKey = nil,
        class = classToken,
        name = Compat.GetClassName(classToken),
        shortName = Compat.CLASS_SHORT[classToken] or "??",
        role = "DAMAGER",
        position = fallbackPos,
        icon = "Interface\\Icons\\INV_Misc_QuestionMark",
        source = "unknown",
        sourceLabel = isZH and "待扫描" or "Pending",
        detailText = isZH and "尚未读取天赋" or "Not scanned yet",
        treeSummary = "",
    }
end
