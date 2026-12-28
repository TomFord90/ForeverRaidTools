local _, FRT = ...

local RaidCheck = {}
FRT.RaidCheck = RaidCheck

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

local MANA_CLASSES = {
    MAGE = true, WARLOCK = true, PRIEST = true, SHAMAN = true, PALADIN = true, DRUID = true, HUNTER = true,
}

local function IsManaClass(classToken)
    return (classToken and MANA_CLASSES[classToken]) == true
end

-- Verified WoW Forever buff spell IDs (sourced from EllesmereUI_BuffPresets.lua)
local MIGHT_IDS = {
    [19740]=true,[19834]=true,[19835]=true,[19836]=true,[19837]=true,[19838]=true,[25291]=true,[25782]=true,[25916]=true,
}

local WISDOM_IDS = {
    [19742]=true,[19850]=true,[19852]=true,[19853]=true,[19854]=true,[25290]=true,[25894]=true,[25918]=true,
}

local MIGHT_WIS_UNION = {}
for id in pairs(MIGHT_IDS) do MIGHT_WIS_UNION[id] = true end
for id in pairs(WISDOM_IDS) do MIGHT_WIS_UNION[id] = true end

local BUFF_FAMILIES = {
    { key = "fort", providerClass = "PRIEST", nameZH = "耐力", nameEN = "Fort", labelZH = "真言术：韧", labelEN = "Power Word: Fortitude", ids = {
        [1243]=true,[1244]=true,[1245]=true,[2791]=true,[10937]=true,[10938]=true,
        [21562]=true,[21564]=true,[450086]=true,
    }},
    { key = "mark", providerClass = "DRUID", nameZH = "爪子", nameEN = "MotW", labelZH = "野性印记", labelEN = "Mark of the Wild", ids = {
        [1126]=true,[5232]=true,[6756]=true,[5234]=true,[8907]=true,[9884]=true,[9885]=true,
        [21849]=true,[21850]=true,
    }},
    { key = "ai", providerClass = "MAGE", nameZH = "智力", nameEN = "Int", labelZH = "奥术智慧", labelEN = "Arcane Intellect", manaOnly = true, ids = {
        [1459]=true,[1460]=true,[1461]=true,[10156]=true,[10157]=true,[23028]=true,
    }},
    { key = "spirit", providerClass = "PRIEST", nameZH = "精神", nameEN = "Spirit", labelZH = "神圣之灵", labelEN = "Divine Spirit", manaOnly = true, ids = {
        [14752]=true,[14818]=true,[14819]=true,[27841]=true,[27681]=true,
    }},
    { key = "kings", providerClass = "PALADIN", nameZH = "王者", nameEN = "Kings", labelZH = "王者祝福", labelEN = "Blessing of Kings", ids = {
        [20217]=true,[25898]=true,[1213408]=true,
    }},
    { key = "might_wis", providerClass = "PALADIN", nameZH = "力量/回蓝", nameEN = "Might/Wis", labelZH = "力量/智慧祝福(回蓝)", labelEN = "Might / Wisdom", ids = MIGHT_WIS_UNION },
}

local function GetExpectedPaladinBlessing(member, paladinCount)
    if (paladinCount or 0) < 2 or not member then return "none" end
    local cls = member.class
    local spec = member.specKey

    -- Hybrid physical + mana specs: Might at 2 Paladins, Both (Might + Wisdom) at 3+ Paladins
    if cls == "HUNTER" or spec == "PALADIN_RET" or spec == "SHAMAN_ENH" or spec == "SHAMAN_TANK" or spec == "DRUID_CAT" then
        return (paladinCount >= 3) and "both" or "might"
    end
    -- Pure physical specs: Might
    if cls == "WARRIOR" or cls == "ROGUE" or spec == "DRUID_BEAR" then
        return "might"
    end
    -- Pure casters / healers / Prot Paladin: Wisdom
    if cls == "MAGE" or cls == "WARLOCK" or cls == "PRIEST"
        or spec == "PALADIN_HOLY" or spec == "PALADIN_PROT"
        or spec == "SHAMAN_ELE" or spec == "SHAMAN_REST"
        or spec == "DRUID_BALANCE" or spec == "DRUID_REST" then
        return "wisdom"
    end
    -- Unscanned hybrid fallback (Druid/Shaman/Paladin without spec data yet)
    return "either"
end

local function EvaluateBuffFamily(fam, res, classCounts)
    local pCount = (type(classCounts) == "table") and (tonumber(classCounts.PALADIN) or 0) or (tonumber(classCounts) or 0)
    if fam.providerClass and type(classCounts) == "table" and (tonumber(classCounts[fam.providerClass]) or 0) < 1 then
        return "na"
    end
    if fam.key == "kings" then
        if pCount < 1 then return "na" end
        return (res.buffs.kings and "ok" or "miss"), "王者", "Kings"
    elseif fam.key == "might_wis" then
        local req = GetExpectedPaladinBlessing(res.member, pCount)
        if req == "none" then return "na" end
        local hasM = (res.hasMight == true)
        local hasW = (res.hasWisdom == true)
        if req == "might" then
            return (hasM and "ok" or "miss"), "力量", "Might"
        elseif req == "wisdom" then
            return (hasW and "ok" or "miss"), "回蓝", "Wisdom"
        elseif req == "either" then
            return ((hasM or hasW) and "ok" or "miss"), "力量/回蓝", "Might/Wis"
        elseif req == "both" then
            if hasM and hasW then return "ok" end
            if not hasM and not hasW then return "miss", "力量/回蓝", "Might/Wis" end
            if not hasM then return "miss", "力量", "Might" end
            return "miss", "回蓝", "Wisdom"
        end
        return "na"
    end
    if fam.manaOnly and not IsManaClass(res.member and res.member.class) then
        return "na"
    end
    return (res.buffs[fam.key] and "ok" or "miss"), (fam.annZH or fam.nameZH), (fam.annEN or fam.nameEN)
end

