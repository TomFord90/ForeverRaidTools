local _, FRT = ...

local SetupWizard = {}
FRT.SetupWizard = SetupWizard

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

SetupWizard.step = 1
SetupWizard.totalSteps = 4
SetupWizard.selectedTplId = "tpl_hyjal_general"
SetupWizard.localeChanged = false

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

function SetupWizard:Init()
    -- Lazy-built on first Show() to keep login fast
end

function SetupWizard:Build()
    if self.frame then return self.frame end

    local f = CreateFrame("Frame", "FRT_SetupWizardFrame", UIParent)
    f:SetSize(600, 460)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(260)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    Theme:SetBackdrop(f, { Theme:GetPanelColor(0.98) }, Theme.COLORS.BORDER_LIGHT, 1)
    f:Hide()

    tinsert(_G.UISpecialFrames, "FRT_SetupWizardFrame")

    -- Top Header
    local header = CreateFrame("Frame", nil, f)
    header:SetHeight(52)
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetPoint("TOPRIGHT", 0, 0)
    Theme:SetBackdrop(header, { Theme:GetHeaderColor(0.99) }, Theme.COLORS.BORDER, 1)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() f:StartMoving() end)
    header:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)

    local brandBar = header:CreateTexture(nil, "OVERLAY")
    brandBar:SetSize(3, 26)
    brandBar:SetPoint("LEFT", 10, 0)
    brandBar:SetColorTexture(Theme:GetAccent())

    local brandIcon = header:CreateTexture(nil, "ARTWORK")
    brandIcon:SetSize(26, 26)
    brandIcon:SetPoint("LEFT", 18, 0)
    brandIcon:SetTexture(Compat.ADDON_ICON)
    brandIcon:SetTexCoord(0.04, 0.96, 0.04, 0.96)

    local title = W.CreateLabel(header, FRT.L.WIZ_TITLE, 14, Theme.COLORS.TEXT)
    title:SetPoint("LEFT", 52, 0)

    local stepBadge = W.CreateLabel(header, "1 / 4", 11, Theme.COLORS.TEXT_DIM, "RIGHT")
    stepBadge:SetPoint("RIGHT", -48, 0)
    self.stepBadge = stepBadge

    local closeBtn = W.CreateButton(header, "X", 26, 26, function()
        if FRT.DB and FRT.DB.global then FRT.DB.global.setupCompleted = true end
        f:Hide()
    end, "ghost")
    closeBtn:SetPoint("RIGHT", -12, 0)

    -- Progress bar
    local progBG = f:CreateTexture(nil, "ARTWORK")
    progBG:SetHeight(3)
    progBG:SetPoint("TOPLEFT", 0, -52)
    progBG:SetPoint("TOPRIGHT", 0, -52)
    progBG:SetColorTexture(1, 1, 1, 0.08)

    local progFill = f:CreateTexture(nil, "OVERLAY")
    progFill:SetHeight(3)
    progFill:SetPoint("TOPLEFT", 0, -52)
    progFill:SetWidth(150)
    progFill:SetColorTexture(Theme:GetAccent())
    self.progFill = progFill

    Theme:RegisterCallback(function()
        local r, g, b = Theme:GetAccent()
        brandBar:SetColorTexture(r, g, b, 1)
        progFill:SetColorTexture(r, g, b, 1)
        Theme:SetBGColor(f, Theme:GetPanelColor(0.98))
        Theme:SetBGColor(header, Theme:GetHeaderColor(0.99))
    end)

    -- Body container
    local body = CreateFrame("Frame", nil, f)
    body:SetPoint("TOPLEFT", 22, -68)
    body:SetPoint("BOTTOMRIGHT", -22, 60)
    self.body = body

    local stepTitle = W.CreateLabel(body, "", 15, Theme.COLORS.TEXT)
    stepTitle:SetPoint("TOPLEFT", 0, -2)
    self.stepTitle = stepTitle

    local stepDesc = W.CreateLabel(body, "", 11, Theme.COLORS.TEXT_DIM)
    stepDesc:SetPoint("TOPLEFT", 0, -26)
    stepDesc:SetPoint("TOPRIGHT", 0, -26)
    stepDesc:SetJustifyH("LEFT")
    self.stepDesc = stepDesc

    -- Step 1: Language & Theme
    local p1 = CreateFrame("Frame", nil, body)
    p1:SetPoint("TOPLEFT", 0, -58)
    p1:SetPoint("BOTTOMRIGHT", 0, 0)
    self:BuildStep1(p1)

    -- Step 2: Primary Raid & Template
    local p2 = CreateFrame("Frame", nil, body)
    p2:SetPoint("TOPLEFT", 0, -58)
    p2:SetPoint("BOTTOMRIGHT", 0, 0)
    self:BuildStep2(p2)

    -- Step 3: HUD & Automation
    local p3 = CreateFrame("Frame", nil, body)
    p3:SetPoint("TOPLEFT", 0, -58)
    p3:SetPoint("BOTTOMRIGHT", 0, 0)
    self:BuildStep3(p3)

    -- Step 4: Summary & Finish
    local p4 = CreateFrame("Frame", nil, body)
    p4:SetPoint("TOPLEFT", 0, -58)
    p4:SetPoint("BOTTOMRIGHT", 0, 0)
    self:BuildStep4(p4)

    self.pages = { p1, p2, p3, p4 }

    -- Footer bar
    local footer = CreateFrame("Frame", nil, f)
    footer:SetHeight(50)
    footer:SetPoint("BOTTOMLEFT", 0, 0)
    footer:SetPoint("BOTTOMRIGHT", 0, 0)
    Theme:SetBackdrop(footer, { 0.045, 0.038, 0.032, 0.96 }, Theme.COLORS.BORDER, 1)

    local skipBtn = W.CreateButton(footer, FRT.L.WIZ_SKIP, 88, 28, function()
        if FRT.DB and FRT.DB.global then FRT.DB.global.setupCompleted = true end
        f:Hide()
    end, "ghost")
    skipBtn:SetPoint("LEFT", 14, 0)

    local nextBtn = W.CreateButton(footer, FRT.L.WIZ_NEXT, 132, 28, function()
        if self.step < self.totalSteps then
            self:SetStep(self.step + 1)
        else
            self:Finish(false)
        end
    end, "accent")
    nextBtn:SetPoint("RIGHT", -16, 0)
    self.nextBtn = nextBtn

    local prevBtn = W.CreateButton(footer, FRT.L.WIZ_PREV, 84, 28, function()
        if self.step > 1 then self:SetStep(self.step - 1) end
    end, "default")
    prevBtn:SetPoint("RIGHT", nextBtn, "LEFT", -8, 0)
    self.prevBtn = prevBtn

    local mockBtn = W.CreateButton(footer, FRT.L.WIZ_TRY_MOCK, 136, 28, function()
        self:Finish(true)
    end, "default")
    mockBtn:SetPoint("RIGHT", prevBtn, "LEFT", -8, 0)
    mockBtn:Hide()
    self.mockBtn = mockBtn

    self.frame = f
    return f
