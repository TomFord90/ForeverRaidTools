local _, FRT = ...

local BuffAssign = {}
FRT.BuffAssign = BuffAssign

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

local GROUPS = {
    {
        key = "PALADIN",
        class = "PALADIN",
        titleZH = "圣骑士 (祝福与光环)",
        titleEN = "Paladin (Blessings & Auras)",
        slots = {
            {
                id = "pal_kings",
                nameZH = "王者祝福",
                nameEN = "Blessing of Kings",
                hintZH = "1骑全团必刷 / 2+骑防骑优先",
                hintEN = "1 Pal: Raid Kings / 2+: Prot",
                icon = "Interface\\Icons\\Spell_Magic_GreaterBlessingofKings",
                classes = { "PALADIN" },
                priority = { "PALADIN_PROT", "PALADIN_HOLY", "PALADIN_RET" },
                exclusiveGroup = "pal_blessing",
                canReuseIfShort = false,
            },
            {
                id = "pal_might",
                nameZH = "力量祝福",
                nameEN = "Blessing of Might",
                hintZH = "2骑与回蓝同人 / 3骑惩戒优先",
                hintEN = "2 Pal: shared / 3+: Ret",
                icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings",
                classes = { "PALADIN" },
                priority = { "PALADIN_RET", "PALADIN_PROT", "PALADIN_HOLY" },
                exclusiveGroup = "pal_blessing",
                canReuseIfShort = false,
            },
            {
                id = "pal_wisdom",
                nameZH = "智慧祝福(回蓝)",
                nameEN = "Blessing of Wisdom",
                hintZH = "2骑由力量骑兼刷 / 3骑奶骑优先",
                hintEN = "2 Pal: shared / 3+: Holy",
                icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofWisdom",
                classes = { "PALADIN" },
                priority = { "PALADIN_HOLY", "PALADIN_PROT", "PALADIN_RET" },
                exclusiveGroup = "pal_blessing",
                canReuseIfShort = false,
            },
            {
                id = "pal_aura_devo",
                nameZH = "虔诚光环",
                nameEN = "Devotion Aura",
                hintZH = "推荐: 防骑",
                hintEN = "Rec: Prot",
                icon = "Interface\\Icons\\Spell_Holy_DevotionAura",
                classes = { "PALADIN" },
                priority = { "PALADIN_PROT", "PALADIN_HOLY", "PALADIN_RET" },
                exclusiveGroup = "pal_aura",
                canReuseIfShort = false,
            },
            {
                id = "pal_aura_conc",
                nameZH = "专注光环",
                nameEN = "Concentration Aura",
                hintZH = "推荐: 奶骑",
                hintEN = "Rec: Holy",
                icon = "Interface\\Icons\\Spell_Holy_MindSooth",
                classes = { "PALADIN" },
                priority = { "PALADIN_HOLY", "PALADIN_PROT", "PALADIN_RET" },
                exclusiveGroup = "pal_aura",
                canReuseIfShort = false,
            },
            {
                id = "pal_aura_ret",
                nameZH = "惩戒光环",
                nameEN = "Retribution Aura",
                hintZH = "推荐: 惩戒骑",
                hintEN = "Rec: Ret",
                icon = "Interface\\Icons\\Spell_Holy_AuraOfLight",
                classes = { "PALADIN" },
                priority = { "PALADIN_RET", "PALADIN_PROT", "PALADIN_HOLY" },
                exclusiveGroup = "pal_aura",
                canReuseIfShort = false,
            },
        },
    },
    {
        key = "SHAMAN",
        class = "SHAMAN",
        titleZH = "萨满祭司 (图腾分工 - 同系互斥)",
        titleEN = "Shaman (Totems - Element Exclusive)",
        slots = {
            {
                id = "sha_wf",
                nameZH = "风怒图腾 (全团风系)",
                nameEN = "Windfury Totem (Raid Air)",
                hintZH = "推荐: 增强萨",
                hintEN = "Rec: Enh",
                icon = "Interface\\Icons\\Spell_Nature_Windfury",
                classes = { "SHAMAN" },
                priority = { "SHAMAN_ENH", "SHAMAN_TANK", "SHAMAN_REST", "SHAMAN_ELE" },
                exclusiveGroup = "sha_air",
                canReuseIfShort = false,
            },
            {
                id = "sha_goa",
                nameZH = "风之优雅图腾 (全团风系)",
                nameEN = "Grace of Air (Raid Air)",
                hintZH = "推荐: 元素/奶萨",
                hintEN = "Rec: Ele/Resto",
                icon = "Interface\\Icons\\Spell_Nature_InvisibilityTotem",
                classes = { "SHAMAN" },
                priority = { "SHAMAN_ELE", "SHAMAN_REST", "SHAMAN_ENH", "SHAMAN_TANK" },
                exclusiveGroup = "sha_air",
                canReuseIfShort = false,
            },
            {
                id = "sha_soe",
                nameZH = "大地之力图腾 (全团地系)",
                nameEN = "Strength of Earth (Raid Earth)",
                hintZH = "推荐: 增强/萨满T",
                hintEN = "Rec: Enh/Tank",
                icon = "Interface\\Icons\\Spell_Nature_EarthBindTotem",
                classes = { "SHAMAN" },
                priority = { "SHAMAN_ENH", "SHAMAN_TANK", "SHAMAN_ELE", "SHAMAN_REST" },
                exclusiveGroup = "sha_earth",
                canReuseIfShort = false,
            },
            {
                id = "sha_tremor",
                nameZH = "战栗图腾 (小队地系防恐)",
                nameEN = "Tremor Totem (Party Earth)",
                hintZH = "推荐: 奶萨/萨满T",
                hintEN = "Rec: Resto/Tank",
                icon = "Interface\\Icons\\Spell_Nature_TremorTotem",
                classes = { "SHAMAN" },
                priority = { "SHAMAN_REST", "SHAMAN_TANK", "SHAMAN_ELE", "SHAMAN_ENH" },
                exclusiveGroup = "sha_earth",
                canReuseIfShort = false,
            },
            {
                id = "sha_mana",
                nameZH = "法力之泉图腾 (小队水系)",
                nameEN = "Mana Spring (Party Water)",
                hintZH = "推荐: 奶萨/元素(蓝量队优先)",
                hintEN = "Rec: Resto/Ele (Mana Party)",
                icon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem",
                classes = { "SHAMAN" },
                priority = { "SHAMAN_REST", "SHAMAN_ELE", "SHAMAN_ENH", "SHAMAN_TANK" },
                exclusiveGroup = "sha_water",
                preferManaParty = true,
                canReuseIfShort = false,
            },
        },
    },
    {
        key = "PRIEST",
        class = "PRIEST",
        titleZH = "牧师 (团本常驻)",
        titleEN = "Priest (Raid Buffs)",
        slots = {
            {
                id = "pri_fort",
                nameZH = "真言术：韧",
                nameEN = "PW: Fortitude",
                hintZH = "推荐: 任意牧师",
                hintEN = "Rec: Any Priest",
                icon = "Interface\\Icons\\Spell_Holy_WordFortitude",
                classes = { "PRIEST" },
                priority = { "PRIEST_DISC", "PRIEST_HOLY", "PRIEST_SHADOW" },
                canReuseIfShort = true,
            },
            {
                id = "pri_spirit",
                nameZH = "神圣之灵",
                nameEN = "Divine Spirit",
                hintZH = "推荐: 戒律/神牧",
                hintEN = "Rec: Disc/Holy",
                icon = "Interface\\Icons\\Spell_Holy_DivineSpirit",
                classes = { "PRIEST" },
                priority = { "PRIEST_DISC", "PRIEST_HOLY", "PRIEST_SHADOW" },
                canReuseIfShort = true,
            },
            {
                id = "pri_shadow",
                nameZH = "暗影防护",
                nameEN = "Shadow Protection",
                hintZH = "推荐: 暗牧/任意",
                hintEN = "Rec: Shadow/Any",
                icon = "Interface\\Icons\\Spell_Shadow_AntiShadow",
                classes = { "PRIEST" },
                priority = { "PRIEST_SHADOW", "PRIEST_HOLY", "PRIEST_DISC" },
                canReuseIfShort = true,
            },
        },
    },
    {
        key = "DRUID",
        class = "DRUID",
        titleZH = "德鲁伊 (爪子与精灵火)",
        titleEN = "Druid (Mark & FF)",
        slots = {
            {
                id = "dru_mark",
                nameZH = "野性印记(爪子)",
                nameEN = "Mark of the Wild",
                hintZH = "推荐: 奶德",
                hintEN = "Rec: Resto",
                icon = "Interface\\Icons\\Spell_Nature_Regeneration",
                classes = { "DRUID" },
                priority = { "DRUID_REST", "DRUID_BALANCE", "DRUID_CAT", "DRUID_BEAR" },
                canReuseIfShort = true,
            },
            {
                id = "dru_ff",
                nameZH = "精灵之火(减甲)",
                nameEN = "Faerie Fire",
                hintZH = "推荐: 鸟德/猫德",
                hintEN = "Rec: Bal/Cat",
                icon = "Interface\\Icons\\Spell_Nature_FaerieFire",
                classes = { "DRUID" },
                priority = { "DRUID_BALANCE", "DRUID_CAT", "DRUID_BEAR", "DRUID_REST" },
                canReuseIfShort = true,
            },
        },
    },
    {
        key = "MAGE",
        class = "MAGE",
        titleZH = "法师 (智力)",
        titleEN = "Mage (Intellect)",
        slots = {
            {
                id = "mag_int",
                nameZH = "奥术智慧(智力)",
                nameEN = "Arcane Intellect",
                hintZH = "推荐: 任意法师",
                hintEN = "Rec: Any Mage",
                icon = "Interface\\Icons\\Spell_Holy_ArcaneIntellect",
                classes = { "MAGE" },
                priority = { "MAGE_ARCANE", "MAGE_FIRE", "MAGE_FROST" },
                canReuseIfShort = true,
            },
        },
    },
    {
        key = "WARLOCK",
        class = "WARLOCK",
        titleZH = "术士 (诅咒与小鬼)",
        titleEN = "Warlock (Curses & Imp)",
        slots = {
            {
                id = "wlk_coe",
                nameZH = "元素诅咒",
                nameEN = "Curse of Elements",
                hintZH = "推荐: 痛苦/毁灭",
                hintEN = "Rec: Aff/Destro",
                icon = "Interface\\Icons\\Spell_Shadow_ChillTouch",
                classes = { "WARLOCK" },
                priority = { "WARLOCK_DESTRO", "WARLOCK_AFF", "WARLOCK_DEMO" },
                exclusiveGroup = "wlk_curse",
                canReuseIfShort = false,
            },
            {
                id = "wlk_cor",
                nameZH = "鲁莽诅咒",
                nameEN = "Curse of Recklessness",
                hintZH = "推荐: 痛苦/恶魔",
                hintEN = "Rec: Aff/Demo",
                icon = "Interface\\Icons\\Spell_Shadow_UnholyStrength",
                classes = { "WARLOCK" },
                priority = { "WARLOCK_AFF", "WARLOCK_DEMO", "WARLOCK_DESTRO" },
                exclusiveGroup = "wlk_curse",
                canReuseIfShort = false,
            },
            {
                id = "wlk_bp",
                nameZH = "血之契印(1队小鬼)",
                nameEN = "Blood Pact (G1 Imp)",
                hintZH = "优先: 1队术士",
                hintEN = "Pref: G1 Warlock",
                icon = "Interface\\Icons\\Spell_Shadow_BloodBoil",
                classes = { "WARLOCK" },
                priority = { "WARLOCK_DEMO", "WARLOCK_DESTRO", "WARLOCK_AFF" },
                preferGroup = 1,
                canReuseIfShort = true,
            },
        },
    },
    {
        key = "WARRIOR",
        class = "WARRIOR",
        titleZH = "战士 / 盗贼 (物理辅助)",
        titleEN = "Warrior / Rogue (Physical)",
        slots = {
            {
                id = "war_bs",
                nameZH = "战斗怒吼",
                nameEN = "Battle Shout",
                hintZH = "推荐: 狂暴/武器",
                hintEN = "Rec: Fury/Arms",
                icon = "Interface\\Icons\\Ability_Warrior_BattleShout",
                classes = { "WARRIOR" },
                priority = { "WARRIOR_FURY", "WARRIOR_ARMS", "WARRIOR_PROT" },
                canReuseIfShort = true,
            },
            {
                id = "war_demo",
                nameZH = "挫志怒吼",
                nameEN = "Demoralizing Shout",
                hintZH = "推荐: 防战",
                hintEN = "Rec: Prot",
                icon = "Interface\\Icons\\Ability_Warrior_WarCry",
                classes = { "WARRIOR" },
                priority = { "WARRIOR_PROT", "WARRIOR_FURY", "WARRIOR_ARMS" },
                canReuseIfShort = true,
            },
            {
                id = "phys_sunder",
                nameZH = "主破甲 / 强化破甲",
                nameEN = "Sunder / Expose Armor",
                hintZH = "推荐: 防战/盗贼",
                hintEN = "Rec: Prot/Rogue",
                icon = "Interface\\Icons\\Ability_Warrior_Sunder",
                classes = { "WARRIOR", "ROGUE" },
                priority = { "WARRIOR_PROT", "ROGUE_COMBAT", "ROGUE_ASSA" },
                canReuseIfShort = true,
            },
        },
    },
}

