local _, FRT = ...

local FightLog = {}
FRT.FightLog = FightLog

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

FightLog.rankRows = {}
FightLog.detailRows = {}
FightLog.selectedFightIdx = 1
FightLog.selectedMetric = "overview"
FightLog.viewMode = "player" -- "player" | "spell"
FightLog.classFilter = "ALL"
FightLog.searchText = ""
FightLog.selectedRowIdx = 1
FightLog.viewingOverall = false
FightLog.overallFight = nil
FightLog._pendingMeta = nil
FightLog._activeEncounter = nil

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

local function GetSpellIcon(spellID)
    if spellID and spellID > 0 then
        if _G.C_Spell and type(_G.C_Spell.GetSpellTexture) == "function" then
            local ok, tex = pcall(_G.C_Spell.GetSpellTexture, spellID)
            if ok and not IsSecret(tex) and tex then return tex end
        end
        if type(_G.GetSpellTexture) == "function" then
            local ok, tex = pcall(_G.GetSpellTexture, spellID)
            if ok and not IsSecret(tex) and tex then return tex end
        end
    end
    return 134400
end

local function DisplayPlayerName(name, classToken, forAnnounce)
    local raw = Compat.ShortName(name or "")
    if classToken and not forAnnounce then
        return Compat.ColorText(raw, classToken)
    end
    return raw
end

local function MatchClassFilter(entryClass, filter)
    if not filter or filter == "ALL" then return true end
    return entryClass == filter
end

local METRICS = {
    { key = "overview",   zh = "总览",   en = "Overview",  w = 50 },
    { key = "damage",     zh = "伤害",   en = "Damage",    w = 50, bySpell = true },
    { key = "healing",    zh = "治疗",   en = "Healing",   w = 50, bySpell = true },
    { key = "absorbs",    zh = "吸收",   en = "Absorbs",   w = 50, bySpell = true },
    { key = "effheal",    zh = "治+吸",  en = "EffHeal",   w = 54, bySpell = true },
    { key = "taken",      zh = "承伤",   en = "Taken",     w = 50, bySpell = true },
    { key = "avoidable",  zh = "可避免", en = "Avoid",     w = 58, bySpell = true },
    { key = "enemy",      zh = "敌方",   en = "Enemy",     w = 50 },
    { key = "interrupts", zh = "打断",   en = "Int",       w = 50, bySpell = true, isCount = true },
    { key = "dispels",    zh = "驱散",   en = "Dispel",    w = 50, bySpell = true, isCount = true },
    { key = "deaths",     zh = "死亡",   en = "Deaths",    w = 50 },
}

local METRIC_BY_KEY = {}
for i = 1, #METRICS do
    METRIC_BY_KEY[METRICS[i].key] = METRICS[i]
end

local function GetMetricLabel(key, isZH)
    local m = METRIC_BY_KEY[key]
    if m then return isZH and m.zh or m.en end
    return key
end

local function MetricSupportsBySpell(key)
    local m = METRIC_BY_KEY[key]
    return m and m.bySpell == true
end

local function MetricIsCount(key)
    local m = METRIC_BY_KEY[key]
    return m and m.isCount == true
end

local CLASS_LIST = {
    { key = "ALL",     zh = "全部职业", en = "All Classes" },
    { key = "WARRIOR", zh = "战士",     en = "Warrior" },
    { key = "PALADIN", zh = "圣骑士",   en = "Paladin" },
    { key = "HUNTER",  zh = "猎人",     en = "Hunter" },
    { key = "ROGUE",   zh = "盗贼",     en = "Rogue" },
    { key = "PRIEST",  zh = "牧师",     en = "Priest" },
    { key = "SHAMAN",  zh = "萨满",     en = "Shaman" },
    { key = "MAGE",    zh = "法师",     en = "Mage" },
    { key = "WARLOCK", zh = "术士",     en = "Warlock" },
    { key = "DRUID",   zh = "德鲁伊",   en = "Druid" },
}

local function GetClassFilterLabel(key, isZH)
    for i = 1, #CLASS_LIST do
        if CLASS_LIST[i].key == key then
            return isZH and CLASS_LIST[i].zh or CLASS_LIST[i].en
        end
    end
    return isZH and "全部职业" or "All Classes"
end

local function GetCfg()
    FRT.DB.global.fightLog = FRT.DB.global.fightLog or {
        autoCapture = true,
        bossOnlyAuto = true,
        maxFights = 30,
        announceChannel = "AUTO",
        fights = {},
    }
    local c = FRT.DB.global.fightLog
    if type(c.fights) ~= "table" then c.fights = {} end
    if type(c.maxFights) ~= "number" or c.maxFights < 5 then c.maxFights = 30 end
    if not c.announceChannel then c.announceChannel = "AUTO" end
    if c.autoCapture == nil then c.autoCapture = true end
    if c.bossOnlyAuto == nil then c.bossOnlyAuto = true end
    return c
end

local function FetchSession(sessionID, dmType, sessionType)
    if not _G.C_DamageMeter then return nil end
    if sessionID and type(_G.C_DamageMeter.GetCombatSessionFromID) == "function" then
        local ok, s = pcall(_G.C_DamageMeter.GetCombatSessionFromID, sessionID, dmType)
        if ok and s then return s end
    end
    if type(_G.C_DamageMeter.GetCombatSessionFromType) == "function" and _G.Enum and _G.Enum.DamageMeterSessionType then
        local sType = sessionType or _G.Enum.DamageMeterSessionType.Current
        local ok, s = pcall(_G.C_DamageMeter.GetCombatSessionFromType, sType, dmType)
        if ok and s then return s end
    end
    return nil
end

local function FetchSource(sessionID, dmType, guid, cid, sessionType)
    if not _G.C_DamageMeter then return nil end
    if sessionID and type(_G.C_DamageMeter.GetCombatSessionSourceFromID) == "function" then
        local ok, sd = pcall(_G.C_DamageMeter.GetCombatSessionSourceFromID, sessionID, dmType, guid, cid)
        if ok and sd then return sd end
    end
    if type(_G.C_DamageMeter.GetCombatSessionSourceFromType) == "function" and _G.Enum and _G.Enum.DamageMeterSessionType then
        local sType = sessionType or _G.Enum.DamageMeterSessionType.Current
        local ok, sd = pcall(_G.C_DamageMeter.GetCombatSessionSourceFromType, sType, dmType, guid, cid)
        if ok and sd then return sd end
    end
    return nil
end