end

function SetupWizard:BuildStep1(parent)
    local cfg = FRT.DB.global
    local themeCfg = cfg.theme
    local y = 0

    local langDrop
    local function GetLangLabel(code)
        if code == "zhCN" then return FRT.L.SET_LANG_ZH end
        if code == "enUS" then return FRT.L.SET_LANG_EN end
        return FRT.L.SET_LANG_AUTO
    end
    langDrop = W.CreateDropdown(parent, 180, 26, function()
        return {
            { text = FRT.L.SET_LANG_AUTO, value = "AUTO", selected = (cfg.locale == "AUTO" or not cfg.locale) },
            { text = FRT.L.SET_LANG_ZH,   value = "zhCN", selected = (cfg.locale == "zhCN") },
            { text = FRT.L.SET_LANG_EN,   value = "enUS", selected = (cfg.locale == "enUS") },
        }
    end, function(val)
        local prevLang = FRT.Locale.current
        cfg.locale = val
        FRT.Locale:Refresh()
        langDrop:SetText(GetLangLabel(val))
        if FRT.Locale.current ~= prevLang then
            self.localeChanged = true
        end
    end, GetLangLabel(cfg.locale))

    local rLang = W.CreateSettingRow(
        parent,
        FRT.L.SET_LANG_TITLE,
        FRT.Locale:Format("SET_LANG_SUB", FRT.Locale:GetClientLocale()),
        langDrop, 1, 56
    )
    rLang:SetPoint("TOPLEFT", 0, -y)
    rLang:SetPoint("TOPRIGHT", 0, -y)
    y = y + 62

    local rSync = W.CreateSettingRow(
        parent,
        FRT.L.SET_THEME_SYNC,
        Theme:GetSyncStatusText(),
        W.CreateToggle(parent, themeCfg.syncEllesmereUI ~= false, function(v)
            themeCfg.syncEllesmereUI = v
            if v then Theme:TrySyncEllesmereUI(true) end
            Theme:NotifyChanged()
        end), 2, 56
    )
    rSync:SetPoint("TOPLEFT", 0, -y)
    rSync:SetPoint("TOPRIGHT", 0, -y)
    y = y + 62
    Theme:RegisterCallback(function()
        if rSync.subtitleLabel then rSync.subtitleLabel:SetText(Theme:GetSyncStatusText()) end
    end)

    local presetDrop
    presetDrop = W.CreateDropdown(parent, 180, 26, function()
        local items = {}
        for _, p in ipairs(Theme.PRESETS) do
            items[#items + 1] = { text = p.name, value = p.id, selected = (themeCfg.preset == p.id) }
        end
        return items
    end, function(val, item)
        themeCfg.preset = val
        presetDrop:SetText(item.text or val)
        Theme:NotifyChanged()
    end, P("选择强调色...", "Select accent..."))
    for _, p in ipairs(Theme.PRESETS) do
        if p.id == themeCfg.preset then presetDrop:SetText(p.name) end
    end
    local rPreset = W.CreateSettingRow(
        parent,
        FRT.L.SET_THEME_PRESET,
        FRT.L.SET_THEME_PRESET_SUB,
        presetDrop, 1, 56
    )
    rPreset:SetPoint("TOPLEFT", 0, -y)
    rPreset:SetPoint("TOPRIGHT", 0, -y)
end

function SetupWizard:BuildStep2(parent)
    local options = {
        {
            id = "tpl_hyjal_general",
            size = 20,
            title = P("海加尔峰 (20人 - 13 Boss)", "Hyjal Summit (20m - 13 Bosses)"),
            sub = P("默认全Buff标准团 (2T 4N 14DPS) · 含全部 13 个 Boss 独立模板", "All-buffs 2T 4H 14DPS layout + all 13 boss templates"),
        },
        {
            id = "tpl_bd_general_prog",
            size = 10,
            title = P("深穴 (10人 - 9 Boss)", "The Barrow Deeps (10m - 9 Bosses)"),
            sub = P("默认稳健开荒团 (2T 3N 5DPS) · 含悲伤之井/双子/尾王模板", "Safe 2T 3H 5DPS prog layout + key boss templates"),
        },
        {
            id = "tpl_onyxia_std",
            size = 40,
            title = P("奥妮克希亚的巢穴 (40人)", "Onyxia's Lair (40m)"),
            sub = P("默认标准大团 (3T 9N 28DPS) · 战栗防恐 + 远程速过 P2", "Standard 3T 9H 28DPS with Tremor & ranged P2 groups"),
        },
    }

    local cards = {}
    local function RefreshSelection()
        local ar, ag, ab = Theme:GetAccent()
        for _, c in ipairs(cards) do
            if c.tplId == self.selectedTplId then
                Theme:SetBorderColor(c, ar, ag, ab, 0.95)
                Theme:SetBGColor(c, ar, ag, ab, 0.14)
            else
                Theme:SetBorderColor(c, 1, 1, 1, 0.10)
                Theme:SetBGColor(c, 0.08, 0.072, 0.065, 0.90)
            end
        end
    end

    local y = 0
    for _, opt in ipairs(options) do
        local btn = CreateFrame("Button", nil, parent)
        btn:SetHeight(58)
        btn:SetPoint("TOPLEFT", 0, -y)
        btn:SetPoint("TOPRIGHT", 0, -y)
        btn.tplId = opt.id
        Theme:SetBackdrop(btn, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER_LIGHT, 1)

        local tLbl = W.CreateLabel(btn, opt.title, 13, Theme.COLORS.TEXT)
        tLbl:SetPoint("TOPLEFT", 14, -12)
        local sLbl = W.CreateLabel(btn, opt.sub, 10, Theme.COLORS.TEXT_DIM)
        sLbl:SetPoint("TOPLEFT", 14, -33)
        sLbl:SetPoint("TOPRIGHT", -14, -33)
        sLbl:SetJustifyH("LEFT")

        btn:SetScript("OnClick", function()
            self.selectedTplId = opt.id
            RefreshSelection()
        end)
        cards[#cards + 1] = btn
        y = y + 66
    end
    RefreshSelection()

    local sr = FRT.DB.global.specRules
    local rScan = W.CreateSettingRow(
        parent,
        FRT.L.SET_AUTO_OPEN,
        FRT.L.SET_AUTO_OPEN_SUB,
        W.CreateToggle(parent, sr.autoScanOnOpen ~= false, function(v)
            sr.autoScanOnOpen = v
        end), 1, 52
    )
    rScan:SetPoint("TOPLEFT", 0, -y - 6)
    rScan:SetPoint("TOPRIGHT", 0, -y - 6)
end

function SetupWizard:BuildStep3(parent)
    local cfg = FRT.DB.global
    local y = 0
    local function Add(title, sub, val, fn, idx)
        local r = W.CreateSettingRow(parent, title, sub, W.CreateToggle(parent, val, fn), idx, 54)
        r:SetPoint("TOPLEFT", 0, -y)
        r:SetPoint("TOPRIGHT", 0, -y)
        y = y + 58
    end

    Add(
        FRT.L.SET_QB_ENABLE,
        FRT.L.SET_QB_SUB,
        cfg.quickBar.enabled ~= false,
        function(v)
            cfg.quickBar.enabled = v
            if FRT.UnlockMode then FRT.UnlockMode:ApplyQuickBarVisibility() end
        end, 1
    )
    Add(
        P("启用战术笔记浮窗", "Enable Tactical Note HUD"),
        P("在屏幕上显示同步的主笔记与个人笔记", "Show synced raid note and personal notes on screen"),
        cfg.note.enabled ~= false,
        function(v)
            cfg.note.enabled = v
            if FRT.Note then FRT.Note:RefreshHUD() end
        end, 2
    )
    Add(
        P("启用团本标记条", "Enable Raid Marks Bar"),
        P("提供目标标记、光柱、就位确认与开怪倒数快捷栏", "Quick bar for target marks, world markers, ready check & pull"),
        cfg.marksBar.enabled ~= false,
        function(v)
            cfg.marksBar.enabled = v
            if FRT.MarksBar then FRT.MarksBar:UpdateVisibility() end
        end, 3
    )
    Add(
        P("进团本自动开启战斗日志", "Auto-enable Combat Logging in Raids"),
        P("进入团队副本时自动调用 LoggingCombat(true)", "Automatically starts LoggingCombat when entering a raid"),
        cfg.logs.autoLogRaid ~= false,
        function(v)
            cfg.logs.autoLogRaid = v
        end, 4
    )
end

function SetupWizard:BuildStep4(parent)
    local card = W.CreateCard(parent, nil, 196, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER_LIGHT)
    card:SetPoint("TOPLEFT", 0, 0)
    card:SetPoint("TOPRIGHT", 0, 0)

    local summaryLbl = W.CreateLabel(card, "", 12, Theme.COLORS.TEXT)
    summaryLbl:SetPoint("TOPLEFT", 16, -16)
    summaryLbl:SetPoint("BOTTOMRIGHT", -16, 16)
    summaryLbl:SetJustifyH("LEFT")
    summaryLbl:SetJustifyV("TOP")
    summaryLbl:SetSpacing(6)
    self.summaryLbl = summaryLbl

    local tipCard = W.CreateCard(parent, nil, 60, { 0.055, 0.048, 0.042, 0.94 }, Theme.COLORS.BORDER)
    tipCard:SetPoint("TOPLEFT", 0, -208)
    tipCard:SetPoint("TOPRIGHT", 0, -208)
    local tipLbl = W.CreateLabel(
        tipCard,
        P(
            "常用指令：|cff0cd29f/frt|r 打开主界面  |  |cff0cd29f/frt unlock|r 拖动浮窗  |  |cff0cd29f/frt mock 20|r 离线模拟  |  |cff0cd29f/frt setup|r 重开导引",
            "Commands: |cff0cd29f/frt|r Main Panel  |  |cff0cd29f/frt unlock|r Move HUD  |  |cff0cd29f/frt mock 20|r Mock Raid  |  |cff0cd29f/frt setup|r Wizard"
        ),
        10, Theme.COLORS.TEXT_DIM
    )
    tipLbl:SetPoint("LEFT", 14, 0)
    tipLbl:SetPoint("RIGHT", -14, 0)
    tipLbl:SetJustifyH("LEFT")
end

function SetupWizard:RefreshSummary()
    if not self.summaryLbl then return end
    local cfg = FRT.DB.global
    local tpl = FRT.DefaultTemplates and FRT.DefaultTemplates:GetById(self.selectedTplId)
    local tplName = tpl and tpl.name or self.selectedTplId
    local langTxt = (cfg.locale == "zhCN" and "简体中文") or (cfg.locale == "enUS" and "English") or (FRT.L.SET_LANG_AUTO .. " (" .. FRT.Locale.current .. ")")
    local lines = {
        P("语言: ", "Language: ") .. "|cff0cd29f" .. langTxt .. "|r",
        P("主题: ", "Theme: ") .. Theme:GetSyncStatusText(),
        P("默认团本模板: ", "Default Template: ") .. "|cff38bdf8" .. tplName .. "|r",
        P("快捷条 / 笔记 / 标记条: ", "QuickBar / Note / Marks: ")
            .. (cfg.quickBar.enabled ~= false and Compat.ICON_OK or Compat.ICON_MISS) .. "  /  "
            .. (cfg.note.enabled ~= false and Compat.ICON_OK or Compat.ICON_MISS) .. "  /  "
            .. (cfg.marksBar.enabled ~= false and Compat.ICON_OK or Compat.ICON_MISS),
    }
    if self.localeChanged then
        lines[#lines + 1] = "|cfffbbf24" .. P("提示: 你切换了语言，点击右下角「保存并重载界面」以完整生效。", "Note: Language changed. Click Save & Reload UI to apply everywhere.") .. "|r"
    end
    self.summaryLbl:SetText(table.concat(lines, "\n"))
end

function SetupWizard:SetStep(step)
    self.step = math.max(1, math.min(self.totalSteps, step))
    for i = 1, #self.pages do
        self.pages[i]:SetShown(i == self.step)
    end
    local titles = { FRT.L.WIZ_STEP1_TITLE, FRT.L.WIZ_STEP2_TITLE, FRT.L.WIZ_STEP3_TITLE, FRT.L.WIZ_STEP4_TITLE }
    local descs = { FRT.L.WIZ_STEP1_DESC, FRT.L.WIZ_STEP2_DESC, FRT.L.WIZ_STEP3_DESC, FRT.L.WIZ_STEP4_DESC }
    self.stepTitle:SetText(titles[self.step] or "")
    self.stepDesc:SetText(descs[self.step] or "")
    self.stepBadge:SetText(self.step .. " / " .. self.totalSteps)
    self.progFill:SetWidth(600 * (self.step / self.totalSteps))

    self.prevBtn:SetShown(self.step > 1)
    self.mockBtn:SetShown(self.step == self.totalSteps and not self.localeChanged)
    if self.step == self.totalSteps then
        self:RefreshSummary()
        self.nextBtn:SetText(self.localeChanged and FRT.L.WIZ_FINISH_RELOAD or FRT.L.WIZ_FINISH)
    else
        self.nextBtn:SetText(FRT.L.WIZ_NEXT)
    end
end

function SetupWizard:Finish(startMock)
    if FRT.DB and FRT.DB.global then
        FRT.DB.global.setupCompleted = true
    end
    local tpl = FRT.DefaultTemplates and FRT.DefaultTemplates:GetById(self.selectedTplId)
    if tpl and FRT.DB and FRT.DB.char then
        FRT.DB.char.lastTemplateId = tpl.id
        FRT.DB.char.lastRaidSize = tpl.size or 20
    end
    if self.frame then self.frame:Hide() end

    if self.localeChanged and type(_G.ReloadUI) == "function" then
        _G.ReloadUI()
        return
    end

    if tpl and FRT.RosterUI then
        FRT.RosterUI:LoadTemplate(tpl)
    end
    if startMock and FRT.MockRaid then
        FRT.MockRaid:Start(20)
        local hTpl = FRT.DefaultTemplates:GetById("tpl_hyjal_general")
        if hTpl and FRT.RosterUI then FRT.RosterUI:LoadTemplate(hTpl) end
    end
    if FRT.MainFrame then
        FRT.MainFrame:ShowPage("roster", "current")
    end
end

function SetupWizard:Show(force)
    if Compat.InCombat() then
        Compat.Print(P("战斗中无法打开设置导引。", "Cannot open setup wizard in combat."))
        return
    end
    if not force and FRT.DB and FRT.DB.global and FRT.DB.global.setupCompleted then
        return
    end
    self.localeChanged = false
    self:Build()
    self:SetStep(1)
    self.frame:Show()
end