BuffAssign.GROUPS = GROUPS
BuffAssign.slotMap = {}
BuffAssign.slotWidgets = {}

local TOTAL_SLOTS = 0
for _, grp in ipairs(GROUPS) do
    for _, slot in ipairs(grp.slots) do
        TOTAL_SLOTS = TOTAL_SLOTS + 1
        BuffAssign.slotMap[slot.id] = slot
    end
end

local function EnsureCfg()
    if not FRT.DB or not FRT.DB.global then
        return { assignments = {}, announceChannel = "AUTO" }
    end
    FRT.DB.global.buffAssign = FRT.DB.global.buffAssign or {
        assignments = {},
        announceChannel = "AUTO",
    }
    local cfg = FRT.DB.global.buffAssign
    cfg.assignments = cfg.assignments or {}
    cfg.announceChannel = cfg.announceChannel or "AUTO"
    return cfg
end

local function IsClassAllowed(memberClass, allowedList)
    if not memberClass or type(allowedList) ~= "table" then return false end
    for i = 1, #allowedList do
        if allowedList[i] == memberClass then return true end
    end
    return false
end

local function GetRaidMembers()
    if FRT.TalentScanner and FRT.TalentScanner.GetRaidMembers then
        return FRT.TalentScanner:GetRaidMembers() or {}
    end
    return {}
