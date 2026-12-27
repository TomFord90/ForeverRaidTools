local _, FRT = ...

local Compat = FRT.Compat
local SpecRules = FRT.SpecRules

-- Embedded MockRaid so /reload works immediately even without restarting the WoW client
do
    local MockRaid = {}
    FRT.MockRaid = MockRaid

    MockRaid.active = false
    MockRaid.size = 0
    MockRaid.members = {}

    local function MakeGP(g1, p1, g2, p2, g3, p3)
        local t = {}
        if g1 and p1 and p1 > 0 then t[g1] = p1 end
        if g2 and p2 and p2 > 0 then t[g2] = p2 end
        if g3 and p3 and p3 > 0 then t[g3] = p3 end
        return t
    end

    local function BuildMember(name, class, subgroup, role, gp, sr, scanned)
        return {
            name = name,
            shortName = name,
            class = class,
            subgroup = subgroup,
            online = true,
            assignedRole = role or "DAMAGER",
            talentData = gp and {
                class = class,
                groupPoints = gp,
                spellRanks = sr or {},
                source = "talent",
                ts = Compat.TimeNow(),
            } or nil,
            scanned = (scanned ~= false) and (gp ~= nil) or false,
        }
    end

    local function BuildPreset10()
        return {
            BuildMember("霜火凌霄", "MAGE",    1, "DAMAGER", MakeGP(11582, 18, 11594, 0, 11601, 33), nil, false),
            BuildMember("影刃甲",   "ROGUE",   2, "DAMAGER", MakeGP(11580, 19, 11573, 32, 11572, 0)),
            BuildMember("潮汐之歌", "SHAMAN",  1, "HEALER",  MakeGP(11326, 0, 11363, 7, 11362, 44)),
            BuildMember("圣盾铁壁", "PALADIN", 1, "TANK",    MakeGP(11486, 0, 11541, 35, 11559, 16), { [20925] = 1, [20468] = 3 }),
            BuildMember("熊大力",   "DRUID",   2, "TANK",    MakeGP(11328, 9, 11347, 32, 11340, 10), { [417051] = 5, [16966] = 0 }),
            BuildMember("暗影契约", "WARLOCK", 1, "DAMAGER", MakeGP(11629, 0, 11636, 31, 11637, 20)),
            BuildMember("影刃乙",   "ROGUE",   2, "DAMAGER", MakeGP(11580, 31, 11573, 20, 11572, 0)),
            BuildMember("春风拂柳", "DRUID",   2, "HEALER",  MakeGP(11328, 18, 11347, 0, 11340, 33)),
            BuildMember("猫小咪",   "DRUID",   1, "DAMAGER", MakeGP(11328, 9, 11347, 32, 11340, 10), { [417051] = 0, [16966] = 3 }),
            BuildMember("狂怒战斧", "WARRIOR", 2, "DAMAGER", MakeGP(11650, 17, 11657, 34, 11670, 0)),
        }
    end

    local function BuildPreset20()
        return {
            BuildMember("霜语者",   "MAGE",    1, "DAMAGER", MakeGP(11582, 18, 11594, 0, 11601, 33), nil, false),
            BuildMember("暗影契约", "WARLOCK", 1, "DAMAGER", MakeGP(11629, 0, 11636, 31, 11637, 20)),
            BuildMember("潮汐之歌", "SHAMAN",  1, "HEALER",  MakeGP(11326, 0, 11363, 7, 11362, 44)),
            BuildMember("春风拂柳", "DRUID",   1, "HEALER",  MakeGP(11328, 18, 11347, 0, 11340, 33)),
            BuildMember("圣光使者", "PALADIN", 1, "HEALER",  MakeGP(11486, 31, 11541, 7, 11559, 13)),
            BuildMember("熊大力",   "DRUID",   2, "TANK",    MakeGP(11328, 9, 11347, 32, 11340, 10), { [417051] = 5 }),
            BuildMember("狂暴坦",   "WARRIOR", 2, "TANK",    MakeGP(11650, 0, 11657, 31, 11670, 20), { [12792] = 3, [12975] = 1 }),
            BuildMember("鹰眼射手", "HUNTER",  2, "DAMAGER", MakeGP(11372, 5, 11371, 41, 11370, 5)),
            BuildMember("暗牧微光", "PRIEST",  2, "DAMAGER", MakeGP(11608, 16, 11615, 0, 11622, 35)),
            BuildMember("雷鸣图腾", "SHAMAN",  2, "HEALER",  MakeGP(11326, 0, 11363, 5, 11362, 46)),
            BuildMember("圣盾铁壁", "PALADIN", 3, "TANK",    MakeGP(11486, 0, 11541, 35, 11559, 16), { [20925] = 1 }),
            BuildMember("影刃甲",   "ROGUE",   3, "DAMAGER", MakeGP(11580, 19, 11573, 32, 11572, 0)),
            BuildMember("神圣祷言", "PRIEST",  3, "HEALER",  MakeGP(11608, 18, 11615, 33, 11622, 0)),
            BuildMember("狂怒战斧", "WARRIOR", 3, "DAMAGER", MakeGP(11650, 17, 11657, 34, 11670, 0)),
            BuildMember("毁灭术士", "WARLOCK", 3, "DAMAGER", MakeGP(11629, 0, 11636, 20, 11637, 31)),
            BuildMember("影刃乙",   "ROGUE",   4, "DAMAGER", MakeGP(11580, 31, 11573, 20, 11572, 0)),
            BuildMember("惩戒锋芒", "PALADIN", 4, "DAMAGER", MakeGP(11486, 12, 11541, 8, 11559, 31)),
            BuildMember("星辰鸮兽", "DRUID",   4, "DAMAGER", MakeGP(11328, 38, 11347, 0, 11340, 13)),
            BuildMember("风暴打击", "SHAMAN",  4, "DAMAGER", MakeGP(11326, 0, 11363, 36, 11362, 15)),
            BuildMember("猫小咪",   "DRUID",   4, "DAMAGER", MakeGP(11328, 9, 11347, 32, 11340, 10), { [417051] = 0, [16966] = 3 }),
        }
    end

    local function BuildPreset40()
        local list = {}
        local base20 = BuildPreset20()
        for i = 1, #base20 do list[#list + 1] = base20[i] end
        local extras = {
            { "防战甲", "WARRIOR", 5, "TANK",    MakeGP(11650, 8, 11657, 5, 11670, 38) },
            { "武器战", "WARRIOR", 5, "DAMAGER", MakeGP(11650, 33, 11657, 18, 11670, 0) },
            { "狂战乙", "WARRIOR", 5, "DAMAGER", MakeGP(11650, 17, 11657, 34, 11670, 0) },
            { "盗贼丙", "ROGUE",   5, "DAMAGER", MakeGP(11580, 19, 11573, 32, 11572, 0) },
            { "盗贼丁", "ROGUE",   5, "DAMAGER", MakeGP(11580, 0, 11573, 21, 11572, 30) },
            { "猎人乙", "HUNTER",  6, "DAMAGER", MakeGP(11372, 31, 11371, 20, 11370, 0) },
            { "猎人丙", "HUNTER",  6, "DAMAGER", MakeGP(11372, 0, 11371, 20, 11370, 31) },
            { "奥法甲", "MAGE",    6, "DAMAGER", MakeGP(11582, 32, 11594, 16, 11601, 3) },
            { "火法乙", "MAGE",    6, "DAMAGER", MakeGP(11582, 16, 11594, 32, 11601, 3) },
            { "冰法丙", "MAGE",    6, "DAMAGER", MakeGP(11582, 18, 11594, 0, 11601, 33) },
            { "痛苦术", "WARLOCK", 7, "DAMAGER", MakeGP(11629, 31, 11636, 20, 11637, 0) },
            { "术士丁", "WARLOCK", 7, "DAMAGER", MakeGP(11629, 0, 11636, 31, 11637, 20) },
            { "奶骑乙", "PALADIN", 7, "HEALER",  MakeGP(11486, 31, 11541, 7, 11559, 13) },
            { "戒律牧", "PRIEST",  7, "HEALER",  MakeGP(11608, 31, 11615, 20, 11622, 0) },
            { "奶萨丙", "SHAMAN",  7, "HEALER",  MakeGP(11326, 0, 11363, 7, 11362, 44) },
            { "奶德乙", "DRUID",   8, "HEALER",  MakeGP(11328, 18, 11347, 0, 11340, 33) },
            { "元素萨", "SHAMAN",  8, "DAMAGER", MakeGP(11326, 36, 11363, 0, 11362, 15) },
            { "惩戒乙", "PALADIN", 8, "DAMAGER", MakeGP(11486, 12, 11541, 8, 11559, 31) },
            { "狂战丙", "WARRIOR", 8, "DAMAGER", MakeGP(11650, 17, 11657, 34, 11670, 0) },
            { "路人甲", "MAGE",    8, "DAMAGER", MakeGP(11582, 18, 11594, 0, 11601, 33), nil, false },
        }
        for i = 1, #extras do
            local e = extras[i]
            list[#list + 1] = BuildMember(e[1], e[2], e[3], e[4], e[5], e[6], e[7])
        end
        return list
    end

    function MockRaid:IsActive()
        return self.active == true
    end

    function MockRaid:Start(size)
        size = tonumber(size) or 10
        if size >= 40 then
            self.size = 40
            self.members = BuildPreset40()
        elseif size >= 20 then
            self.size = 20
            self.members = BuildPreset20()
        else
            self.size = 10
            self.members = BuildPreset10()
        end
        self.active = true
        Compat.Print("|cff38bdf8已开启 " .. self.size .. "人模拟团队|r（初始小队已打乱，可测试扫专精、自动匹配与一键分队）。")
        FRT:FireCallback("FRT_ROSTER_CHANGED")
        FRT:FireCallback("FRT_SPEC_UPDATED", nil)
        FRT:FireCallback("FRT_MOCK_CHANGED", true, self.size)
    end

    function MockRaid:Stop()
        if not self.active then return end
        self.active = false
        self.size = 0
        self.members = {}
        Compat.Print("已退出模拟模式，恢复真实团队数据。")
        FRT:FireCallback("FRT_ROSTER_CHANGED")
        FRT:FireCallback("FRT_SPEC_UPDATED", nil)
        FRT:FireCallback("FRT_MOCK_CHANGED", false, 0)
    end

    function MockRaid:Shuffle()
        if not self.active or #self.members == 0 then
            Compat.Print("请先开启模拟团队后再打乱。")
            return
        end
        local n = #self.members
        for i = n, 2, -1 do
            local j = math.random(1, i)
            self.members[i], self.members[j] = self.members[j], self.members[i]
        end
        local numGroups = math.ceil(n / 5)
        for i = 1, n do
            self.members[i].subgroup = ((i - 1) % numGroups) + 1
        end
        Compat.Print("已随机打乱当前 " .. self.size .. "人模拟团队的小队分布。")
        FRT:FireCallback("FRT_ROSTER_CHANGED")
    end

    function MockRaid:GetRawMembers()
        return self.members
    end

    function MockRaid:MarkScanned(name)
        for i = 1, #self.members do
            if self.members[i].name == name then
                self.members[i].scanned = true
                return self.members[i]
            end
        end
        return nil
    end

    function MockRaid:SetMemberSubgroup(name, newGroup)
        for i = 1, #self.members do
            if self.members[i].name == name then
                self.members[i].subgroup = newGroup
                return true
            end
        end
        return false
    end

    function MockRaid:SwapMembers(nameA, nameB)
        local a, b
        for i = 1, #self.members do
            if self.members[i].name == nameA then a = self.members[i] end
            if self.members[i].name == nameB then b = self.members[i] end
        end
        if a and b then
            a.subgroup, b.subgroup = b.subgroup, a.subgroup
            return true
        end
        return false
    end

    function MockRaid:SetSubgroupByIndex(idx, newGroup)
        local m = self.members[idx]
        if not m then return false end
        m.subgroup = newGroup
        return true
    end

    function MockRaid:SwapByIndex(idxA, idxB)
        local a = self.members[idxA]
        local b = self.members[idxB]
        if not a or not b or idxA == idxB then return false end
        if idxA == 1 or idxB == 1 then
            a.subgroup, b.subgroup = b.subgroup, a.subgroup
        else
            local subA, subB = a.subgroup, b.subgroup
            local rIdxA, rIdxB = a.raidIndex, b.raidIndex
            self.members[idxA], self.members[idxB] = b, a
            b.subgroup = subA
            a.subgroup = subB
            b.raidIndex = rIdxA
            a.raidIndex = rIdxB
        end
        return true
    end
end

local TalentScanner = {}
FRT.TalentScanner = TalentScanner

-- Cached scan results indexed by normalized player name
TalentScanner.talentCache = {} -- [name] = { class, groupPoints, spellRanks, source, ts }
TalentScanner.inspectQueue = {}
TalentScanner.inspecting = false
TalentScanner.inspectingName = nil
TalentScanner.inspectingGUID = nil
TalentScanner.diagRequest = nil
TalentScanner.scanTotal = 0
TalentScanner.scanDone = 0
TalentScanner.lastScanAt = 0

local INSPECT_INTERVAL = 1.05
local INSPECT_COOLDOWN = 20
local lastAttempt = {}
local entrySpellCache = {}
local watchedSpellsCache = nil

function TalentScanner:InvalidateWatchedCache()
    watchedSpellsCache = nil
end

local function CollectWatchedSpellIDs()
    if watchedSpellsCache then return watchedSpellsCache end
    local watched = {}
    for sid, flag in pairs(SpecRules.WATCHED_SPELL_IDS) do
        if flag then watched[sid] = true end
    end
    local rules = FRT.DB and FRT.DB.global and FRT.DB.global.specRules and FRT.DB.global.specRules.customRules
    if type(rules) == "table" then
        for i = 1, #rules do
            local sid = tonumber(rules[i].spellID)
            if sid then watched[sid] = true end
        end
    end
    watchedSpellsCache = watched
    return watched
end

-- Extract groupPoints + spellRanks from WoW Forever C_Traits configID
-- Computes groupPoints directly from tree nodes so it works reliably for BOTH self and inspect (-1)!
function TalentScanner:ReadTraitsConfig(configID, classToken)
    if not configID or not _G.C_Traits then return nil, nil end
    local okCfg, cfgInfo = pcall(_G.C_Traits.GetConfigInfo, configID)
    if not okCfg or type(cfgInfo) ~= "table" or type(cfgInfo.treeIDs) ~= "table" then
        return nil, nil
    end
    local treeID = cfgInfo.treeIDs[1]
    if type(treeID) ~= "number" then return nil, nil end

    local validGroups = {}
    local classGroups = classToken and SpecRules.CLASS_GROUPS[classToken]
    if classGroups then
        for i = 1, #classGroups do validGroups[classGroups[i].id] = true end
    end

    local okNodes, nodeIDs = pcall(_G.C_Traits.GetTreeNodes, treeID)
    if not okNodes or type(nodeIDs) ~= "table" or #nodeIDs == 0 then
        return nil, nil
    end

    local groupPoints = {}
    local spellRanks = {}
    local watched = CollectWatchedSpellIDs()
    local anyPoints = 0

    for i = 1, #nodeIDs do
        local nodeID = nodeIDs[i]
        local okN, nodeInfo = pcall(_G.C_Traits.GetNodeInfo, configID, nodeID)
        if okN and type(nodeInfo) == "table" then
            local rank = tonumber(nodeInfo.ranksPurchased) or tonumber(nodeInfo.activeRank) or 0
            if rank > 0 then
                anyPoints = anyPoints + rank
                -- Sum points per Forever talent groupID
                if type(nodeInfo.groupIDs) == "table" then
                    for j = 1, #nodeInfo.groupIDs do
                        local gid = nodeInfo.groupIDs[j]
                        if gid and (not classGroups or validGroups[gid]) then
                            groupPoints[gid] = (groupPoints[gid] or 0) + rank
                        end
                    end
                end
                -- Inspect spellID for watched signature talents
                local entryID
                if type(nodeInfo.activeEntry) == "table" and nodeInfo.activeEntry.entryID then
                    entryID = nodeInfo.activeEntry.entryID
                elseif type(nodeInfo.entryIDs) == "table" then
                    entryID = nodeInfo.entryIDs[1]
                end
                if entryID then
                    local sid = entrySpellCache[entryID]
                    if sid == nil then
                        local okE, entryInfo = pcall(_G.C_Traits.GetEntryInfo, configID, entryID)
                        local defID = okE and type(entryInfo) == "table" and entryInfo.definitionID
                        if defID then
                            local okD, defInfo = pcall(_G.C_Traits.GetDefinitionInfo, defID)
                            sid = (okD and type(defInfo) == "table" and defInfo.spellID) or false
                        else
                            sid = false
                        end
                        entrySpellCache[entryID] = sid
                    end
                    if sid and watched[sid] then
                        spellRanks[sid] = rank
                    end
                end
            end
        end
    end

    -- Fallback: try C_Traits.GetGroupCurrencyInfo if node.groupIDs yielded 0
    if next(groupPoints) == nil and classGroups and type(_G.C_Traits.GetGroupCurrencyInfo) == "function" then
        local gList = {}
        for i = 1, #classGroups do gList[#gList + 1] = classGroups[i].id end
        local okG, curInfos = pcall(_G.C_Traits.GetGroupCurrencyInfo, configID, gList)
        if okG and type(curInfos) == "table" then
            for i = 1, #curInfos do
                local info = curInfos[i]
                if type(info) == "table" and info.traitNodeGroupID and type(info.currencyInfos) == "table" then
                    local c0 = info.currencyInfos[1]
                    local spent = type(c0) == "table" and tonumber(c0.spent) or 0
                    if spent and spent > 0 then
                        groupPoints[info.traitNodeGroupID] = spent
                    end
                end
            end
        end
    end

    if anyPoints == 0 and next(groupPoints) == nil then
        return nil, nil
    end
    return groupPoints, spellRanks
end

function TalentScanner:GetAuraHints(unit, classToken)
    if Compat.InCombat() then return nil end
    if not unit or not UnitExists(unit) then return nil end
    if not _G.C_UnitAuras or type(_G.C_UnitAuras.GetBuffDataByIndex) ~= "function" then return nil end
    local hints = {}
    for i = 1, 40 do
        local ok, aura = pcall(_G.C_UnitAuras.GetBuffDataByIndex, unit, i, "HELPFUL")
        if not ok or not aura then break end
        local sid = Compat.SafeValue(aura.spellId)
        local hint = sid and SpecRules.AURA_HINTS[sid]
        if hint and hint.class == classToken then
            hints[#hints + 1] = hint
        end
    end
    return (#hints > 0) and hints or nil
end

function TalentScanner:ScanPlayer()
    if Compat.InCombat() then return nil end
    local name = Compat.NormalizeName(UnitName("player"))
    local _, classToken = UnitClass("player")
    if not name or not classToken then return nil end
    if not _G.C_ClassTalents or type(_G.C_ClassTalents.GetActiveConfigID) ~= "function" then return nil end

    local ok, configID = pcall(_G.C_ClassTalents.GetActiveConfigID)
    if not ok or not configID then return nil end

    local gp, sr = self:ReadTraitsConfig(configID, classToken)
    if gp then
        self.talentCache[name] = {
            class = classToken,
            groupPoints = gp,
            spellRanks = sr or {},
            source = "talent",
            ts = Compat.TimeNow(),
        }
        self:BroadcastSelf()
        FRT:FireCallback("FRT_SPEC_UPDATED", name)
        return self.talentCache[name]
    end
    return nil
end

function TalentScanner:GetPlayerSpecKey()
    local name = Compat.NormalizeName(Compat.SafeValue(UnitName("player")))
    local _, classToken = UnitClass("player")
    if not name or not classToken then return nil end

    local manual = FRT.DB and FRT.DB.global and FRT.DB.global.manualSpecs and FRT.DB.global.manualSpecs[name]
    if manual and SpecRules and SpecRules.SPECS and SpecRules.SPECS[manual] then
        return manual
    end

    local td = self.talentCache[name]
    if (not td or not td.groupPoints) and not Compat.InCombat() then
        td = self:ScanPlayer() or td
    end

    local assignedRole = Compat.SafeValue(UnitGroupRolesAssigned("player")) or "NONE"
    local auraHints = self:GetAuraHints("player", classToken)
    local settings = FRT.DB and FRT.DB.global and FRT.DB.global.specRules or {}
    local res = SpecRules and SpecRules.EvaluateSpec and SpecRules.EvaluateSpec(
        classToken,
        td and td.groupPoints or nil,
        td and td.spellRanks or nil,
        assignedRole,
        auraHints,
        settings,
        td and td.source or nil
    )
    if res and res.specKey and SpecRules.SPECS and SpecRules.SPECS[res.specKey] then
        return res.specKey
    end
    return nil
end

function TalentScanner:BroadcastSelf()
    if not FRT.Comm or not IsInGroup() then return end
    local name = Compat.NormalizeName(UnitName("player"))
    local entry = name and self.talentCache[name]
    if not entry then return end
    local role = Compat.SafeValue(UnitGroupRolesAssigned("player")) or "NONE"
    FRT.Comm:BroadcastPlayerSpec({
        class = entry.class,
        groupPoints = entry.groupPoints,
        spellRanks = entry.spellRanks,
        assignedRole = role,
    })
end

function TalentScanner:Init()
    FRT:RegisterEvent("INSPECT_READY", function(_, guid)
        self:OnInspectReady(guid)
    end)

    FRT:RegisterEvent("GROUP_ROSTER_UPDATE", function()
        if FRT.GroupSorter and FRT.GroupSorter:IsSorting() then return end
        if FRT.DB and FRT.DB.global and FRT.DB.global.specRules and FRT.DB.global.specRules.autoScanOnRosterChange then
            if self._rosterTimer then self._rosterTimer:Cancel() end
            self._rosterTimer = C_Timer.NewTimer(2.0, function()
                self._rosterTimer = nil
                if not Compat.InCombat() then
                    self:ScanRaid(false)
                end
            end)
        end
        if self._rosterCbTimer then self._rosterCbTimer:Cancel() end
        self._rosterCbTimer = C_Timer.NewTimer(0.2, function()
            self._rosterCbTimer = nil
            if FRT.GroupSorter and FRT.GroupSorter:IsSorting() then return end
            FRT:FireCallback("FRT_ROSTER_CHANGED")
        end)
    end)

    FRT:RegisterEvent("TRAIT_CONFIG_UPDATED", function()
        C_Timer.After(0.5, function() self:ScanPlayer() end)
    end)

    FRT:RegisterCallback("FRT_COMM_SPEC_RECEIVED", function(sender, data)
        if not sender or type(data) ~= "table" then return end
        local existing = self.talentCache[sender]
        -- Prefer live local self-report over stale cache
        if not existing or existing.source ~= "manual" then
            self.talentCache[sender] = {
                class = data.class,
                groupPoints = data.groupPoints or {},
                spellRanks = data.spellRanks or {},
                source = "comm",
                ts = Compat.TimeNow(),
            }
            FRT:FireCallback("FRT_SPEC_UPDATED", sender)
        end
    end)
end

function TalentScanner:OnInspectReady(guid)
    if not guid then return end

    -- Priority 1: handle one-shot diagnostic request (works for non-party passersby!)
    if self.diagRequest and (not self.diagRequest.guid or self.diagRequest.guid == guid) then
        local req = self.diagRequest
        self.diagRequest = nil
        local hasData = true
        if _G.C_Traits and type(_G.C_Traits.HasValidInspectData) == "function" then
            local ok, valid = pcall(_G.C_Traits.HasValidInspectData)
            if ok and valid == false then hasData = false end
        end

        local gp, sr
        local unit = (req.unit and UnitExists(req.unit) and UnitGUID(req.unit) == guid) and req.unit or "target"
        local classToken = req.classToken
        if hasData and not Compat.InCombat() then
            if unit and UnitExists(unit) then
                local _, cls = UnitClass(unit)
                classToken = cls or classToken
            end
            local inspectCfg = (_G.Constants and _G.Constants.TraitConsts and _G.Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID) or -1
            gp, sr = self:ReadTraitsConfig(inspectCfg, classToken)
            if gp and req.name then
                self.talentCache[req.name] = {
                    class = classToken,
                    groupPoints = gp,
                    spellRanks = sr or {},
                    source = "talent",
                    ts = Compat.TimeNow(),
                }
                FRT:FireCallback("FRT_SPEC_UPDATED", req.name)
            end
        end

        local diagData
        if unit and UnitExists(unit) and UnitGUID(unit) == guid then
            diagData = self:InspectUnitDiagnostic(unit)
        else
            local settings = FRT.DB and FRT.DB.global and FRT.DB.global.specRules or {}
            local res = SpecRules.EvaluateSpec(classToken, gp, sr, "NONE", nil, settings, "talent")
            diagData = {
                name = req.name,
                class = classToken,
                assignedRole = "NONE",
                groupPoints = gp,
                spellRanks = sr,
                result = res,
            }
        end
        if type(req.callback) == "function" then
            pcall(req.callback, diagData, nil)
        end
        if not self.inspecting then
            return
        end
    end

    if not self.inspecting then return end
    if self.inspectingGUID and guid ~= self.inspectingGUID then return end
    if Compat.InCombat() then
        self.inspecting = false
        return
    end

    local hasData = true
    if _G.C_Traits and type(_G.C_Traits.HasValidInspectData) == "function" then
        local ok, valid = pcall(_G.C_Traits.HasValidInspectData)
        if ok and valid == false then hasData = false end
    end

    local name = self.inspectingName
    local unit = self.inspectingUnit
    self.inspecting = false
    self.inspectingName = nil
    self.inspectingGUID = nil

    if hasData and name and unit and UnitExists(unit) then
        local _, classToken = UnitClass(unit)
        local inspectCfg = (_G.Constants and _G.Constants.TraitConsts and _G.Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID) or -1
        local gp, sr = self:ReadTraitsConfig(inspectCfg, classToken)
        if gp then
            self.talentCache[name] = {
                class = classToken,
                groupPoints = gp,
                spellRanks = sr or {},
                source = "talent",
                ts = Compat.TimeNow(),
            }
            FRT:FireCallback("FRT_SPEC_UPDATED", name)
        end
    end

    self.scanDone = self.scanDone + 1
    FRT:FireCallback("FRT_SCAN_PROGRESS", self.scanDone, self.scanTotal)
    self:ScheduleNextInspect(INSPECT_INTERVAL)
end

function TalentScanner:ScheduleNextInspect(delay)
    if self._queueTimer then
        self._queueTimer:Cancel()
        self._queueTimer = nil
    end
    self._queueTimer = C_Timer.NewTimer(delay or INSPECT_INTERVAL, function()
        self._queueTimer = nil
        self:ProcessNextInspect()
    end)
end

function TalentScanner:ProcessNextInspect()
    if #self.inspectQueue == 0 then
        self.inspecting = false
        self.lastScanAt = Compat.TimeNow()
        FRT:FireCallback("FRT_SCAN_DONE", self.scanDone, self.scanTotal)
        return
    end

    if Compat.InCombat() or (_G.InspectFrame and _G.InspectFrame:IsShown()) then
        self:ScheduleNextInspect(1.5)
        return
    end

    local item = table.remove(self.inspectQueue, 1)
    local unit = item and item.unit
    local name = item and item.name

    if unit and name and UnitExists(unit) and UnitIsConnected(unit) and CanInspect(unit, false) and CheckInteractDistance(unit, 1) then
        lastAttempt[name] = Compat.TimeNow()
        self.inspecting = true
        self.inspectingName = name
        self.inspectingGUID = UnitGUID(unit)
        self.inspectingUnit = unit
        pcall(NotifyInspect, unit)

        -- Timeout guard in case INSPECT_READY never fires
        local expectedName = name
        C_Timer.After(2.8, function()
            if self.inspecting and self.inspectingName == expectedName then
                self.inspecting = false
                self.inspectingName = nil
                self.inspectingGUID = nil
                self.scanDone = self.scanDone + 1
                FRT:FireCallback("FRT_SCAN_PROGRESS", self.scanDone, self.scanTotal)
                self:ScheduleNextInspect(0.6)
            end
        end)
    else
        self.scanDone = self.scanDone + 1
        FRT:FireCallback("FRT_SCAN_PROGRESS", self.scanDone, self.scanTotal)
        self:ScheduleNextInspect(0.1)
    end
end

function TalentScanner:ScanRaid(force)
    if FRT.MockRaid and FRT.MockRaid:IsActive() then
        local raw = FRT.MockRaid:GetRawMembers()
        local pending = {}
        for i = 1, #raw do
            local m = raw[i]
            if force or not m.scanned then
                pending[#pending + 1] = m.name
            end
        end
        self.scanTotal = #pending
        self.scanDone = 0
        FRT:FireCallback("FRT_SCAN_PROGRESS", 0, self.scanTotal)
        if #pending == 0 then
            FRT:FireCallback("FRT_SCAN_DONE", 0, 0)
            return 0
        end
        local function StepMock()
            if not FRT.MockRaid or not FRT.MockRaid:IsActive() then return end
            if #pending == 0 then
                FRT:FireCallback("FRT_SCAN_DONE", self.scanDone, self.scanTotal)
                return
            end
            local nm = table.remove(pending, 1)
            local m = FRT.MockRaid:MarkScanned(nm)
            if m then FRT:FireCallback("FRT_SPEC_UPDATED", m.name) end
            self.scanDone = self.scanDone + 1
            FRT:FireCallback("FRT_SCAN_PROGRESS", self.scanDone, self.scanTotal)
            C_Timer.After(0.06, StepMock)
        end
        C_Timer.After(0.06, StepMock)
        return self.scanTotal
    end

    if Compat.InCombat() then
        Compat.Print("战斗中无法扫描天赋，请脱战后重试。")
        return 0
    end

    self:ScanPlayer()
    if IsInGroup() and FRT.Comm then
        FRT.Comm:RequestGroupSpecs()
    end

    wipe(self.inspectQueue)
    local now = Compat.TimeNow()
    local me = Compat.NormalizeName(UnitName("player"))
    local members = self:GetRaidMembers()

    for i = 1, #members do
        local m = members[i]
        if m.name ~= me and m.online and m.unit then
            local cached = self.talentCache[m.name]
            local recentlyTried = lastAttempt[m.name] and (now - lastAttempt[m.name] < INSPECT_COOLDOWN)
            if force or (not cached and not recentlyTried) then
                self.inspectQueue[#self.inspectQueue + 1] = { name = m.name, unit = m.unit }
            end
        end
    end

    self.scanTotal = #self.inspectQueue
    self.scanDone = 0
    FRT:FireCallback("FRT_SCAN_PROGRESS", 0, self.scanTotal)

    if self.scanTotal > 0 then
        self:ProcessNextInspect()
    else
        self.lastScanAt = now
        FRT:FireCallback("FRT_SCAN_DONE", 0, 0)
    end
    return self.scanTotal
end

-- Build enriched roster member list (with L0 -> L1 -> L2 -> L3 resolved spec info)
function TalentScanner:GetRaidMembers()
    local out = {}
    local num = GetNumGroupMembers() or 0
    local settings = FRT.DB and FRT.DB.global and FRT.DB.global.specRules or {}

    local function BuildEntry(unit, rawName, subgroup, online)
        local name = Compat.NormalizeName(rawName)
        if not name then return nil end
        local _, classToken = UnitClass(unit)
        local assignedRole = Compat.SafeValue(UnitGroupRolesAssigned(unit)) or "NONE"
        local manualSpec = FRT.DB and FRT.DB.GetManualSpec and FRT.DB:GetManualSpec(name)
        local cached = self.talentCache[name]

        local specInfo
        if manualSpec and SpecRules.GetSpecInfo(manualSpec) then
            local s = SpecRules.GetSpecInfo(manualSpec)
            specInfo = {
                specKey = s.key,
                class = s.class,
                name = s.name,
                shortName = s.shortName,
                role = s.role,
                position = s.position,
                icon = s.icon,
                source = "manual",
                sourceLabel = "手动锁定",
                detailText = cached and SpecRules.BuildTreeSummary(classToken, cached.groupPoints) or "团长手动指定",
                treeSummary = cached and SpecRules.BuildTreeSummary(classToken, cached.groupPoints) or "",
            }
        else
            local auraHints = (not cached) and self:GetAuraHints(unit, classToken) or nil
            specInfo = SpecRules.EvaluateSpec(
                classToken,
                cached and cached.groupPoints or nil,
                cached and cached.spellRanks or nil,
                assignedRole,
                auraHints,
                settings,
                cached and cached.source or nil
            )
        end

        return {
            name = name,
            shortName = Compat.ShortName(name),
            unit = unit,
            class = classToken,
            subgroup = subgroup or 1,
            online = online ~= false,
            assignedRole = assignedRole,
            specKey = specInfo.specKey,
            specName = specInfo.name,
            specShort = specInfo.shortName,
            role = specInfo.role,
            position = specInfo.position,
            icon = specInfo.icon,
            source = specInfo.source,
            sourceLabel = specInfo.sourceLabel,
            detailText = specInfo.detailText,
            treeSummary = specInfo.treeSummary,
            rawCache = cached,
        }
    end

    if FRT.MockRaid and FRT.MockRaid:IsActive() then
        local raw = FRT.MockRaid:GetRawMembers()
        for i = 1, #raw do
            local m = raw[i]
            local manualSpec = FRT.DB and FRT.DB.GetManualSpec and FRT.DB:GetManualSpec(m.name)
            local td = m.scanned and m.talentData or nil
            local specInfo
            if manualSpec and SpecRules.GetSpecInfo(manualSpec) then
                local s = SpecRules.GetSpecInfo(manualSpec)
                specInfo = {
                    specKey = s.key,
                    class = s.class,
                    name = s.name,
                    shortName = s.shortName,
                    role = s.role,
                    position = s.position,
                    icon = s.icon,
                    source = "manual",
                    sourceLabel = "手动锁定",
                    detailText = td and SpecRules.BuildTreeSummary(m.class, td.groupPoints) or "团长手动指定",
                    treeSummary = td and SpecRules.BuildTreeSummary(m.class, td.groupPoints) or "",
                }
            else
                specInfo = SpecRules.EvaluateSpec(
                    m.class,
                    td and td.groupPoints or nil,
                    td and td.spellRanks or nil,
                    m.assignedRole,
                    nil,
                    settings,
                    td and "talent" or nil
                )
            end
            out[#out + 1] = {
                name = m.name,
                shortName = m.shortName or m.name,
                unit = "mock" .. i,
                raidIndex = i,
                class = m.class,
                subgroup = m.subgroup or 1,
                online = m.online ~= false,
                assignedRole = m.assignedRole or "NONE",
                specKey = specInfo.specKey,
                specName = specInfo.name,
                specShort = specInfo.shortName,
                role = specInfo.role,
                position = specInfo.position,
                icon = specInfo.icon,
                source = specInfo.source,
                sourceLabel = specInfo.sourceLabel,
                detailText = specInfo.detailText,
                treeSummary = specInfo.treeSummary,
                rawCache = td,
                isMock = true,
            }
        end
        return out
    end

    if IsInRaid() then
        for i = 1, num do
            local name, _, subgroup, _, _, _, _, online = GetRaidRosterInfo(i)
            name = Compat.SafeValue(name)
            if name then
                local entry = BuildEntry("raid" .. i, name, subgroup or 1, online)
                if entry then
                    entry.raidIndex = i
                    out[#out + 1] = entry
                end
            end
        end
    elseif IsInGroup() then
        local pEntry = BuildEntry("player", UnitName("player"), 1, true)
        if pEntry then out[#out + 1] = pEntry end
        for i = 1, num - 1 do
            local unit = "party" .. i
            if UnitExists(unit) then
                local entry = BuildEntry(unit, UnitName(unit), 1, UnitIsConnected(unit))
                if entry then out[#out + 1] = entry end
            end
        end
    else
        local pEntry = BuildEntry("player", UnitName("player"), 1, true)
        if pEntry then out[#out + 1] = pEntry end
    end

    return out
end

function TalentScanner:GetMemberByName(name)
    local norm = Compat.NormalizeName(name)
    if not norm then return nil end
    local members = self:GetRaidMembers()
    for i = 1, #members do
        if members[i].name == norm then
            return members[i]
        end
    end
    return nil
end

function TalentScanner:InspectUnitDiagnostic(unit)
    if not unit or not UnitExists(unit) then return nil end
    local name = Compat.NormalizeName(UnitName(unit))
    local _, classToken = UnitClass(unit)
    local assignedRole = Compat.SafeValue(UnitGroupRolesAssigned(unit)) or "NONE"
    local settings = FRT.DB and FRT.DB.global and FRT.DB.global.specRules or {}
    local gp, sr
    if UnitIsUnit(unit, "player") and _G.C_ClassTalents and type(_G.C_ClassTalents.GetActiveConfigID) == "function" then
        local ok, cfgID = pcall(_G.C_ClassTalents.GetActiveConfigID)
        if ok and cfgID then
            gp, sr = self:ReadTraitsConfig(cfgID, classToken)
        end
    elseif name and self.talentCache[name] then
        gp = self.talentCache[name].groupPoints
        sr = self.talentCache[name].spellRanks
    end
    local auraHints = self:GetAuraHints(unit, classToken)
    local res = SpecRules.EvaluateSpec(classToken, gp, sr, assignedRole, auraHints, settings, "talent")
    return {
        name = name,
        class = classToken,
        assignedRole = assignedRole,
        groupPoints = gp,
        spellRanks = sr,
        result = res,
    }
end

function TalentScanner:InspectUnitNow(unit, callback)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local function Fail(msg)
        if type(callback) == "function" then pcall(callback, nil, msg) end
        return false, msg
    end

    if not unit or not UnitExists(unit) then
        return Fail(isZH and "目标不存在。" or "No target selected.")
    end
    if not UnitIsPlayer(unit) then
        return Fail(isZH and "当前目标不是玩家。" or "Target is not a player.")
    end
    if UnitIsUnit(unit, "player") then
        self:ScanPlayer()
        local d = self:InspectUnitDiagnostic("player")
        if type(callback) == "function" then pcall(callback, d, nil) end
        return true
    end
    if Compat.InCombat() then
        return Fail(isZH and "战斗中无法观察目标天赋，请脱战后再测。" or "Cannot inspect talents in combat.")
    end
    if not UnitIsConnected(unit) then
        return Fail(isZH and "目标已离线。" or "Target is offline.")
    end
    if not CanInspect(unit, false) then
        return Fail(isZH and "无法观察该目标（敌对阵营或不可观察）。" or "Cannot inspect this target.")
    end
    if not CheckInteractDistance(unit, 1) then
        return Fail(isZH and "目标超出观察距离（请靠近至 28 码内）。" or "Target out of inspect range (move within 28 yds).")
    end

    local name = Compat.NormalizeName(UnitName(unit))
    local guid = UnitGUID(unit)
    local _, classToken = UnitClass(unit)
    local reqToken = Compat.TimeNow()

    self.diagRequest = {
        name = name,
        guid = guid,
        unit = unit,
        classToken = classToken,
        callback = callback,
        token = reqToken,
    }

    pcall(NotifyInspect, unit)

    C_Timer.After(3.0, function()
        if self.diagRequest and self.diagRequest.token == reqToken then
            local req = self.diagRequest
            self.diagRequest = nil
            local fallback = (req.unit and UnitExists(req.unit)) and self:InspectUnitDiagnostic(req.unit) or nil
            local msg = isZH and "观察超时（目标可能移出距离或被服务器限流，请重试）。" or "Inspect timed out (target moved out of range or throttled)."
            if type(req.callback) == "function" then
                pcall(req.callback, fallback, msg)
            end
        end
    end)
    return true
end