local CHECK_ITEMS = {
    { key = "flask",  nameZH = "合剂", nameEN = "Flask",  annZH = "合剂", annEN = "Flask" },
    { key = "elixir", nameZH = "药剂", nameEN = "Elixir", annZH = "药剂", annEN = "Elixir" },
    { key = "food",   nameZH = "食物", nameEN = "Food",   annZH = "食物", annEN = "Food" },
}
for _, fam in ipairs(BUFF_FAMILIES) do
    CHECK_ITEMS[#CHECK_ITEMS + 1] = fam
end

local FLASK_IDS = {
    [17626]=true,[17627]=true,[17628]=true,[17629]=true,
    [1213886]=true,[1213892]=true,[1213901]=true,[1213897]=true,[1213904]=true,[1213914]=true,
}

local ELIXIR_IDS = {
    [17538]=true,[17539]=true,[17535]=true,[11474]=true,[11348]=true,[11371]=true,
    [11405]=true,[11406]=true,[26276]=true,[7844]=true,[21920]=true,[17038]=true,
    [24363]=true,[11334]=true,[17537]=true,[11390]=true,[11396]=true,[11349]=true,[11328]=true,
}

local FOOD_IDS = {
    [18192]=true,[24799]=true,[18194]=true,[22730]=true,[25661]=true,[18141]=true,[18125]=true,
    [22790]=true,[22789]=true,[25804]=true,[18222]=true,[19705]=true,[19706]=true,[19708]=true,
    [19709]=true,[19710]=true,[19711]=true,[24870]=true,[25694]=true,[25941]=true,
}

local function EnsureCfg()
    if not (FRT.DB and FRT.DB.global) then
        return {
            autoScanOnReadyCheck = true,
            autoAnnounceOnReadyCheck = false,
            popupOnReadyCheck = true,
            popupOnlyMissing = true,
            onlyShowMissing = false,
            announceChannel = "AUTO",
            announceItems = { flask = true, elixir = true, food = true, fort = true, mark = true, ai = true, spirit = false, kings = true, might_wis = true },
        }
    end
    FRT.DB.global.raidCheck = FRT.DB.global.raidCheck or {}
    local c = FRT.DB.global.raidCheck
    if c.autoScanOnReadyCheck == nil then c.autoScanOnReadyCheck = true end
    if c.autoAnnounceOnReadyCheck == nil then c.autoAnnounceOnReadyCheck = false end
    if c.popupOnReadyCheck == nil then c.popupOnReadyCheck = true end
    if c.popupOnlyMissing == nil then c.popupOnlyMissing = true end
    if c.onlyShowMissing == nil then c.onlyShowMissing = false end
    c.announceChannel = c.announceChannel or "AUTO"
    c.announceItems = c.announceItems or { flask = true, elixir = true, food = true, fort = true, mark = true, ai = true, spirit = false, kings = true, might_wis = true }
    if c.announceItems.elixir == nil then
        c.announceItems.elixir = (c.announceItems.flask == true)
    end
    return c
end

RaidCheck.results = {}
RaidCheck.classCounts = {}
RaidCheck.rows = {}
RaidCheck.rcState = {
    active = false,
    preview = false,
    endTime = 0,
    status = {},
}
RaidCheck.popupRows = {}
RaidCheck._popupRefreshPending = false

local function ScanUnitBuffs(unit)
    local found = { flask = false, elixir = false, food = false, hasMight = false, hasWisdom = false, buffs = {} }
    if not unit or not UnitExists(unit) then return found end
    if not _G.C_UnitAuras or type(_G.C_UnitAuras.GetBuffDataByIndex) ~= "function" then return found end

    for i = 1, 40 do
        local ok, aura = pcall(_G.C_UnitAuras.GetBuffDataByIndex, unit, i, "HELPFUL")
        if not ok or not aura then break end
        local sid = Compat.SafeValue(aura.spellId)
        local nm = Compat.SafeValue(aura.name) or ""
        if sid then
            if FLASK_IDS[sid] then found.flask = true end
            if ELIXIR_IDS[sid] then found.elixir = true end
            if FOOD_IDS[sid] then found.food = true end
            if MIGHT_IDS[sid] then found.hasMight = true end
            if WISDOM_IDS[sid] then found.hasWisdom = true end
            for _, fam in ipairs(BUFF_FAMILIES) do
                if fam.ids[sid] then found.buffs[fam.key] = true end
            end
        end
        if type(nm) == "string" and nm ~= "" then
            if not found.flask and (nm:find("合剂") or nm:find("Flask")) then
                found.flask = true
            end
            if not found.elixir and not nm:find("合剂") and not nm:find("Flask") and not nm:find("茶") and not nm:find("Tea") then
                if nm:find("药剂") or nm:find("Elixir")
                    or nm:find("火酒") or nm:find("Firewater")
                    or nm:find("魔血") or nm:find("Mageblood")
                    or nm:find("密集阵") or nm:find("Phalanx")
                    or nm:find("暗影之力") or nm:find("Shadow Power")
                    or nm:find("冰霜之力") or nm:find("Frost Power")
                    or nm:find("自然能量") or nm:find("Nature Power")
                    or nm:find("神圣能量") or nm:find("Holy Power")
                    or nm:find("火力") or nm:find("Firepower")
                    or nm:find("阿尔萨斯的礼物") or nm:find("Gift of Arthas")
                    or nm:find("强效护甲") or nm:find("Greater Armor")
                    or nm:find("猫鼬") or nm:find("Mongoose")
                    or nm:find("强效奥法") or nm:find("Greater Arcane") then
                    found.elixir = true
                end
            end
            if not found.food and (nm:find("进食充分") or nm:find("Well Fed")) then
                found.food = true
            end
        end
    end
    return found
end

function RaidCheck:Init()
    EnsureCfg()
    FRT.MainFrame:RegisterPage({
        key = "check",
        title = FRT.L.PAGE_CHECK,
        section = "core",
        build = function(parent) self:BuildUI(parent) end,
        onShow = function(subTab)
            local target = (subTab == "assign") and "assign" or "status"
            if subTab and self.SelectSubTab then
                self:SelectSubTab(target)
            elseif self.activeSubTab == "assign" then
                if FRT.BuffAssign and FRT.BuffAssign.Refresh then
                    FRT.BuffAssign:Refresh()
                end
            else
                self:RunCheck(false)
            end
        end,
    })

    FRT:RegisterEvent("READY_CHECK", function(_, initiatorName, timeLeft)
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.raidCheck or {}
        self.rcState.active = true
        self.rcState.preview = false
        self.rcState.endTime = Compat.TimeNow() + (tonumber(timeLeft) or 35)
        self:CollectReadyStatuses(initiatorName)

        local wantPopup = (cfg.popupOnReadyCheck ~= false) and Compat.IsLeaderOrAssist() and not Compat.InCombat()
        local wantAutoAnn = (cfg.autoAnnounceOnReadyCheck == true) and not Compat.InCombat()
        if wantPopup then
            self:ShowReadyCheckPopup(false)
            if wantAutoAnn then
                self:AnnounceResults(true)
            end
        elseif wantAutoAnn then
            self:RunCheck(false)
            self:AnnounceResults(true)
        elseif cfg.autoScanOnReadyCheck ~= false and not Compat.InCombat() then
            if FRT.MainFrame and FRT.MainFrame.frame and FRT.MainFrame.frame:IsShown() and FRT.MainFrame.activeKey == "check" then
                self:RunCheck(false)
            end
        end
    end)

    FRT:RegisterEvent("READY_CHECK_CONFIRM", function(_, unitTarget, isReady)
        if not unitTarget then return end
        local rawName = Compat.SafeValue(UnitName(unitTarget))
        local norm = rawName and Compat.NormalizeName(rawName)
        if norm then
            self.rcState.status[norm] = isReady and "ready" or "notready"
        end
        if self.rcPopup and self.rcPopup:IsShown() then
            self:RefreshReadyCheckPopup()
        end
    end)

    FRT:RegisterEvent("READY_CHECK_FINISHED", function()
        self.rcState.active = false
        if self.rcPopup and self.rcPopup.SetScript then
            self.rcPopup:SetScript("OnUpdate", nil)
        end
        if self.rcPopup and self.rcPopup:IsShown() then
            self:RefreshReadyCheckPopup()
        end
    end)

    FRT:RegisterEvent("UNIT_AURA", function(_, unit)
        if self._liveRefreshPending or not self:IsStatusVisible() then return end
        if type(unit) == "string" and (unit == "player" or unit:sub(1, 4) == "raid" or unit:sub(1, 5) == "party") then
            self:ScheduleLiveRefresh(0.35)
        end
    end)

    FRT:RegisterEvent("GROUP_ROSTER_UPDATE", function()
        if self:IsStatusVisible() then
            self:ScheduleLiveRefresh(0.35)
        end
    end)

    FRT:RegisterEvent("UNIT_CONNECTION", function(_, unit)
        if self._liveRefreshPending or not self:IsStatusVisible() then return end
        if type(unit) == "string" and (unit:sub(1, 4) == "raid" or unit:sub(1, 5) == "party") then
            self:ScheduleLiveRefresh(0.35)
        end
    end)

    FRT:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if self:IsStatusVisible() then
            self:ScheduleLiveRefresh(0.2)
        end
    end)

    FRT:RegisterEvent("ZONE_CHANGED_NEW_AREA", function()
        if self:IsStatusVisible() then
            self:ScheduleLiveRefresh(0.4)
        end
    end)

    FRT:RegisterCallback("FRT_ROSTER_CHANGED", function()
        if self:IsStatusVisible() then
            self:ScheduleLiveRefresh(0.25)
        end
    end)

    FRT:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if self.rcPopup and self.rcPopup:IsShown() then
            self.rcPopup:Hide()
        end
    end)