end

local function GetMemberSpecInfo(m)
    if not m then return nil, "", false end
    local specKey = m.specKey
    local specName = m.specShort or m.specName or ""
    local src = m.source
    local hasTalentData = (src == "L0" or src == "L1" or src == "manual" or src == "talent")
    if (not specName or specName == "") and specKey and FRT.SpecRules and FRT.SpecRules.SPECS and FRT.SpecRules.SPECS[specKey] then
        local sp = FRT.SpecRules.SPECS[specKey]
        specName = P(sp.shortName or sp.nameZH or sp.name or specKey, sp.nameEN or sp.name or specKey)
    end
    if m.isMock and specKey then
        hasTalentData = true
    end
    return specKey, specName, hasTalentData
end

local function GetEligibleMembers(slot)
    local members = GetRaidMembers()
    local out = {}
    for i = 1, #members do
        local m = members[i]
        if IsClassAllowed(m.class, slot.classes) then
            local specKey, specName, hasTalent = GetMemberSpecInfo(m)
            out[#out + 1] = {
                member = m,
                norm = Compat.NormalizeName(m.name) or m.name,
                specKey = specKey,
                specName = specName,
                hasTalent = hasTalent,
            }
        end
    end
    table.sort(out, function(a, b)
        local ca = a.member.class or ""
        local cb = b.member.class or ""
        if ca ~= cb then return ca < cb end
        local ga = a.member.subgroup or 99
        local gb = b.member.subgroup or 99
        if ga ~= gb then return ga < gb end
        return (a.member.shortName or "") < (b.member.shortName or "")
    end)
    return out
