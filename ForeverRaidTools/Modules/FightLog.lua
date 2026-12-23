local _, FRT = ...

local FightLog = {}
FRT.FightLog = FightLog

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

FightLog.rankRows = {}
FightLog.detailRows = {}
FightLog.selectedFightIdx = 1
FightLog.selectedMetric = "damage"
FightLog.selectedRowIdx = 1

local function IsSecret(v)
    if type(_G.issecretvalue) == "function" then
        local ok, s = pcall(_G.issecretvalue, v)
        if ok and s then return true end
    end
    return false
end

local function SafeVal(v)
    return Compat.SafeValue(v)
end

local function IsCombatRestricted()
    if Compat.InCombat() then return true end
    if _G.C_RestrictedActions and type(_G.C_RestrictedActions.IsAddOnRestrictionActive) == "function"
        and _G.Enum and _G.Enum.AddOnRestrictionType and _G.Enum.AddOnRestrictionType.Combat then
        local ok, active = pcall(_G.C_RestrictedActions.IsAddOnRestrictionActive, _G.Enum.AddOnRestrictionType.Combat)
        if ok and active then return true end
    end
    return false
end

local function FormatNum(n)
    n = tonumber(n) or 0
    if n >= 1000000 then
        return string.format("%.2fM", n / 1000000)
    elseif n >= 10000 then
        return string.format("%.1fk", n / 1000)
    elseif n >= 1000 then
        return string.format("%.0f", n)
    end
    return tostring(math.floor(n + 0.5))
end

local function FormatDur(sec)
    sec = math.max(0, math.floor((tonumber(sec) or 0) + 0.5))
    local m = math.floor(sec / 60)
    local s = sec % 60
    return string.format("%d:%02d", m, s)
end

local METRICS = {
    { key = "damage",     zh = "伤害",       en = "Damage" },
    { key = "healing",    zh = "治疗",       en = "Healing" },
    { key = "taken",      zh = "承伤",       en = "Dmg Taken" },
    { key = "avoidable",  zh = "可避免承伤", en = "Avoidable" },
    { key = "enemy",      zh = "敌方转火",   en = "Enemies" },
    { key = "interrupts", zh = "打断",       en = "Interrupts" },
    { key = "dispels",    zh = "驱散",       en = "Dispels" },
    { key = "deaths",     zh = "死亡回放",   en = "Deaths" },
}

local function GetMetricLabel(key, isZH)
    for i = 1, #METRICS do
        if METRICS[i].key == key then
            return isZH and METRICS[i].zh or METRICS[i].en
        end
    end
    return key
end

local function GetCfg()
    FRT.DB.global.fightLog = FRT.DB.global.fightLog or {
        autoCapture = true,
        maxFights = 25,
        announceChannel = "AUTO",
        fights = {},
    }
    local c = FRT.DB.global.fightLog
    if type(c.fights) ~= "table" then c.fights = {} end
    if type(c.maxFights) ~= "number" or c.maxFights < 5 then c.maxFights = 25 end
    if not c.announceChannel then c.announceChannel = "AUTO" end
    if c.autoCapture == nil then c.autoCapture = true end
    return c
end

local function FetchSession(sessionID, dmType)
    if not _G.C_DamageMeter then return nil end
    if sessionID and type(_G.C_DamageMeter.GetCombatSessionFromID) == "function" then
        local ok, s = pcall(_G.C_DamageMeter.GetCombatSessionFromID, sessionID, dmType)
        if ok and s then return s end
    end
    if type(_G.C_DamageMeter.GetCombatSessionFromType) == "function" and _G.Enum and _G.Enum.DamageMeterSessionType then
        local ok, s = pcall(_G.C_DamageMeter.GetCombatSessionFromType, _G.Enum.DamageMeterSessionType.Current, dmType)
        if ok and s then return s end
    end
    return nil
end

local function FetchSource(sessionID, dmType, guid, cid)
    if not _G.C_DamageMeter then return nil end
    if sessionID and type(_G.C_DamageMeter.GetCombatSessionSourceFromID) == "function" then
        local ok, sd = pcall(_G.C_DamageMeter.GetCombatSessionSourceFromID, sessionID, dmType, guid, cid)
        if ok and sd then return sd end
    end
    if type(_G.C_DamageMeter.GetCombatSessionSourceFromType) == "function" and _G.Enum and _G.Enum.DamageMeterSessionType then
        local ok, sd = pcall(_G.C_DamageMeter.GetCombatSessionSourceFromType, _G.Enum.DamageMeterSessionType.Current, dmType, guid, cid)
        if ok and sd then return sd end
    end
    return nil
end

