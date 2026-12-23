local _, FRT = ...

local Logs = {}
FRT.Logs = Logs

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

Logs.sessionRows = {}
Logs.memberRows = {}
Logs.selectedGroupKey = nil
Logs.selectedPullIdx = 0 -- 0 = all participants in selected date+zone

local function IsLoggingActive()
    if _G.C_ChatInfo and type(_G.C_ChatInfo.IsLoggingCombat) == "function" then
        local ok, enabled = pcall(_G.C_ChatInfo.IsLoggingCombat)
        if ok then return enabled == true end
    end
    if type(_G.LoggingCombat) == "function" then
        local ok, enabled = pcall(_G.LoggingCombat)
        if ok then return enabled == true end
    end
    return false
end

local function SetLogging(enable)
    if type(_G.LoggingCombat) == "function" then
        pcall(_G.LoggingCombat, enable and true or false)
    end
end

local function ParseDateAndClock(timeStr)
    local s = tostring(timeStr or "")
    local d, c = s:match("^(%d%d%d%d%-%d%d%-%d%d)%s+(%d%d:%d%d)")
    if d then
        return d, c or ""
    end
    local dOnly = s:match("^(%d%d%d%d%-%d%d%-%d%d)")
    if dOnly then
        return dOnly, ""
    end
    return s ~= "" and s or "Unknown", ""
end

local function FormatFriendlyDate(dateStr, isZH)
    if type(date) == "function" then
        local okT, today = pcall(date, "%Y-%m-%d")
        if okT and dateStr == today then
            return isZH and "今天" or "Today"
        end
        if type(time) == "function" then
            local okY, yesterday = pcall(date, "%Y-%m-%d", time() - 86400)
            if okY and dateStr == yesterday then
                return isZH and "昨天" or "Yesterday"
            end
        end
    end
    local mm, dd = tostring(dateStr or ""):match("^%d%d%d%d%-(%d%d)%-(%d%d)$")
    if mm and dd then
        return mm .. "-" .. dd
    end
    return tostring(dateStr or "")
end

local function ParseMemberEntry(entryStr)
    local s = tostring(entryStr or ""):match("^%s*(.-)%s*$") or ""
    if s == "" then return nil, nil end
    local id, spec = s:match("^(.-)%(([^%)]+)%)$")
    if id and id ~= "" then
        return id:match("^%s*(.-)%s*$"), spec
    end
    return s, nil
end

local function CleanBossLabel(label, isZH)
    local s = tostring(label or ""):match("^%s*(.-)%s*$") or ""
    s = s:gsub("^开怪:%s*", ""):gsub("^Pull:%s*", "")
    if s == "" then
        return isZH and "未知首领" or "Unknown Boss"
    end
    return s
end

function Logs:Init()
    FRT.MainFrame:RegisterPage({
        key = "logs",
        title = FRT.L.PAGE_LOGS,
        section = "records",
        build = function(parent) self:BuildUI(parent) end,
        onShow = function()
            if self.RefreshUI then self:RefreshUI() end
        end,
    })

    FRT:RegisterEvent("PLAYER_ENTERING_WORLD", function() self:CheckAutoLog() end)
    FRT:RegisterEvent("ZONE_CHANGED_NEW_AREA", function() self:CheckAutoLog() end)
    FRT:RegisterEvent("ENCOUNTER_START", function(_, _, encName)
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.logs
        if cfg and cfg.recordOnPull ~= false then
            self:CaptureSnapshot("开怪: " .. tostring(encName or "首领"))
        end
    end)
end

function Logs:CheckAutoLog()
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.logs
    if not cfg then return end
    local _, instType = IsInInstance()
    local shouldLog = (instType == "raid" and cfg.autoLogRaid ~= false) or (instType == "party" and cfg.autoLogDungeon == true)
    if shouldLog and not IsLoggingActive() then
        SetLogging(true)
        Compat.Print("已自动开启战斗日志记录。")
    elseif not shouldLog and (cfg.autoLogRaid or cfg.autoLogDungeon) and IsLoggingActive() and instType == "none" then
        SetLogging(false)
        Compat.Print("离开副本，已自动关闭战斗日志。")
    end
    if self.RefreshUI then self:RefreshUI() end