end

local function ScoreCandidate(entry, slot, groupManaCounts)
    local score = 10
    if slot.priority and entry.specKey then
        for idx = 1, #slot.priority do
            if slot.priority[idx] == entry.specKey then
                score = math.max(20, 120 - (idx - 1) * 25)
                break
            end
        end
    end
    if slot.preferGroup and entry.member.subgroup == slot.preferGroup then
        score = score + 15
    end
    if slot.preferManaParty and groupManaCounts then
        local g = entry.member.subgroup or 1
        if (groupManaCounts[g] or 0) >= 2 then
            score = score + 25
        end
    end
    if entry.hasTalent then
        score = score + 5
    end
    return score
end

local function ComputeGroupManaCounts()
    local counts = {}
    local members = GetRaidMembers()
    for i = 1, #members do
        local m = members[i]
        local g = m.subgroup or 1
        local c = m.class
        local sk = m.specKey
        if c == "MAGE" or c == "WARLOCK" or c == "PRIEST" or c == "SHAMAN" or c == "PALADIN" or c == "HUNTER"
            or (c == "DRUID" and (sk == "DRUID_REST" or sk == "DRUID_BALANCE")) then
            counts[g] = (counts[g] or 0) + 1
        end
    end
    return counts
end

local function FormatMemberLabel(m, specName)
    if not m then return FRT.L.BA_UNASSIGNED end
    local nameCol = Compat.ColorText(m.shortName or m.name or "?", m.class)
    local grp = P((m.subgroup or 1) .. "队", "G" .. (m.subgroup or 1))
    if specName and specName ~= "" then
        return nameCol .. " |cff9ca3af(" .. specName .. " " .. grp .. ")|r"
    end
    return nameCol .. " |cff888888(" .. grp .. ")|r"
end

function BuffAssign:Init()
    EnsureCfg()

    local function OnDataChanged()
        if self.container and self.container:IsVisible() then
            self:Refresh()
        end
    end
    local function ScheduleRosterRefresh()
        if self._rosterRefreshPending then return end
        self._rosterRefreshPending = true
        C_Timer.After(0.25, function()
            self._rosterRefreshPending = false
            OnDataChanged()
        end)
    end
    FRT:RegisterCallback("FRT_SPEC_UPDATED", OnDataChanged)
    FRT:RegisterCallback("FRT_ROSTER_CHANGED", OnDataChanged)
    FRT:RegisterEvent("GROUP_ROSTER_UPDATE", ScheduleRosterRefresh)
    FRT:RegisterEvent("PLAYER_REGEN_ENABLED", ScheduleRosterRefresh)
end

function BuffAssign:GetSlotById(id)
    return self.slotMap[id]
end