local function ExtractSpells(sessionID, dmType, src, limit)
    local out = {}
    local sd = FetchSource(sessionID, dmType, src.sourceGUID, src.sourceCreatureID)
    if not sd or type(sd.combatSpells) ~= "table" then return out end
    local maxN = limit or 12
    for i = 1, math.min(#sd.combatSpells, maxN) do
        local sp = sd.combatSpells[i]
        local amt = SafeVal(sp.totalAmount)
        local spName
        local sid = SafeVal(sp.spellID)
        if sid and _G.C_Spell and type(_G.C_Spell.GetSpellName) == "function" then
            local okN, sn = pcall(_G.C_Spell.GetSpellName, sid)
            if okN then spName = SafeVal(sn) end
        end
        if (not spName or spName == "") and sp.creatureName then
            spName = SafeVal(sp.creatureName)
        end
        if type(amt) == "number" and amt > 0 then
            out[#out + 1] = { name = spName or "未知技能", total = amt }
        end
    end
    return out
end

local function ExtractDeathRecap(recapID)
    local out = {}
    if not _G.C_DeathRecap or not recapID or IsSecret(recapID) or recapID <= 0 then
        return out
    end
    if type(_G.C_DeathRecap.GetRecapEvents) ~= "function" then return out end
    local ok, events = pcall(_G.C_DeathRecap.GetRecapEvents, recapID)
    if not ok or type(events) ~= "table" or #events == 0 then return out end

    local maxHP = 0
    if type(_G.C_DeathRecap.GetRecapMaxHealth) == "function" then
        local okH, hp = pcall(_G.C_DeathRecap.GetRecapMaxHealth, recapID)
        hp = okH and SafeVal(hp) or nil
        if type(hp) == "number" and hp > 0 then maxHP = hp end
    end

    local rev = {}
    for i = #events, 1, -1 do
        rev[#rev + 1] = events[i]
    end
    local startIdx = math.max(1, #rev - 11)
    local deathTs = SafeVal(rev[#rev] and rev[#rev].timestamp) or 0

    for i = startIdx, #rev do
        local ev = rev[i]
        local evType = SafeVal(ev.event) or ""
        local isHeal = (evType == "SPELL_HEAL" or evType == "SPELL_PERIODIC_HEAL")
        local spellName = SafeVal(ev.spellName)
        if not spellName or spellName == "" then
            if isHeal then spellName = "治疗"
            elseif evType == "SWING_DAMAGE" then spellName = "近战攻击"
            else spellName = "未知来源" end
        end
        local ts = SafeVal(ev.timestamp)
        local dt = (type(ts) == "number" and type(deathTs) == "number" and deathTs >= ts) and (deathTs - ts) or 0
        local amt = SafeVal(ev.amount) or 0
        local overkill = SafeVal(ev.overkill) or 0
        local curHP = SafeVal(ev.currentHP) or 0
        local hpPct = (maxHP > 0 and type(curHP) == "number") and math.max(0, math.min(100, math.floor((curHP / maxHP) * 100 + 0.5))) or nil
        local isFatal = (i == #rev and not isHeal)
        out[#out + 1] = {
            dt = dt,
            spell = spellName,
            amt = (type(amt) == "number") and amt or 0,
            overkill = (type(overkill) == "number" and overkill > 0) and overkill or 0,
            hpPct = hpPct,
            isHeal = isHeal,
            isFatal = isFatal,
        }
    end
    return out
end

function FightLog:Init()
    GetCfg()
    FRT.MainFrame:RegisterPage({
        key = "fightlog",
        title = FRT.L.PAGE_FIGHTLOG,
        section = "records",
        build = function(parent) self:BuildUI(parent) end,
        onShow = function()
            if self.RefreshUI then self:RefreshUI() end
        end,
    })

    FRT:RegisterEvent("ENCOUNTER_START", function(_, _, encName, _, groupSize)
        self._activeEncounter = {
            name = SafeVal(encName) or "首领",
            size = SafeVal(groupSize) or (GetNumGroupMembers() or 0),
            startTs = Compat.TimeNow(),
        }
    end)

    FRT:RegisterEvent("ENCOUNTER_END", function(_, _, encName, _, groupSize, success)
        self._pendingMeta = {
            name = SafeVal(encName) or (self._activeEncounter and self._activeEncounter.name) or "首领",
            size = SafeVal(groupSize) or (self._activeEncounter and self._activeEncounter.size) or (GetNumGroupMembers() or 0),
            success = (SafeVal(success) == 1),
            isBoss = true,
        }
        self._activeEncounter = nil
        local cfg = GetCfg()
        if cfg.autoCapture ~= false then
            self:ScheduleCapture(0.8)
        end
    end)

    FRT:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        local cfg = GetCfg()
        if cfg.autoCapture == false then return end
        if not self._captureScheduled then
            self:ScheduleCapture(0.7)
        end
    end)

    FRT:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
        if self._retryCapturePending and not IsCombatRestricted() then
            self._retryCapturePending = nil
            local meta = self._retryMeta
            self._retryMeta = nil
            self:CaptureFromDamageMeter(meta, false)
        end
    end)
end

function FightLog:ScheduleCapture(delay)
    if self._captureScheduled then return end
    self._captureScheduled = true
    C_Timer.After(delay or 0.8, function()
        self._captureScheduled = nil
        local meta = self._pendingMeta
        self._pendingMeta = nil
        if IsCombatRestricted() then
            self._retryCapturePending = true
            self._retryMeta = meta
            return
        end
        self:CaptureFromDamageMeter(meta, false)
    end)
end

function FightLog:CaptureFromDamageMeter(meta, forceManual)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    if not _G.C_DamageMeter or not _G.Enum or not _G.Enum.DamageMeterType then
        if forceManual then
            Compat.Print(isZH and "当前客户端未提供 C_DamageMeter 数据接口。" or "C_DamageMeter API is unavailable.")
        end
        return false
    end
    if IsCombatRestricted() then
        if forceManual then
            Compat.Print(isZH and "战斗中数据处于加密状态，请脱战后再抓取。" or "Combat data is secret during combat; try again after leaving combat.")
        end
        return false
    end

    local sessionID = nil
    local sessionName = nil
    local duration = 0
    if type(_G.C_DamageMeter.GetAvailableCombatSessions) == "function" then
        local okL, list = pcall(_G.C_DamageMeter.GetAvailableCombatSessions)
        if okL and type(list) == "table" and #list > 0 then
            local newest = list[#list]
            sessionID = SafeVal(newest.sessionID)
            sessionName = SafeVal(newest.name)
            duration = SafeVal(newest.durationSeconds) or 0
        end
    end
    if (not duration or duration <= 0) and type(_G.C_DamageMeter.GetSessionDurationSeconds) == "function" then
        local okD, d = pcall(_G.C_DamageMeter.GetSessionDurationSeconds, _G.Enum.DamageMeterSessionType.Current)
        d = okD and SafeVal(d) or 0
        if type(d) == "number" then duration = d end
    end

    if not forceManual and duration < 3 then
        return false
    end

    local sig = tostring(sessionID or "cur") .. ":" .. tostring(math.floor(duration + 0.5))
    if not forceManual and self._lastCaptureSig == sig then
        return false
    end

    local dmEnum = _G.Enum.DamageMeterType
    local function ReadStandard(dmType, includeSpells)
        local s = FetchSession(sessionID, dmType)
        local out = {}
        if not s or type(s.combatSources) ~= "table" then return out end
        for i = 1, math.min(#s.combatSources, 40) do
            local src = s.combatSources[i]
            local nm = SafeVal(src.name)
            local tot = SafeVal(src.totalAmount)
            if type(nm) == "string" and nm ~= "" and type(tot) == "number" then
                nm = nm:match("^([^%-]+)") or nm
                local entry = {
                    name = nm,
                    class = SafeVal(src.classFilename),
                    total = tot,
                    aps = (type(SafeVal(src.amountPerSecond)) == "number") and SafeVal(src.amountPerSecond) or (duration > 0 and tot / duration or 0),
                    spells = includeSpells and ExtractSpells(sessionID, dmType, src, 12) or {},
                }
                out[#out + 1] = entry
            end
        end
        return out
    end

    local damageList = ReadStandard(dmEnum.DamageDone, true)
    local healingList = ReadStandard(dmEnum.HealingDone, true)
    local takenList = ReadStandard(dmEnum.DamageTaken, true)
    local avoidableList = ReadStandard(dmEnum.AvoidableDamageTaken, true)
    local interruptList = ReadStandard(dmEnum.Interrupts, true)
    local dispelList = ReadStandard(dmEnum.Dispels, true)

    -- Enemy Damage Taken + per-player target focus breakdown
    local enemyList = {}
    local targetsByPlayer = {}
    do
        local es = FetchSession(sessionID, dmEnum.EnemyDamageTaken)
        if es and type(es.combatSources) == "table" then
            for i = 1, math.min(#es.combatSources, 20) do
                local en = es.combatSources[i]
                local eName = SafeVal(en.name) or (isZH and "未知目标" or "Unknown")
                local eTotal = SafeVal(en.totalAmount) or 0
                local atkMap = {}
                local atkList = {}
                local sd = FetchSource(sessionID, dmEnum.EnemyDamageTaken, en.sourceGUID, en.sourceCreatureID)
                if sd and type(sd.combatSpells) == "table" then
                    for j = 1, #sd.combatSpells do
                        local sp = sd.combatSpells[j]
                        local det = sp.combatSpellDetails
                        local pName = det and SafeVal(det.unitName)
                        local amt = SafeVal(sp.totalAmount)
                        if type(pName) == "string" and pName ~= "" and type(amt) == "number" and amt > 0 then
                            pName = pName:match("^([^%-]+)") or pName
                            local a = atkMap[pName]
                            if not a then
                                a = { name = pName, class = det and SafeVal(det.unitClassFilename), total = 0 }
                                atkMap[pName] = a
                                atkList[#atkList + 1] = a
                            end
                            a.total = a.total + amt

                            targetsByPlayer[pName] = targetsByPlayer[pName] or {}
                            targetsByPlayer[pName][eName] = (targetsByPlayer[pName][eName] or 0) + amt
                        end
                    end
                end
                table.sort(atkList, function(a, b) return a.total > b.total end)
                enemyList[#enemyList + 1] = {
                    name = eName,
                    total = eTotal,
                    aps = duration > 0 and eTotal / duration or 0,
                    attackers = atkList,
                }
            end
        end
    end

    for i = 1, #damageList do
        local p = damageList[i]
        local tmap = targetsByPlayer[p.name]
        if tmap then
            local tlist = {}
            for eName, dmg in pairs(tmap) do
                tlist[#tlist + 1] = { name = eName, total = dmg }
            end
            table.sort(tlist, function(a, b) return a.total > b.total end)
            p.targets = tlist
        end
    end

    -- Deaths + Death Recap timeline
    local deathList = {}
    do
        local ds = FetchSession(sessionID, dmEnum.Deaths)
        if ds and type(ds.combatSources) == "table" then
            for i = #ds.combatSources, 1, -1 do
                local src = ds.combatSources[i]
                local nm = SafeVal(src.name)
                if type(nm) == "string" and nm ~= "" then
                    nm = nm:match("^([^%-]+)") or nm
                    local dTime = SafeVal(src.deathTimeSeconds) or 0
                    local recap = ExtractDeathRecap(src.deathRecapID)
                    local killBlow = ""
                    for j = #recap, 1, -1 do
                        if recap[j].isFatal then
                            killBlow = recap[j].spell .. " -" .. FormatNum(recap[j].amt)
                            if recap[j].overkill and recap[j].overkill > 0 then
                                killBlow = killBlow .. " (" .. (isZH and "过量 " or "ok ") .. FormatNum(recap[j].overkill) .. ")"
                            end
                            break
                        end
                    end
                    deathList[#deathList + 1] = {
                        name = nm,
                        class = SafeVal(src.classFilename),
                        total = (type(dTime) == "number") and dTime or 0,
                        killBlow = killBlow,
                        recap = recap,
                    }
                end
            end
        end
    end

    if #damageList == 0 and #healingList == 0 and #deathList == 0 and not forceManual then
        return false
    end

    self._lastCaptureSig = sig
    local ts = (type(date) == "function" and date("%Y-%m-%d %H:%M")) or ""
    local clock = (type(date) == "function" and date("%H:%M")) or ""
    local zone = SafeVal(GetRealZoneText()) or (isZH and "未知区域" or "Unknown")
    local fightName = (meta and meta.name) or (sessionName and sessionName ~= "" and sessionName) or (isZH and "战斗记录" or "Combat")

    local fight = {
        time = ts,
        clock = clock,
        zone = zone,
        name = fightName,
        isBoss = (meta and meta.isBoss) == true,
        success = (meta and meta.success) == true,
        duration = duration,
        size = (meta and meta.size) or (GetNumGroupMembers() or 0),
        damage = damageList,
        healing = healingList,
        taken = takenList,
        avoidable = avoidableList,
        enemy = enemyList,
        interrupts = interruptList,
        dispels = dispelList,
        deaths = deathList,
    }

    local cfg = GetCfg()
    table.insert(cfg.fights, 1, fight)
    while #cfg.fights > cfg.maxFights do
        table.remove(cfg.fights)
    end
    self.selectedFightIdx = 1
    self.selectedRowIdx = 1
    if self.RefreshUI then self:RefreshUI() end
    if forceManual then
        Compat.Print(isZH and ("已抓取战斗：「" .. fightName .. "」(" .. FormatDur(duration) .. ")") or ("Captured fight: " .. fightName .. " (" .. FormatDur(duration) .. ")"))
    end
    return true
end

function FightLog:BuildSampleFight()
    local ts = (type(date) == "function" and date("%Y-%m-%d %H:%M")) or "2026-12-23 21:00"
    local clock = (type(date) == "function" and date("%H:%M")) or "21:00"
    local sample = {
        time = ts,
        clock = clock,
        zone = "海加尔峰",
        name = "演示: 首领战",
        isBoss = true,
        success = false,
        duration = 198,
        size = 20,
        damage = {
            {
                name = "艾伦", class = "WARRIOR", total = 482000, aps = 2434,
                spells = { { name = "嗜血", total = 162000 }, { name = "英勇打击", total = 148000 }, { name = "旋风斩", total = 102000 }, { name = "斩杀", total = 70000 } },
                targets = { { name = "演示首领", total = 398000 }, { name = "召唤小怪", total = 84000 } },
            },
            {
                name = "米花", class = "MAGE", total = 446000, aps = 2252,
                spells = { { name = "寒冰箭", total = 301000 }, { name = "冰枪术", total = 98000 }, { name = "暴风雪", total = 47000 } },
                targets = { { name = "演示首领", total = 382000 }, { name = "召唤小怪", total = 64000 } },
            },
            {
                name = "小K", class = "ROGUE", total = 419000, aps = 2116,
                spells = { { name = "影袭", total = 189000 }, { name = "剔骨", total = 128000 }, { name = "致命毒药", total = 102000 } },
                targets = { { name = "演示首领", total = 401000 }, { name = "召唤小怪", total = 18000 } },
            },
        },
        healing = {
            {
                name = "丸子", class = "PRIEST", total = 368000, aps = 1858,
                spells = { { name = "治疗祷言", total = 178000 }, { name = "快速治疗", total = 112000 }, { name = "恢复", total = 78000 } },
            },
            {
                name = "李", class = "DRUID", total = 324000, aps = 1636,
                spells = { { name = "回春术", total = 146000 }, { name = "愈合", total = 108000 }, { name = "治疗之触", total = 70000 } },
            },
        },
        taken = {
            { name = "老王", class = "WARRIOR", total = 142000, aps = 717, spells = { { name = "近战攻击", total = 98000 }, { name = "暗影震击", total = 44000 } } },
            { name = "小K", class = "ROGUE", total = 39000, aps = 197, spells = { { name = "火焰之雨", total = 39000 } } },
        },
        avoidable = {
            { name = "小K", class = "ROGUE", total = 39000, aps = 197, spells = { { name = "火焰之雨", total = 39000 } } },
            { name = "米花", class = "MAGE", total = 18500, aps = 93, spells = { { name = "火焰之雨", total = 18500 } } },
        },
        enemy = {
            { name = "演示首领", total = 1181000, aps = 5964, attackers = { { name = "小K", class = "ROGUE", total = 401000 }, { name = "艾伦", class = "WARRIOR", total = 398000 }, { name = "米花", class = "MAGE", total = 382000 } } },
            { name = "召唤小怪", total = 166000, aps = 838, attackers = { { name = "艾伦", class = "WARRIOR", total = 84000 }, { name = "米花", class = "MAGE", total = 64000 }, { name = "小K", class = "ROGUE", total = 18000 } } },
        },
        interrupts = {
            { name = "艾伦", class = "WARRIOR", total = 6, aps = 0, spells = { { name = "拳击", total = 6 } } },
            { name = "小K", class = "ROGUE", total = 4, aps = 0, spells = { { name = "脚踢", total = 4 } } },
        },
        dispels = {
            { name = "丸子", class = "PRIEST", total = 8, aps = 0, spells = { { name = "驱散魔法", total = 8 } } },
        },
        deaths = {
            {
                name = "小K", class = "ROGUE", total = 132,
                killBlow = "火焰之雨 -4850 (过量 1240)",
                recap = {
                    { dt = 4.2, spell = "火焰之雨", amt = 3100, hpPct = 68, isHeal = false, isFatal = false },
                    { dt = 2.6, spell = "快速治疗", amt = 1950, hpPct = 82, isHeal = true, isFatal = false },
                    { dt = 1.4, spell = "火焰之雨", amt = 3620, hpPct = 41, isHeal = false, isFatal = false },
                    { dt = 0.0, spell = "火焰之雨", amt = 4850, overkill = 1240, hpPct = 0, isHeal = false, isFatal = true },
                },
            },
        },
    }
    local cfg = GetCfg()
    table.insert(cfg.fights, 1, sample)
    while #cfg.fights > cfg.maxFights do table.remove(cfg.fights) end
    self.selectedFightIdx = 1
    self.selectedRowIdx = 1
    if self.RefreshUI then self:RefreshUI() end
end

function FightLog:GetActiveFight()
    local cfg = GetCfg()
    return cfg.fights[self.selectedFightIdx] or cfg.fights[1]
end

function FightLog:AnnounceCurrentView()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local fight = self:GetActiveFight()
    if not fight then return end
    local cfg = GetCfg()
    local key = self.selectedMetric or "damage"
    local list = fight[key] or {}
    if #list == 0 then
        Compat.Print(isZH and "当前维度无数据可通报。" or "No data to announce.")
        return
    end
    local lines = {}
    lines[#lines + 1] = string.format("[FRT 战斗分析] %s (%s) - %s", fight.name, FormatDur(fight.duration), GetMetricLabel(key, isZH))
    if key == "deaths" then
        for i = 1, math.min(#list, 4) do
            local d = list[i]
            lines[#lines + 1] = string.format("%d. %s [%s] %s", i, d.name, FormatDur(d.total), d.killBlow ~= "" and d.killBlow or (isZH and "死亡" or "Dead"))
        end
    else
        local isCount = (key == "interrupts" or key == "dispels")
        for i = 1, math.min(#list, 5) do
            local r = list[i]
            if isCount then
                lines[#lines + 1] = string.format("%d. %s: %d", i, r.name, r.total or 0)
            else
                lines[#lines + 1] = string.format("%d. %s: %s (%s/s)", i, r.name, FormatNum(r.total), FormatNum(r.aps))
            end
        end
    end
    Compat.SendChatLines(lines, cfg.announceChannel or "AUTO")
end

function FightLog:AnnounceDeathRecap(entry)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local fight = self:GetActiveFight()
    if not fight or not entry then return end
    local cfg = GetCfg()
    local lines = {}
    lines[#lines + 1] = string.format("[FRT 死因] %s (%s) - %s [%s]", fight.name, FormatDur(fight.duration), entry.name, FormatDur(entry.total))
    local recap = entry.recap or {}
    local startIdx = math.max(1, #recap - 4)
    for i = startIdx, #recap do
        local ev = recap[i]
        local sign = ev.isHeal and "+" or "-"
        local tag = ev.isFatal and (isZH and " [致死]" or " [FATAL]") or ""
        local pct = ev.hpPct and (" (" .. ev.hpPct .. "%)") or ""
        lines[#lines + 1] = string.format("  -%.1fs %s %s%s%s%s", ev.dt or 0, ev.spell or "", sign, FormatNum(ev.amt), pct, tag)
    end
    Compat.SendChatLines(lines, cfg.announceChannel or "AUTO")
end

function FightLog:ShowExportModal()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local fight = self:GetActiveFight()
    if not fight then
        W.ShowScrollableTextModal(isZH and "导出战斗分析" or "Export Fight Analysis", isZH and "暂无战斗记录。" or "No fight records.", "")
        return
    end
    local key = self.selectedMetric or "damage"
    local list = fight[key] or {}
    local lines = {
        string.format("[%s] %s | %s (%s) | %s", fight.time or "", fight.zone or "", fight.name or "", FormatDur(fight.duration), GetMetricLabel(key, isZH)),
        "",
    }
    if key == "deaths" then
        for i, d in ipairs(list) do
            lines[#lines + 1] = string.format("%d. %s [%s] %s", i, d.name, FormatDur(d.total), d.killBlow or "")
            for _, ev in ipairs(d.recap or {}) do
                local sign = ev.isHeal and "+" or "-"
                local pct = ev.hpPct and (" (" .. ev.hpPct .. "%)") or ""
                lines[#lines + 1] = string.format("   -%.1fs %s %s%s%s%s", ev.dt or 0, ev.spell or "", sign, FormatNum(ev.amt), pct, ev.isFatal and " [致死]" or "")
            end
        end
    else
        local isCount = (key == "interrupts" or key == "dispels")
        for i, r in ipairs(list) do
            if isCount then
                lines[#lines + 1] = string.format("%d. %s: %d", i, r.name, r.total or 0)
            else
                lines[#lines + 1] = string.format("%d. %s: %s (%s/s)", i, r.name, FormatNum(r.total), FormatNum(r.aps))
            end
        end
    end
    W.ShowScrollableTextModal(
        isZH and ("导出战斗分析 - " .. fight.name) or ("Export Fight - " .. fight.name),
        table.concat(lines, "\n"),
        GetMetricLabel(key, isZH) .. " · " .. FormatDur(fight.duration)
    )
end

function FightLog:BuildUI(parent)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local cfg = GetCfg()

    -- Top toolbar
    local topBar = W.CreateCard(parent, nil, 42, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    topBar:SetPoint("TOPLEFT", 16, -12)
    topBar:SetPoint("TOPRIGHT", -16, -12)

    local fightDrop
    fightDrop = W.CreateDropdown(topBar, 248, 26, function()
        local out = {}
        for i, f in ipairs(cfg.fights) do
            local tag = f.isBoss and (f.success and (isZH and "[击杀] " or "[Kill] ") or (isZH and "[灭团] " or "[Wipe] ")) or (isZH and "[战斗] " or "[Pull] ")
            out[#out + 1] = {
                text = tag .. (f.name or "") .. " (" .. FormatDur(f.duration) .. ") " .. (f.clock or ""),
                value = i,
                selected = (i == self.selectedFightIdx),
            }
        end
        return out
    end, function(val)
        self.selectedFightIdx = tonumber(val) or 1
        self.selectedRowIdx = 1
        self:RefreshUI()
    end, isZH and "暂无战斗记录..." or "No fights...")
    fightDrop:SetPoint("LEFT", 10, 0)

    local capBtn = W.CreateButton(topBar, isZH and "抓取最近" or "Capture", 76, 26, function()
        self:CaptureFromDamageMeter(nil, true)
    end, "accent")
    capBtn:SetPoint("LEFT", fightDrop, "RIGHT", 8, 0)

    local chDrop
    chDrop = W.CreateDropdown(topBar, 108, 26, function()
        local items = {}
        for _, ch in ipairs(Compat.ANNOUNCE_CHANNELS or {}) do
            items[#items + 1] = {
                text = ch.label or ch.value,
                value = ch.value,
                selected = ((cfg.announceChannel or "AUTO") == ch.value),
            }
        end
        return items
    end, function(val, item)
        cfg.announceChannel = val
        chDrop:SetText(item.text or val)
    end, Compat.GetChannelLabel and Compat.GetChannelLabel(cfg.announceChannel or "AUTO") or (cfg.announceChannel or "AUTO"))
    chDrop:SetPoint("RIGHT", -186, 0)

    local annBtn = W.CreateButton(topBar, isZH and "通报" or "Announce", 60, 26, function()
        self:AnnounceCurrentView()
    end, "default")
    annBtn:SetPoint("RIGHT", -120, 0)

    local expBtn = W.CreateButton(topBar, FRT.L.EXPORT, 54, 26, function()
        self:ShowExportModal()
    end, "default")
    expBtn:SetPoint("RIGHT", -60, 0)

    local clrBtn = W.CreateButton(topBar, FRT.L.CLEAR, 48, 26, function()
        wipe(cfg.fights)
        self.selectedFightIdx = 1
        self.selectedRowIdx = 1
        self:RefreshUI()
    end, "danger")
    clrBtn:SetPoint("RIGHT", -8, 0)

    -- 8 Metric tabs row
    local tabBar = CreateFrame("Frame", nil, parent)
    tabBar:SetHeight(28)
    tabBar:SetPoint("TOPLEFT", 16, -62)
    tabBar:SetPoint("TOPRIGHT", -16, -62)

    local metricButtons = {}
    local tx = 0
    for i = 1, #METRICS do
        local info = METRICS[i]
        local w = isZH and ((#info.zh > 6) and 86 or 66) or 78
        local b = W.CreateButton(tabBar, isZH and info.zh or info.en, w, 26, function()
            self.selectedMetric = info.key
            self.selectedRowIdx = 1
            self:RefreshUI()
        end, (self.selectedMetric == info.key) and "accent" or "default")
        b:SetPoint("LEFT", tx, 0)
        b.metricKey = info.key
        metricButtons[#metricButtons + 1] = b
        tx = tx + w + 6
    end

    -- Left Pane: Ranked bars
    local leftPane = W.CreateCard(parent, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    leftPane:SetPoint("TOPLEFT", 16, -98)
    leftPane:SetPoint("BOTTOMLEFT", 16, 14)
    leftPane:SetWidth(428)

    local rankSF = W.CreateScrollFrame(leftPane)
    rankSF:SetPoint("TOPLEFT", 6, -6)
    rankSF:SetPoint("BOTTOMRIGHT", -6, 6)

    -- Right Pane: Detail inspector (spells / targets / attackers / death recap)
    local rightPane = W.CreateCard(parent, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    rightPane:SetPoint("TOPLEFT", leftPane, "TOPRIGHT", 10, 0)
    rightPane:SetPoint("BOTTOMRIGHT", -16, 14)

    local detailHdr = CreateFrame("Frame", nil, rightPane)
    detailHdr:SetHeight(36)
    detailHdr:SetPoint("TOPLEFT", 0, 0)
    detailHdr:SetPoint("TOPRIGHT", 0, 0)
    local dDiv = detailHdr:CreateTexture(nil, "ARTWORK")
    dDiv:SetHeight(1)
    dDiv:SetPoint("BOTTOMLEFT", 8, 0)
    dDiv:SetPoint("BOTTOMRIGHT", -8, 0)
    dDiv:SetColorTexture(1, 1, 1, 0.08)

    local detailTitle = W.CreateLabel(detailHdr, "", 12, Theme.COLORS.TEXT)
    detailTitle:SetPoint("LEFT", 12, 0)

    local annDeathBtn = W.CreateButton(detailHdr, isZH and "通报死因" or "Report Death", 82, 22, function()
        local f = self:GetActiveFight()
        local list = f and f.deaths or {}
        local entry = list[self.selectedRowIdx]
        if entry then self:AnnounceDeathRecap(entry) end
    end, "danger")
    annDeathBtn:SetPoint("RIGHT", -10, 0)
    annDeathBtn:Hide()

    local detailSF = W.CreateScrollFrame(rightPane)
    detailSF:SetPoint("TOPLEFT", 8, -42)
    detailSF:SetPoint("BOTTOMRIGHT", -8, 8)

    -- Empty state overlay
    local emptyBox = CreateFrame("Frame", nil, parent)
    emptyBox:SetPoint("TOPLEFT", 16, -98)
    emptyBox:SetPoint("BOTTOMRIGHT", -16, 14)
    Theme:SetBackdrop(emptyBox, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER, 1)
    emptyBox:SetFrameLevel(leftPane:GetFrameLevel() + 10)
    emptyBox:Hide()

    local emptyLbl = W.CreateLabel(emptyBox, isZH and "暂无战斗分析记录。\n脱战后会自动读取 C_DamageMeter 与 C_DeathRecap 存档；\n也可以直接点击「抓取最近」或加载演示数据体验界面。" or "No fight records yet.\nFights auto-capture out of combat via C_DamageMeter & C_DeathRecap.", 12, Theme.COLORS.TEXT_DIM, "CENTER")
    emptyLbl:SetPoint("CENTER", 0, 26)

    local emptyCapBtn = W.CreateButton(emptyBox, isZH and "抓取最近战斗" or "Capture Latest", 118, 28, function()
        self:CaptureFromDamageMeter(nil, true)
    end, "accent")
    emptyCapBtn:SetPoint("CENTER", -68, -28)

    local emptyDemoBtn = W.CreateButton(emptyBox, isZH and "查看演示数据" or "Load Demo", 118, 28, function()
        self:BuildSampleFight()
    end, "default")
    emptyDemoBtn:SetPoint("CENTER", 68, -28)

    local function RenderDetails(fight, list)
        for i = 1, #self.detailRows do self.detailRows[i]:Hide() end
        local key = self.selectedMetric or "damage"
        local entry = list and list[self.selectedRowIdx] or nil
        if not fight or not entry then
            detailTitle:SetText("")
            annDeathBtn:Hide()
            detailSF.content:SetHeight(40)
            detailSF:UpdateThumb()
            return
        end

        local dy = 0
        local function AcquireDetailRow(idx)
            local r = self.detailRows[idx]
            if not r then
                r = CreateFrame("Frame", nil, detailSF.content)
                r:SetHeight(24)
                r.bg = r:CreateTexture(nil, "BACKGROUND")
                r.bg:SetAllPoints()
                r.bg:SetColorTexture(1, 1, 1, 0.03)
                r.fill = r:CreateTexture(nil, "ARTWORK")
                r.fill:SetPoint("TOPLEFT", 0, 0)
                r.fill:SetPoint("BOTTOMLEFT", 0, 0)
                r.left = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "LEFT")
                r.left:SetPoint("LEFT", 8, 0)
                r.left:SetPoint("RIGHT", -130, 0)
                r.right = W.CreateLabel(r, "", 10, Theme.COLORS.TEXT_DIM, "RIGHT")
                r.right:SetPoint("RIGHT", -8, 0)
                self.detailRows[idx] = r
            end
            return r
        end

        local rowIdx = 0
        local availW = math.max(180, (detailSF:GetWidth() or 350) - 10)

        if key == "deaths" then
            annDeathBtn:Show()
            detailTitle:SetText((entry.name or "") .. " · " .. FormatDur(entry.total))
            local recap = entry.recap or {}
            if #recap == 0 then
                rowIdx = rowIdx + 1
                local r = AcquireDetailRow(rowIdx)
                r:SetPoint("TOPLEFT", 0, -dy); r:SetPoint("TOPRIGHT", -6, -dy)
                r.fill:SetWidth(1); r.fill:SetColorTexture(0, 0, 0, 0)
                r.left:SetText(isZH and "无详细死亡回放事件" or "No death recap events")
                r.right:SetText("")
                r:Show()
                dy = dy + 26
            else
                for _, ev in ipairs(recap) do
                    rowIdx = rowIdx + 1
                    local r = AcquireDetailRow(rowIdx)
                    r:SetPoint("TOPLEFT", 0, -dy); r:SetPoint("TOPRIGHT", -6, -dy)
                    r.fill:SetWidth(availW)
                    if ev.isHeal then
                        r.fill:SetColorTexture(0.08, 0.55, 0.25, 0.22)
                    elseif ev.isFatal then
                        r.fill:SetColorTexture(0.85, 0.16, 0.16, 0.42)
                    else
                        r.fill:SetColorTexture(0.65, 0.18, 0.18, 0.20)
                    end
                    local prefix = ev.isFatal and (isZH and "[致死] " or "[FATAL] ") or ""
                    r.left:SetText(string.format("-%.1fs  %s%s", ev.dt or 0, prefix, ev.spell or ""))
                    local sign = ev.isHeal and "+" or "-"
                    local okTxt = (ev.overkill and ev.overkill > 0) and (" (" .. (isZH and "过量 " or "ok ") .. FormatNum(ev.overkill) .. ")") or ""
                    local pctTxt = ev.hpPct and (" " .. ev.hpPct .. "%") or ""
                    r.right:SetText(sign .. FormatNum(ev.amt) .. okTxt .. pctTxt)
                    r:Show()
                    dy = dy + 26
                end
            end
        elseif key == "enemy" then
            annDeathBtn:Hide()
            detailTitle:SetText((entry.name or "") .. " · " .. FormatNum(entry.total))
            local atks = entry.attackers or {}
            local maxA = (atks[1] and atks[1].total) or 1
            for _, a in ipairs(atks) do
                rowIdx = rowIdx + 1
                local r = AcquireDetailRow(rowIdx)
                r:SetPoint("TOPLEFT", 0, -dy); r:SetPoint("TOPRIGHT", -6, -dy)
                local frac = (maxA > 0) and math.max(0.02, math.min(1, (a.total or 0) / maxA)) or 0.02
                r.fill:SetWidth(math.max(2, availW * frac))
                local cr, cg, cb = Compat.GetClassColor(a.class)
                r.fill:SetColorTexture(cr or 0.5, cg or 0.5, cb or 0.5, 0.30)
                local pct = (entry.total and entry.total > 0) and ((a.total / entry.total) * 100) or 0
                r.left:SetText(a.name or "")
                r.right:SetText(string.format("%s (%.1f%%)", FormatNum(a.total), pct))
                r:Show()
                dy = dy + 26
            end
        else
            annDeathBtn:Hide()
            local isCount = (key == "interrupts" or key == "dispels")
            detailTitle:SetText((entry.name or "") .. " · " .. (isCount and tostring(entry.total or 0) or FormatNum(entry.total)))
            local spells = entry.spells or {}
            local maxS = (spells[1] and spells[1].total) or 1
            local cr, cg, cb = Compat.GetClassColor(entry.class)
            for _, sp in ipairs(spells) do
                rowIdx = rowIdx + 1
                local r = AcquireDetailRow(rowIdx)
                r:SetPoint("TOPLEFT", 0, -dy); r:SetPoint("TOPRIGHT", -6, -dy)
                local frac = (maxS > 0) and math.max(0.02, math.min(1, (sp.total or 0) / maxS)) or 0.02
                r.fill:SetWidth(math.max(2, availW * frac))
                r.fill:SetColorTexture(cr or 0.2, cg or 0.65, cb or 0.55, 0.28)
                local pct = (entry.total and entry.total > 0) and ((sp.total / entry.total) * 100) or 0
                r.left:SetText(sp.name or "")
                r.right:SetText(isCount and tostring(sp.total or 0) or string.format("%s (%.1f%%)", FormatNum(sp.total), pct))
                r:Show()
                dy = dy + 26
            end

            if key == "damage" and entry.targets and #entry.targets > 0 then
                dy = dy + 8
                rowIdx = rowIdx + 1
                local hdr = AcquireDetailRow(rowIdx)
                hdr:SetPoint("TOPLEFT", 0, -dy); hdr:SetPoint("TOPRIGHT", -6, -dy)
                hdr.fill:SetWidth(1); hdr.fill:SetColorTexture(0, 0, 0, 0)
                hdr.left:SetText(isZH and "--- 转火目标分布 ---" or "--- Targets ---")
                hdr.right:SetText("")
                hdr:Show()
                dy = dy + 24

                local maxT = entry.targets[1].total or 1
                for _, t in ipairs(entry.targets) do
                    rowIdx = rowIdx + 1
                    local r = AcquireDetailRow(rowIdx)
                    r:SetPoint("TOPLEFT", 0, -dy); r:SetPoint("TOPRIGHT", -6, -dy)
                    local frac = (maxT > 0) and math.max(0.02, math.min(1, (t.total or 0) / maxT)) or 0.02
                    r.fill:SetWidth(math.max(2, availW * frac))
                    r.fill:SetColorTexture(0.82, 0.22, 0.22, 0.28)
                    local pct = (entry.total and entry.total > 0) and ((t.total / entry.total) * 100) or 0
                    r.left:SetText(t.name or "")
                    r.right:SetText(string.format("%s (%.1f%%)", FormatNum(t.total), pct))
                    r:Show()
                    dy = dy + 26
                end
            end
        end

        detailSF.content:SetHeight(math.max(60, dy + 8))
        detailSF:UpdateThumb()
    end

    self.RefreshUI = function()
        for i = 1, #metricButtons do
            local b = metricButtons[i]
            b:SetStyle(b.metricKey == self.selectedMetric and "accent" or "default")
        end

        local fight = self:GetActiveFight()
        if not fight then
            fightDrop:SetText(isZH and "暂无战斗记录..." or "No fights...")
            emptyBox:Show()
            for i = 1, #self.rankRows do self.rankRows[i]:Hide() end
            for i = 1, #self.detailRows do self.detailRows[i]:Hide() end
            return
        end
        emptyBox:Hide()

        local tag = fight.isBoss and (fight.success and (isZH and "[击杀] " or "[Kill] ") or (isZH and "[灭团] " or "[Wipe] ")) or (isZH and "[战斗] " or "[Pull] ")
        fightDrop:SetText(tag .. (fight.name or "") .. " (" .. FormatDur(fight.duration) .. ")")

        local key = self.selectedMetric or "damage"
        local list = fight[key] or {}
        if self.selectedRowIdx > #list then self.selectedRowIdx = 1 end

        for i = 1, #self.rankRows do self.rankRows[i]:Hide() end
        local isCount = (key == "interrupts" or key == "dispels")
        local isDeaths = (key == "deaths")
        local maxVal = (not isDeaths and list[1] and list[1].total) or 1
        local totalSum = 0
        if not isDeaths then
            for i = 1, #list do totalSum = totalSum + (list[i].total or 0) end
        end

        local availW = math.max(200, (rankSF:GetWidth() or 410) - 10)
        local ly = 0
        for i = 1, #list do
            local entry = list[i]
            local isSel = (i == self.selectedRowIdx)
            local r = self.rankRows[i]
            if not r then
                r = CreateFrame("Button", nil, rankSF.content)
                r:SetHeight(26)
                r.bg = r:CreateTexture(nil, "BACKGROUND")
                r.bg:SetAllPoints()
                r.bg:SetColorTexture(1, 1, 1, 0.03)
                r.fill = r:CreateTexture(nil, "ARTWORK")
                r.fill:SetPoint("TOPLEFT", 0, 0)
                r.fill:SetPoint("BOTTOMLEFT", 0, 0)
                r.selBorder = CreateFrame("Frame", nil, r)
                r.selBorder:SetAllPoints()
                r.left = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "LEFT")
                r.left:SetPoint("LEFT", 8, 0)
                r.left:SetPoint("RIGHT", -148, 0)
                r.right = W.CreateLabel(r, "", 10, Theme.COLORS.TEXT, "RIGHT")
                r.right:SetPoint("RIGHT", -8, 0)
                self.rankRows[i] = r
            end
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -ly)
            r:SetPoint("TOPRIGHT", -6, -ly)
            local frac = isDeaths and 1 or ((maxVal > 0) and math.max(0.03, math.min(1, (entry.total or 0) / maxVal)) or 0.03)
            r.fill:SetWidth(math.max(2, availW * frac))
            if key == "enemy" or isDeaths then
                r.fill:SetColorTexture(0.75, 0.18, 0.18, isSel and 0.42 or 0.24)
            else
                local cr, cg, cb = Compat.GetClassColor(entry.class)
                r.fill:SetColorTexture(cr or 0.25, cg or 0.65, cb or 0.55, isSel and 0.46 or 0.28)
            end
            if isSel then
                local ar, ag, ab = Theme:GetAccent()
                Theme:SetBackdrop(r.selBorder, { 0, 0, 0, 0 }, { ar, ag, ab, 0.90 }, 1)
            else
                Theme:SetBackdrop(r.selBorder, { 0, 0, 0, 0 }, { 1, 1, 1, 0.04 }, 1)
            end

            r.left:SetText(string.format("%d. %s", i, entry.name or ""))
            if isDeaths then
                r.right:SetText(FormatDur(entry.total) .. (entry.killBlow ~= "" and (" · " .. entry.killBlow) or ""))
            elseif isCount then
                r.right:SetText(tostring(entry.total or 0))
            else
                local pct = (totalSum > 0) and (((entry.total or 0) / totalSum) * 100) or 0
                r.right:SetText(string.format("%s (%s/s · %.1f%%)", FormatNum(entry.total), FormatNum(entry.aps), pct))
            end

            r:SetScript("OnClick", function()
                self.selectedRowIdx = i
                self:RefreshUI()
            end)
            r:Show()
            ly = ly + 28
        end
        rankSF.content:SetHeight(math.max(60, ly + 8))
        rankSF:UpdateThumb()

        RenderDetails(fight, list)
    end
end
