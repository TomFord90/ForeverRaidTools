local _, FRT = ...

local Note = {}
FRT.Note = Note

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

Note.encounterStart = nil
Note.testMode = false

local MARK_ALIASES = {
    star = 1, ["星星"] = 1, ["黄星"] = 1,
    circle = 2, ["大饼"] = 2, ["圆圈"] = 2,
    diamond = 3, ["菱形"] = 3, ["紫菱"] = 3,
    triangle = 4, ["三角"] = 4, ["绿三角"] = 4,
    moon = 5, ["月亮"] = 5,
    square = 6, ["方块"] = 6, ["蓝方"] = 6,
    cross = 7, x = 7, ["叉叉"] = 7, ["红叉"] = 7,
    skull = 8, ["骷髅"] = 8,
}

function Note:FormatText(raw, elapsed)
    raw = tostring(raw or "")
    local out = raw:gsub("{([^}]+)}", function(token)
        local low = token:lower()
        if MARK_ALIASES[low] then
            return Compat.RAID_TARGET_TEX(MARK_ALIASES[low], 13)
        end
        if MARK_ALIASES[token] then
            return Compat.RAID_TARGET_TEX(MARK_ALIASES[token], 13)
        end
        local spellID = low:match("^spell:(%d+)$")
        if spellID then
            local sid = tonumber(spellID)
            local icon = Compat.GetSpellIcon(sid, "Interface\\Icons\\INV_Misc_QuestionMark")
            local name = (_G.C_Spell and _G.C_Spell.GetSpellName and _G.C_Spell.GetSpellName(sid)) or ("法术" .. sid)
            return Compat.FormatIcon(icon, 13) .. " " .. tostring(name)
        end
        local mm, ss = low:match("^time:(%d+):(%d+)$")
        if mm and ss then
            local target = tonumber(mm) * 60 + tonumber(ss)
            if elapsed then
                local diff = target - elapsed
                if diff > 10 then
                    return string.format("|cff9ca3af[%s:%s -%ds]|r", mm, ss, math.floor(diff))
                elseif diff >= 0 then
                    return string.format("|cfffbbf24[%s:%s -%ds]|r", mm, ss, math.ceil(diff))
                elseif diff >= -8 then
                    return string.format("|cff34d399[%s:%s 进行中]|r", mm, ss)
                else
                    return string.format("|cff6b7280[%s:%s 已过]|r", mm, ss)
                end
            else
                return string.format("|cff38bdf8[%s:%s]|r", mm, ss)
            end
        end
        return "{" .. token .. "}"
    end)
    return out
end

function Note:Init()
    self:CreateHUD()

    FRT.MainFrame:RegisterPage({
        key = "note",
        title = FRT.L.PAGE_NOTE,
        section = "core",
        build = function(parent) self:BuildUI(parent) end,
        onShow = function() self:RefreshHUD() end,
    })

    FRT:RegisterEvent("ENCOUNTER_START", function()
        self.encounterStart = Compat.TimeNow()
        self.testMode = false
        self:StartTicker()
    end)

    FRT:RegisterEvent("ENCOUNTER_END", function()
        self.encounterStart = nil
        self:StopTicker()
        self:RefreshHUD()
    end)

    FRT:RegisterCallback("FRT_COMM_NOTE_RECEIVED", function(sender, text)
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.note
        if cfg then
            cfg.mainText = text or ""
            if self.mainEdit then self.mainEdit:SetText(cfg.mainText) end
            self:RefreshHUD()
            Compat.Print("已收到来自 " .. tostring(sender) .. " 同步的战术笔记。")
        end
    end)

    Theme:RegisterCallback(function()
        self:ApplyHUDStyle()
    end)

    self:RefreshHUD()
end

function Note:StartTicker()
    if self._ticker then return end
    self._ticker = C_Timer.NewTicker(0.5, function()
        self:RefreshHUD(true)
    end)
end

function Note:StopTicker()
    if self._ticker then
        self._ticker:Cancel()
        self._ticker = nil
    end
end