function BuffAssign:AutoAssign()
    local cfg = EnsureCfg()
    local usedByGroup = {}   -- [exclusiveGroup][norm] = true
    local assignedCount = {} -- [norm] = number of slots assigned
    local newAssign = {}
    local filled = 0
    local groupManaCounts = ComputeGroupManaCounts()

    -- Dynamic Paladin blessing assignment based on raid Paladin count (1 / 2 / 3+)
    local palSlotKings = self.slotMap.pal_kings
    local palSlotMight = self.slotMap.pal_might
    local palSlotWisdom = self.slotMap.pal_wisdom
    local paladinCandidates = palSlotKings and GetEligibleMembers(palSlotKings) or {}
    local palCount = #paladinCandidates

    local function PickBest(cands, slot, excludeSet)
        local best, bestScore = nil, -1
        for _, entry in ipairs(cands) do
            if not (excludeSet and excludeSet[entry.norm]) then
                local sc = ScoreCandidate(entry, slot, groupManaCounts)
                if sc > bestScore then
                    best = entry
                    bestScore = sc
                end
            end
        end
        return best
    end

    if palCount == 1 then
        local only = paladinCandidates[1]
        newAssign.pal_kings = only.norm
        assignedCount[only.norm] = (assignedCount[only.norm] or 0) + 1
        filled = filled + 1
    elseif palCount == 2 then
        local kingsPal = PickBest(paladinCandidates, palSlotKings, nil)
        if kingsPal then
            newAssign.pal_kings = kingsPal.norm
            assignedCount[kingsPal.norm] = (assignedCount[kingsPal.norm] or 0) + 1
            filled = filled + 1
            local otherPal = PickBest(paladinCandidates, palSlotMight, { [kingsPal.norm] = true })
            if otherPal then
                newAssign.pal_might = otherPal.norm
                newAssign.pal_wisdom = otherPal.norm
                assignedCount[otherPal.norm] = (assignedCount[otherPal.norm] or 0) + 2
                filled = filled + 2
            end
        end
    elseif palCount >= 3 then
        local usedPal = {}
        local kPal = PickBest(paladinCandidates, palSlotKings, usedPal)
        if kPal then
            newAssign.pal_kings = kPal.norm
            usedPal[kPal.norm] = true
            assignedCount[kPal.norm] = (assignedCount[kPal.norm] or 0) + 1
            filled = filled + 1
        end
        local mPal = PickBest(paladinCandidates, palSlotMight, usedPal)
        if mPal then
            newAssign.pal_might = mPal.norm
            usedPal[mPal.norm] = true
            assignedCount[mPal.norm] = (assignedCount[mPal.norm] or 0) + 1
            filled = filled + 1
        end
        local wPal = PickBest(paladinCandidates, palSlotWisdom, usedPal)
        if wPal then
            newAssign.pal_wisdom = wPal.norm
            usedPal[wPal.norm] = true
            assignedCount[wPal.norm] = (assignedCount[wPal.norm] or 0) + 1
            filled = filled + 1
        end
    end

    for _, grp in ipairs(GROUPS) do
        for _, slot in ipairs(grp.slots) do
            if slot.exclusiveGroup ~= "pal_blessing" then
                local candidates = GetEligibleMembers(slot)
                if #candidates > 0 then
                    local exKey = slot.exclusiveGroup
                    local exUsed = exKey and (usedByGroup[exKey] or {}) or nil

                    local best = nil
                    local bestScore = -1
                    local bestCount = 999

                    for _, entry in ipairs(candidates) do
                        local blocked = (exUsed and exUsed[entry.norm]) and true or false
                        if not blocked and slot.preferManaParty then
                            local g = entry.member.subgroup or 1
                            local isMeleeShaman = (entry.specKey == "SHAMAN_ENH" or entry.specKey == "SHAMAN_TANK")
                            if isMeleeShaman and (groupManaCounts[g] or 0) < 2 then
                                blocked = true
                            end
                        end
                        if not blocked then
                            local sc = ScoreCandidate(entry, slot, groupManaCounts)
                            local cnt = assignedCount[entry.norm] or 0
                            if (sc > bestScore) or (sc == bestScore and cnt < bestCount) then
                                best = entry
                                bestScore = sc
                                bestCount = cnt
                            end
                        end
                    end

                    -- Fallback if exclusive pool exhausted and slot allows reuse
                    if not best and slot.canReuseIfShort then
                        for _, entry in ipairs(candidates) do
                            local sc = ScoreCandidate(entry, slot, groupManaCounts)
                            local cnt = assignedCount[entry.norm] or 0
                            if (sc > bestScore) or (sc == bestScore and cnt < bestCount) then
                                best = entry
                                bestScore = sc
                                bestCount = cnt
                            end
                        end
                    end

                    if best then
                        newAssign[slot.id] = best.norm
                        assignedCount[best.norm] = (assignedCount[best.norm] or 0) + 1
                        if exKey then
                            usedByGroup[exKey] = usedByGroup[exKey] or {}
                            usedByGroup[exKey][best.norm] = true
                        end
                        filled = filled + 1
                    end
                end
            end
        end
    end

    cfg.assignments = newAssign
    self:Refresh()
    Compat.Print(P(
        "已根据当前团队专精自动分配 " .. filled .. "/" .. TOTAL_SLOTS .. " 项 Buff 职责。",
        "Auto-assigned " .. filled .. "/" .. TOTAL_SLOTS .. " buff duties based on raid specs."
    ))
    return filled
end

function BuffAssign:ClearAll()
    local cfg = EnsureCfg()
    wipe(cfg.assignments)
    self:Refresh()
end