end

function RaidCheck:IsStatusVisible()
    local popupVis = (self.rcPopup and self.rcPopup:IsShown()) and true or false
    local pageVis = (self.statusContainer and self.statusContainer:IsVisible()) and true or false
    return popupVis or pageVis
end

function RaidCheck:ScheduleLiveRefresh(delay)
    if self._liveRefreshPending then return end
    self._liveRefreshPending = true
    C_Timer.After(delay or 0.35, function()
        self._liveRefreshPending = false
        if self:IsStatusVisible() and not Compat.InCombat() then
            self:RunCheck(false)
        end
    end)
end

function RaidCheck:CollectReadyStatuses(initiatorName)
    wipe(self.rcState.status)
    local initNorm = initiatorName and Compat.NormalizeName(initiatorName) or nil
    if initNorm then
        self.rcState.status[initNorm] = "ready"
    end

    local members = FRT.TalentScanner and FRT.TalentScanner:GetRaidMembers() or {}
    for i = 1, #members do
        local m = members[i]
        local norm = Compat.NormalizeName(m.name) or m.name
        if not m.isMock and m.unit and UnitExists(m.unit) and type(_G.GetReadyCheckStatus) == "function" then
            local ok, st = pcall(_G.GetReadyCheckStatus, m.unit)
            if ok and (st == "ready" or st == "notready" or st == "waiting") then
                self.rcState.status[norm] = st
            end
        end
        if not self.rcState.status[norm] then
            if m.isMock then
                if i % 7 == 0 then
                    self.rcState.status[norm] = "notready"
                elseif i % 5 == 0 then
                    self.rcState.status[norm] = "waiting"
                else
                    self.rcState.status[norm] = "ready"
                end
            elseif norm == initNorm then
                self.rcState.status[norm] = "ready"
            else
                self.rcState.status[norm] = "waiting"
            end
        end
    end
end

function RaidCheck:SchedulePopupRefresh()
    self:ScheduleLiveRefresh(0.35)
end