function Note:ToggleTestTimer()
    if self.encounterStart and self.testMode then
        self.encounterStart = nil
        self.testMode = false
        self:StopTicker()
        Compat.Print("已停止模拟计时。")
    else
        self.encounterStart = Compat.TimeNow() - 22 -- jump close to 00:30 so highlight is visible right away!
        self.testMode = true
        self:StartTicker()
        Compat.Print("已开启战术笔记模拟计时（从 00:22 开始，可观察 {time:00:30} 高亮）。")
    end
    self:RefreshHUD()
end

function Note:CreateHUD()
    local cfg = FRT.DB.global.note
    local f = CreateFrame("Frame", "FRT_NoteHUD", UIParent)
    f:SetSize(cfg.width or 250, cfg.height or 170)
    f:SetFrameStrata("LOW")
    f:EnableMouse(false)

    local header = CreateFrame("Frame", nil, f)
    header:SetHeight(20)
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetPoint("TOPRIGHT", 0, 0)
    f.header = header

    local title = W.CreateLabel(header, FRT.L.PAGE_NOTE, 10, Theme.COLORS.TEXT_DIM)
    title:SetPoint("LEFT", 8, 0)
    f.title = title

    local timerLbl = W.CreateLabel(header, "", 10, Theme.COLORS.INFO, "RIGHT")
    timerLbl:SetPoint("RIGHT", -8, 0)
    f.timerLbl = timerLbl

    local body = W.CreateLabel(f, "", cfg.fontSize or 12, Theme.COLORS.TEXT, "LEFT")
    body:SetPoint("TOPLEFT", 8, -24)
    body:SetPoint("BOTTOMRIGHT", -8, 8)
    body:SetJustifyV("TOP")
    body:SetSpacing(3)
    f.body = body

    self.hud = f
    self:ApplyHUDStyle()

    if FRT.UnlockMode then
        FRT.UnlockMode:RegisterMovable(f, {
            label = "FRT 战术笔记",
            dbKey = "note",
            targetPage = "note",
        })
    end
end

function Note:ApplyHUDStyle()
    if not self.hud then return end
    local cfg = FRT.DB.global.note
    local pr, pg, pb = Theme:GetPanelColor()
    Theme:SetBackdrop(self.hud, { pr, pg, pb, cfg.bgAlpha or 0.72 }, Theme.COLORS.BORDER_LIGHT, 1)
    Theme:SetFont(self.hud.body, cfg.fontSize or 12)
    self.hud:SetSize(cfg.width or 250, cfg.height or 170)
    if cfg.scale then self.hud:SetScale(cfg.scale) end
end

function Note:RefreshHUD(fromTicker)
    if not self.hud then return end
    local cfg = FRT.DB.global.note
    if cfg.enabled == false then
        self.hud:Hide()
        return
    end
    self.hud:Show()

    local elapsed, sec
    if self.encounterStart then
        elapsed = math.max(0, Compat.TimeNow() - self.encounterStart)
        sec = math.floor(elapsed)
        if fromTicker and sec == self._lastTickSec then
            return
        end
        self._lastTickSec = sec
        local m = math.floor(sec / 60)
        local s = sec % 60
        self.hud.timerLbl:SetText(string.format("%02d:%02d", m, s))
    else
        self._lastTickSec = nil
        self.hud.timerLbl:SetText("")
    end

    if fromTicker and not self._hasTimeToken then
        return
    end

    local mainRaw = cfg.mainText or ""
    local persRaw = (cfg.showPersonal and cfg.personalText) or ""
    self._hasTimeToken = (mainRaw:find("{time:", 1, true) ~= nil) or (persRaw:find("{time:", 1, true) ~= nil)

    local text = self:FormatText(mainRaw, elapsed)
    if cfg.showPersonal and persRaw ~= "" then
        local sep = (FRT.Locale and FRT.Locale:Pick("--- 个人笔记 ---", "--- Personal Note ---")) or "--- Personal Note ---"
        text = text .. "\n|cff888888" .. sep .. "|r\n" .. self:FormatText(persRaw, elapsed)
    end
    self.hud.body:SetText(text)
end