end

function Logs:CaptureSnapshot(label)
    local members = FRT.TalentScanner and FRT.TalentScanner:GetRaidMembers() or {}
    local names = {}
    for i = 1, #members do
        names[#names + 1] = members[i].shortName .. "(" .. (members[i].specShort or Compat.GetClassName(members[i].class)) .. ")"
    end
    local zone = Compat.SafeValue(GetRealZoneText()) or "未知区域"
    local ts = date and date("%Y-%m-%d %H:%M") or tostring(Compat.EpochNow())
    local rec = {
        time = ts,
        zone = zone,
        label = label or "手动快照",
        count = #members,
        members = names,
    }
    local hist = FRT.DB.global.logs.history
    table.insert(hist, 1, rec)
    while #hist > 120 do table.remove(hist) end
    local dStr = ParseDateAndClock(ts)
    self.selectedGroupKey = dStr .. "|" .. zone
    self.selectedPullIdx = 0
    if self.RefreshUI then self:RefreshUI() end
    Compat.Print("已记录出勤快照：「" .. rec.label .. "」(" .. rec.count .. "人)")
end

function Logs:BuildGroupedSessions()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local hist = (FRT.DB and FRT.DB.global and FRT.DB.global.logs and FRT.DB.global.logs.history) or {}
    local groups = {}
    local groupByKey = {}

    for i = 1, #hist do
        local rec = hist[i]
        if type(rec) == "table" then
            local dateStr, clockStr = ParseDateAndClock(rec.time)
            local zone = tostring(rec.zone or (isZH and "未知区域" or "Unknown"))
            local key = dateStr .. "|" .. zone
            local g = groupByKey[key]
            if not g then
                g = {
                    key = key,
                    dateStr = dateStr,
                    friendlyDate = FormatFriendlyDate(dateStr, isZH),
                    zone = zone,
                    pulls = {},
                    memberMap = {},
                    memberList = {},
                }
                groupByKey[key] = g
                groups[#groups + 1] = g
            end
            local pullMembers = {}
            local seenPull = {}
            for _, rawEntry in ipairs(rec.members or {}) do
                local id, spec = ParseMemberEntry(rawEntry)
                if id and id ~= "" and not seenPull[id] then
                    seenPull[id] = true
                    pullMembers[#pullMembers + 1] = { id = id, spec = spec }
                    local mm = g.memberMap[id]
                    if not mm then
                        mm = { id = id, spec = spec, count = 0 }
                        g.memberMap[id] = mm
                        g.memberList[#g.memberList + 1] = mm
                    elseif spec and spec ~= "" then
                        mm.spec = spec
                    end
                    mm.count = mm.count + 1
                end
            end
            table.sort(pullMembers, function(a, b) return a.id < b.id end)
            g.pulls[#g.pulls + 1] = {
                historyIndex = i,
                clock = clockStr,
                time = rec.time or "",
                bossName = CleanBossLabel(rec.label, isZH),
                rawLabel = rec.label or "",
                count = #pullMembers,
                members = pullMembers,
            }
        end
    end

    for i = 1, #groups do
        local g = groups[i]
        local total = #g.pulls
        for j = 1, #g.memberList do
            g.memberList[j].totalPulls = total
        end
        table.sort(g.memberList, function(a, b)
            if a.count ~= b.count then return a.count > b.count end
            return a.id < b.id
        end)
    end

    return groups, groupByKey
end

function Logs:ShowExportModal(mode)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local groups, groupByKey = self:BuildGroupedSessions()

    if mode == "current" then
        local g = (self.selectedGroupKey and groupByKey[self.selectedGroupKey]) or groups[1]
        if not g then
            W.ShowScrollableTextModal(isZH and "导出出勤名单" or "Export Attendance", isZH and "暂无记录" or "No records.", "")
            return
        end
        local pullIdx = tonumber(self.selectedPullIdx) or 0
        local pull = (pullIdx >= 1 and g.pulls[pullIdx]) or nil
        local title, sub, ids = "", "", {}
        if pull then
            title = isZH and ("导出 Boss 出勤 - " .. pull.bossName) or ("Export Boss - " .. pull.bossName)
            sub = string.format("%s · %s · %s (%d%s)", g.friendlyDate, g.zone, pull.clock ~= "" and pull.clock or pull.time, pull.count, isZH and "人" or "")
            for _, m in ipairs(pull.members) do
                ids[#ids + 1] = m.id
            end
        else
            title = isZH and ("导出本场全部团员 - " .. g.zone) or ("Export Raid Members - " .. g.zone)
            sub = string.format("%s · %s · %d %s · %d %s", g.friendlyDate, g.zone, #g.pulls, isZH and "场 Boss" or "pulls", #g.memberList, isZH and "人" or "players")
            for _, m in ipairs(g.memberList) do
                ids[#ids + 1] = m.id
            end
        end
        local body = table.concat(ids, "\n")
        W.ShowScrollableTextModal(title, body ~= "" and body or (isZH and "暂无成员" or "No members."), sub)
        return
    end

    local lines = {}
    for _, g in ipairs(groups) do
        local ids = {}
        for _, m in ipairs(g.memberList) do
            ids[#ids + 1] = m.id
        end
        lines[#lines + 1] = string.format("=== %s (%s) · %s | %d%s | %d%s ===", g.friendlyDate, g.dateStr, g.zone, #g.pulls, isZH and "场" or " pulls", #g.memberList, isZH and "人" or " players")
        lines[#lines + 1] = table.concat(ids, ", ")
        for _, p in ipairs(g.pulls) do
            local pids = {}
            for _, pm in ipairs(p.members) do pids[#pids + 1] = pm.id end
            lines[#lines + 1] = string.format("  [%s] %s (%d): %s", p.clock ~= "" and p.clock or p.time, p.bossName, p.count, table.concat(pids, ", "))
        end
        lines[#lines + 1] = ""
    end
    W.ShowScrollableTextModal(
        isZH and "导出全部考勤记录" or "Export All Attendance",
        (#lines > 0) and table.concat(lines, "\n") or (isZH and "暂无记录" or "No records."),
        isZH and ("共 " .. #groups .. " 个副本场次（可滚动查看，点击全选后 Ctrl+C 复制）") or (#groups .. " raid sessions (scrollable)")
    )
end

function Logs:DeleteSelectedSession()
    local groups, groupByKey = self:BuildGroupedSessions()
    local g = (self.selectedGroupKey and groupByKey[self.selectedGroupKey]) or groups[1]
    if not g then return end
    local hist = FRT.DB.global.logs.history
    local removeSet = {}
    for _, p in ipairs(g.pulls) do
        removeSet[p.historyIndex] = true
    end
    local kept = {}
    for i = 1, #hist do
        if not removeSet[i] then
            kept[#kept + 1] = hist[i]
        end
    end
    FRT.DB.global.logs.history = kept
    self.selectedGroupKey = nil
    self.selectedPullIdx = 0
    if self.RefreshUI then self:RefreshUI() end
end

function Logs:BuildUI(parent)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local cfg = FRT.DB.global.logs
    local y = 10

    local function AddRow(title, subtitle, ctrl, idx)
        local r = W.CreateSettingRow(parent, title, subtitle, ctrl, idx, 38)
        r:SetPoint("TOPLEFT", 16, -y)
        r:SetPoint("TOPRIGHT", -16, -y)
        y = y + 40
    end

    AddRow(isZH and "进团本自动开启战斗日志" or "Auto-log Raids", isZH and "进入团队副本时自动调用 LoggingCombat(true)" or "Calls LoggingCombat(true) when entering a raid", W.CreateToggle(parent, cfg.autoLogRaid ~= false, function(v)
        cfg.autoLogRaid = v
    end), 1)
    AddRow(isZH and "进5人本自动开启战斗日志" or "Auto-log Dungeons", isZH and "进入五人地下城时自动记录战斗日志" or "Calls LoggingCombat(true) in 5-player dungeons", W.CreateToggle(parent, cfg.autoLogDungeon == true, function(v)
        cfg.autoLogDungeon = v
    end), 2)
    AddRow(isZH and "开怪时自动保存出勤快照" or "Snapshot Roster on Pull", isZH and "触发 ENCOUNTER_START 时自动记录当前在团名单" or "Saves current raid list on ENCOUNTER_START", W.CreateToggle(parent, cfg.recordOnPull ~= false, function(v)
        cfg.recordOnPull = v
    end), 3)

    y = y + 6
    local bar = W.CreateCard(parent, nil, 38, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    bar:SetPoint("TOPLEFT", 16, -y)
    bar:SetPoint("TOPRIGHT", -16, -y)

    local statusLbl = W.CreateLabel(bar, "", 11, Theme.COLORS.TEXT)
    statusLbl:SetPoint("LEFT", 12, 0)

    local toggleLogBtn = W.CreateButton(bar, isZH and "切换日志" or "Toggle Log", 78, 24, function()
        SetLogging(not IsLoggingActive())
        self:RefreshUI()
    end, "default")
    toggleLogBtn:SetPoint("RIGHT", -254, 0)

    local snapBtn = W.CreateButton(bar, isZH and "立即记录快照" or "Snapshot", 92, 24, function()
        self:CaptureSnapshot(isZH and "手动快照" or "Manual Snapshot")
    end, "accent")
    snapBtn:SetPoint("RIGHT", -156, 0)

    local expAllBtn = W.CreateButton(bar, isZH and "导出全部" or "Export All", 74, 24, function()
        self:ShowExportModal("all")
    end, "default")
    expAllBtn:SetPoint("RIGHT", -76, 0)

    local clrBtn = W.CreateButton(bar, FRT.L.CLEAR, 60, 24, function()
        wipe(cfg.history)
        self.selectedGroupKey = nil
        self.selectedPullIdx = 0
        self:RefreshUI()
    end, "danger")
    clrBtn:SetPoint("RIGHT", -10, 0)

    y = y + 46

    -- Left Pane: Date + Zone session list
    local leftPane = W.CreateCard(parent, 256, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    leftPane:SetPoint("TOPLEFT", 16, -y)
    leftPane:SetPoint("BOTTOMLEFT", 16, 14)

    local leftHdr = W.CreateLabel(leftPane, isZH and "副本出勤场次（点击查看团员）" or "Raid Sessions (Click to view)", 10, Theme.COLORS.TEXT_MUTED)
    leftHdr:SetPoint("TOPLEFT", 10, -8)

    local sessSF = W.CreateScrollFrame(leftPane)
    sessSF:SetPoint("TOPLEFT", 6, -26)
    sessSF:SetPoint("BOTTOMRIGHT", -6, 6)

    local leftEmpty = W.CreateLabel(leftPane, isZH and "暂无出勤记录" or "No attendance records", 11, Theme.COLORS.TEXT_MUTED, "CENTER")
    leftEmpty:SetPoint("CENTER", 0, 0)
    leftEmpty:Hide()

    -- Right Pane: Header + Boss Filter + Member ID Grid
    local rightPane = W.CreateCard(parent, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    rightPane:SetPoint("TOPLEFT", leftPane, "TOPRIGHT", 10, 0)
    rightPane:SetPoint("BOTTOMRIGHT", -16, 14)

    local detailHdr = CreateFrame("Frame", nil, rightPane)
    detailHdr:SetHeight(40)
    detailHdr:SetPoint("TOPLEFT", 0, 0)
    detailHdr:SetPoint("TOPRIGHT", 0, 0)
    local hDiv = detailHdr:CreateTexture(nil, "ARTWORK")
    hDiv:SetHeight(1)
    hDiv:SetPoint("BOTTOMLEFT", 8, 0)
    hDiv:SetPoint("BOTTOMRIGHT", -8, 0)
    hDiv:SetColorTexture(1, 1, 1, 0.08)

    local detailTitle = W.CreateLabel(detailHdr, "", 12, Theme.COLORS.TEXT)
    detailTitle:SetPoint("LEFT", 12, 0)

    local delSessBtn = W.CreateButton(detailHdr, isZH and "删除场次" or "Delete", 68, 24, function()
        self:DeleteSelectedSession()
    end, "danger")
    delSessBtn:SetPoint("RIGHT", -10, 0)

    local expCurBtn = W.CreateButton(detailHdr, isZH and "导出当前" or "Export", 68, 24, function()
        self:ShowExportModal("current")
    end, "accent")
    expCurBtn:SetPoint("RIGHT", delSessBtn, "LEFT", -6, 0)

    local activeGroupRef = nil
    local bossDrop
    bossDrop = W.CreateDropdown(detailHdr, 190, 24, function()
        if not activeGroupRef then return {} end
        local items = {
            {
                text = isZH and string.format("全部参与团员 (共%d人)", #activeGroupRef.memberList) or string.format("All Members (%d)", #activeGroupRef.memberList),
                value = 0,
                selected = ((tonumber(self.selectedPullIdx) or 0) == 0),
            },
        }
        for i, p in ipairs(activeGroupRef.pulls) do
            local label = (p.clock ~= "" and (p.clock .. " ") or "") .. p.bossName .. " (" .. p.count .. (isZH and "人)" or ")")
            items[#items + 1] = {
                text = label,
                value = i,
                selected = (self.selectedPullIdx == i),
            }
        end
        return items
    end, function(val)
        self.selectedPullIdx = tonumber(val) or 0
        self:RefreshUI()
    end, isZH and "按 Boss 筛选..." or "Filter by Boss...")
    bossDrop:SetPoint("RIGHT", expCurBtn, "LEFT", -8, 0)

    local memSF = W.CreateScrollFrame(rightPane)
    memSF:SetPoint("TOPLEFT", 8, -46)
    memSF:SetPoint("BOTTOMRIGHT", -8, 8)

    local rightEmpty = W.CreateLabel(rightPane, isZH and "请先在左侧选择一个副本场次，或点击「立即记录快照」" or "Select a session on the left, or click Snapshot.", 11, Theme.COLORS.TEXT_MUTED, "CENTER")
    rightEmpty:SetPoint("CENTER", 0, -10)
    rightEmpty:Hide()

    local function RenderMemberGrid(g)
        for i = 1, #self.memberRows do self.memberRows[i]:Hide() end
        if not g then
            detailTitle:SetText("")
            bossDrop:SetText(isZH and "无数据" or "No data")
            rightEmpty:Show()
            memSF.content:SetHeight(40)
            memSF:UpdateThumb()
            return
        end
        rightEmpty:Hide()
        local pullIdx = tonumber(self.selectedPullIdx) or 0
        local pull = (pullIdx >= 1 and g.pulls[pullIdx]) or nil
        local list
        if pull then
            list = pull.members
            detailTitle:SetText(string.format("%s · %s · %s (%d%s)", g.friendlyDate, g.zone, pull.bossName, #list, isZH and "人" or ""))
            bossDrop:SetText((pull.clock ~= "" and (pull.clock .. " ") or "") .. pull.bossName)
        else
            list = g.memberList
            detailTitle:SetText(string.format("%s · %s (%d%s)", g.friendlyDate, g.zone, #list, isZH and "人" or ""))
            bossDrop:SetText(isZH and string.format("全部参与团员 (共%d人)", #list) or string.format("All Members (%d)", #list))
        end

        local cw = memSF:GetWidth() or 500
        local colW = math.max(180, math.floor((cw - 24) / 2))
        local rowH = 26
        local gap = 4

        for i = 1, #list do
            local m = list[i]
            local r = self.memberRows[i]
            if not r then
                r = W.CreateCard(memSF.content, colW, rowH, Theme.COLORS.BG_ROW_ODD, { 1, 1, 1, 0.05 })
                r.idLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "LEFT")
                r.idLbl:SetPoint("LEFT", 8, 0)
                r.idLbl:SetPoint("RIGHT", -56, 0)
                r.metaLbl = W.CreateLabel(r, "", 10, Theme.COLORS.TEXT_DIM, "RIGHT")
                r.metaLbl:SetPoint("RIGHT", -8, 0)
                self.memberRows[i] = r
            end
            local col = (i - 1) % 2
            local row = math.floor((i - 1) / 2)
            r:SetSize(colW, rowH)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", col * (colW + 8), -(row * (rowH + gap)))
            r.idLbl:SetText(m.id or "")
            if not pull and m.totalPulls and m.totalPulls > 1 then
                r.metaLbl:SetText(string.format("%d/%d", m.count or 1, m.totalPulls))
            elseif m.spec and m.spec ~= "" then
                r.metaLbl:SetText(m.spec)
            else
                r.metaLbl:SetText("")
            end
            r:Show()
        end

        local totalRows = math.ceil(#list / 2)
        memSF.content:SetHeight(math.max(60, totalRows * (rowH + gap) + 8))
        memSF:UpdateThumb()
    end

    memSF:HookScript("OnSizeChanged", function()
        if activeGroupRef then
            RenderMemberGrid(activeGroupRef)
        end
    end)

    self.RefreshUI = function()
        local active = IsLoggingActive()
        local lblPrefix = isZH and "当前战斗日志状态: " or "Combat Log: "
        local onTxt = isZH and "记录中" or "Active"
        local offTxt = isZH and "未开启" or "Inactive"
        statusLbl:SetText(lblPrefix .. (active and (Compat.ICON_OK .. " |cff34d399" .. onTxt .. "|r") or (Compat.ICON_MISS .. " |cff9ca3af" .. offTxt .. "|r")))

        local groups, groupByKey = self:BuildGroupedSessions()
        for i = 1, #self.sessionRows do self.sessionRows[i]:Hide() end

        if #groups == 0 then
            leftEmpty:Show()
            activeGroupRef = nil
            self.selectedGroupKey = nil
            self.selectedPullIdx = 0
            sessSF.content:SetHeight(40)
            sessSF:UpdateThumb()
            RenderMemberGrid(nil)
            return
        end
        leftEmpty:Hide()

        if not self.selectedGroupKey or not groupByKey[self.selectedGroupKey] then
            self.selectedGroupKey = groups[1].key
            self.selectedPullIdx = 0
        end
        activeGroupRef = groupByKey[self.selectedGroupKey]

        local ly = 0
        for i = 1, #groups do
            local g = groups[i]
            local isSel = (g.key == self.selectedGroupKey)
            local r = self.sessionRows[i]
            if not r then
                r = CreateFrame("Button", nil, sessSF.content)
                r:SetHeight(46)
                r.title = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "LEFT")
                r.title:SetPoint("TOPLEFT", 10, -8)
                r.title:SetPoint("TOPRIGHT", -10, -8)
                r.sub = W.CreateLabel(r, "", 10, Theme.COLORS.TEXT_DIM, "LEFT")
                r.sub:SetPoint("TOPLEFT", 10, -26)
                r.sub:SetPoint("TOPRIGHT", -10, -26)
                self.sessionRows[i] = r
            end
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -ly)
            r:SetPoint("TOPRIGHT", -6, -ly)
            if isSel then
                local ar, ag, ab = Theme:GetAccent()
                Theme:SetBackdrop(r, { ar, ag, ab, 0.16 }, { ar, ag, ab, 0.72 }, 1)
            else
                Theme:SetBackdrop(r, Theme.COLORS.BG_ROW_ODD, { 1, 1, 1, 0.05 }, 1)
            end
            r.title:SetText(g.friendlyDate .. " · " .. g.zone)
            r.sub:SetText(string.format("%d %s · %d %s", #g.pulls, isZH and "场 Boss" or "pulls", #g.memberList, isZH and "人" or "players"))
            r:SetScript("OnClick", function()
                self.selectedGroupKey = g.key
                self.selectedPullIdx = 0
                self:RefreshUI()
            end)
            r:Show()
            ly = ly + 50
        end
        sessSF.content:SetHeight(math.max(60, ly + 8))
        sessSF:UpdateThumb()

        RenderMemberGrid(activeGroupRef)
    end
end