function BuffAssign:BuildAnnounceLines()
    local cfg = EnsureCfg()
    local members = GetRaidMembers()
    local byNorm = {}
    for i = 1, #members do
        local m = members[i]
        local norm = Compat.NormalizeName(m.name) or m.name
        byNorm[norm] = m
    end

    local lines = {}
    lines[1] = P("[FRT Buff 职责分配]", "[FRT Buff Assignments]")

    for _, grp in ipairs(GROUPS) do
        local parts = {}
        local kNorm = cfg.assignments.pal_kings
        local mNorm = cfg.assignments.pal_might
        local wNorm = cfg.assignments.pal_wisdom
        local sameDualPal = (grp.key == "PALADIN" and mNorm and mNorm ~= "" and wNorm and wNorm ~= "" and mNorm == wNorm)
        local fullThreePal = (grp.key == "PALADIN" and kNorm and kNorm ~= "" and mNorm and mNorm ~= "" and wNorm and wNorm ~= "" and mNorm ~= wNorm)

        for _, slot in ipairs(grp.slots) do
            if sameDualPal and slot.id == "pal_wisdom" then
                -- Already combined with pal_might
            else
                local assignedNorm = cfg.assignments[slot.id]
                if assignedNorm and assignedNorm ~= "" then
                    local m = byNorm[assignedNorm]
                    local displayName = (m and m.shortName) or assignedNorm
                    if sameDualPal and slot.id == "pal_might" then
                        parts[#parts + 1] = P("力量(近战/猎人)+回蓝(法系/治疗)->", "Might(Melee/Hunter)+Wis(Caster/Healer)->") .. displayName
                    else
                        parts[#parts + 1] = P(slot.nameZH, slot.nameEN) .. "->" .. displayName
                    end
                end
            end
        end
        if fullThreePal then
            parts[#parts + 1] = P("双刷(力量+回蓝): 猎/惩/增/萨T/猫", "Both(Might+Wis): Hunt/Ret/Enh/ShaT/Cat")
        end
        if #parts > 0 then
            local shortTitle = P(grp.titleZH, grp.titleEN)
            shortTitle = shortTitle:match("^(.-)%s*%(") or shortTitle
            local line = shortTitle .. ": " .. table.concat(parts, " / ")
            if #line > 230 then
                local cur = shortTitle .. ": "
                for pi = 1, #parts do
                    local seg = (pi == 1 or cur == shortTitle .. ": ") and parts[pi] or (" / " .. parts[pi])
                    if #cur + #seg > 230 and cur ~= shortTitle .. ": " then
                        lines[#lines + 1] = cur
                        cur = shortTitle .. ": " .. parts[pi]
                    else
                        cur = cur .. seg
                    end
                end
                if cur ~= shortTitle .. ": " then
                    lines[#lines + 1] = cur
                end
            else
                lines[#lines + 1] = line
            end
        end
    end

    if #lines == 1 then
        return {}
    end
    return lines
end

function BuffAssign:Announce(channelKey)
    local cfg = EnsureCfg()
    local lines = self:BuildAnnounceLines()
    if #lines == 0 then
        Compat.Print(P("当前还没有已分配的 Buff 职责，请先点击「自动按职责分配」或手动指定成员。", "No buff duties assigned yet. Click Auto Assign or pick members manually."))
        return
    end
    local ch = channelKey or cfg.announceChannel or "AUTO"
    Compat.SendChatLines(ch, lines)
end

function BuffAssign:SendToNote()
    local lines = self:BuildAnnounceLines()
    if #lines == 0 then
        Compat.Print(P("当前还没有已分配的 Buff 职责可写入战术笔记。", "No buff duties assigned to send to Tactical Note."))
        return
    end
    local text = table.concat(lines, "\n")
    if FRT.DB and FRT.DB.global and FRT.DB.global.note then
        FRT.DB.global.note.mainText = text
    end
    if FRT.Note then
        if FRT.Note.mainEdit and FRT.Note.mainEdit.SetText then
            FRT.Note.mainEdit:SetText(text)
        end
        if FRT.Note.RefreshHUD then
            FRT.Note:RefreshHUD()
        end
    end
    Compat.Print(P("已将 Buff 职责分配写入战术笔记。", "Buff assignments written to Tactical Note."))
end

function BuffAssign:Refresh()
    local cfg = EnsureCfg()
    local members = GetRaidMembers()
    local byNorm = {}
    for i = 1, #members do
        local m = members[i]
        local norm = Compat.NormalizeName(m.name) or m.name
        byNorm[norm] = m
    end

    local assignedCount = 0
    for slotId, widget in pairs(self.slotWidgets) do
        local assignedNorm = cfg.assignments[slotId]
        if assignedNorm and assignedNorm ~= "" then
            assignedCount = assignedCount + 1
            local m = byNorm[assignedNorm]
            if m then
                local _, specName = GetMemberSpecInfo(m)
                widget.drop:SetText(FormatMemberLabel(m, specName))
            else
                widget.drop:SetText("|cff9ca3af" .. assignedNorm .. " (" .. P("不在团", "Off") .. ")|r")
            end
        else
            widget.drop:SetText("|cff6b7280" .. FRT.L.BA_UNASSIGNED .. "|r")
        end
    end

    local palCount = 0
    for i = 1, #members do
        if members[i].class == "PALADIN" then palCount = palCount + 1 end
    end

    if self.countLbl then
        local palHint
        if palCount <= 0 then
            palHint = P("圣骑(0人)", "Pal(0)")
        elseif palCount == 1 then
            palHint = P("圣骑(1人): 全团王者", "Pal(1): Kings")
        elseif palCount == 2 then
            palHint = P("圣骑(2人): 1王者 + 1力量/回蓝", "Pal(2): Kings + Might/Wis")
        else
            palHint = P("圣骑(" .. palCount .. "人): 王者+力量+回蓝", "Pal(" .. palCount .. "): K+M+W")
        end
        self.countLbl:SetText(P(
            "已分配 " .. assignedCount .. "/" .. TOTAL_SLOTS .. "  /  " .. palHint,
            "Assigned " .. assignedCount .. "/" .. TOTAL_SLOTS .. "  /  " .. palHint
        ))
    end
end

function BuffAssign:BuildUI(parent)
    local cfg = EnsureCfg()
    self.container = parent
    wipe(self.slotWidgets)

    -- Top Toolbar
    local bar = W.CreateCard(parent, nil, 46, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    bar:SetPoint("TOPLEFT", 16, -8)
    bar:SetPoint("TOPRIGHT", -16, -8)

    local autoBtn = W.CreateButton(bar, FRT.L.BA_BTN_AUTO, 122, 26, function()
        self:AutoAssign()
    end, "accent")
    autoBtn:SetPoint("LEFT", 10, 0)

    local chDrop
    chDrop = W.CreateDropdown(bar, 134, 26, function()
        local out = {}
        for i = 1, #Compat.ANNOUNCE_CHANNELS do
            local ch = Compat.ANNOUNCE_CHANNELS[i]
            out[#out + 1] = {
                text = P(ch.labelZH, ch.labelEN),
                value = ch.key,
                selected = (cfg.announceChannel == ch.key),
            }
        end
        return out
    end, function(val, item)
        cfg.announceChannel = val
        chDrop:SetText(item.text or Compat.GetChannelLabel(val))
    end, Compat.GetChannelLabel(cfg.announceChannel))
    chDrop:SetPoint("LEFT", autoBtn, "RIGHT", 10, 0)

    local annBtn = W.CreateButton(bar, FRT.L.BA_BTN_ANNOUNCE, 84, 26, function()
        self:Announce(cfg.announceChannel)
    end, "accent")
    annBtn:SetPoint("LEFT", chDrop, "RIGHT", 6, 0)

    local noteBtn = W.CreateButton(bar, FRT.L.BA_BTN_TO_NOTE, 100, 26, function()
        self:SendToNote()
    end, "default")
    noteBtn:SetPoint("LEFT", annBtn, "RIGHT", 8, 0)

    local clearBtn = W.CreateButton(bar, FRT.L.CLEAR, 58, 26, function()
        self:ClearAll()
    end, "danger")
    clearBtn:SetPoint("LEFT", noteBtn, "RIGHT", 8, 0)

    local countLbl = W.CreateLabel(bar, "", 11, Theme.COLORS.TEXT_DIM, "RIGHT")
    countLbl:SetPoint("RIGHT", -12, 0)
    self.countLbl = countLbl

    -- Scrollable 2-column class cards
    local sf = W.CreateScrollFrame(parent)
    sf:SetPoint("TOPLEFT", 16, -62)
    sf:SetPoint("BOTTOMRIGHT", -16, 12)
    self.sf = sf

    local content = sf.content
    local colCards = { {}, {} }
    local rowH = 34
    local headerH = 26
    local padBottom = 8
    local gapY = 10
    local gapX = 10

    -- Lay out groups in 2 balanced columns
    local colY = { 0, 0 }
    local placed = {}

    for gi = 1, #GROUPS do
        local grp = GROUPS[gi]
        local col = (colY[1] <= colY[2]) and 1 or 2
        local cardH = headerH + (#grp.slots * rowH) + padBottom

        local card = W.CreateCard(content, nil, cardH, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)

        -- Class accent bar on card header
        local cr, cg, cb = Compat.GetClassColor(grp.class)
        local hdrBar = CreateFrame("Frame", nil, card)
        hdrBar:SetHeight(headerH)
        hdrBar:SetPoint("TOPLEFT", 0, 0)
        hdrBar:SetPoint("TOPRIGHT", 0, 0)
        Theme:SetBackdrop(hdrBar, { cr * 0.16, cg * 0.16, cb * 0.16, 0.85 }, Theme.COLORS.BORDER, 1)

        local stripe = hdrBar:CreateTexture(nil, "OVERLAY")
        stripe:SetSize(3, headerH - 8)
        stripe:SetPoint("LEFT", 6, 0)
        stripe:SetColorTexture(cr, cg, cb, 0.95)

        local titleLbl = W.CreateLabel(hdrBar, P(grp.titleZH, grp.titleEN), 11, { cr, cg, cb, 1 })
        titleLbl:SetPoint("LEFT", 16, 0)

        for si = 1, #grp.slots do
            local slot = grp.slots[si]
            local row = CreateFrame("Frame", nil, card)
            row:SetHeight(rowH)
            row:SetPoint("TOPLEFT", 4, -(headerH + (si - 1) * rowH))
            row:SetPoint("TOPRIGHT", -4, -(headerH + (si - 1) * rowH))
            if si % 2 == 0 then
                Theme:SetBackdrop(row, Theme.COLORS.BG_ROW_EVEN, { 1, 1, 1, 0.02 }, 1)
            end

            local ico = row:CreateTexture(nil, "ARTWORK")
            ico:SetSize(22, 22)
            ico:SetPoint("LEFT", 6, 0)
            ico:SetTexture(slot.icon)
            ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)

            local nameLbl = W.CreateLabel(row, P(slot.nameZH, slot.nameEN), 11, Theme.COLORS.TEXT)
            nameLbl:SetPoint("LEFT", 34, 6)
            nameLbl:SetPoint("RIGHT", -190, 6)
            nameLbl:SetJustifyH("LEFT")

            local hintLbl = W.CreateLabel(row, P(slot.hintZH, slot.hintEN), 10, Theme.COLORS.TEXT_MUTED)
            hintLbl:SetPoint("LEFT", 34, -7)
            hintLbl:SetPoint("RIGHT", -190, -7)
            hintLbl:SetJustifyH("LEFT")

            local drop
            drop = W.CreateDropdown(row, 180, 24, function()
                local items = {}
                local eligible = GetEligibleMembers(slot)
                local curNorm = cfg.assignments[slot.id]

                items[#items + 1] = {
                    text = "|cff9ca3af" .. FRT.L.BA_CLEAR_SLOT .. "|r",
                    value = "__CLEAR__",
                    selected = (not curNorm or curNorm == ""),
                }

                if #eligible == 0 then
                    items[#items + 1] = {
                        text = "|cff6b7280" .. FRT.L.BA_NO_MEMBER .. "|r",
                        isHeader = true,
                    }
                else
                    for _, entry in ipairs(eligible) do
                        local label = FormatMemberLabel(entry.member, entry.specName)
                        if slot.exclusiveGroup then
                            for _, g2 in ipairs(GROUPS) do
                                for _, s2 in ipairs(g2.slots) do
                                    if s2.id ~= slot.id and s2.exclusiveGroup == slot.exclusiveGroup and cfg.assignments[s2.id] == entry.norm then
                                        label = label .. " |cffeab308[" .. P("同系", "Same") .. "]|r"
                                        break
                                    end
                                end
                            end
                        end
                        items[#items + 1] = {
                            text = label,
                            value = entry.norm,
                            selected = (curNorm == entry.norm),
                        }
                    end
                end
                return items
            end, function(val)
                if val == "__CLEAR__" then
                    cfg.assignments[slot.id] = nil
                else
                    if slot.exclusiveGroup then
                        for _, g2 in ipairs(GROUPS) do
                            for _, s2 in ipairs(g2.slots) do
                                if s2.id ~= slot.id and s2.exclusiveGroup == slot.exclusiveGroup and cfg.assignments[s2.id] == val then
                                    cfg.assignments[s2.id] = nil
                                    local oldLabel = P(s2.nameZH, s2.nameEN):match("^(.-)%s*%(") or P(s2.nameZH, s2.nameEN)
                                    Compat.Print(P("已自动解除该成员的同系冲突分配: " .. oldLabel, "Cleared conflicting same-element duty: " .. oldLabel))
                                end
                            end
                        end
                    end
                    cfg.assignments[slot.id] = val
                end
                self:Refresh()
            end, "|cff6b7280" .. FRT.L.BA_UNASSIGNED .. "|r")
            drop:SetPoint("RIGHT", -6, 0)

            self.slotWidgets[slot.id] = {
                slot = slot,
                row = row,
                drop = drop,
            }
        end

        placed[#placed + 1] = {
            card = card,
            col = col,
            y = colY[col],
        }
        colY[col] = colY[col] + cardH + gapY
        colCards[col][#colCards[col] + 1] = card
    end

    local function LayoutCards()
        local w = sf:GetWidth() or 800
        local usableW = math.max(520, w - 12)
        local colW = math.floor((usableW - gapX) / 2)
        for i = 1, #placed do
            local p = placed[i]
            local x = (p.col == 1) and 0 or (colW + gapX)
            p.card:ClearAllPoints()
            p.card:SetPoint("TOPLEFT", content, "TOPLEFT", x, -p.y)
            p.card:SetWidth(colW)
        end
        local maxH = math.max(colY[1], colY[2]) + 10
        content:SetWidth(usableW)
        content:SetHeight(math.max(120, maxH))
        sf:UpdateThumb()
    end

    sf:SetScript("OnSizeChanged", LayoutCards)
    LayoutCards()
    self:Refresh()
end