function RaidCheck:FormatSelectedItems(itemsMap)
    local picked = {}
    if type(itemsMap) == "table" then
        for i = 1, #CHECK_ITEMS do
            local it = CHECK_ITEMS[i]
            if itemsMap[it.key] then
                picked[#picked + 1] = P(it.nameZH, it.nameEN)
            end
        end
    end
    if #picked == 0 then
        return P("请勾选通报项...", "Select buffs...")
    elseif #picked == #CHECK_ITEMS then
        return P("全部 (" .. #CHECK_ITEMS .. "项)", "All (" .. #CHECK_ITEMS .. ")")
    elseif #picked <= 2 then
        return table.concat(picked, ", ")
    end
    return picked[1] .. ", " .. picked[2] .. " +" .. (#picked - 2)
end

local function ComputeRowHasMissing(res, itemsMap, classCounts)
    if type(itemsMap) ~= "table" then
        return (not res.flask) or (not res.elixir) or (not res.food)
    end
    if itemsMap.flask and not res.flask then return true end
    if itemsMap.elixir and not res.elixir then return true end
    if itemsMap.food and not res.food then return true end
    for _, fam in ipairs(BUFF_FAMILIES) do
        if itemsMap[fam.key] then
            local state = EvaluateBuffFamily(fam, res, classCounts)
            if state == "miss" then
                return true
            end
        end
    end
    return false
end

local function CollectMissingLabels(res, itemsMap, classCounts)
    local miss = {}
    if type(itemsMap) ~= "table" then return miss end
    for i = 1, #CHECK_ITEMS do
        local it = CHECK_ITEMS[i]
        if itemsMap[it.key] then
            local shortLbl = P(it.annZH or it.nameZH, it.annEN or it.nameEN)
            if it.key == "flask" then
                if not res.flask then miss[#miss + 1] = shortLbl end
            elseif it.key == "elixir" then
                if not res.elixir then miss[#miss + 1] = shortLbl end
            elseif it.key == "food" then
                if not res.food then miss[#miss + 1] = shortLbl end
            else
                local state, missZH, missEN = EvaluateBuffFamily(it, res, classCounts)
                if state == "miss" then
                    miss[#miss + 1] = P(missZH or shortLbl, missEN or shortLbl)
                end
            end
        end
    end
    return miss
end

local function GetCurrentInstanceContext()
    local inInst, instType = false, nil
    if type(_G.IsInInstance) == "function" then
        local ok, ii, it = pcall(_G.IsInInstance)
        if ok then
            inInst = (ii == true)
            instType = it
        end
    end
    if not inInst then
        return { inInstance = false }
    end

    local instName, instID
    if type(_G.GetInstanceInfo) == "function" then
        local ok, nm, _, _, _, _, _, _, id = pcall(_G.GetInstanceInfo)
        if ok then
            instName = Compat.SafeValue(nm)
            instID = Compat.SafeValue(id)
        end
    end

    local realZone
    if type(_G.GetRealZoneText) == "function" then
        local ok, rz = pcall(_G.GetRealZoneText)
        if ok then realZone = Compat.SafeValue(rz) end
    end

    local myMapID, myParentMapID
    if _G.C_Map and type(_G.C_Map.GetBestMapForUnit) == "function" then
        local ok, m = pcall(_G.C_Map.GetBestMapForUnit, "player")
        if ok then myMapID = Compat.SafeValue(m) end
        if myMapID and type(_G.C_Map.GetMapInfo) == "function" then
            local okI, info = pcall(_G.C_Map.GetMapInfo, myMapID)
            if okI and type(info) == "table" then
                myParentMapID = Compat.SafeValue(info.parentMapID)
            end
        end
    end

    local myPosMapID
    if type(_G.UnitPosition) == "function" then
        local ok, _, _, _, pm = pcall(_G.UnitPosition, "player")
        if ok then myPosMapID = Compat.SafeValue(pm) end
    end

    return {
        inInstance = true,
        instType = instType,
        instName = instName,
        instID = instID,
        realZone = realZone,
        myMapID = myMapID,
        myParentMapID = myParentMapID,
        myPosMapID = myPosMapID,
    }
end

local function IsMemberInCurrentInstance(m, ctx)
    if not m then return false end
    if m.isMock or not ctx or not ctx.inInstance then return true end
    if m.unit and type(_G.UnitIsUnit) == "function" and _G.UnitIsUnit(m.unit, "player") then
        return true
    end
    if m.online == false then return false end
    if m.unit and type(_G.UnitIsConnected) == "function" and not _G.UnitIsConnected(m.unit) then
        return false
    end
    if m.unit and type(_G.UnitIsVisible) == "function" and _G.UnitIsVisible(m.unit) then
        return true
    end

    if IsInRaid() and m.raidIndex and type(_G.GetRaidRosterInfo) == "function" then
        local ok, _, _, _, _, _, _, zone = pcall(_G.GetRaidRosterInfo, m.raidIndex)
        zone = ok and Compat.SafeValue(zone) or nil
        if type(zone) == "string" and zone ~= "" then
            if (ctx.instName and ctx.instName ~= "" and zone == ctx.instName)
                or (ctx.realZone and ctx.realZone ~= "" and zone == ctx.realZone) then
                return true
            end
            return false
        end
    end

    if m.unit and _G.C_Map and type(_G.C_Map.GetBestMapForUnit) == "function" then
        local ok, uMap = pcall(_G.C_Map.GetBestMapForUnit, m.unit)
        uMap = ok and Compat.SafeValue(uMap) or nil
        if uMap and ctx.myMapID then
            if uMap == ctx.myMapID then return true end
            if type(_G.C_Map.GetMapInfo) == "function" then
                local okI, info = pcall(_G.C_Map.GetMapInfo, uMap)
                local uParent = okI and type(info) == "table" and Compat.SafeValue(info.parentMapID) or nil
                if uParent and uParent > 0 and ctx.myParentMapID and ctx.myParentMapID > 0 and uParent == ctx.myParentMapID then
                    return true
                end
            end
            return false
        elseif ctx.myMapID and not uMap then
            return false
        end
    end

    if m.unit and ctx.myPosMapID and type(_G.UnitPosition) == "function" then
        local ok, _, _, _, uPosMap = pcall(_G.UnitPosition, m.unit)
        uPosMap = ok and Compat.SafeValue(uPosMap) or nil
        if uPosMap then
            return (uPosMap == ctx.myPosMapID)
        end
    end

    return false
end

function RaidCheck:RunCheck(announce)
    local cfg = EnsureCfg()
    local members = FRT.TalentScanner and FRT.TalentScanner:GetRaidMembers() or {}
    wipe(self.results)

    local ordered = {}
    for i = 1, #members do
        local m = members[i]
        ordered[#ordered + 1] = {
            member = m,
            subgroup = tonumber(m.subgroup) or 1,
            raidIndex = m.raidIndex or i,
            orderIdx = i,
        }
    end
    table.sort(ordered, function(a, b)
        if a.subgroup ~= b.subgroup then return a.subgroup < b.subgroup end
        if a.raidIndex ~= b.raidIndex then return a.raidIndex < b.raidIndex end
        return a.orderIdx < b.orderIdx
    end)

    local groupSlots = {}
    for i = 1, #ordered do
        local o = ordered[i]
        local g = o.subgroup
        groupSlots[g] = (groupSlots[g] or 0) + 1
        o.slotInGroup = groupSlots[g]
        o.posTag = g .. "-" .. o.slotInGroup
    end

    local instCtx = GetCurrentInstanceContext()
    self.skippedOutsideCount = 0
    local inInstanceList = {}
    local classCounts = {}

    for i = 1, #ordered do
        local o = ordered[i]
        local m = o.member
        if IsMemberInCurrentInstance(m, instCtx) then
            inInstanceList[#inInstanceList + 1] = o
            if m.class then
                classCounts[m.class] = (classCounts[m.class] or 0) + 1
            end
        else
            self.skippedOutsideCount = self.skippedOutsideCount + 1
        end
    end
    local paladinCount = classCounts.PALADIN or 0
    self.classCounts = classCounts
    self.paladinCount = paladinCount

    for i = 1, #inInstanceList do
        local o = inInstanceList[i]
        local m = o.member
        local status
        if m.isMock then
            local hasM = (o.orderIdx % 6 ~= 0)
            local hasW = (o.orderIdx % 5 ~= 0)
            status = {
                flask = (o.orderIdx % 3 ~= 0),
                elixir = (o.orderIdx % 4 ~= 1),
                food = (o.orderIdx % 4 ~= 0),
                hasMight = hasM,
                hasWisdom = hasW,
                buffs = {
                    fort = (o.orderIdx % 5 ~= 0),
                    mark = true,
                    ai = IsManaClass(m.class) and (o.orderIdx % 6 ~= 1) or false,
                    spirit = IsManaClass(m.class) and (o.orderIdx % 4 ~= 1) or false,
                    kings = true,
                    might_wis = (hasM or hasW),
                },
            }
        else
            status = ScanUnitBuffs(m.unit)
        end

        local row = {
            member = m,
            subgroup = o.subgroup,
            raidIndex = o.raidIndex,
            orderIdx = o.orderIdx,
            slotInGroup = o.slotInGroup,
            posTag = o.posTag,
            flask = status.flask,
            elixir = status.elixir,
            food = status.food,
            hasMight = (status.hasMight == true),
            hasWisdom = (status.hasWisdom == true),
            buffs = status.buffs,
            hasMissing = false,
        }
        row.hasMissing = ComputeRowHasMissing(row, cfg.announceItems, classCounts)
        self.results[#self.results + 1] = row
    end

    if self.fmtHint then
        local palHint = P(" / 圣骑: " .. paladinCount .. "人", " / Pal: " .. paladinCount)
        if self.skippedOutsideCount > 0 then
            self.fmtHint:SetText(P(
                "仅检当前副本（已忽略 " .. self.skippedOutsideCount .. " 名副本外/离线）",
                "Instance only (" .. self.skippedOutsideCount .. " outside/offline skipped)"
            ) .. palHint)
        else
            self.fmtHint:SetText(P(
                "按 1-1 / 2-2 队伍顺序通报谁缺什么",
                "1-1 / 2-2 order"
            ) .. palHint)
        end
    end

    if self.RenderRows then self:RenderRows() end
    if self.rcPopup and self.rcPopup:IsShown() and self.RefreshReadyCheckPopup then
        self:RefreshReadyCheckPopup()
    end

    if announce then
        self:AnnounceResults(false)
    end
end

function RaidCheck:AnnounceResults(silentOnEmpty)
    local cfg = EnsureCfg()
    local itemsMap = cfg.announceItems or {}
    local hasAnySelected = false
    for _, it in ipairs(CHECK_ITEMS) do
        if itemsMap[it.key] then hasAnySelected = true; break end
    end
    if not hasAnySelected then
        if not silentOnEmpty then
            Compat.Print(P("请先在「通报内容」中勾选至少一项要通报的 Buff/药剂/食物。", "Please select at least one item to announce."))
        end
        return
    end

    local entries = {}
    for i = 1, #self.results do
        local res = self.results[i]
        local miss = CollectMissingLabels(res, itemsMap, self.classCounts)
        if #miss > 0 then
            local m = res.member
            local nameStr = (m and (m.shortName or Compat.ShortName(m.name or ""))) or "?"
            local tag = res.posTag or ((res.subgroup or 1) .. "-" .. (res.slotInGroup or 1))
            entries[#entries + 1] = P(
                tag .. " " .. nameStr .. "(缺" .. table.concat(miss, "/") .. ")",
                tag .. " " .. nameStr .. "(" .. table.concat(miss, "/") .. ")"
            )
        end
    end

    local prefix = FRT.L.RC_ANN_PREFIX
    local lines = {}
    local cur = prefix
    for i = 1, #entries do
        local e = entries[i]
        local sep = (cur == prefix) and "" or "; "
        if #cur + #sep + #e > 225 and cur ~= prefix then
            lines[#lines + 1] = cur
            cur = prefix .. e
        else
            cur = cur .. sep .. e
        end
    end
    if #entries > 0 then
        lines[#lines + 1] = cur
    else
        lines[1] = prefix .. P("已勾选项目全员已齐！", "All selected buffs are covered!")
    end

    Compat.SendChatLines(cfg.announceChannel or "AUTO", lines)
end

function RaidCheck:BuildUI(parent)
    local cfg = EnsureCfg()

    local pStatus = CreateFrame("Frame", nil, parent)
    pStatus:SetPoint("TOPLEFT", 0, -40)
    pStatus:SetPoint("BOTTOMRIGHT", 0, 0)
    self.statusContainer = pStatus

    local pAssign = CreateFrame("Frame", nil, parent)
    pAssign:SetPoint("TOPLEFT", 0, -40)
    pAssign:SetPoint("BOTTOMRIGHT", 0, 0)
    pAssign:Hide()

    local subBar
    local function SwitchSubTab(key)
        local target = (key == "assign") and "assign" or "status"
        self.activeSubTab = target
        pStatus:SetShown(target == "status")
        pAssign:SetShown(target == "assign")
        if subBar then subBar:SetActive(target) end
        if target == "assign" then
            if FRT.BuffAssign and FRT.BuffAssign.Refresh then
                FRT.BuffAssign:Refresh()
            end
        else
            self:RunCheck(false)
        end
    end
    self.SelectSubTab = SwitchSubTab

    subBar = W.CreateSubTabs(parent, {
        { key = "status", label = FRT.L.RC_TAB_STATUS },
        { key = "assign", label = FRT.L.RC_TAB_ASSIGN },
    }, SwitchSubTab)
    subBar:SetPoint("TOPLEFT", 16, -4)
    subBar:SetPoint("TOPRIGHT", -16, -4)
    subBar:SetActive("status")
    self.activeSubTab = "status"

    if FRT.BuffAssign and FRT.BuffAssign.BuildUI then
        FRT.BuffAssign:BuildUI(pAssign)
    end

    local bar = W.CreateCard(pStatus, nil, 104, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    bar:SetPoint("TOPLEFT", 16, -8)
    bar:SetPoint("TOPRIGHT", -16, -8)

    -- Row 1: Actions
    local scanBtn = W.CreateButton(bar, FRT.L.RC_BTN_SCAN, 86, 26, function()
        self:RunCheck(false)
    end, "accent")
    scanBtn:SetPoint("TOPLEFT", 10, -10)

    local rcBtn = W.CreateButton(bar, FRT.L.RC_BTN_READY, 102, 26, function()
        if _G.C_PartyInfo and type(_G.C_PartyInfo.DoReadyCheck) == "function" then
            pcall(_G.C_PartyInfo.DoReadyCheck)
        elseif type(_G.DoReadyCheck) == "function" then
            pcall(_G.DoReadyCheck)
        end
    end, "default")
    rcBtn:SetPoint("LEFT", scanBtn, "RIGHT", 8, 0)

    local annBtn = W.CreateButton(bar, FRT.L.RC_BTN_ANNOUNCE, 102, 26, function()
        self:RunCheck(true)
    end, "accent")
    annBtn:SetPoint("LEFT", rcBtn, "RIGHT", 8, 0)

    local previewPopupBtn = W.CreateButton(bar, FRT.L.RC_POPUP_PREVIEW, 76, 26, function()
        self:ShowReadyCheckPopup(true)
    end, "default")
    previewPopupBtn:SetPoint("LEFT", annBtn, "RIGHT", 8, 0)

    local onlyMissLbl = W.CreateLabel(bar, FRT.L.RC_ONLY_MISSING, 11, Theme.COLORS.TEXT_DIM)
    onlyMissLbl:SetPoint("TOPRIGHT", -56, -16)

    local onlyMissToggle = W.CreateToggle(bar, cfg.onlyShowMissing == true, function(v)
        cfg.onlyShowMissing = v
        if self.RenderRows then self:RenderRows() end
    end)
    onlyMissToggle:SetPoint("TOPRIGHT", -10, -12)

    local popupOnRCToggle = W.CreateToggle(bar, cfg.popupOnReadyCheck ~= false, function(v)
        cfg.popupOnReadyCheck = v
    end)
    popupOnRCToggle:SetPoint("RIGHT", onlyMissLbl, "LEFT", -12, 0)

    local popupOnRCLbl = W.CreateLabel(bar, FRT.L.RC_POPUP_TOGGLE, 11, Theme.COLORS.TEXT_DIM)
    popupOnRCLbl:SetPoint("RIGHT", popupOnRCToggle, "LEFT", -6, 0)

    local function RefreshMissingFlags()
        for i = 1, #self.results do
            self.results[i].hasMissing = ComputeRowHasMissing(self.results[i], cfg.announceItems, self.classCounts)
        end
        if self.RenderRows then self:RenderRows() end
        if self.rcPopup and self.rcPopup:IsShown() and self.RefreshReadyCheckPopup then
            self:RefreshReadyCheckPopup()
        end
    end

    -- Row 2: Selectable Buffs + Target Channel + Quick Presets
    local itemsLbl = W.CreateLabel(bar, P("通报内容:", "Buffs:"), 11, Theme.COLORS.TEXT_DIM)
    itemsLbl:SetPoint("TOPLEFT", 12, -49)

    local itemsDrop
    itemsDrop = W.CreateMultiDropdown(bar, 200, 24, function()
        local out = {}
        for i = 1, #CHECK_ITEMS do
            local it = CHECK_ITEMS[i]
            out[#out + 1] = {
                text = P(it.nameZH, it.nameEN),
                value = it.key,
                checked = cfg.announceItems[it.key] == true,
            }
        end
        return out
    end, function(key, isChecked)
        cfg.announceItems[key] = isChecked and true or false
        RefreshMissingFlags()
    end, function()
        return self:FormatSelectedItems(cfg.announceItems)
    end, self:FormatSelectedItems(cfg.announceItems))
    itemsDrop:SetPoint("LEFT", itemsLbl, "RIGHT", 6, 0)

    local chLbl = W.CreateLabel(bar, P("频道:", "Channel:"), 11, Theme.COLORS.TEXT_DIM)
    chLbl:SetPoint("LEFT", itemsDrop, "RIGHT", 14, 0)

    local chDrop
    chDrop = W.CreateDropdown(bar, 152, 24, function()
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
        local txt = item.text or Compat.GetChannelLabel(val)
        chDrop:SetText(txt)
        if self.popupChDrop then self.popupChDrop:SetText(txt) end
    end, Compat.GetChannelLabel(cfg.announceChannel))
    chDrop:SetPoint("LEFT", chLbl, "RIGHT", 6, 0)
    self.mainChDrop = chDrop

    local presetConsBtn = W.CreateButton(bar, P("仅消耗品", "Cons"), 74, 24, function()
        for i = 1, #CHECK_ITEMS do
            local k = CHECK_ITEMS[i].key
            cfg.announceItems[k] = (k == "flask" or k == "elixir" or k == "food")
        end
        itemsDrop:SetText(self:FormatSelectedItems(cfg.announceItems))
        RefreshMissingFlags()
    end, "default")
    presetConsBtn:SetPoint("TOPRIGHT", -10, -43)

    local presetAllBtn = W.CreateButton(bar, P("全选", "All"), 54, 24, function()
        for i = 1, #CHECK_ITEMS do
            cfg.announceItems[CHECK_ITEMS[i].key] = true
        end
        itemsDrop:SetText(self:FormatSelectedItems(cfg.announceItems))
        RefreshMissingFlags()
    end, "default")
    presetAllBtn:SetPoint("RIGHT", presetConsBtn, "LEFT", -6, 0)

    -- Row 3: Auto-announce on Ready Check + format hint
    local autoAnnToggle = W.CreateToggle(bar, cfg.autoAnnounceOnReadyCheck == true, function(v)
        cfg.autoAnnounceOnReadyCheck = v
    end)
    autoAnnToggle:SetPoint("TOPLEFT", 12, -76)

    local autoAnnLbl = W.CreateLabel(bar, FRT.L.RC_AUTO_ANNOUNCE, 11, Theme.COLORS.TEXT_DIM)
    autoAnnLbl:SetPoint("LEFT", autoAnnToggle, "RIGHT", 8, 0)

    local fmtHint = W.CreateLabel(bar, P("按 1-1 / 2-2 队伍顺序通报谁缺什么（副本内自动过滤副本外）", "1-1 / 2-2 order (filters out-of-instance players)"), 10, Theme.COLORS.TEXT_MUTED)
    fmtHint:SetPoint("TOPRIGHT", -12, -80)
    self.fmtHint = fmtHint

    -- Table header
    local hdr = W.CreateCard(pStatus, nil, 26, { 0.055, 0.048, 0.042, 0.96 }, Theme.COLORS.BORDER)
    hdr:SetPoint("TOPLEFT", 16, -120)
    hdr:SetPoint("TOPRIGHT", -16, -120)

    local hName = W.CreateLabel(hdr, FRT.L.RC_COL_MEMBER, 11, Theme.COLORS.TEXT_MUTED)
    hName:SetPoint("LEFT", 12, 0)
    local hFlask = W.CreateLabel(hdr, FRT.L.RC_COL_FLASK, 11, Theme.COLORS.TEXT_MUTED, "CENTER")
    hFlask:SetPoint("LEFT", 182, 0); hFlask:SetWidth(46)
    local hElixir = W.CreateLabel(hdr, FRT.L.RC_COL_ELIXIR, 11, Theme.COLORS.TEXT_MUTED, "CENTER")
    hElixir:SetPoint("LEFT", 230, 0); hElixir:SetWidth(46)
    local hFood = W.CreateLabel(hdr, FRT.L.RC_COL_FOOD, 11, Theme.COLORS.TEXT_MUTED, "CENTER")
    hFood:SetPoint("LEFT", 278, 0); hFood:SetWidth(46)

    for i, fam in ipairs(BUFF_FAMILIES) do
        local lb = W.CreateLabel(hdr, P(fam.nameZH, fam.nameEN), 11, Theme.COLORS.TEXT_MUTED, "CENTER")
        lb:SetPoint("LEFT", 330 + (i - 1) * 74, 0)
        lb:SetWidth(72)
    end

    local listCard = W.CreateCard(pStatus, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    listCard:SetPoint("TOPLEFT", 16, -148)
    listCard:SetPoint("BOTTOMRIGHT", -16, 14)

    local sf = W.CreateScrollFrame(listCard)
    sf:SetPoint("TOPLEFT", 4, -4)
    sf:SetPoint("BOTTOMRIGHT", -4, 4)
    self.sf = sf

    self.RenderRows = function()
        for i = 1, #self.rows do self.rows[i]:Hide() end
        local y = 0
        local count = 0
        for _, res in ipairs(self.results) do
            if not cfg.onlyShowMissing or res.hasMissing then
                count = count + 1
                local r = self.rows[count]
                if not r then
                    r = CreateFrame("Frame", nil, sf.content)
                    r:SetHeight(26)
                    r.nameLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT)
                    r.nameLbl:SetPoint("LEFT", 8, 0)
                    r.nameLbl:SetWidth(166)
                    r.nameLbl:SetJustifyH("LEFT")
                    r.flaskLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
                    r.flaskLbl:SetPoint("LEFT", 178, 0); r.flaskLbl:SetWidth(46)
                    r.elixirLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
                    r.elixirLbl:SetPoint("LEFT", 226, 0); r.elixirLbl:SetWidth(46)
                    r.foodLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
                    r.foodLbl:SetPoint("LEFT", 274, 0); r.foodLbl:SetWidth(46)
                    r.buffLbls = {}
                    for bi = 1, #BUFF_FAMILIES do
                        local bl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
                        bl:SetPoint("LEFT", 326 + (bi - 1) * 74, 0)
                        bl:SetWidth(72)
                        r.buffLbls[bi] = bl
                    end
                    self.rows[count] = r
                end
                r:SetPoint("TOPLEFT", 0, -y)
                r:SetPoint("TOPRIGHT", -6, -y)
                Theme:SetBackdrop(r, (count % 2 == 1) and Theme.COLORS.BG_ROW_ODD or Theme.COLORS.BG_ROW_EVEN, { 1, 1, 1, 0.03 }, 1)

                local m = res.member
                local grpTag = res.posTag or ((m.subgroup or 1) .. "-" .. (res.slotInGroup or 1))
                r.nameLbl:SetText(Compat.ColorText(m.shortName, m.class) .. " |cff888888(" .. grpTag .. ")|r")
                r.flaskLbl:SetText(res.flask and Compat.ICON_OK or Compat.ICON_MISS)
                r.elixirLbl:SetText(res.elixir and Compat.ICON_OK or Compat.ICON_MISS)
                r.foodLbl:SetText(res.food and Compat.ICON_OK or Compat.ICON_MISS)
                for bi, fam in ipairs(BUFF_FAMILIES) do
                    local state, missZH, missEN = EvaluateBuffFamily(fam, res, self.classCounts)
                    if state == "na" then
                        r.buffLbls[bi]:SetText("|cff555555-|r")
                    elseif state == "ok" then
                        r.buffLbls[bi]:SetText(Compat.ICON_OK)
                    elseif fam.key == "might_wis" and (missZH == "力量" or missZH == "回蓝") then
                        r.buffLbls[bi]:SetText("|cffff6b6b" .. P("缺" .. missZH, missEN) .. "|r")
                    else
                        r.buffLbls[bi]:SetText(Compat.ICON_MISS)
                    end
                end
                r:Show()
                y = y + 28
            end
        end
        sf.content:SetHeight(math.max(60, y + 8))
        sf:UpdateThumb()
    end
end

function RaidCheck:UpdatePopupBadge()
    if not self.popupStatusLbl then return end
    if self.rcState.preview then
        self.popupStatusLbl:SetText("|cff9ca3af" .. FRT.L.RC_POPUP_PREVIEW_TAG .. "|r")
    elseif self.rcState.active then
        local rem = math.max(0, math.floor((self.rcState.endTime or 0) - Compat.TimeNow() + 0.5))
        self.popupStatusLbl:SetText("|cff0cd29f" .. FRT.L.RC_POPUP_LIVE .. " (" .. rem .. "s)|r")
    else
        self.popupStatusLbl:SetText("|cffeab308" .. FRT.L.RC_POPUP_DONE .. "|r")
    end
end

function RaidCheck:EnsureReadyCheckPopup()
    if self.rcPopup then return self.rcPopup end
    local cfg = EnsureCfg()

    local pos = FRT.DB and FRT.DB.global and FRT.DB.global.rcPopup or {}
    local f = CreateFrame("Frame", "FRT_ReadyCheckPopup", UIParent)
    f:SetSize(540, 360)
    f:SetPoint(pos.point or "CENTER", UIParent, pos.relPoint or "CENTER", pos.x or 0, pos.y or 120)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(120)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:Hide()
    Theme:SetBackdrop(f, Theme.COLORS.BG_MAIN, Theme.COLORS.BORDER_LIGHT, 1)

    -- Header (36px)
    local header = CreateFrame("Frame", nil, f)
    header:SetHeight(36)
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetPoint("TOPRIGHT", 0, 0)
    Theme:SetBackdrop(header, { Theme:GetHeaderColor() }, Theme.COLORS.BORDER, 1)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() f:StartMoving() end)
    header:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local point, _, relPoint, x, y = f:GetPoint(1)
        x = math.floor((x or 0) / 4 + 0.5) * 4
        y = math.floor((y or 0) / 4 + 0.5) * 4
        if FRT.DB and FRT.DB.global and FRT.DB.global.rcPopup then
            FRT.DB.global.rcPopup.point = point or "CENTER"
            FRT.DB.global.rcPopup.relPoint = relPoint or "CENTER"
            FRT.DB.global.rcPopup.x = x
            FRT.DB.global.rcPopup.y = y
        end
    end)

    local stripe = header:CreateTexture(nil, "OVERLAY")
    stripe:SetSize(3, 20)
    stripe:SetPoint("LEFT", 10, 0)
    local ar, ag, ab = Theme:GetAccent()
    stripe:SetColorTexture(ar, ag, ab, 1)

    local titleLbl = W.CreateLabel(header, FRT.L.RC_POPUP_TITLE, 12, Theme.COLORS.TEXT)
    titleLbl:SetPoint("LEFT", 20, 0)

    local statusLbl = W.CreateLabel(header, "", 11, Theme.COLORS.TEXT_DIM)
    statusLbl:SetPoint("LEFT", titleLbl, "RIGHT", 12, 0)
    self.popupStatusLbl = statusLbl

    local closeX = W.CreateButton(header, "X", 24, 24, function() f:Hide() end, "ghost")
    closeX:SetPoint("RIGHT", -6, 0)

    Theme:RegisterCallback(function()
        local r, g, b = Theme:GetAccent()
        stripe:SetColorTexture(r, g, b, 1)
        local pr, pg, pb, pa = Theme:GetPanelColor()
        Theme:SetBGColor(f, pr, pg, pb, pa)
        local hr, hg, hb, ha = Theme:GetHeaderColor()
        Theme:SetBGColor(header, hr, hg, hb, ha)
    end)

    -- Summary strip (32px)
    local sumBar = W.CreateCard(f, nil, 30, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    sumBar:SetPoint("TOPLEFT", 10, -44)
    sumBar:SetPoint("TOPRIGHT", -10, -44)

    local sumLbl = W.CreateLabel(sumBar, "", 11, Theme.COLORS.TEXT)
    sumLbl:SetPoint("LEFT", 10, 0)
    self.popupSumLbl = sumLbl

    local onlyToggle = W.CreateToggle(sumBar, cfg.popupOnlyMissing ~= false, function(v)
        cfg.popupOnlyMissing = v
        self:RefreshReadyCheckPopup()
    end)
    onlyToggle:SetPoint("RIGHT", -8, 0)

    local onlyLbl = W.CreateLabel(sumBar, FRT.L.RC_POPUP_ONLY_ISSUE, 11, Theme.COLORS.TEXT_DIM)
    onlyLbl:SetPoint("RIGHT", onlyToggle, "LEFT", -6, 0)

    -- Table header (24px)
    local hdr = W.CreateCard(f, nil, 24, { 0.055, 0.048, 0.042, 0.96 }, Theme.COLORS.BORDER)
    hdr:SetPoint("TOPLEFT", 10, -80)
    hdr:SetPoint("TOPRIGHT", -10, -80)

    local hSt = W.CreateLabel(hdr, P("状态", "St"), 10, Theme.COLORS.TEXT_MUTED, "CENTER")
    hSt:SetPoint("LEFT", 4, 0); hSt:SetWidth(34)
    local hNm = W.CreateLabel(hdr, FRT.L.RC_COL_MEMBER, 10, Theme.COLORS.TEXT_MUTED, "LEFT")
    hNm:SetPoint("LEFT", 42, 0); hNm:SetWidth(142)
    local hFl = W.CreateLabel(hdr, FRT.L.RC_COL_FLASK, 10, Theme.COLORS.TEXT_MUTED, "CENTER")
    hFl:SetPoint("LEFT", 188, 0); hFl:SetWidth(40)
    local hEl = W.CreateLabel(hdr, FRT.L.RC_COL_ELIXIR, 10, Theme.COLORS.TEXT_MUTED, "CENTER")
    hEl:SetPoint("LEFT", 230, 0); hEl:SetWidth(40)
    local hFd = W.CreateLabel(hdr, FRT.L.RC_COL_FOOD, 10, Theme.COLORS.TEXT_MUTED, "CENTER")
    hFd:SetPoint("LEFT", 272, 0); hFd:SetWidth(40)
    local hBf = W.CreateLabel(hdr, P("缺失核心Buff", "Missing Buffs"), 10, Theme.COLORS.TEXT_MUTED, "LEFT")
    hBf:SetPoint("LEFT", 318, 0); hBf:SetPoint("RIGHT", -10, 0)

    -- Scroll list
    local listCard = W.CreateCard(f, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    listCard:SetPoint("TOPLEFT", 10, -106)
    listCard:SetPoint("BOTTOMRIGHT", -10, 48)

    local sf = W.CreateScrollFrame(listCard)
    sf:SetPoint("TOPLEFT", 4, -4)
    sf:SetPoint("BOTTOMRIGHT", -4, 4)
    self.popupSF = sf

    local emptyLbl = W.CreateLabel(listCard, FRT.L.RC_POPUP_ALL_GOOD, 12, Theme.COLORS.OK, "CENTER")
    emptyLbl:SetPoint("CENTER", 0, 0)
    emptyLbl:Hide()
    self.popupEmptyLbl = emptyLbl

    -- Footer (38px)
    local foot = CreateFrame("Frame", nil, f)
    foot:SetHeight(38)
    foot:SetPoint("BOTTOMLEFT", 10, 6)
    foot:SetPoint("BOTTOMRIGHT", -10, 6)

    local refBtn = W.CreateButton(foot, P("刷新", "Refresh"), 58, 26, function()
        self:RunCheck(false)
    end, "default")
    refBtn:SetPoint("LEFT", 0, 0)

    local chDrop
    chDrop = W.CreateDropdown(foot, 140, 26, function()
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
        local txt = item.text or Compat.GetChannelLabel(val)
        chDrop:SetText(txt)
        if self.mainChDrop then self.mainChDrop:SetText(txt) end
    end, Compat.GetChannelLabel(cfg.announceChannel))
    chDrop:SetPoint("LEFT", refBtn, "RIGHT", 6, 0)
    self.popupChDrop = chDrop

    local annBtn = W.CreateButton(foot, FRT.L.RC_BTN_ANNOUNCE, 84, 26, function()
        self:RunCheck(true)
    end, "accent")
    annBtn:SetPoint("LEFT", chDrop, "RIGHT", 6, 0)

    local closeBtn = W.CreateButton(foot, FRT.L.CLOSE, 56, 26, function()
        f:Hide()
    end, "default")
    closeBtn:SetPoint("RIGHT", 0, 0)

    local fullBtn = W.CreateButton(foot, FRT.L.RC_POPUP_OPEN_FULL, 76, 26, function()
        if FRT.MainFrame then FRT.MainFrame:ShowPage("check", "status") end
    end, "default")
    fullBtn:SetPoint("RIGHT", closeBtn, "LEFT", -6, 0)

    -- Throttled countdown ticker (attached only while Ready Check is active)
    local elapsedAcc = 0
    local function PopupOnUpdate(_, elapsed)
        if not self.rcState.active then
            f:SetScript("OnUpdate", nil)
            return
        end
        elapsedAcc = elapsedAcc + (elapsed or 0)
        if elapsedAcc >= 0.5 then
            elapsedAcc = 0
            self:UpdatePopupBadge()
        end
    end
    f._frtPopupOnUpdate = PopupOnUpdate
    f:HookScript("OnHide", function()
        f:SetScript("OnUpdate", nil)
    end)

    if FRT.UnlockMode and FRT.UnlockMode.RegisterMovable then
        FRT.UnlockMode:RegisterMovable(f, {
            label = FRT.L.RC_POPUP_TITLE,
            dbKey = "rcPopup",
            targetPage = "check",
            targetTab = "status",
        })
    end

    self.rcPopup = f
    return f
end

function RaidCheck:ShowReadyCheckPopup(isPreview)
    local f = self:EnsureReadyCheckPopup()
    if isPreview then
        self.rcState.preview = true
        self.rcState.active = false
        f:SetScript("OnUpdate", nil)
        self:CollectReadyStatuses(nil)
    elseif self.rcState.active and f._frtPopupOnUpdate then
        f:SetScript("OnUpdate", f._frtPopupOnUpdate)
    end
    if self.popupChDrop then
        local cfg = EnsureCfg()
        self.popupChDrop:SetText(Compat.GetChannelLabel(cfg.announceChannel or "AUTO"))
    end
    f:Show()
    self:RunCheck(false)
end

function RaidCheck:RefreshReadyCheckPopup()
    if not (self.rcPopup and self.rcPopup:IsShown()) then return end
    local cfg = EnsureCfg()
    local itemsMap = cfg.announceItems or {}
    local onlyIssues = (cfg.popupOnlyMissing ~= false)

    self:UpdatePopupBadge()

    local total = #self.results
    local readyCount, missFlask, missElixir, missFood, missBuff = 0, 0, 0, 0, 0
    local entries = {}

    for i = 1, total do
        local res = self.results[i]
        local m = res.member
        local norm = Compat.NormalizeName(m.name) or m.name
        local rcSt = self.rcState.status[norm] or "waiting"
        if rcSt == "ready" then readyCount = readyCount + 1 end
        if not res.flask then missFlask = missFlask + 1 end
        if not res.elixir then missElixir = missElixir + 1 end
        if not res.food then missFood = missFood + 1 end

        local missingNames = {}
        for _, fam in ipairs(BUFF_FAMILIES) do
            if itemsMap[fam.key] then
                local state, missZH, missEN = EvaluateBuffFamily(fam, res, self.classCounts)
                if state == "miss" then
                    missingNames[#missingNames + 1] = P(missZH or fam.nameZH, missEN or fam.nameEN)
                end
            end
        end
        if #missingNames > 0 then missBuff = missBuff + 1 end

        local hasIssue = (rcSt ~= "ready") or res.hasMissing
        local priority = 0
        if rcSt == "notready" then
            priority = 30
        elseif rcSt == "waiting" then
            priority = 20
        elseif res.hasMissing then
            priority = 10
        end

        if (not onlyIssues) or hasIssue then
            entries[#entries + 1] = {
                res = res,
                rcSt = rcSt,
                missingNames = missingNames,
                priority = priority,
            }
        end
    end

    table.sort(entries, function(a, b)
        if a.priority ~= b.priority then return a.priority > b.priority end
        local ga = a.res.subgroup or a.res.member.subgroup or 99
        local gb = b.res.subgroup or b.res.member.subgroup or 99
        if ga ~= gb then return ga < gb end
        local sa = a.res.slotInGroup or 99
        local sb = b.res.slotInGroup or 99
        if sa ~= sb then return sa < sb end
        return (a.res.member.shortName or "") < (b.res.member.shortName or "")
    end)

    if self.popupSumLbl then
        self.popupSumLbl:SetText(P(
            "就位 |cff0cd29f" .. readyCount .. "/" .. total .. "|r / 缺合剂 |cffff6b6b" .. missFlask .. "|r / 缺药剂 |cffff8a65" .. missElixir .. "|r / 缺食物 |cffffb347" .. missFood .. "|r / 缺Buff |cffeab308" .. missBuff .. "|r",
            "Ready |cff0cd29f" .. readyCount .. "/" .. total .. "|r / Flask |cffff6b6b" .. missFlask .. "|r / Elixir |cffff8a65" .. missElixir .. "|r / Food |cffffb347" .. missFood .. "|r / Buff |cffeab308" .. missBuff .. "|r"
        ))
    end

    for i = 1, #self.popupRows do self.popupRows[i]:Hide() end

    if #entries == 0 then
        if self.popupEmptyLbl then self.popupEmptyLbl:Show() end
        self.popupSF.content:SetHeight(60)
        self.popupSF:UpdateThumb()
        return
    end
    if self.popupEmptyLbl then self.popupEmptyLbl:Hide() end

    local y = 0
    for i = 1, #entries do
        local e = entries[i]
        local res = e.res
        local m = res.member
        local r = self.popupRows[i]
        if not r then
            r = CreateFrame("Frame", nil, self.popupSF.content)
            r:SetHeight(24)
            r.stLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
            r.stLbl:SetPoint("LEFT", 2, 0); r.stLbl:SetWidth(34)
            r.nameLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT)
            r.nameLbl:SetPoint("LEFT", 38, 0); r.nameLbl:SetWidth(142)
            r.nameLbl:SetJustifyH("LEFT")
            r.flaskLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
            r.flaskLbl:SetPoint("LEFT", 184, 0); r.flaskLbl:SetWidth(40)
            r.elixirLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
            r.elixirLbl:SetPoint("LEFT", 226, 0); r.elixirLbl:SetWidth(40)
            r.foodLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
            r.foodLbl:SetPoint("LEFT", 268, 0); r.foodLbl:SetWidth(40)
            r.buffLbl = W.CreateLabel(r, "", 10, Theme.COLORS.TEXT)
            r.buffLbl:SetPoint("LEFT", 314, 0); r.buffLbl:SetPoint("RIGHT", -6, 0)
            r.buffLbl:SetJustifyH("LEFT")
            self.popupRows[i] = r
        end

        r:SetPoint("TOPLEFT", 0, -y)
        r:SetPoint("TOPRIGHT", -6, -y)
        Theme:SetBackdrop(r, (i % 2 == 1) and Theme.COLORS.BG_ROW_ODD or Theme.COLORS.BG_ROW_EVEN, { 1, 1, 1, 0.03 }, 1)

        if e.rcSt == "ready" then
            r.stLbl:SetText(Compat.ICON_OK)
        elseif e.rcSt == "notready" then
            r.stLbl:SetText(Compat.ICON_MISS)
        else
            r.stLbl:SetText(Compat.ICON_WARN)
        end

        local grpTag = res.posTag or ((m.subgroup or 1) .. "-" .. (res.slotInGroup or 1))
        r.nameLbl:SetText(Compat.ColorText(m.shortName, m.class) .. " |cff888888(" .. grpTag .. ")|r")
        r.flaskLbl:SetText(res.flask and Compat.ICON_OK or Compat.ICON_MISS)
        r.elixirLbl:SetText(res.elixir and Compat.ICON_OK or Compat.ICON_MISS)
        r.foodLbl:SetText(res.food and Compat.ICON_OK or Compat.ICON_MISS)
        if #e.missingNames > 0 then
            r.buffLbl:SetText("|cffeab308" .. table.concat(e.missingNames, ", ") .. "|r")
        else
            r.buffLbl:SetText(Compat.ICON_OK)
        end

        r:Show()
        y = y + 26
    end

    self.popupSF.content:SetHeight(math.max(60, y + 6))
    self.popupSF:UpdateThumb()
end
