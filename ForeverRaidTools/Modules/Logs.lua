local _, FRT = ...

local Logs = {}
FRT.Logs = Logs

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

Logs.rows = {}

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
    while #hist > 50 do table.remove(hist) end
    if self.RefreshUI then self:RefreshUI() end
    Compat.Print("已记录出勤快照：「" .. rec.label .. "」(" .. rec.count .. "人)")
end

function Logs:ShowExportModal()
    if not self.exportModal then
        local m = W.CreateModal("导出考勤记录", 520, 280)
        local eb = W.CreateEditBox(m.body, 488, 170, "")
        eb:SetPoint("TOPLEFT", 0, -4)
        eb.editBox:SetMultiLine(true)
        eb.editBox:SetMaxLetters(0)
        local closeBtn = W.CreateButton(m.body, "关闭", 76, 26, function() m:Hide() end, "accent")
        closeBtn:SetPoint("BOTTOMRIGHT", 0, 0)
        m.eb = eb
        self.exportModal = m
    end
    local lines = {}
    for _, rec in ipairs(FRT.DB.global.logs.history or {}) do
        lines[#lines + 1] = string.format("[%s] %s | %s (%d人): %s", rec.time, rec.zone, rec.label, rec.count, table.concat(rec.members or {}, ", "))
    end
    self.exportModal.eb:SetText((#lines > 0) and table.concat(lines, "\n") or "暂无记录")
    self.exportModal:Show()
    self.exportModal.eb.editBox:HighlightText()
    self.exportModal.eb.editBox:SetFocus()
end

function Logs:BuildUI(parent)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local cfg = FRT.DB.global.logs
    local y = 12

    local function AddRow(title, subtitle, ctrl, idx)
        local r = W.CreateSettingRow(parent, title, subtitle, ctrl, idx, 46)
        r:SetPoint("TOPLEFT", 16, -y)
        r:SetPoint("TOPRIGHT", -16, -y)
        y = y + 48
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

    y = y + 8
    local bar = W.CreateCard(parent, nil, 40, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    bar:SetPoint("TOPLEFT", 16, -y)
    bar:SetPoint("TOPRIGHT", -16, -y)

    local statusLbl = W.CreateLabel(bar, "", 11, Theme.COLORS.TEXT)
    statusLbl:SetPoint("LEFT", 12, 0)

    local toggleLogBtn = W.CreateButton(bar, isZH and "切换日志" or "Toggle Log", 82, 24, function()
        SetLogging(not IsLoggingActive())
        self:RefreshUI()
    end, "default")
    toggleLogBtn:SetPoint("RIGHT", -262, 0)

    local snapBtn = W.CreateButton(bar, isZH and "立即记录快照" or "Snapshot", 94, 24, function()
        self:CaptureSnapshot(isZH and "手动快照" or "Manual Snapshot")
    end, "accent")
    snapBtn:SetPoint("RIGHT", -160, 0)

    local expBtn = W.CreateButton(bar, isZH and "导出文本" or "Export", 74, 24, function()
        self:ShowExportModal()
    end, "default")
    expBtn:SetPoint("RIGHT", -80, 0)

    local clrBtn = W.CreateButton(bar, FRT.L.CLEAR, 64, 24, function()
        wipe(cfg.history)
        self:RefreshUI()
    end, "danger")
    clrBtn:SetPoint("RIGHT", -10, 0)

    y = y + 48
    local listCard = W.CreateCard(parent, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    listCard:SetPoint("TOPLEFT", 16, -y)
    listCard:SetPoint("BOTTOMRIGHT", -16, 14)

    local sf = W.CreateScrollFrame(listCard)
    sf:SetPoint("TOPLEFT", 6, -6)
    sf:SetPoint("BOTTOMRIGHT", -6, 6)

    self.RefreshUI = function()
        local active = IsLoggingActive()
        local lblPrefix = isZH and "当前战斗日志状态: " or "Combat Log: "
        local onTxt = isZH and "记录中" or "Active"
        local offTxt = isZH and "未开启" or "Inactive"
        statusLbl:SetText(lblPrefix .. (active and (Compat.ICON_OK .. " |cff34d399" .. onTxt .. "|r") or (Compat.ICON_MISS .. " |cff9ca3af" .. offTxt .. "|r")))

        for i = 1, #self.rows do self.rows[i]:Hide() end
        local hist = cfg.history or {}
        local ly = 0
        for i, rec in ipairs(hist) do
            local r = self.rows[i]
            if not r then
                r = W.CreateCard(sf.content, nil, 46, Theme.COLORS.BG_ROW_ODD, Theme.COLORS.BORDER)
                r.title = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT)
                r.title:SetPoint("TOPLEFT", 10, -8)
                r.sub = W.CreateLabel(r, "", 10, Theme.COLORS.TEXT_DIM)
                r.sub:SetPoint("TOPLEFT", 10, -25)
                r.sub:SetPoint("TOPRIGHT", -10, -25)
                r.sub:SetJustifyH("LEFT")
                self.rows[i] = r
            end
            r:SetPoint("TOPLEFT", 0, -ly)
            r:SetPoint("TOPRIGHT", -6, -ly)
            r.title:SetText(string.format("[%s] %s · %s (%d人)", rec.time, rec.zone, rec.label, rec.count))
            r.sub:SetText(table.concat(rec.members or {}, "、"))
            r:Show()
            ly = ly + 50
        end
        sf.content:SetHeight(math.max(60, ly + 8))
        sf:UpdateThumb()
    end
end