function Note:BuildUI(parent)
    local cfg = FRT.DB.global.note

    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local tabs = W.CreateSubTabs(parent, {
        { key = "edit",   label = isZH and "战术编辑" or "Editor" },
        { key = "config", label = isZH and "浮窗设置" or "HUD Settings" },
    }, function(key)
        self.pEdit:SetShown(key == "edit")
        self.pConfig:SetShown(key == "config")
    end)
    tabs:SetPoint("TOPLEFT", 16, -6)
    tabs:SetPoint("TOPRIGHT", -16, -6)

    -- Tab 1: Editor
    local pEdit = CreateFrame("Frame", nil, parent)
    pEdit:SetPoint("TOPLEFT", 16, -46)
    pEdit:SetPoint("BOTTOMRIGHT", -16, 12)
    self.pEdit = pEdit

    local bar = W.CreateCard(pEdit, nil, 38, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    bar:SetPoint("TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", 0, 0)

    local mainLbl = W.CreateLabel(pEdit, isZH and "主战术笔记（同步全团 · 支持 {skull} / {spell:ID} / {time:00:30}）" or "Raid Note (Synced - supports {skull} / {spell:ID} / {time:00:30})", 11, Theme.COLORS.TEXT_DIM)
    mainLbl:SetPoint("TOPLEFT", 2, -48)

    local mainCard = W.CreateCard(pEdit, nil, 220, { 0.04, 0.034, 0.028, 0.95 }, Theme.COLORS.BORDER_LIGHT)
    mainCard:SetPoint("TOPLEFT", 0, -68)
    mainCard:SetPoint("TOPRIGHT", 0, -68)

    local mainEdit = CreateFrame("EditBox", nil, mainCard)
    mainEdit:SetPoint("TOPLEFT", 10, -10)
    mainEdit:SetPoint("BOTTOMRIGHT", -10, 10)
    mainEdit:SetMultiLine(true)
    mainEdit:SetAutoFocus(false)
    Theme:SetFont(mainEdit, 12)
    mainEdit:SetTextColor(0.94, 0.95, 0.97, 1)
    mainEdit:SetText(cfg.mainText or "")
    mainEdit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    mainEdit:SetScript("OnTextChanged", function(self)
        cfg.mainText = self:GetText() or ""
        Note:RefreshHUD()
    end)
    self.mainEdit = mainEdit

    -- Quick insert Raid Target icons + timer token
    local x = 8
    local markTokens = { "{star}", "{circle}", "{diamond}", "{triangle}", "{moon}", "{square}", "{cross}", "{skull}" }
    for i = 1, 8 do
        local b = CreateFrame("Button", nil, bar)
        b:SetSize(24, 24)
        b:SetPoint("LEFT", x, 0)
        local tex = b:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints()
        tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. i)
        b:SetScript("OnClick", function()
            mainEdit:Insert(markTokens[i] .. " ")
            mainEdit:SetFocus()
        end)
        x = x + 28
    end

    local timeBtn = W.CreateButton(bar, isZH and "+ 时间轴" or "+ Timer", 74, 24, function()
        mainEdit:Insert("{time:00:30} ")
        mainEdit:SetFocus()
    end, "default")
    timeBtn:SetPoint("LEFT", x + 6, 0)

    local testBtn = W.CreateButton(bar, isZH and "测试计时" or "Test Timer", 78, 24, function()
        self:ToggleTestTimer()
    end, "default")
    testBtn:SetPoint("RIGHT", -106, 0)

    local syncBtn = W.CreateButton(bar, isZH and "同步给全团" or "Sync Raid", 90, 24, function()
        local ok, msg = FRT.Comm:ShareNote(cfg.mainText)
        Compat.Print(msg or (ok and "OK" or "Failed"))
    end, "accent")
    syncBtn:SetPoint("RIGHT", -8, 0)

    local persLbl = W.CreateLabel(pEdit, isZH and "个人笔记（仅自己可见 · 适合写个人减伤与站位）" or "Personal Note (Local only - cooldowns & assignments)", 11, Theme.COLORS.TEXT_DIM)
    persLbl:SetPoint("TOPLEFT", 2, -304)

    local persCard = W.CreateCard(pEdit, nil, 120, { 0.04, 0.034, 0.028, 0.95 }, Theme.COLORS.BORDER)
    persCard:SetPoint("TOPLEFT", 0, -324)
    persCard:SetPoint("TOPRIGHT", 0, -324)

    local persEdit = CreateFrame("EditBox", nil, persCard)
    persEdit:SetPoint("TOPLEFT", 10, -10)
    persEdit:SetPoint("BOTTOMRIGHT", -10, 10)
    persEdit:SetMultiLine(true)
    persEdit:SetAutoFocus(false)
    Theme:SetFont(persEdit, 12)
    persEdit:SetTextColor(0.94, 0.95, 0.97, 1)
    persEdit:SetText(cfg.personalText or "")
    persEdit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    persEdit:SetScript("OnTextChanged", function(self)
        cfg.personalText = self:GetText() or ""
        Note:RefreshHUD()
    end)

    -- Presets bar
    local presetLbl = W.CreateLabel(pEdit, "常用笔记预设", 11, Theme.COLORS.TEXT_DIM)
    presetLbl:SetPoint("TOPLEFT", 2, -460)

    local presetNameBox = W.CreateEditBox(pEdit, 210, 26, "输入预设名...")
    presetNameBox:SetPoint("TOPLEFT", 0, -482)

    local savePresetBtn = W.CreateButton(pEdit, "保存为预设", 92, 26, function()
        local nm = presetNameBox:GetText()
        if nm == "" then nm = "战术笔记 " .. tostring(#(cfg.presets or {}) + 1) end
        cfg.presets = cfg.presets or {}
        cfg.presets[#cfg.presets + 1] = { name = nm, text = cfg.mainText or "" }
        presetNameBox:SetText("")
        Compat.Print("已保存战术笔记预设：「" .. nm .. "」")
    end, "default")
    savePresetBtn:SetPoint("LEFT", presetNameBox, "RIGHT", 8, 0)

    local loadDrop = W.CreateDropdown(pEdit, 200, 26, function()
        local items = {}
        local list = cfg.presets or {}
        if #list == 0 then
            items[1] = { text = "暂无保存的预设", isHeader = true }
            return items
        end
        for i, p in ipairs(list) do
            items[#items + 1] = { text = p.name, value = p }
        end
        return items
    end, function(p)
        if p and p.text then
            cfg.mainText = p.text
            mainEdit:SetText(p.text)
            self:RefreshHUD()
        end
    end, "加载预设")
    loadDrop:SetPoint("LEFT", savePresetBtn, "RIGHT", 8, 0)

    -- Tab 2: HUD Config
    local pConfig = CreateFrame("Frame", nil, parent)
    pConfig:SetPoint("TOPLEFT", 16, -46)
    pConfig:SetPoint("BOTTOMRIGHT", -16, 12)
    pConfig:Hide()
    self.pConfig = pConfig

    local y = 0
    local function AddRow(title, subtitle, ctrl, idx)
        local r = W.CreateSettingRow(pConfig, title, subtitle, ctrl, idx, 48)
        r:SetPoint("TOPLEFT", 0, -y)
        r:SetPoint("TOPRIGHT", 0, -y)
        y = y + 50
    end

    AddRow("启用战术笔记浮窗", "在屏幕上显示同步的主笔记与个人笔记", W.CreateToggle(pConfig, cfg.enabled ~= false, function(v)
        cfg.enabled = v; self:RefreshHUD()
    end), 1)
    AddRow("同时显示个人笔记", "在主笔记下方附加仅自己可见的备忘", W.CreateToggle(pConfig, cfg.showPersonal ~= false, function(v)
        cfg.showPersonal = v; self:RefreshHUD()
    end), 2)
    AddRow("字体大小", "调整浮窗文字字号", W.CreateSlider(pConfig, 170, 10, 20, 1, cfg.fontSize or 12, function(v)
        cfg.fontSize = v; self:ApplyHUDStyle()
    end), 3)
    AddRow("背景透明度", "调整浮窗底色不透明度", W.CreateSlider(pConfig, 170, 0.1, 1.0, 0.05, cfg.bgAlpha or 0.72, function(v)
        cfg.bgAlpha = v; self:ApplyHUDStyle()
    end), 4)
    AddRow("浮窗宽度", "调整战术笔记浮窗宽度", W.CreateSlider(pConfig, 170, 180, 480, 10, cfg.width or 250, function(v)
        cfg.width = v; self:ApplyHUDStyle()
    end), 5)
    AddRow("拖动调整位置", "进入解锁模式拖动浮窗并吸附对齐", W.CreateButton(pConfig, "解锁浮窗", 90, 26, function()
        if FRT.UnlockMode then FRT.UnlockMode:SetActive(true) end
    end, "accent"), 6)
end