local function ExtractSpells(sessionID, dmType, src, limit, sessionType)
    local out = {}
    local sd = FetchSource(sessionID, dmType, src.sourceGUID, src.sourceCreatureID, sessionType)
    if not sd or type(sd.combatSpells) ~= "table" then return out end
    local maxN = limit or 20
    for i = 1, math.min(#sd.combatSpells, maxN) do
        local sp = sd.combatSpells[i]
        local amt = SafeVal(sp.totalAmount)
        local spName
        local sid = SafeVal(sp.spellID)
        if type(sid) ~= "number" or sid <= 0 then sid = nil end
        if sid and _G.C_Spell and type(_G.C_Spell.GetSpellName) == "function" then
            local okN, sn = pcall(_G.C_Spell.GetSpellName, sid)
            if okN then spName = SafeVal(sn) end
        end
        local creature = SafeVal(sp.creatureName)
        if (not spName or spName == "") and creature and creature ~= "" then
            spName = creature
        end
        if type(amt) == "number" and amt > 0 then
            local overkill = SafeVal(sp.overkillAmount)
            local aps = SafeVal(sp.amountPerSecond)
            local avoidable = SafeVal(sp.isAvoidable) == true
            local deadly = SafeVal(sp.isDeadly) == true
            out[#out + 1] = {
                spellID = sid,
                name = spName or "未知技能",
                total = amt,
                aps = (type(aps) == "number") and aps or nil,
                overkill = (type(overkill) == "number" and overkill > 0) and overkill or nil,
                avoidable = avoidable or nil,
                deadly = deadly or nil,
                creature = (creature and creature ~= "" and creature ~= spName) and creature or nil,
            }
        end
    end
    table.sort(out, function(a, b) return (a.total or 0) > (b.total or 0) end)
    return out
end

local function ExtractDeathRecap(recapID)
    local out = {}
    local maxHP = 0
    local preDmg = 0
    local preHeal = 0
    local windowSec = 0
    if not _G.C_DeathRecap or not recapID or IsSecret(recapID) or recapID <= 0 then
        return out, maxHP, preDmg, preHeal, windowSec
    end
    if type(_G.C_DeathRecap.GetRecapEvents) ~= "function" then
        return out, maxHP, preDmg, preHeal, windowSec
    end
    local ok, events = pcall(_G.C_DeathRecap.GetRecapEvents, recapID)
    if not ok or type(events) ~= "table" or #events == 0 then
        return out, maxHP, preDmg, preHeal, windowSec
    end

    if type(_G.C_DeathRecap.GetRecapMaxHealth) == "function" then
        local okH, hp = pcall(_G.C_DeathRecap.GetRecapMaxHealth, recapID)
        hp = okH and SafeVal(hp) or nil
        if type(hp) == "number" and hp > 0 then maxHP = hp end
    end

    local rev = {}
    for i = #events, 1, -1 do
        rev[#rev + 1] = events[i]
    end
    local startIdx = math.max(1, #rev - 14)
    local deathTs = SafeVal(rev[#rev] and rev[#rev].timestamp) or 0

    for i = startIdx, #rev do
        local ev = rev[i]
        local evType = SafeVal(ev.event) or ""
        local isHeal = (evType == "SPELL_HEAL" or evType == "SPELL_PERIODIC_HEAL")
        local spellID = SafeVal(ev.spellId)
        if type(spellID) ~= "number" or spellID <= 0 then spellID = nil end
        local spellName = SafeVal(ev.spellName)
        if not spellName or spellName == "" then
            if isHeal then spellName = "治疗"
            elseif evType == "SWING_DAMAGE" then spellName = "近战攻击"
            else spellName = "未知来源" end
        end
        local ts = SafeVal(ev.timestamp)
        local dt = (type(ts) == "number" and type(deathTs) == "number" and deathTs >= ts) and (deathTs - ts) or 0
        local amt = SafeVal(ev.amount) or 0
        if type(amt) ~= "number" then amt = 0 end
        local overkill = SafeVal(ev.overkill) or 0
        local curHP = SafeVal(ev.currentHP) or 0
        local hpPct = (maxHP > 0 and type(curHP) == "number") and math.max(0, math.min(100, math.floor((curHP / maxHP) * 100 + 0.5))) or nil
        local isFatal = (i == #rev and not isHeal)
        if isHeal then
            preHeal = preHeal + amt
        else
            preDmg = preDmg + amt
        end
        if dt > windowSec then windowSec = dt end
        out[#out + 1] = {
            dt = dt,
            spellID = spellID,
            spell = spellName,
            amt = amt,
            overkill = (type(overkill) == "number" and overkill > 0) and overkill or 0,
            hpPct = hpPct,
            isHeal = isHeal,
            isFatal = isFatal,
        }
    end
    return out, maxHP, preDmg, preHeal, windowSec
end

local function BuildDeathTimeMap(fight)
    local map = {}
    local deaths = fight and fight.deaths
    if type(deaths) == "table" then
        for i = 1, #deaths do
            local d = deaths[i]
            if d and d.name and not map[d.name] then
                map[d.name] = tonumber(d.total) or 0
            end
        end
    end
    return map
end

local function SumListTotal(list)
    local sum = 0
    if type(list) ~= "table" then return 0 end
    for i = 1, #list do
        sum = sum + (tonumber(list[i].total) or 0)
    end
    return sum
end

function FightLog:BuildEffectiveHealingList(fight)
    if not fight then return {} end
    local byName = {}
    local list = {}
    local dur = math.max(1, tonumber(fight.duration) or 1)

    local function AddGroup(srcList, isAbsorb)
        if type(srcList) ~= "table" then return end
        for i = 1, #srcList do
            local p = srcList[i]
            local nm = p and p.name
            if nm and nm ~= "" then
                local e = byName[nm]
                if not e then
                    e = {
                        name = nm,
                        class = p.class,
                        specIcon = p.specIcon,
                        total = 0,
                        healTotal = 0,
                        absorbTotal = 0,
                        aps = 0,
                        spells = {},
                    }
                    byName[nm] = e
                    list[#list + 1] = e
                end
                if not e.class and p.class then e.class = p.class end
                if not e.specIcon and p.specIcon then e.specIcon = p.specIcon end
                local tot = tonumber(p.total) or 0
                e.total = e.total + tot
                if isAbsorb then
                    e.absorbTotal = e.absorbTotal + tot
                else
                    e.healTotal = e.healTotal + tot
                end
                local spells = p.spells or {}
                for si = 1, #spells do
                    local sp = spells[si]
                    e.spells[#e.spells + 1] = {
                        spellID = sp.spellID,
                        name = sp.name,
                        total = sp.total,
                        aps = sp.aps,
                        overkill = sp.overkill,
                        isAbsorb = isAbsorb or nil,
                        creature = sp.creature,
                    }
                end
            end
        end
    end

    AddGroup(fight.healing, false)
    AddGroup(fight.absorbs, true)

    for i = 1, #list do
        local e = list[i]
        e.aps = e.total / dur
        table.sort(e.spells, function(a, b) return (a.total or 0) > (b.total or 0) end)
    end
    table.sort(list, function(a, b) return (a.total or 0) > (b.total or 0) end)
    return list
end

function FightLog:GetMetricList(fight, key)
    if not fight then return {} end
    if key == "effheal" then
        return self:BuildEffectiveHealingList(fight)
    end
    return fight[key] or {}
end

function FightLog:BuildSpellAggregateList(fight, metricKey, classFilter, searchQ)
    local players = self:GetMetricList(fight, metricKey)
    local aggMap = {}
    local aggList = {}
    local q = (searchQ or ""):lower()

    for i = 1, #players do
        local p = players[i]
        if MatchClassFilter(p.class, classFilter) then
            local pDisp = DisplayPlayerName(p.name, p.class, true):lower()
            local pMatch = (q == "") or pDisp:find(q, 1, true) or (p.name or ""):lower():find(q, 1, true)
            local spells = p.spells or {}
            for si = 1, #spells do
                local sp = spells[si]
                local sName = sp.name or "未知技能"
                local sMatch = (q == "") or sName:lower():find(q, 1, true)
                if pMatch or sMatch then
                    local sk = (sp.spellID and ("id:" .. tostring(sp.spellID))) or ("nm:" .. sName)
                    if sp.isAbsorb then sk = sk .. ":abs" end
                    local g = aggMap[sk]
                    if not g then
                        g = {
                            spellID = sp.spellID,
                            name = sName,
                            total = 0,
                            overkill = 0,
                            avoidable = sp.avoidable == true,
                            deadly = sp.deadly == true,
                            isAbsorb = sp.isAbsorb == true,
                            playerMap = {},
                            players = {},
                        }
                        aggMap[sk] = g
                        aggList[#aggList + 1] = g
                    end
                    if sp.avoidable then g.avoidable = true end
                    if sp.deadly then g.deadly = true end
                    local amt = tonumber(sp.total) or 0
                    local okAmt = tonumber(sp.overkill) or 0
                    g.total = g.total + amt
                    g.overkill = g.overkill + okAmt

                    local pe = g.playerMap[p.name]
                    if not pe then
                        pe = {
                            name = p.name,
                            class = p.class,
                            specIcon = p.specIcon,
                            total = 0,
                            overkill = 0,
                        }
                        g.playerMap[p.name] = pe
                        g.players[#g.players + 1] = pe
                    end
                    pe.total = pe.total + amt
                    pe.overkill = pe.overkill + okAmt
                end
            end
        end
    end

    for i = 1, #aggList do
        local g = aggList[i]
        g.playerCount = #g.players
        g.playerMap = nil
        table.sort(g.players, function(a, b) return (a.total or 0) > (b.total or 0) end)
    end
    table.sort(aggList, function(a, b) return (a.total or 0) > (b.total or 0) end)
    return aggList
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

    FRT:RegisterEvent("ENCOUNTER_END", function(_, _, encName, _, groupSize, success, encUnitStatus)
        local bossStatus = {}
        local wipeHpPct = nil
        if type(encUnitStatus) == "table" then
            for i = 1, #encUnitStatus do
                local u = encUnitStatus[i]
                if type(u) == "table" then
                    local bn = SafeVal(u.creatureName)
                    local hp = SafeVal(u.remainingHealthPercent)
                    if type(hp) == "number" then
                        hp = math.max(0, math.min(100, hp))
                        bossStatus[#bossStatus + 1] = {
                            name = bn or "首领",
                            hpPct = hp,
                        }
                        if not wipeHpPct or hp > wipeHpPct then
                            wipeHpPct = hp
                        end
                    end
                end
            end
        end
        local isSuccess = (SafeVal(success) == 1)
        self._pendingMeta = {
            name = SafeVal(encName) or (self._activeEncounter and self._activeEncounter.name) or "首领",
            size = SafeVal(groupSize) or (self._activeEncounter and self._activeEncounter.size) or (GetNumGroupMembers() or 0),
            success = isSuccess,
            isBoss = true,
            bossStatus = (#bossStatus > 0) and bossStatus or nil,
            wipeHpPct = (not isSuccess) and wipeHpPct or nil,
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
        if self._pendingMeta then
            if not self._captureScheduled then
                self:ScheduleCapture(0.7)
            end
            return
        end
        if cfg.bossOnlyAuto ~= false then
            return
        end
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

local function BuildFightRecordFromSession(sessionID, sessionName, duration, meta, sessionType)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local dmEnum = _G.Enum.DamageMeterType

    local function ReadStandard(dmType, includeSpells)
        local s = FetchSession(sessionID, dmType, sessionType)
        local out = {}
        if not s or type(s.combatSources) ~= "table" then return out end
        for i = 1, math.min(#s.combatSources, 40) do
            local src = s.combatSources[i]
            local nm = SafeVal(src.name)
            local tot = SafeVal(src.totalAmount)
            if type(nm) == "string" and nm ~= "" and type(tot) == "number" then
                nm = nm:match("^([^%-]+)") or nm
                local specIcon = SafeVal(src.specIconID)
                if type(specIcon) ~= "number" or specIcon <= 0 then specIcon = nil end
                local entry = {
                    name = nm,
                    class = SafeVal(src.classFilename),
                    specIcon = specIcon,
                    total = tot,
                    aps = (type(SafeVal(src.amountPerSecond)) == "number") and SafeVal(src.amountPerSecond) or (duration > 0 and tot / duration or 0),
                    spells = includeSpells and ExtractSpells(sessionID, dmType, src, 20, sessionType) or {},
                }
                out[#out + 1] = entry
            end
        end
        table.sort(out, function(a, b) return (a.total or 0) > (b.total or 0) end)
        return out
    end

    local damageList = ReadStandard(dmEnum.DamageDone, true)
    local healingList = ReadStandard(dmEnum.HealingDone, true)
    local absorbsList = (dmEnum.Absorbs ~= nil) and ReadStandard(dmEnum.Absorbs, true) or {}
    local takenList = ReadStandard(dmEnum.DamageTaken, true)
    local avoidableList = ReadStandard(dmEnum.AvoidableDamageTaken, true)
    local interruptList = ReadStandard(dmEnum.Interrupts, true)
    local dispelList = ReadStandard(dmEnum.Dispels, true)

    -- Enemy Damage Taken + per-player target focus breakdown
    local enemyList = {}
    local targetsByPlayer = {}
    do
        local es = FetchSession(sessionID, dmEnum.EnemyDamageTaken, sessionType)
        if es and type(es.combatSources) == "table" then
            for i = 1, math.min(#es.combatSources, 20) do
                local en = es.combatSources[i]
                local eName = SafeVal(en.name) or (isZH and "未知目标" or "Unknown")
                local eTotal = SafeVal(en.totalAmount) or 0
                local atkMap = {}
                local atkList = {}
                local sd = FetchSource(sessionID, dmEnum.EnemyDamageTaken, en.sourceGUID, en.sourceCreatureID, sessionType)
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
        local ds = FetchSession(sessionID, dmEnum.Deaths, sessionType)
        if ds and type(ds.combatSources) == "table" then
            for i = #ds.combatSources, 1, -1 do
                local src = ds.combatSources[i]
                local nm = SafeVal(src.name)
                if type(nm) == "string" and nm ~= "" then
                    nm = nm:match("^([^%-]+)") or nm
                    local dTime = SafeVal(src.deathTimeSeconds) or 0
                    local specIcon = SafeVal(src.specIconID)
                    if type(specIcon) ~= "number" or specIcon <= 0 then specIcon = nil end
                    local recap, maxHP, preDmg, preHeal, windowSec = ExtractDeathRecap(src.deathRecapID)
                    local killBlow = ""
                    local killSpellID = nil
                    for j = #recap, 1, -1 do
                        if recap[j].isFatal then
                            killSpellID = recap[j].spellID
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
                        specIcon = specIcon,
                        total = (type(dTime) == "number") and dTime or 0,
                        killBlow = killBlow,
                        killSpellID = killSpellID,
                        maxHP = maxHP,
                        preDmg = preDmg,
                        preHeal = preHeal,
                        windowSec = windowSec,
                        recap = recap,
                    }
                end
            end
        end
    end
    table.sort(deathList, function(a, b) return (a.total or 0) < (b.total or 0) end)

    local ts = (type(date) == "function" and date("%Y-%m-%d %H:%M")) or ""
    local clock = (type(date) == "function" and date("%H:%M")) or ""
    local zone = SafeVal(GetRealZoneText()) or (isZH and "未知区域" or "Unknown")
    local fightName = (meta and meta.name) or (sessionName and sessionName ~= "" and sessionName) or (isZH and "战斗记录" or "Combat")

    return {
        sig = tostring(sessionID or (sessionType and "overall" or "cur")) .. ":" .. tostring(math.floor((duration or 0) + 0.5)),
        time = ts,
        clock = clock,
        zone = zone,
        name = fightName,
        isBoss = (meta and meta.isBoss) == true,
        success = (meta and meta.success) == true,
        bossStatus = meta and meta.bossStatus or nil,
        wipeHpPct = meta and meta.wipeHpPct or nil,
        duration = duration or 0,
        size = (meta and meta.size) or (GetNumGroupMembers() or 0),
        damage = damageList,
        healing = healingList,
        absorbs = absorbsList,
        taken = takenList,
        avoidable = avoidableList,
        enemy = enemyList,
        interrupts = interruptList,
        dispels = dispelList,
        deaths = deathList,
    }
end

local function TrimFightsKeepPinned(fights, maxFights)
    local idx = #fights
    while #fights > maxFights and idx >= 1 do
        if not fights[idx].pinned then
            table.remove(fights, idx)
        end
        idx = idx - 1
    end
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

    local fight = BuildFightRecordFromSession(sessionID, sessionName, duration, meta, nil)
    if #fight.damage == 0 and #fight.healing == 0 and #fight.deaths == 0 and not forceManual then
        return false
    end

    self._lastCaptureSig = sig
    local cfg = GetCfg()
    table.insert(cfg.fights, 1, fight)
    TrimFightsKeepPinned(cfg.fights, cfg.maxFights)
    self.viewingOverall = false
    self.selectedFightIdx = 1
    self.selectedRowIdx = 1
    if self.RefreshUI then self:RefreshUI() end
    if forceManual then
        Compat.Print(isZH and ("已抓取战斗：「" .. fight.name .. "」(" .. FormatDur(duration) .. ")") or ("Captured fight: " .. fight.name .. " (" .. FormatDur(duration) .. ")"))
    end
    return true
end

function FightLog:SyncAllAvailableSessions(forceNotify)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    if not _G.C_DamageMeter or not _G.Enum or not _G.Enum.DamageMeterType then
        if forceNotify then
            Compat.Print(isZH and "当前客户端未提供 C_DamageMeter 数据接口。" or "C_DamageMeter API is unavailable.")
        end
        return 0
    end
    if IsCombatRestricted() then
        if forceNotify then
            Compat.Print(isZH and "战斗中数据处于加密状态，请脱战后再同步。" or "Cannot sync combat sessions during combat.")
        end
        return 0
    end
    if type(_G.C_DamageMeter.GetAvailableCombatSessions) ~= "function" then
        self:CaptureFromDamageMeter(nil, forceNotify)
        return 0
    end
    local okL, list = pcall(_G.C_DamageMeter.GetAvailableCombatSessions)
    if not okL or type(list) ~= "table" or #list == 0 then
        if forceNotify then
            Compat.Print(isZH and "当前客户端暂无可同步的历史战斗分段。" or "No available combat sessions found.")
        end
        return 0
    end

    local cfg = GetCfg()
    local existingSigs = {}
    for i = 1, #cfg.fights do
        if cfg.fights[i].sig then
            existingSigs[cfg.fights[i].sig] = true
        end
    end

    local added = 0
    for i = 1, #list do
        local s = list[i]
        local sid = SafeVal(s.sessionID)
        local sName = SafeVal(s.name)
        local dur = SafeVal(s.durationSeconds) or 0
        if type(dur) == "number" and dur >= 3 then
            local sig = tostring(sid or "cur") .. ":" .. tostring(math.floor(dur + 0.5))
            if not existingSigs[sig] then
                local fight = BuildFightRecordFromSession(sid, sName, dur, nil, nil)
                if #fight.damage > 0 or #fight.healing > 0 or #fight.deaths > 0 then
                    table.insert(cfg.fights, 1, fight)
                    existingSigs[sig] = true
                    added = added + 1
                end
            end
        end
    end

    TrimFightsKeepPinned(cfg.fights, cfg.maxFights)
    if added > 0 then
        self.viewingOverall = false
        self.selectedFightIdx = 1
        self.selectedRowIdx = 1
        if self.RefreshUI then self:RefreshUI() end
    end
    if forceNotify then
        if added > 0 then
            Compat.Print(isZH and ("已同步 " .. added .. " 条新的历史战斗分段。") or ("Synced " .. added .. " new combat session(s)."))
        else
            Compat.Print(isZH and "历史战斗分段已是最新，无新增记录。" or "All available combat sessions are already synced.")
        end
    end
    return added
end

function FightLog:CaptureOverallSession()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    if not _G.C_DamageMeter or not _G.Enum or not _G.Enum.DamageMeterType or not _G.Enum.DamageMeterSessionType then
        Compat.Print(isZH and "当前客户端未提供全程总计接口。" or "Overall session API is unavailable.")
        return false
    end
    if IsCombatRestricted() then
        Compat.Print(isZH and "战斗中无法读取全程总计，请脱战后重试。" or "Cannot read Overall session during combat.")
        return false
    end
    local overallType = _G.Enum.DamageMeterSessionType.Overall
    local dur = 0
    if type(_G.C_DamageMeter.GetSessionDurationSeconds) == "function" then
        local okD, d = pcall(_G.C_DamageMeter.GetSessionDurationSeconds, overallType)
        if okD and type(SafeVal(d)) == "number" then dur = SafeVal(d) end
    end
    local fight = BuildFightRecordFromSession(nil, isZH and "全程总计 (Overall)" or "Overall Session", dur, {
        name = isZH and "全程总计 (Overall)" or "Overall Session",
        isBoss = false,
        success = false,
    }, overallType)
    fight.isOverall = true
    if #fight.damage == 0 and #fight.healing == 0 and #fight.deaths == 0 then
        Compat.Print(isZH and "当前全程总计暂无战斗数据。" or "No data in Overall session yet.")
        return false
    end
    self.overallFight = fight
    self.viewingOverall = true
    self.selectedRowIdx = 1
    if self.RefreshUI then self:RefreshUI() end
    return true
end

function FightLog:BuildSampleFight()
    local ts = (type(date) == "function" and date("%Y-%m-%d %H:%M")) or "2026-12-29 21:00"
    local clock = (type(date) == "function" and date("%H:%M")) or "21:00"
    local sample = {
        sig = "demo:" .. tostring(Compat.EpochNow and Compat.EpochNow() or 1),
        time = ts,
        clock = clock,
        zone = "海加尔峰",
        name = "演示: 首领战",
        isBoss = true,
        success = false,
        bossStatus = { { name = "演示首领", hpPct = 4.2 } },
        wipeHpPct = 4.2,
        duration = 198,
        size = 20,
        damage = {
            {
                name = "艾伦", class = "WARRIOR", total = 482000, aps = 2434,
                spells = {
                    { spellID = 23894, name = "嗜血", total = 162000, overkill = 4200 },
                    { spellID = 11567, name = "英勇打击", total = 148000 },
                    { spellID = 1680, name = "旋风斩", total = 102000 },
                    { spellID = 20662, name = "斩杀", total = 70000, overkill = 18500 },
                },
                targets = { { name = "演示首领", total = 398000 }, { name = "召唤小怪", total = 84000 } },
            },
            {
                name = "米花", class = "MAGE", total = 446000, aps = 2252,
                spells = {
                    { spellID = 10181, name = "寒冰箭", total = 301000 },
                    { spellID = 1240047, name = "冰枪术", total = 98000 },
                    { spellID = 10187, name = "暴风雪", total = 47000 },
                },
                targets = { { name = "演示首领", total = 382000 }, { name = "召唤小怪", total = 64000 } },
            },
            {
                name = "小K", class = "ROGUE", total = 419000, aps = 2116,
                spells = {
                    { spellID = 11294, name = "邪恶攻击", total = 189000 },
                    { spellID = 11300, name = "剔骨", total = 128000, overkill = 3100 },
                    { spellID = 11358, name = "致命毒药", total = 102000 },
                },
                targets = { { name = "演示首领", total = 401000 }, { name = "召唤小怪", total = 18000 } },
            },
        },
        healing = {
            {
                name = "丸子", class = "PRIEST", total = 368000, aps = 1858,
                spells = {
                    { spellID = 10961, name = "治疗祷言", total = 178000, overkill = 32400 },
                    { spellID = 10917, name = "快速治疗", total = 112000, overkill = 8900 },
                    { spellID = 10929, name = "恢复", total = 78000, overkill = 14200 },
                },
            },
            {
                name = "李", class = "DRUID", total = 324000, aps = 1636,
                spells = {
                    { spellID = 9841, name = "回春术", total = 146000, overkill = 28500 },
                    { spellID = 9858, name = "愈合", total = 108000, overkill = 16000 },
                    { spellID = 9889, name = "治疗之触", total = 70000, overkill = 11200 },
                },
            },
        },
        absorbs = {
            {
                name = "丸子", class = "PRIEST", total = 112000, aps = 566,
                spells = {
                    { spellID = 10901, name = "真言术：盾", total = 112000 },
                },
            },
            {
                name = "老王", class = "WARRIOR", total = 24000, aps = 121,
                spells = {
                    { spellID = 2565, name = "盾牌格挡", total = 24000 },
                },
            },
        },
        taken = {
            {
                name = "老王", class = "WARRIOR", total = 142000, aps = 717,
                spells = {
                    { name = "近战攻击", total = 98000 },
                    { spellID = 10414, name = "暗影震击", total = 44000 },
                },
            },
            {
                name = "小K", class = "ROGUE", total = 39000, aps = 197,
                spells = {
                    { spellID = 11678, name = "火焰之雨", total = 39000, avoidable = true, deadly = true },
                },
            },
            {
                name = "米花", class = "MAGE", total = 18500, aps = 93,
                spells = {
                    { spellID = 11678, name = "火焰之雨", total = 18500, avoidable = true },
                },
            },
        },
        avoidable = {
            {
                name = "小K", class = "ROGUE", total = 39000, aps = 197,
                spells = {
                    { spellID = 11678, name = "火焰之雨", total = 39000, avoidable = true, deadly = true },
                },
            },
            {
                name = "米花", class = "MAGE", total = 18500, aps = 93,
                spells = {
                    { spellID = 11678, name = "火焰之雨", total = 18500, avoidable = true },
                },
            },
        },
        enemy = {
            { name = "演示首领", total = 1181000, aps = 5964, attackers = { { name = "小K", class = "ROGUE", total = 401000 }, { name = "艾伦", class = "WARRIOR", total = 398000 }, { name = "米花", class = "MAGE", total = 382000 } } },
            { name = "召唤小怪", total = 166000, aps = 838, attackers = { { name = "艾伦", class = "WARRIOR", total = 84000 }, { name = "米花", class = "MAGE", total = 64000 }, { name = "小K", class = "ROGUE", total = 18000 } } },
        },
        interrupts = {
            { name = "艾伦", class = "WARRIOR", total = 6, aps = 0, spells = { { spellID = 6554, name = "拳击", total = 6 } } },
            { name = "小K", class = "ROGUE", total = 4, aps = 0, spells = { { spellID = 1769, name = "脚踢", total = 4 } } },
        },
        dispels = {
            { name = "丸子", class = "PRIEST", total = 8, aps = 0, spells = { { spellID = 988, name = "驱散魔法", total = 8 } } },
        },
        deaths = {
            {
                name = "小K", class = "ROGUE", total = 132,
                killBlow = "火焰之雨 -4850 (过量 1240)",
                killSpellID = 11678,
                maxHP = 9200,
                preDmg = 11570,
                preHeal = 1950,
                windowSec = 4.2,
                recap = {
                    { dt = 4.2, spellID = 11678, spell = "火焰之雨", amt = 3100, hpPct = 68, isHeal = false, isFatal = false },
                    { dt = 2.6, spellID = 10917, spell = "快速治疗", amt = 1950, hpPct = 82, isHeal = true, isFatal = false },
                    { dt = 1.4, spellID = 11678, spell = "火焰之雨", amt = 3620, hpPct = 41, isHeal = false, isFatal = false },
                    { dt = 0.0, spellID = 11678, spell = "火焰之雨", amt = 4850, overkill = 1240, hpPct = 0, isHeal = false, isFatal = true },
                },
            },
        },
    }
    local cfg = GetCfg()
    table.insert(cfg.fights, 1, sample)
    TrimFightsKeepPinned(cfg.fights, cfg.maxFights)
    self.viewingOverall = false
    self.selectedFightIdx = 1
    self.selectedRowIdx = 1
    self.selectedMetric = "overview"
    if self.RefreshUI then self:RefreshUI() end
end

function FightLog:GetActiveFight()
    if self.viewingOverall and self.overallFight then
        return self.overallFight
    end
    local cfg = GetCfg()
    return cfg.fights[self.selectedFightIdx] or cfg.fights[1]
end

local function FormatFightHeaderTag(f, isZH)
    if not f then return "" end
    if f.isOverall then return isZH and "[全程] " or "[All] " end
    local pin = f.pinned and (isZH and "[锁] " or "[Pin] ") or ""
    if f.isBoss then
        if f.success then
            return pin .. (isZH and "[击杀] " or "[Kill] ")
        else
            local hp = f.wipeHpPct and string.format(" %.1f%%", f.wipeHpPct) or ""
            return pin .. (isZH and ("[灭" .. hp .. "] ") or ("[Wipe" .. hp .. "] "))
        end
    end
    return pin .. (isZH and "[战斗] " or "[Pull] ")
end

function FightLog:AnnounceOverview()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local fight = self:GetActiveFight()
    if not fight then return end
    local cfg = GetCfg()
    local dur = math.max(1, tonumber(fight.duration) or 1)
    local dmgTot = SumListTotal(fight.damage)
    local effList = self:BuildEffectiveHealingList(fight)
    local effTot = SumListTotal(effList)
    local absTot = SumListTotal(fight.absorbs)
    local avoidList = fight.avoidable or {}
    local deaths = fight.deaths or {}

    local statusTxt = ""
    if fight.isBoss then
        if fight.success then
            statusTxt = isZH and " [击杀]" or " [Kill]"
        elseif fight.wipeHpPct then
            statusTxt = string.format(isZH and " [灭团 %.1f%%]" or " [Wipe %.1f%%]", fight.wipeHpPct)
        else
            statusTxt = isZH and " [灭团]" or " [Wipe]"
        end
    end
    local lines = {
        string.format("[FRT 复盘摘要] %s%s (%s)", fight.name or "", statusTxt, FormatDur(dur)),
        string.format("总伤 %s (%s/s) | 有效治疗(治+吸) %s (%s/s) | 吸收 %s",
            FormatNum(dmgTot), FormatNum(dmgTot / dur), FormatNum(effTot), FormatNum(effTot / dur), FormatNum(absTot)),
    }
    if #deaths > 0 then
        local dParts = {}
        for i = 1, math.min(#deaths, 3) do
            local d = deaths[i]
            local tag = (i == 1) and "一血 " or ""
            dParts[#dParts + 1] = string.format("%s%s(%s)", tag, DisplayPlayerName(d.name, d.class, true), FormatDur(d.total))
        end
        lines[#lines + 1] = string.format("阵亡 %d 人: %s", #deaths, table.concat(dParts, "、"))
    else
        lines[#lines + 1] = isZH and "阵亡 0 人 (无人减员)" or "Deaths: 0"
    end
    if #avoidList > 0 then
        local aParts = {}
        for i = 1, math.min(#avoidList, 3) do
            local a = avoidList[i]
            aParts[#aParts + 1] = string.format("%s %s", DisplayPlayerName(a.name, a.class, true), FormatNum(a.total))
        end
        lines[#lines + 1] = "可避免承伤: " .. table.concat(aParts, " / ")
    end
    local intTot = SumListTotal(fight.interrupts)
    local dispTot = SumListTotal(fight.dispels)
    if intTot > 0 or dispTot > 0 then
        lines[#lines + 1] = string.format("全团打断: %d 次 | 全团驱散: %d 次", intTot, dispTot)
    end
    Compat.SendChatLines(cfg.announceChannel or "AUTO", lines)
end

function FightLog:AnnounceCurrentView()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local fight = self:GetActiveFight()
    if not fight then return end
    local key = self.selectedMetric or "overview"
    if key == "overview" then
        self:AnnounceOverview()
        return
    end
    local cfg = GetCfg()
    if self.viewMode == "spell" and MetricSupportsBySpell(key) then
        local sList = self:BuildSpellAggregateList(fight, key, self.classFilter, self.searchText)
        if #sList == 0 then
            Compat.Print(isZH and "当前视角无数据可通报。" or "No data to announce.")
            return
        end
        local isCount = MetricIsCount(key)
        local lines = {
            string.format("[FRT 战斗分析] %s (%s) - %s (按技能)", fight.name or "", FormatDur(fight.duration), GetMetricLabel(key, isZH)),
        }
        for i = 1, math.min(#sList, 5) do
            local g = sList[i]
            if isCount then
                lines[#lines + 1] = string.format("%d. %s: %d 次 (%d人)", i, g.name, g.total or 0, g.playerCount or 0)
            else
                lines[#lines + 1] = string.format("%d. %s: %s (%d人)", i, g.name, FormatNum(g.total), g.playerCount or 0)
            end
        end
        Compat.SendChatLines(cfg.announceChannel or "AUTO", lines)
        return
    end

    local list = self:GetMetricList(fight, key)
    if #list == 0 then
        Compat.Print(isZH and "当前维度无数据可通报。" or "No data to announce.")
        return
    end
    local lines = {}
    lines[#lines + 1] = string.format("[FRT 战斗分析] %s (%s) - %s", fight.name or "", FormatDur(fight.duration), GetMetricLabel(key, isZH))
    if key == "deaths" then
        for i = 1, math.min(#list, 5) do
            local d = list[i]
            local tag = (i == 1) and "[一血] " or ""
            lines[#lines + 1] = string.format("%d. %s%s [%s] %s", i, tag, DisplayPlayerName(d.name, d.class, true), FormatDur(d.total), d.killBlow ~= "" and d.killBlow or (isZH and "死亡" or "Dead"))
        end
    else
        local isCount = MetricIsCount(key)
        for i = 1, math.min(#list, 5) do
            local r = list[i]
            local pName = (key == "enemy") and (r.name or "") or DisplayPlayerName(r.name, r.class, true)
            if isCount then
                lines[#lines + 1] = string.format("%d. %s: %d", i, pName, r.total or 0)
            else
                lines[#lines + 1] = string.format("%d. %s: %s (%s/s)", i, pName, FormatNum(r.total), FormatNum(r.aps))
            end
        end
    end
    Compat.SendChatLines(cfg.announceChannel or "AUTO", lines)
end

function FightLog:AnnounceDeathRecap(entry)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local fight = self:GetActiveFight()
    if not fight or not entry then return end
    local cfg = GetCfg()
    local lines = {}
    lines[#lines + 1] = string.format("[FRT 死因] %s (%s) - %s [%s]", fight.name or "", FormatDur(fight.duration), DisplayPlayerName(entry.name, entry.class, true), FormatDur(entry.total))
    if (entry.preDmg or 0) > 0 or (entry.preHeal or 0) > 0 then
        lines[#lines + 1] = string.format("  死前 %.1fs: 承伤 %s / 获治疗 %s", entry.windowSec or 0, FormatNum(entry.preDmg), FormatNum(entry.preHeal))
    end
    local recap = entry.recap or {}
    local startIdx = math.max(1, #recap - 4)
    for i = startIdx, #recap do
        local ev = recap[i]
        local sign = ev.isHeal and "+" or "-"
        local tag = ev.isFatal and (isZH and " [致死]" or " [FATAL]") or ""
        local pct = ev.hpPct and (" (" .. ev.hpPct .. "%)") or ""
        lines[#lines + 1] = string.format("  -%.1fs %s %s%s%s%s", ev.dt or 0, ev.spell or "", sign, FormatNum(ev.amt), pct, tag)
    end
    Compat.SendChatLines(cfg.announceChannel or "AUTO", lines)
end

function FightLog:AnnounceSelectedDetail(titleName, rows, total, isCount, isPlayerRows)
    local fight = self:GetActiveFight()
    if not fight or not rows or #rows == 0 then return end
    local cfg = GetCfg()
    local lines = {
        string.format("[FRT 明细] %s - %s (%s)", fight.name or "", titleName or "", isCount and (tostring(total or 0) .. "次") or FormatNum(total)),
    }
    for i = 1, math.min(#rows, 5) do
        local r = rows[i]
        local lbl = isPlayerRows and DisplayPlayerName(r.name, r.class, true) or (r.name or "")
        local pct = (total and total > 0) and string.format(" (%.1f%%)", ((r.total or 0) / total) * 100) or ""
        if isCount then
            lines[#lines + 1] = string.format("  %d. %s: %d", i, lbl, r.total or 0)
        else
            lines[#lines + 1] = string.format("  %d. %s: %s%s", i, lbl, FormatNum(r.total), pct)
        end
    end
    Compat.SendChatLines(cfg.announceChannel or "AUTO", lines)
end

function FightLog:ShowExportModal()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local fight = self:GetActiveFight()
    if not fight then
        W.ShowScrollableTextModal(isZH and "导出战斗分析" or "Export Fight Analysis", isZH and "暂无战斗记录。" or "No fight records.", "")
        return
    end
    local key = self.selectedMetric or "overview"
    local lines = {
        string.format("[%s] %s | %s (%s) | %s", fight.time or "", fight.zone or "", fight.name or "", FormatDur(fight.duration), GetMetricLabel(key, isZH)),
        "",
    }
    if key == "overview" then
        local dur = math.max(1, tonumber(fight.duration) or 1)
        lines[#lines + 1] = string.format("总伤: %s (%s/s)", FormatNum(SumListTotal(fight.damage)), FormatNum(SumListTotal(fight.damage) / dur))
        lines[#lines + 1] = string.format("治疗: %s | 吸收: %s | 治+吸: %s",
            FormatNum(SumListTotal(fight.healing)), FormatNum(SumListTotal(fight.absorbs)), FormatNum(SumListTotal(self:BuildEffectiveHealingList(fight))))
        lines[#lines + 1] = string.format("承伤: %s | 可避免: %s | 打断: %d | 驱散: %d | 阵亡: %d",
            FormatNum(SumListTotal(fight.taken)), FormatNum(SumListTotal(fight.avoidable)),
            SumListTotal(fight.interrupts), SumListTotal(fight.dispels), #(fight.deaths or {}))
        if fight.bossStatus then
            for _, bs in ipairs(fight.bossStatus) do
                lines[#lines + 1] = string.format("首领剩余血量: %s %.1f%%", bs.name or "", bs.hpPct or 0)
            end
        end
    elseif key == "deaths" then
        for i, d in ipairs(fight.deaths or {}) do
            lines[#lines + 1] = string.format("%d. %s [%s] %s", i, DisplayPlayerName(d.name, d.class, true), FormatDur(d.total), d.killBlow or "")
            for _, ev in ipairs(d.recap or {}) do
                local sign = ev.isHeal and "+" or "-"
                local pct = ev.hpPct and (" (" .. ev.hpPct .. "%)") or ""
                lines[#lines + 1] = string.format("   -%.1fs %s %s%s%s%s", ev.dt or 0, ev.spell or "", sign, FormatNum(ev.amt), pct, ev.isFatal and " [致死]" or "")
            end
        end
    elseif self.viewMode == "spell" and MetricSupportsBySpell(key) then
        local sList = self:BuildSpellAggregateList(fight, key, self.classFilter, self.searchText)
        local isCount = MetricIsCount(key)
        for i, g in ipairs(sList) do
            lines[#lines + 1] = string.format("%d. %s: %s (%d人)", i, g.name, isCount and tostring(g.total or 0) or FormatNum(g.total), g.playerCount or 0)
        end
    else
        local list = self:GetMetricList(fight, key)
        local isCount = MetricIsCount(key)
        for i, r in ipairs(list) do
            local nm = (key == "enemy") and (r.name or "") or DisplayPlayerName(r.name, r.class, true)
            if isCount then
                lines[#lines + 1] = string.format("%d. %s: %d", i, nm, r.total or 0)
            else
                lines[#lines + 1] = string.format("%d. %s: %s (%s/s)", i, nm, FormatNum(r.total), FormatNum(r.aps))
            end
        end
    end
    W.ShowScrollableTextModal(
        isZH and ("导出战斗分析 - " .. (fight.name or "")) or ("Export Fight - " .. (fight.name or "")),
        table.concat(lines, "\n"),
        GetMetricLabel(key, isZH) .. " · " .. FormatDur(fight.duration)
    )
end

local function SetSpellHoverTooltip(frame, spellID, title, extraLines)
    frame:SetScript("OnEnter", function(selfF)
        if not _G.GameTooltip then return end
        GameTooltip:SetOwner(selfF, "ANCHOR_RIGHT")
        local ok = false
        if spellID and spellID > 0 then
            ok = pcall(GameTooltip.SetSpellByID, GameTooltip, spellID)
        end
        if not ok then
            GameTooltip:SetText(title or "技能", 1, 1, 1)
        end
        if extraLines and #extraLines > 0 then
            GameTooltip:AddLine(" ")
            for i = 1, #extraLines do
                local l = extraLines[i]
                GameTooltip:AddLine(l.text, l.r or 0.85, l.g or 0.90, l.b or 0.95)
            end
        end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function()
        if _G.GameTooltip then GameTooltip:Hide() end
    end)
end

function FightLog:BuildUI(parent)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local cfg = GetCfg()

    -- Row 1: Top fight toolbar (h=38)
    local topBar = W.CreateCard(parent, nil, 38, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    topBar:SetPoint("TOPLEFT", 14, -10)
    topBar:SetPoint("TOPRIGHT", -14, -10)

    local fightDrop
    fightDrop = W.CreateDropdown(topBar, 224, 24, function()
        local out = {}
        if self.overallFight then
            out[#out + 1] = {
                text = (isZH and "[全程] 全程总计 (" or "[All] Overall (") .. FormatDur(self.overallFight.duration) .. ")",
                value = "OVERALL",
                selected = self.viewingOverall == true,
            }
        end
        for i, f in ipairs(cfg.fights) do
            out[#out + 1] = {
                text = FormatFightHeaderTag(f, isZH) .. (f.name or "") .. " (" .. FormatDur(f.duration) .. ") " .. (f.clock or ""),
                value = i,
                selected = (not self.viewingOverall) and (i == self.selectedFightIdx),
            }
        end
        return out
    end, function(val)
        if val == "OVERALL" then
            self.viewingOverall = true
        else
            self.viewingOverall = false
            self.selectedFightIdx = tonumber(val) or 1
        end
        self.selectedRowIdx = 1
        self:RefreshUI()
    end, isZH and "暂无战斗记录..." or "No fights...")
    fightDrop:SetPoint("LEFT", 8, 0)

    local pinBtn = W.CreateButton(topBar, isZH and "锁定" or "Pin", 44, 24, function()
        if self.viewingOverall then return end
        local f = cfg.fights[self.selectedFightIdx]
        if f then
            f.pinned = not f.pinned
            self:RefreshUI()
        end
    end, "default")
    pinBtn:SetPoint("LEFT", fightDrop, "RIGHT", 6, 0)

    local delBtn = W.CreateButton(topBar, isZH and "删除" or "Del", 44, 24, function()
        if self.viewingOverall then
            self.viewingOverall = false
            self.overallFight = nil
            self:RefreshUI()
            return
        end
        if cfg.fights[self.selectedFightIdx] then
            table.remove(cfg.fights, self.selectedFightIdx)
            if self.selectedFightIdx > #cfg.fights then self.selectedFightIdx = math.max(1, #cfg.fights) end
            self.selectedRowIdx = 1
            self:RefreshUI()
        end
    end, "ghost")
    delBtn:SetPoint("LEFT", pinBtn, "RIGHT", 4, 0)

    local syncBtn = W.CreateButton(topBar, isZH and "同步分段" or "Sync All", 70, 24, function()
        self:SyncAllAvailableSessions(true)
    end, "accent")
    syncBtn:SetPoint("LEFT", delBtn, "RIGHT", 6, 0)

    local overallBtn = W.CreateButton(topBar, isZH and "全程总计" or "Overall", 68, 24, function()
        self:CaptureOverallSession()
    end, "default")
    overallBtn:SetPoint("LEFT", syncBtn, "RIGHT", 6, 0)

    local clrBtn = W.CreateButton(topBar, FRT.L.CLEAR, 44, 24, function()
        local kept = {}
        for i = 1, #cfg.fights do
            if cfg.fights[i].pinned then
                kept[#kept + 1] = cfg.fights[i]
            end
        end
        cfg.fights = kept
        self.viewingOverall = false
        self.selectedFightIdx = 1
        self.selectedRowIdx = 1
        self:RefreshUI()
    end, "danger")
    clrBtn:SetPoint("RIGHT", -8, 0)

    local expBtn = W.CreateButton(topBar, FRT.L.EXPORT, 46, 24, function()
        self:ShowExportModal()
    end, "default")
    expBtn:SetPoint("RIGHT", clrBtn, "LEFT", -4, 0)

    local annBtn = W.CreateButton(topBar, isZH and "通报" or "Report", 48, 24, function()
        self:AnnounceCurrentView()
    end, "default")
    annBtn:SetPoint("RIGHT", expBtn, "LEFT", -4, 0)

    local chDrop
    chDrop = W.CreateDropdown(topBar, 88, 24, function()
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
    chDrop:SetPoint("RIGHT", annBtn, "LEFT", -4, 0)

    -- Row 2: 11 Metric tabs + Boss-Only toggle
    local tabBar = CreateFrame("Frame", nil, parent)
    tabBar:SetHeight(26)
    tabBar:SetPoint("TOPLEFT", 14, -54)
    tabBar:SetPoint("TOPRIGHT", -14, -54)

    local metricButtons = {}
    local tx = 0
    for i = 1, #METRICS do
        local info = METRICS[i]
        local w = info.w or 50
        local b = W.CreateButton(tabBar, isZH and info.zh or info.en, w, 24, function()
            self.selectedMetric = info.key
            self.selectedRowIdx = 1
            if not MetricSupportsBySpell(info.key) then
                self.viewMode = "player"
            end
            self:RefreshUI()
        end, (self.selectedMetric == info.key) and "accent" or "default")
        b:SetPoint("LEFT", tx, 0)
        b.metricKey = info.key
        metricButtons[#metricButtons + 1] = b
        tx = tx + w + 4
    end

    local bossOnlyLbl = W.CreateLabel(tabBar, isZH and "仅录Boss" or "Boss Only", 11, Theme.COLORS.TEXT_DIM, "RIGHT")
    bossOnlyLbl:SetPoint("RIGHT", 0, 0)
    local bossOnlyToggle = W.CreateToggle(tabBar, cfg.bossOnlyAuto ~= false, function(v)
        cfg.bossOnlyAuto = v
    end)
    bossOnlyToggle:SetPoint("RIGHT", bossOnlyLbl, "LEFT", -6, 0)

    -- Row 3: Contextual filter bar (View mode + Class filter + Search + Demo + Capture)
    local filterBar = CreateFrame("Frame", nil, parent)
    filterBar:SetHeight(28)
    filterBar:SetPoint("TOPLEFT", 14, -86)
    filterBar:SetPoint("TOPRIGHT", -14, -86)

    local byPlayerBtn = W.CreateButton(filterBar, isZH and "按玩家" or "By Player", 64, 24, function()
        self.viewMode = "player"
        self.selectedRowIdx = 1
        self:RefreshUI()
    end, "accent")
    byPlayerBtn:SetPoint("LEFT", 0, 0)

    local bySpellBtn = W.CreateButton(filterBar, isZH and "按技能" or "By Spell", 64, 24, function()
        self.viewMode = "spell"
        self.selectedRowIdx = 1
        self:RefreshUI()
    end, "default")
    bySpellBtn:SetPoint("LEFT", byPlayerBtn, "RIGHT", 4, 0)

    local classDrop
    classDrop = W.CreateDropdown(filterBar, 102, 24, function()
        local items = {}
        for i = 1, #CLASS_LIST do
            local cl = CLASS_LIST[i]
            items[#items + 1] = {
                text = isZH and cl.zh or cl.en,
                value = cl.key,
                selected = (self.classFilter == cl.key),
            }
        end
        return items
    end, function(val, item)
        self.classFilter = val
        self.selectedRowIdx = 1
        classDrop:SetText(item.text or GetClassFilterLabel(val, isZH))
        self:RefreshUI()
    end, GetClassFilterLabel(self.classFilter, isZH))
    classDrop:SetPoint("LEFT", bySpellBtn, "RIGHT", 8, 0)

    local searchBox = W.CreateEditBox(filterBar, 180, 24, isZH and "搜索玩家或技能..." or "Search player/spell...")
    searchBox:SetPoint("LEFT", classDrop, "RIGHT", 8, 0)
    searchBox.onTextChanged = function(txt)
        self.searchText = (txt or ""):lower()
        self.selectedRowIdx = 1
        self:RefreshUI()
    end

    local capBtn = W.CreateButton(filterBar, isZH and "抓取最近" or "Capture", 72, 24, function()
        self:CaptureFromDamageMeter(nil, true)
    end, "default")
    capBtn:SetPoint("RIGHT", 0, 0)

    local demoBtn = W.CreateButton(filterBar, isZH and "演示" or "Demo", 50, 24, function()
        self:BuildSampleFight()
    end, "ghost")
    demoBtn:SetPoint("RIGHT", capBtn, "LEFT", -6, 0)

    -- Overview Pane (ScrollFrame)
    local overviewBox = CreateFrame("Frame", nil, parent)
    overviewBox:SetPoint("TOPLEFT", 14, -120)
    overviewBox:SetPoint("BOTTOMRIGHT", -14, 12)
    overviewBox:Hide()

    local overviewSF = W.CreateScrollFrame(overviewBox)
    overviewSF:SetAllPoints()

    -- Split View: Left Pane (Ranked bars) + Right Pane (Detail inspector)
    local leftPane = W.CreateCard(parent, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    leftPane:SetPoint("TOPLEFT", 14, -120)
    leftPane:SetPoint("BOTTOMLEFT", 14, 12)
    leftPane:SetWidth(410)

    local rankSF = W.CreateScrollFrame(leftPane)
    rankSF:SetPoint("TOPLEFT", 6, -6)
    rankSF:SetPoint("BOTTOMRIGHT", -6, 6)

    local rightPane = W.CreateCard(parent, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    rightPane:SetPoint("TOPLEFT", leftPane, "TOPRIGHT", 10, 0)
    rightPane:SetPoint("BOTTOMRIGHT", -14, 12)

    local detailHdr = CreateFrame("Frame", nil, rightPane)
    detailHdr:SetHeight(36)
    detailHdr:SetPoint("TOPLEFT", 0, 0)
    detailHdr:SetPoint("TOPRIGHT", 0, 0)
    local dDiv = detailHdr:CreateTexture(nil, "ARTWORK")
    dDiv:SetHeight(1)
    dDiv:SetPoint("BOTTOMLEFT", 8, 0)
    dDiv:SetPoint("BOTTOMRIGHT", -8, 0)
    dDiv:SetColorTexture(1, 1, 1, 0.08)

    local detailTitle = W.CreateLabel(detailHdr, "", 12, Theme.COLORS.TEXT, "LEFT")
    detailTitle:SetPoint("LEFT", 10, 0)
    detailTitle:SetPoint("RIGHT", -96, 0)

    local annDetailBtn = W.CreateButton(detailHdr, isZH and "通报明细" or "Report", 78, 22, function()
        if self._detailReportFn then self._detailReportFn() end
    end, "default")
    annDetailBtn:SetPoint("RIGHT", -8, 0)
    annDetailBtn:Hide()

    local deathSumBanner = CreateFrame("Frame", nil, rightPane)
    deathSumBanner:SetHeight(24)
    deathSumBanner:SetPoint("TOPLEFT", 8, -40)
    deathSumBanner:SetPoint("TOPRIGHT", -8, -40)
    Theme:SetBackdrop(deathSumBanner, { 0.14, 0.08, 0.08, 0.85 }, { 0.85, 0.28, 0.28, 0.45 }, 1)
    deathSumBanner:Hide()
    local deathSumLbl = W.CreateLabel(deathSumBanner, "", 11, { 1, 0.88, 0.86, 1 }, "LEFT")
    deathSumLbl:SetPoint("LEFT", 8, 0)
    deathSumLbl:SetPoint("RIGHT", -8, 0)

    local detailSF = W.CreateScrollFrame(rightPane)
    detailSF:SetPoint("TOPLEFT", 6, -42)
    detailSF:SetPoint("BOTTOMRIGHT", -6, 6)

    -- Empty state overlay
    local emptyBox = CreateFrame("Frame", nil, parent)
    emptyBox:SetPoint("TOPLEFT", 14, -120)
    emptyBox:SetPoint("BOTTOMRIGHT", -14, 12)
    Theme:SetBackdrop(emptyBox, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER, 1)
    emptyBox:SetFrameLevel(leftPane:GetFrameLevel() + 10)
    emptyBox:Hide()

    local emptyLbl = W.CreateLabel(emptyBox, isZH and "暂无战斗分析记录。\n脱战/首领战结束后自动记录（默认仅自动录 Boss，防止小怪冲掉记录）；\n也可以点击「同步分段」「抓取最近」或「查看演示数据」预览。" or "No fight records yet.\nBoss encounters auto-capture via C_DamageMeter & C_DeathRecap.\nClick Sync All, Capture, or Load Demo.", 12, Theme.COLORS.TEXT_DIM, "CENTER")
    emptyLbl:SetPoint("CENTER", 0, 26)

    local emptySyncBtn = W.CreateButton(emptyBox, isZH and "同步历史分段" or "Sync Sessions", 118, 28, function()
        self:SyncAllAvailableSessions(true)
    end, "accent")
    emptySyncBtn:SetPoint("CENTER", -68, -28)

    local emptyDemoBtn = W.CreateButton(emptyBox, isZH and "查看演示数据" or "Load Demo", 118, 28, function()
        self:BuildSampleFight()
    end, "default")
    emptyDemoBtn:SetPoint("CENTER", 68, -28)

    -- Build Overview Widgets once (reused on refresh)
    local ov = {}
    do
        local oc = overviewSF.content
        local hero = W.CreateCard(oc, nil, 56, { 0.09, 0.08, 0.072, 0.96 }, Theme.COLORS.BORDER)
        hero:SetPoint("TOPLEFT", 0, 0)
        hero:SetPoint("TOPRIGHT", -8, 0)
        ov.hero = hero

        ov.heroStripe = hero:CreateTexture(nil, "OVERLAY")
        ov.heroStripe:SetWidth(4)
        ov.heroStripe:SetPoint("TOPLEFT", 1, -1)
        ov.heroStripe:SetPoint("BOTTOMLEFT", 1, 1)

        ov.heroTitle = W.CreateLabel(hero, "", 14, Theme.COLORS.TEXT, "LEFT")
        ov.heroTitle:SetPoint("TOPLEFT", 14, -10)
        ov.heroTitle:SetPoint("TOPRIGHT", -140, -10)

        ov.heroSub = W.CreateLabel(hero, "", 11, Theme.COLORS.TEXT_DIM, "LEFT")
        ov.heroSub:SetPoint("TOPLEFT", 14, -32)
        ov.heroSub:SetPoint("TOPRIGHT", -140, -32)

        local ovAnnBtn = W.CreateButton(hero, isZH and "通报复盘摘要" or "Report Summary", 108, 26, function()
            self:AnnounceOverview()
        end, "accent")
        ovAnnBtn:SetPoint("RIGHT", -12, 0)

        ov.kpiCards = {}
        local kpiSpecs = {
            { key = "damage",     label = isZH and "全团总伤害" or "Total Damage", color = { 0.95, 0.45, 0.30 } },
            { key = "healing",    label = isZH and "全团治疗" or "Healing",          color = { 0.20, 0.82, 0.45 } },
            { key = "absorbs",    label = isZH and "全团吸收" or "Absorbs",          color = { 0.40, 0.78, 0.98 } },
            { key = "effheal",    label = isZH and "有效治疗(治+吸)" or "EffHeal",   color = { 0.05, 0.82, 0.62 } },
            { key = "taken",      label = isZH and "全团承伤" or "Dmg Taken",        color = { 0.95, 0.72, 0.28 } },
            { key = "avoidable",  label = isZH and "可避免承伤" or "Avoidable",      color = { 0.96, 0.48, 0.20 } },
            { key = "interrupts", label = isZH and "打断 / 驱散" or "Int / Dispel",  color = { 0.76, 0.56, 0.96 } },
            { key = "deaths",     label = isZH and "阵亡人数" or "Deaths",           color = { 0.95, 0.32, 0.32 } },
        }
        for i = 1, 8 do
            local sp = kpiSpecs[i]
            local b = CreateFrame("Button", nil, oc)
            b:SetHeight(56)
            Theme:SetBackdrop(b, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER, 1)
            local lbl = W.CreateLabel(b, sp.label, 10, Theme.COLORS.TEXT_DIM, "LEFT")
            lbl:SetPoint("TOPLEFT", 10, -8)
            lbl:SetPoint("TOPRIGHT", -8, -8)
            local val = W.CreateLabel(b, "0", 15, { sp.color[1], sp.color[2], sp.color[3], 1 }, "LEFT")
            val:SetPoint("TOPLEFT", 10, -24)
            val:SetPoint("TOPRIGHT", -8, -24)
            local sub = W.CreateLabel(b, "", 10, Theme.COLORS.TEXT_MUTED, "LEFT")
            sub:SetPoint("BOTTOMLEFT", 10, 6)
            sub:SetPoint("BOTTOMRIGHT", -8, 6)
            b:SetScript("OnEnter", function(selfB) Theme:SetBorderColor(selfB, sp.color[1], sp.color[2], sp.color[3], 0.75) end)
            b:SetScript("OnLeave", function(selfB) Theme:SetBorderColor(selfB, Theme.COLORS.BORDER[1], Theme.COLORS.BORDER[2], Theme.COLORS.BORDER[3], Theme.COLORS.BORDER[4] or 1) end)
            b:SetScript("OnClick", function()
                self.selectedMetric = sp.key
                self.selectedRowIdx = 1
                self:RefreshUI()
            end)
            ov.kpiCards[i] = { frame = b, val = val, sub = sub }
        end

        local function MakeSummaryCard(titleText, jumpKey)
            local c = W.CreateCard(oc, nil, 152, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
            local t = W.CreateLabel(c, titleText, 12, Theme.COLORS.TEXT, "LEFT")
            t:SetPoint("TOPLEFT", 10, -8)
            local jBtn = W.CreateButton(c, isZH and "查看详情" or "Details", 62, 20, function()
                self.selectedMetric = jumpKey
                self.selectedRowIdx = 1
                self:RefreshUI()
            end, "ghost")
            jBtn:SetPoint("TOPRIGHT", -6, -5)
            local div = c:CreateTexture(nil, "ARTWORK")
            div:SetHeight(1)
            div:SetPoint("TOPLEFT", 8, -28)
            div:SetPoint("TOPRIGHT", -8, -28)
            div:SetColorTexture(1, 1, 1, 0.06)
            local lines = {}
            for li = 1, 5 do
                local lf = CreateFrame("Button", nil, c)
                lf:SetHeight(22)
                lf:SetPoint("TOPLEFT", 8, -32 - (li - 1) * 23)
                lf:SetPoint("TOPRIGHT", -8, -32 - (li - 1) * 23)
                local lt = W.CreateLabel(lf, "", 11, Theme.COLORS.TEXT, "LEFT")
                lt:SetPoint("LEFT", 2, 0)
                lt:SetPoint("RIGHT", -122, 0)
                local rt = W.CreateLabel(lf, "", 10, Theme.COLORS.TEXT_DIM, "RIGHT")
                rt:SetPoint("RIGHT", -2, 0)
                lf:Hide()
                lines[li] = { btn = lf, left = lt, right = rt }
            end
            return { frame = c, lines = lines }
        end

        ov.cardDeaths = MakeSummaryCard(isZH and "阵亡时间轴 (点击查死因)" or "Deaths Timeline", "deaths")
        ov.cardAvoid = MakeSummaryCard(isZH and "可避免承伤 Top 5" or "Avoidable Damage Top 5", "avoidable")
        ov.cardDmg = MakeSummaryCard(isZH and "伤害输出 Top 5" or "Damage Top 5", "damage")
        ov.cardHeal = MakeSummaryCard(isZH and "有效治疗(治+吸) Top 5" or "Effective Healing Top 5", "effheal")
        ov.cardUtil = MakeSummaryCard(isZH and "打断 / 驱散 贡献" or "Interrupts / Dispels", "interrupts")
        ov.cardEnemy = MakeSummaryCard(isZH and "敌方目标伤害占比" or "Enemy Targets", "enemy")
    end

    local function LayoutOverview()
        local w = math.max(520, (overviewSF:GetWidth() or 800) - 10)
        local col4W = math.floor((w - 24) / 4)
        for i = 1, 8 do
            local col = (i - 1) % 4
            local row = math.floor((i - 1) / 4)
            local f = ov.kpiCards[i].frame
            f:ClearAllPoints()
            f:SetSize(col4W, 56)
            f:SetPoint("TOPLEFT", col * (col4W + 8), -66 - row * 64)
        end
        local col2W = math.floor((w - 8) / 2)
        local cards = { ov.cardDeaths, ov.cardAvoid, ov.cardDmg, ov.cardHeal, ov.cardUtil, ov.cardEnemy }
        for i = 1, #cards do
            local col = (i - 1) % 2
            local row = math.floor((i - 1) / 2)
            local cf = cards[i].frame
            cf:ClearAllPoints()
            cf:SetSize(col2W, 152)
            cf:SetPoint("TOPLEFT", col * (col2W + 8), -200 - row * 160)
        end
        overviewSF.content:SetWidth(w)
        overviewSF.content:SetHeight(690)
        overviewSF:UpdateThumb()
    end

    local function RenderOverview(fight)
        LayoutOverview()
        local dur = math.max(1, tonumber(fight.duration) or 1)
        local dmgTot = SumListTotal(fight.damage)
        local healTot = SumListTotal(fight.healing)
        local absTot = SumListTotal(fight.absorbs)
        local effList = self:BuildEffectiveHealingList(fight)
        local effTot = SumListTotal(effList)
        local takenTot = SumListTotal(fight.taken)
        local avoidTot = SumListTotal(fight.avoidable)
        local intTot = SumListTotal(fight.interrupts)
        local dispTot = SumListTotal(fight.dispels)
        local deaths = fight.deaths or {}

        if fight.isBoss then
            if fight.success then
                ov.heroStripe:SetColorTexture(0.05, 0.82, 0.62, 1)
                ov.heroTitle:SetText("|cff0cd29f[" .. (isZH and "击杀" or "Kill") .. "]|r  " .. (fight.name or ""))
            else
                ov.heroStripe:SetColorTexture(0.95, 0.34, 0.34, 1)
                local hpTxt = fight.wipeHpPct and string.format(" (Boss %.1f%%)", fight.wipeHpPct) or ""
                ov.heroTitle:SetText("|cffff6b6b[" .. (isZH and "灭团" or "Wipe") .. "]|r  " .. (fight.name or "") .. "|cffffb347" .. hpTxt .. "|r")
            end
        elseif fight.isOverall then
            ov.heroStripe:SetColorTexture(0.35, 0.72, 0.98, 1)
            ov.heroTitle:SetText("|cff6fc7ff[" .. (isZH and "全程总计" or "Overall") .. "]|r  " .. (fight.name or ""))
        else
            ov.heroStripe:SetColorTexture(0.65, 0.65, 0.65, 1)
            ov.heroTitle:SetText((fight.name or ""))
        end
        ov.heroSub:SetText(string.format("%s  |  %s  |  %s %s  |  %d %s",
            fight.zone or "", fight.time or "", isZH and "时长" or "Dur", FormatDur(dur),
            tonumber(fight.size) or 0, isZH and "人" or "ppl"))

        ov.kpiCards[1].val:SetText(FormatNum(dmgTot))
        ov.kpiCards[1].sub:SetText(FormatNum(dmgTot / dur) .. "/s")
        ov.kpiCards[2].val:SetText(FormatNum(healTot))
        ov.kpiCards[2].sub:SetText(FormatNum(healTot / dur) .. "/s")
        ov.kpiCards[3].val:SetText(FormatNum(absTot))
        ov.kpiCards[3].sub:SetText(FormatNum(absTot / dur) .. "/s")
        ov.kpiCards[4].val:SetText(FormatNum(effTot))
        ov.kpiCards[4].sub:SetText(FormatNum(effTot / dur) .. "/s")
        ov.kpiCards[5].val:SetText(FormatNum(takenTot))
        ov.kpiCards[5].sub:SetText(FormatNum(takenTot / dur) .. "/s")
        ov.kpiCards[6].val:SetText(FormatNum(avoidTot))
        local avPct = (takenTot > 0) and ((avoidTot / takenTot) * 100) or 0
        ov.kpiCards[6].sub:SetText(string.format("%.1f%% %s", avPct, isZH and "占比" or "of taken"))
        ov.kpiCards[7].val:SetText(string.format("%d / %d", intTot, dispTot))
        ov.kpiCards[7].sub:SetText(isZH and "打断 / 驱散" or "Int / Dispel")
        ov.kpiCards[8].val:SetText(tostring(#deaths))
        ov.kpiCards[8].sub:SetText((deaths[1] and ((isZH and "一血: " or "1st: ") .. DisplayPlayerName(deaths[1].name, deaths[1].class, true))) or (isZH and "零减员" or "Clean"))

        -- Deaths card
        for li = 1, 5 do
            local row = ov.cardDeaths.lines[li]
            local d = deaths[li]
            if d then
                local tag = (li == 1) and "|cffff5555[一血]|r " or ("#" .. li .. " ")
                row.left:SetText(tag .. DisplayPlayerName(d.name, d.class, false))
                row.right:SetText(FormatDur(d.total) .. (d.killBlow ~= "" and (" · " .. d.killBlow) or ""))
                row.btn:SetScript("OnClick", function()
                    self.selectedMetric = "deaths"
                    self.selectedRowIdx = li
                    self:RefreshUI()
                end)
                row.btn:Show()
            else
                row.btn:Hide()
            end
        end

        local function FillTop5Card(card, list, jumpMetric, isEnemy, isCount)
            local tot = SumListTotal(list)
            for li = 1, 5 do
                local row = card.lines[li]
                local e = list[li]
                if e then
                    row.left:SetText(string.format("%d. %s", li, isEnemy and (e.name or "") or DisplayPlayerName(e.name, e.class, false)))
                    if isCount then
                        row.right:SetText(tostring(e.total or 0) .. (isZH and " 次" or ""))
                    else
                        local pct = (tot > 0) and (((e.total or 0) / tot) * 100) or 0
                        row.right:SetText(string.format("%s (%.1f%%)", FormatNum(e.total), pct))
                    end
                    row.btn:SetScript("OnClick", function()
                        self.selectedMetric = jumpMetric
                        self.selectedRowIdx = li
                        self:RefreshUI()
                    end)
                    row.btn:Show()
                else
                    row.btn:Hide()
                end
            end
        end

        FillTop5Card(ov.cardAvoid, fight.avoidable or {}, "avoidable", false, false)
        FillTop5Card(ov.cardDmg, fight.damage or {}, "damage", false, false)
        FillTop5Card(ov.cardHeal, effList, "effheal", false, false)
        FillTop5Card(ov.cardEnemy, fight.enemy or {}, "enemy", true, false)

        -- Interrupts + Dispels combined card
        local utilRows = {}
        for i = 1, math.min(#(fight.interrupts or {}), 3) do
            local r = fight.interrupts[i]
            utilRows[#utilRows + 1] = { name = r.name, class = r.class, total = r.total, tag = isZH and "[打断] " or "[Int] ", jump = "interrupts", idx = i }
        end
        for i = 1, math.min(#(fight.dispels or {}), 2) do
            local r = fight.dispels[i]
            utilRows[#utilRows + 1] = { name = r.name, class = r.class, total = r.total, tag = isZH and "[驱散] " or "[Disp] ", jump = "dispels", idx = i }
        end
        for li = 1, 5 do
            local row = ov.cardUtil.lines[li]
            local u = utilRows[li]
            if u then
                row.left:SetText(u.tag .. DisplayPlayerName(u.name, u.class, false))
                row.right:SetText(tostring(u.total or 0) .. (isZH and " 次" or ""))
                row.btn:SetScript("OnClick", function()
                    self.selectedMetric = u.jump
                    self.selectedRowIdx = u.idx
                    self:RefreshUI()
                end)
                row.btn:Show()
            else
                row.btn:Hide()
            end
        end
    end

    local function AcquireDetailRow(idx)
        local r = self.detailRows[idx]
        if not r then
            r = CreateFrame("Frame", nil, detailSF.content)
            r:SetHeight(25)
            r.bg = r:CreateTexture(nil, "BACKGROUND")
            r.bg:SetAllPoints()
            r.bg:SetColorTexture(1, 1, 1, 0.03)
            r.fill = r:CreateTexture(nil, "ARTWORK")
            r.fill:SetPoint("TOPLEFT", 0, 0)
            r.fill:SetPoint("BOTTOMLEFT", 0, 0)
            r.icon = r:CreateTexture(nil, "OVERLAY")
            r.icon:SetSize(18, 18)
            r.icon:SetPoint("LEFT", 6, 0)
            r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            r.left = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "LEFT")
            r.left:SetPoint("LEFT", 28, 0)
            r.left:SetPoint("RIGHT", -150, 0)
            r.right = W.CreateLabel(r, "", 10, Theme.COLORS.TEXT, "RIGHT")
            r.right:SetPoint("RIGHT", -8, 0)
            r:EnableMouse(true)
            self.detailRows[idx] = r
        end
        return r
    end

    local function RenderDetails(fight, list, isSpellMode, deathMap)
        for i = 1, #self.detailRows do self.detailRows[i]:Hide() end
        local key = self.selectedMetric or "damage"
        local entry = list and list[self.selectedRowIdx] or nil
        deathSumBanner:Hide()
        detailSF:ClearAllPoints()
        detailSF:SetPoint("TOPLEFT", 6, -42)
        detailSF:SetPoint("BOTTOMRIGHT", -6, 6)
        self._detailReportFn = nil

        if not fight or not entry then
            detailTitle:SetText("")
            annDetailBtn:Hide()
            detailSF.content:SetHeight(40)
            detailSF:UpdateThumb()
            return
        end

        local dy = 0
        local rowIdx = 0
        local availW = math.max(180, (detailSF:GetWidth() or 360) - 10)
        local isCount = MetricIsCount(key)

        if key == "deaths" then
            annDetailBtn:SetText(isZH and "通报死因" or "Report Death")
            annDetailBtn:SetStyle("danger")
            annDetailBtn:Show()
            self._detailReportFn = function() self:AnnounceDeathRecap(entry) end
            detailTitle:SetText(DisplayPlayerName(entry.name, entry.class, false) .. " · " .. FormatDur(entry.total))

            if (entry.preDmg or 0) > 0 or (entry.preHeal or 0) > 0 then
                deathSumBanner:Show()
                deathSumLbl:SetText(string.format(isZH and "死前 %.1fs 汇总：承伤 |cffff6b6b-%s|r  /  获治疗 |cff0cd29f+%s|r" or "Last %.1fs: Taken |cffff6b6b-%s|r / Healed |cff0cd29f+%s|r",
                    entry.windowSec or 0, FormatNum(entry.preDmg), FormatNum(entry.preHeal)))
                detailSF:ClearAllPoints()
                detailSF:SetPoint("TOPLEFT", 6, -68)
                detailSF:SetPoint("BOTTOMRIGHT", -6, 6)
            end

            local recap = entry.recap or {}
            if #recap == 0 then
                rowIdx = rowIdx + 1
                local r = AcquireDetailRow(rowIdx)
                r:SetPoint("TOPLEFT", 0, -dy); r:SetPoint("TOPRIGHT", -6, -dy)
                r.fill:SetWidth(1); r.fill:SetColorTexture(0, 0, 0, 0)
                r.icon:Hide()
                r.left:SetPoint("LEFT", 8, 0)
                r.left:SetText(isZH and "无详细死亡回放事件" or "No death recap events")
                r.right:SetText("")
                r:SetScript("OnEnter", nil)
                r:Show()
                dy = dy + 26
            else
                for _, ev in ipairs(recap) do
                    rowIdx = rowIdx + 1
                    local r = AcquireDetailRow(rowIdx)
                    r:SetPoint("TOPLEFT", 0, -dy); r:SetPoint("TOPRIGHT", -6, -dy)
                    local barFrac = ev.hpPct and math.max(0.05, math.min(1, ev.hpPct / 100)) or 1
                    r.fill:SetWidth(math.max(2, availW * barFrac))
                    if ev.isHeal then
                        r.fill:SetColorTexture(0.08, 0.55, 0.25, 0.28)
                    elseif ev.isFatal then
                        r.fill:SetColorTexture(0.85, 0.16, 0.16, 0.45)
                        r.fill:SetWidth(availW)
                    else
                        r.fill:SetColorTexture(0.65, 0.18, 0.18, 0.24)
                    end
                    r.icon:SetTexture(GetSpellIcon(ev.spellID))
                    r.icon:Show()
                    r.left:SetPoint("LEFT", 28, 0)
                    local prefix = ev.isFatal and (isZH and "|cffff4444[致死]|r " or "|cffff4444[FATAL]|r ") or ""
                    r.left:SetText(string.format("-%.1fs  %s%s", ev.dt or 0, prefix, ev.spell or ""))
                    local sign = ev.isHeal and "+" or "-"
                    local okTxt = (ev.overkill and ev.overkill > 0) and (" (" .. (isZH and "过量 " or "ok ") .. FormatNum(ev.overkill) .. ")") or ""
                    local pctTxt = ev.hpPct and ("  " .. ev.hpPct .. "%") or ""
                    r.right:SetText(sign .. FormatNum(ev.amt) .. okTxt .. pctTxt)
                    SetSpellHoverTooltip(r, ev.spellID, ev.spell, {
                        { text = string.format("%s: %s%s%s", ev.isHeal and "治疗" or "伤害", sign, FormatNum(ev.amt), okTxt), r = 1, g = 0.9, b = 0.8 },
                    })
                    r:Show()
                    dy = dy + 27
                end
            end
        elseif isSpellMode then
            annDetailBtn:SetText(isZH and "通报明细" or "Report")
            annDetailBtn:SetStyle("default")
            annDetailBtn:Show()
            self._detailReportFn = function() self:AnnounceSelectedDetail(entry.name, entry.players, entry.total, isCount, true) end
            local tags = ""
            if entry.avoidable then tags = tags .. " |cffff9f43[" .. (isZH and "可避免" or "Avoid") .. "]|r" end
            if entry.deadly then tags = tags .. " |cffff5555[" .. (isZH and "致命" or "Deadly") .. "]|r" end
            detailTitle:SetText((entry.name or "") .. tags .. " · " .. (isCount and tostring(entry.total or 0) or FormatNum(entry.total)))
            local players = entry.players or {}
            local maxP = (players[1] and players[1].total) or 1
            for _, p in ipairs(players) do
                rowIdx = rowIdx + 1
                local r = AcquireDetailRow(rowIdx)
                r:SetPoint("TOPLEFT", 0, -dy); r:SetPoint("TOPRIGHT", -6, -dy)
                local frac = (maxP > 0) and math.max(0.02, math.min(1, (p.total or 0) / maxP)) or 0.02
                r.fill:SetWidth(math.max(2, availW * frac))
                local cr, cg, cb = Compat.GetClassColor(p.class)
                r.fill:SetColorTexture(cr or 0.4, cg or 0.6, cb or 0.8, 0.30)
                if p.specIcon then
                    r.icon:SetTexture(p.specIcon)
                    r.icon:Show()
                    r.left:SetPoint("LEFT", 28, 0)
                else
                    r.icon:Hide()
                    r.left:SetPoint("LEFT", 8, 0)
                end
                local dTag = deathMap[p.name] and (" |cffff6b6b[" .. (isZH and "亡 " or "RIP ") .. FormatDur(deathMap[p.name]) .. "]|r") or ""
                r.left:SetText(DisplayPlayerName(p.name, p.class, false) .. dTag)
                local pct = (entry.total and entry.total > 0) and ((p.total / entry.total) * 100) or 0
                local okTxt = (p.overkill and p.overkill > 0) and (" (" .. (isZH and "过量 " or "ok ") .. FormatNum(p.overkill) .. ")") or ""
                r.right:SetText(isCount and tostring(p.total or 0) or string.format("%s%s (%.1f%%)", FormatNum(p.total), okTxt, pct))
                r:SetScript("OnEnter", nil)
                r:Show()
                dy = dy + 27
            end
        elseif key == "enemy" then
            annDetailBtn:SetText(isZH and "通报明细" or "Report")
            annDetailBtn:SetStyle("default")
            annDetailBtn:Show()
            self._detailReportFn = function() self:AnnounceSelectedDetail(entry.name, entry.attackers, entry.total, false, true) end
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
                r.icon:Hide()
                r.left:SetPoint("LEFT", 8, 0)
                r.left:SetText(DisplayPlayerName(a.name, a.class, false))
                local pct = (entry.total and entry.total > 0) and ((a.total / entry.total) * 100) or 0
                r.right:SetText(string.format("%s (%.1f%%)", FormatNum(a.total), pct))
                r:SetScript("OnEnter", nil)
                r:Show()
                dy = dy + 27
            end
        else
            annDetailBtn:SetText(isZH and "通报明细" or "Report")
            annDetailBtn:SetStyle("default")
            annDetailBtn:Show()
            self._detailReportFn = function() self:AnnounceSelectedDetail(DisplayPlayerName(entry.name, entry.class, true), entry.spells, entry.total, isCount, false) end
            detailTitle:SetText(DisplayPlayerName(entry.name, entry.class, false) .. " · " .. (isCount and tostring(entry.total or 0) or FormatNum(entry.total)))
            local spells = entry.spells or {}
            local maxS = (spells[1] and spells[1].total) or 1
            local cr, cg, cb = Compat.GetClassColor(entry.class)
            for _, sp in ipairs(spells) do
                rowIdx = rowIdx + 1
                local r = AcquireDetailRow(rowIdx)
                r:SetPoint("TOPLEFT", 0, -dy); r:SetPoint("TOPRIGHT", -6, -dy)
                local frac = (maxS > 0) and math.max(0.02, math.min(1, (sp.total or 0) / maxS)) or 0.02
                r.fill:SetWidth(math.max(2, availW * frac))
                if sp.isAbsorb then
                    r.fill:SetColorTexture(0.35, 0.72, 0.98, 0.30)
                else
                    r.fill:SetColorTexture(cr or 0.2, cg or 0.65, cb or 0.55, 0.28)
                end
                r.icon:SetTexture(GetSpellIcon(sp.spellID))
                r.icon:Show()
                r.left:SetPoint("LEFT", 28, 0)
                local tags = ""
                if sp.isAbsorb then tags = tags .. " |cff6fc7ff[" .. (isZH and "吸" or "Abs") .. "]|r" end
                if sp.avoidable then tags = tags .. " |cffff9f43[" .. (isZH and "可避免" or "Avoid") .. "]|r" end
                if sp.deadly then tags = tags .. " |cffff5555[" .. (isZH and "致命" or "Deadly") .. "]|r" end
                if sp.creature then tags = tags .. " |cff888888(" .. sp.creature .. ")|r" end
                r.left:SetText((sp.name or "") .. tags)
                local pct = (entry.total and entry.total > 0) and ((sp.total / entry.total) * 100) or 0
                local okTxt = (sp.overkill and sp.overkill > 0) and (" (" .. (isZH and "过量 " or "ok ") .. FormatNum(sp.overkill) .. ")") or ""
                r.right:SetText(isCount and tostring(sp.total or 0) or string.format("%s%s (%.1f%%)", FormatNum(sp.total), okTxt, pct))
                local tipLines = {
                    { text = string.format("%s: %s%s (%.1f%%)", isCount and "次数" or "总计", isCount and tostring(sp.total or 0) or FormatNum(sp.total), okTxt, pct), r = 0.05, g = 0.82, b = 0.62 },
                }
                if sp.overkill and sp.overkill > 0 then
                    tipLines[#tipLines + 1] = { text = (isZH and "过量: " or "Over: ") .. FormatNum(sp.overkill), r = 1, g = 0.72, b = 0.30 }
                end
                SetSpellHoverTooltip(r, sp.spellID, sp.name, tipLines)
                r:Show()
                dy = dy + 27
            end

            if key == "damage" and entry.targets and #entry.targets > 0 then
                dy = dy + 8
                rowIdx = rowIdx + 1
                local hdr = AcquireDetailRow(rowIdx)
                hdr:SetPoint("TOPLEFT", 0, -dy); hdr:SetPoint("TOPRIGHT", -6, -dy)
                hdr.fill:SetWidth(1); hdr.fill:SetColorTexture(0, 0, 0, 0)
                hdr.icon:Hide()
                hdr.left:SetPoint("LEFT", 8, 0)
                hdr.left:SetText(isZH and "--- 转火目标分布 ---" or "--- Targets ---")
                hdr.right:SetText("")
                hdr:SetScript("OnEnter", nil)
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
                    r.icon:Hide()
                    r.left:SetPoint("LEFT", 8, 0)
                    r.left:SetText(t.name or "")
                    local pct = (entry.total and entry.total > 0) and ((t.total / entry.total) * 100) or 0
                    r.right:SetText(string.format("%s (%.1f%%)", FormatNum(t.total), pct))
                    r:SetScript("OnEnter", nil)
                    r:Show()
                    dy = dy + 27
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

        local supportsSpell = MetricSupportsBySpell(self.selectedMetric)
        byPlayerBtn:SetShown(supportsSpell)
        bySpellBtn:SetShown(supportsSpell)
        if supportsSpell then
            byPlayerBtn:SetStyle(self.viewMode == "player" and "accent" or "default")
            bySpellBtn:SetStyle(self.viewMode == "spell" and "accent" or "default")
        end

        local fight = self:GetActiveFight()
        if not fight then
            fightDrop:SetText(isZH and "暂无战斗记录..." or "No fights...")
            pinBtn:SetText(isZH and "锁定" or "Pin")
            emptyBox:Show()
            overviewBox:Hide()
            leftPane:Hide()
            rightPane:Hide()
            for i = 1, #self.rankRows do self.rankRows[i]:Hide() end
            for i = 1, #self.detailRows do self.detailRows[i]:Hide() end
            return
        end
        emptyBox:Hide()

        fightDrop:SetText(FormatFightHeaderTag(fight, isZH) .. (fight.name or "") .. " (" .. FormatDur(fight.duration) .. ")")
        pinBtn:SetText((fight.pinned) and (isZH and "解锁" or "Unpin") or (isZH and "锁定" or "Pin"))
        pinBtn:SetEnabled(not self.viewingOverall)

        local key = self.selectedMetric or "overview"
        if key == "overview" then
            leftPane:Hide()
            rightPane:Hide()
            overviewBox:Show()
            RenderOverview(fight)
            return
        end

        overviewBox:Hide()
        leftPane:Show()
        rightPane:Show()

        local deathMap = BuildDeathTimeMap(fight)
        local isSpellMode = (self.viewMode == "spell" and supportsSpell)
        local list = {}
        if isSpellMode then
            list = self:BuildSpellAggregateList(fight, key, self.classFilter, self.searchText)
        else
            local raw = self:GetMetricList(fight, key)
            local q = self.searchText or ""
            for i = 1, #raw do
                local e = raw[i]
                local okClass = (key == "enemy") or MatchClassFilter(e.class, self.classFilter)
                local okSearch = true
                if q ~= "" then
                    local nm = (e.name or ""):lower()
                    local dnm = (key == "enemy") and nm or DisplayPlayerName(e.name, e.class, true):lower()
                    okSearch = nm:find(q, 1, true) or dnm:find(q, 1, true)
                end
                if okClass and okSearch then
                    list[#list + 1] = e
                end
            end
        end

        if self.selectedRowIdx > #list then self.selectedRowIdx = 1 end

        for i = 1, #self.rankRows do self.rankRows[i]:Hide() end
        local isCount = MetricIsCount(key)
        local isDeaths = (key == "deaths")
        local maxVal = (not isDeaths and list[1] and list[1].total) or 1
        local totalSum = 0
        if not isDeaths then
            for i = 1, #list do totalSum = totalSum + (list[i].total or 0) end
        end

        local availW = math.max(200, (rankSF:GetWidth() or 394) - 10)
        local ly = 0
        for i = 1, #list do
            local entry = list[i]
            local isSel = (i == self.selectedRowIdx)
            local r = self.rankRows[i]
            if not r then
                r = CreateFrame("Button", nil, rankSF.content)
                r:SetHeight(27)
                r.bg = r:CreateTexture(nil, "BACKGROUND")
                r.bg:SetAllPoints()
                r.bg:SetColorTexture(1, 1, 1, 0.03)
                r.fill = r:CreateTexture(nil, "ARTWORK")
                r.fill:SetPoint("TOPLEFT", 0, 0)
                r.fill:SetPoint("BOTTOMLEFT", 0, 0)
                r.selBorder = CreateFrame("Frame", nil, r)
                r.selBorder:SetAllPoints()
                r.icon = r:CreateTexture(nil, "OVERLAY")
                r.icon:SetSize(18, 18)
                r.icon:SetPoint("LEFT", 6, 0)
                r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                r.left = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "LEFT")
                r.left:SetPoint("LEFT", 28, 0)
                r.left:SetPoint("RIGHT", -150, 0)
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
            elseif isSpellMode then
                if entry.avoidable then
                    r.fill:SetColorTexture(0.92, 0.46, 0.18, isSel and 0.44 or 0.26)
                elseif entry.isAbsorb then
                    r.fill:SetColorTexture(0.35, 0.72, 0.98, isSel and 0.44 or 0.26)
                else
                    local ar, ag, ab = Theme:GetAccent()
                    r.fill:SetColorTexture(ar, ag, ab, isSel and 0.42 or 0.24)
                end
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

            if isSpellMode then
                r.icon:SetTexture(GetSpellIcon(entry.spellID))
                r.icon:Show()
                r.left:SetPoint("LEFT", 28, 0)
                local tags = ""
                if entry.avoidable then tags = tags .. " |cffff9f43[" .. (isZH and "可避" or "Avd") .. "]|r" end
                if entry.deadly then tags = tags .. " |cffff5555[" .. (isZH and "命" or "D") .. "]|r" end
                r.left:SetText(string.format("%d. %s%s", i, entry.name or "", tags))
                local pct = (totalSum > 0) and (((entry.total or 0) / totalSum) * 100) or 0
                r.right:SetText(isCount and string.format("%d (%d人)", entry.total or 0, entry.playerCount or 0) or string.format("%s (%d人 · %.1f%%)", FormatNum(entry.total), entry.playerCount or 0, pct))
                SetSpellHoverTooltip(r, entry.spellID, entry.name)
            elseif isDeaths then
                if entry.killSpellID then
                    r.icon:SetTexture(GetSpellIcon(entry.killSpellID))
                    r.icon:Show()
                    r.left:SetPoint("LEFT", 28, 0)
                else
                    r.icon:Hide()
                    r.left:SetPoint("LEFT", 8, 0)
                end
                local tag = (i == 1) and "|cffff5555[一血]|r " or (i .. ". ")
                r.left:SetText(tag .. DisplayPlayerName(entry.name, entry.class, false))
                r.right:SetText(FormatDur(entry.total) .. (entry.killBlow ~= "" and (" · " .. entry.killBlow) or ""))
                r:SetScript("OnEnter", nil)
            elseif key == "enemy" then
                r.icon:Hide()
                r.left:SetPoint("LEFT", 8, 0)
                r.left:SetText(string.format("%d. %s", i, entry.name or ""))
                local pct = (totalSum > 0) and (((entry.total or 0) / totalSum) * 100) or 0
                r.right:SetText(string.format("%s (%s/s · %.1f%%)", FormatNum(entry.total), FormatNum(entry.aps), pct))
                r:SetScript("OnEnter", nil)
            else
                if entry.specIcon then
                    r.icon:SetTexture(entry.specIcon)
                    r.icon:Show()
                    r.left:SetPoint("LEFT", 28, 0)
                else
                    r.icon:Hide()
                    r.left:SetPoint("LEFT", 8, 0)
                end
                local dTag = deathMap[entry.name] and (" |cffff6b6b[" .. (isZH and "亡" or "D") .. "]|r") or ""
                r.left:SetText(string.format("%d. %s%s", i, DisplayPlayerName(entry.name, entry.class, false), dTag))
                if isCount then
                    r.right:SetText(tostring(entry.total or 0))
                else
                    local pct = (totalSum > 0) and (((entry.total or 0) / totalSum) * 100) or 0
                    r.right:SetText(string.format("%s (%s/s · %.1f%%)", FormatNum(entry.total), FormatNum(entry.aps), pct))
                end
                r:SetScript("OnEnter", nil)
            end

            r:SetScript("OnClick", function()
                self.selectedRowIdx = i
                self:RefreshUI()
            end)
            r:Show()
            ly = ly + 29
        end
        rankSF.content:SetHeight(math.max(60, ly + 8))
        rankSF:UpdateThumb()

        RenderDetails(fight, list, isSpellMode, deathMap)
    end
end
