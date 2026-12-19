local _, FRT = ...

local BlizzardOptions = {}
FRT.BlizzardOptions = BlizzardOptions

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

local function CloseBlizzardSettings()
    if _G.SettingsPanel and _G.SettingsPanel:IsShown() then
        if type(_G.HideUIPanel) == "function" then
            pcall(_G.HideUIPanel, _G.SettingsPanel)
        else
            _G.SettingsPanel:Hide()
        end
    end
    if _G.InterfaceOptionsFrame and _G.InterfaceOptionsFrame:IsShown() then
        if type(_G.HideUIPanel) == "function" then
            pcall(_G.HideUIPanel, _G.InterfaceOptionsFrame)
        else
            _G.InterfaceOptionsFrame:Hide()
        end
    end
end

function BlizzardOptions:BuildPanel()
    local panel = CreateFrame("Frame", "FRT_BlizzardOptionsPanel")
    panel:Hide()

    -- Header Card
    local header = W.CreateCard(panel, nil, 86, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER_LIGHT)
    header:SetPoint("TOPLEFT", 16, -16)
    header:SetPoint("TOPRIGHT", -16, -16)

    local icon = header:CreateTexture(nil, "ARTWORK")
    icon:SetSize(48, 48)
    icon:SetPoint("LEFT", 18, 0)
    icon:SetTexture(Compat.ADDON_ICON)
    icon:SetTexCoord(0.04, 0.96, 0.04, 0.96)

    local title = W.CreateLabel(header, "|cff0cd29fForever|rRaidTools  |cff888888v" .. FRT.version .. "|r", 18, Theme.COLORS.TEXT)
    title:SetPoint("TOPLEFT", 80, -16)

    local desc = W.CreateLabel(header, FRT.L.BLIZZ_DESC, 11, Theme.COLORS.TEXT_DIM)
    desc:SetPoint("TOPLEFT", 80, -40)
    desc:SetPoint("TOPRIGHT", -16, -40)
    desc:SetJustifyH("LEFT")

    local syncLbl = W.CreateLabel(header, Theme:GetSyncStatusText(), 10, Theme.COLORS.INFO)
    syncLbl:SetPoint("TOPLEFT", 80, -60)

    -- Primary Actions Row
    local btnY = -114
    local openBtn = W.CreateButton(panel, FRT.L.BLIZZ_OPEN_MAIN, 146, 32, function()
        CloseBlizzardSettings()
        if FRT.MainFrame then FRT.MainFrame:ShowPage("roster", "current") end
    end, "accent")
    openBtn:SetPoint("TOPLEFT", 16, btnY)

    local unlockBtn = W.CreateButton(panel, FRT.L.UNLOCK_FLOAT, 126, 32, function()
        CloseBlizzardSettings()
        if FRT.UnlockMode then FRT.UnlockMode:SetActive(true) end
    end, "default")
    unlockBtn:SetPoint("LEFT", openBtn, "RIGHT", 10, 0)

    local wizBtn = W.CreateButton(panel, FRT.L.SET_WIZARD_BTN, 126, 32, function()
        CloseBlizzardSettings()
        if FRT.SetupWizard then FRT.SetupWizard:Show(true) end
    end, "default")
    wizBtn:SetPoint("LEFT", unlockBtn, "RIGHT", 10, 0)

    -- Quick Settings Section
    local secLbl = W.CreateSectionHeader(panel, FRT.L.BLIZZ_QUICK_SETTINGS)
    secLbl:SetPoint("TOPLEFT", 16, -162)
    secLbl:SetPoint("TOPRIGHT", -16, -162)

    local toggles = {}
    local y = -190
    local function AddToggle(titleText, subText, getter, setter, idx)
        local t = W.CreateToggle(panel, getter(), function(v)
            setter(v)
        end)
        local r = W.CreateSettingRow(panel, titleText, subText, t, idx, 42)
        r:SetPoint("TOPLEFT", 16, y)
        r:SetPoint("TOPRIGHT", -16, y)
        y = y - 44
        toggles[#toggles + 1] = { widget = t, get = getter }
    end

    AddToggle(
        FRT.L.SET_MM_ENABLE,
        FRT.L.SET_MM_SUB,
        function() return FRT.DB.global.minimap.enabled ~= false end,
        function(v)
            FRT.DB.global.minimap.enabled = v
            if FRT.MinimapButton then FRT.MinimapButton:ApplyVisibility() end
        end, 1
    )
    AddToggle(
        FRT.L.SET_MM_LOCK,
        FRT.L.SET_MM_LOCK_SUB,
        function() return FRT.DB.global.minimap.locked == true end,
        function(v) FRT.DB.global.minimap.locked = v end, 2
    )
    AddToggle(
        FRT.L.SET_QB_ENABLE,
        FRT.L.SET_QB_SUB,
        function() return FRT.DB.global.quickBar.enabled ~= false end,
        function(v)
            FRT.DB.global.quickBar.enabled = v
            if FRT.UnlockMode then FRT.UnlockMode:ApplyQuickBarVisibility() end
        end, 3
    )
    AddToggle(
        P("启用战术笔记浮窗", "Enable Tactical Note HUD"),
        P("在屏幕上显示同步的主笔记与个人笔记", "Show synced raid note and personal notes on screen"),
        function() return FRT.DB.global.note.enabled ~= false end,
        function(v)
            FRT.DB.global.note.enabled = v
            if FRT.Note then FRT.Note:RefreshHUD() end
        end, 4
    )
    AddToggle(
        P("启用团本标记条", "Enable Raid Marks Bar"),
        P("提供目标标记、光柱、就位确认与开怪倒数", "Quick bar for target marks, world markers, ready check & pull"),
        function() return FRT.DB.global.marksBar.enabled ~= false end,
        function(v)
            FRT.DB.global.marksBar.enabled = v
            if FRT.MarksBar then FRT.MarksBar:UpdateVisibility() end
        end, 5
    )

    -- Language Row
    local langHolder = CreateFrame("Frame", nil, panel)
    langHolder:SetSize(288, 26)
    local reloadBtn = W.CreateButton(langHolder, FRT.L.RELOAD_UI, 90, 26, function()
        if type(_G.ReloadUI) == "function" then _G.ReloadUI() end
    end, "accent")
    reloadBtn:SetPoint("RIGHT", 0, 0)
    reloadBtn:Hide()

    local function GetLangLabel(code)
        if code == "zhCN" then return FRT.L.SET_LANG_ZH end
        if code == "enUS" then return FRT.L.SET_LANG_EN end
        return FRT.L.SET_LANG_AUTO
    end

    local langDrop
    langDrop = W.CreateDropdown(langHolder, 186, 26, function()
        local g = FRT.DB.global
        return {
            { text = FRT.L.SET_LANG_AUTO, value = "AUTO", selected = (g.locale == "AUTO" or not g.locale) },
            { text = FRT.L.SET_LANG_ZH,   value = "zhCN", selected = (g.locale == "zhCN") },
            { text = FRT.L.SET_LANG_EN,   value = "enUS", selected = (g.locale == "enUS") },
        }
    end, function(val)
        local prev = FRT.Locale.current
        FRT.DB.global.locale = val
        FRT.Locale:Refresh()
        langDrop:SetText(GetLangLabel(val))
        if FRT.Locale.current ~= prev then
            reloadBtn:Show()
            Compat.Print(FRT.L.SET_LANG_CHANGED)
        end
    end, GetLangLabel(FRT.DB.global.locale))
    langDrop:SetPoint("LEFT", 0, 0)

    local langRow = W.CreateSettingRow(
        panel,
        FRT.L.SET_LANG_TITLE,
        FRT.Locale:Format("SET_LANG_SUB", FRT.Locale:GetClientLocale()),
        langHolder, 6, 44
    )
    langRow:SetPoint("TOPLEFT", 16, y)
    langRow:SetPoint("TOPRIGHT", -16, y)
    y = y - 56

    -- Slash Commands Card
    local cmdSec = W.CreateSectionHeader(panel, FRT.L.BLIZZ_COMMANDS)
    cmdSec:SetPoint("TOPLEFT", 16, y)
    cmdSec:SetPoint("TOPRIGHT", -16, y)
    y = y - 26

    local cmdCard = W.CreateCard(panel, nil, 56, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    cmdCard:SetPoint("TOPLEFT", 16, y)
    cmdCard:SetPoint("TOPRIGHT", -16, y)
    local cmdLbl = W.CreateLabel(
        cmdCard,
        P(
            "|cff0cd29f/frt|r 主界面   |cff0cd29f/frt roster|r 阵容   |cff0cd29f/frt rc|r 战前检查   |cff0cd29f/frt unlock|r 解锁浮窗   |cff0cd29f/frt mock 20|r 离线模拟   |cff0cd29f/frt setup|r 导引",
            "|cff0cd29f/frt|r Panel   |cff0cd29f/frt roster|r Roster   |cff0cd29f/frt rc|r Check   |cff0cd29f/frt unlock|r Unlock   |cff0cd29f/frt mock 20|r Mock   |cff0cd29f/frt setup|r Wizard"
        ),
        11, Theme.COLORS.TEXT_DIM
    )
    cmdLbl:SetPoint("LEFT", 14, 0)
    cmdLbl:SetPoint("RIGHT", -14, 0)
    cmdLbl:SetJustifyH("LEFT")

    -- Keep toggles and theme status synced when reopened
    panel:SetScript("OnShow", function()
        syncLbl:SetText(Theme:GetSyncStatusText())
        langDrop:SetText(GetLangLabel(FRT.DB.global.locale))
        for i = 1, #toggles do
            local entry = toggles[i]
            if entry.widget and entry.widget.SetValue then
                entry.widget:SetValue(entry.get())
            end
        end
    end)

    self.panel = panel
    return panel
end

function BlizzardOptions:Init()
    local panel = self:BuildPanel()
    local displayName = (FRT.Locale and FRT.Locale:Pick("Forever 团本工具 (FRT)", "ForeverRaidTools")) or "ForeverRaidTools"

    if _G.Settings and type(_G.Settings.RegisterCanvasLayoutCategory) == "function" then
        local ok, category = pcall(_G.Settings.RegisterCanvasLayoutCategory, panel, displayName)
        if ok and category then
            category.ID = displayName
            if type(_G.Settings.RegisterAddOnCategory) == "function" then
                pcall(_G.Settings.RegisterAddOnCategory, category)
            end
            self.category = category
        end
    elseif type(_G.InterfaceOptions_AddCategory) == "function" then
        panel.name = displayName
        pcall(_G.InterfaceOptions_AddCategory, panel)
    end
end
