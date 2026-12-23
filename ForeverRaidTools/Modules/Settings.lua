local _, FRT = ...

local SettingsUI = {}
FRT.SettingsUI = SettingsUI

local Theme = FRT.Theme
local W = FRT.Widgets
local Compat = FRT.Compat

function SettingsUI:Init()
    FRT.MainFrame:RegisterPage({
        key = "settings",
        title = FRT.L.PAGE_SETTINGS,
        section = "system",
        build = function(parent) self:Build(parent) end,
    })
end

function SettingsUI:Build(parent)
    local sf = W.CreateScrollFrame(parent)
    sf:SetPoint("TOPLEFT", 16, -16)
    sf:SetPoint("BOTTOMRIGHT", -16, 16)
    local c = sf.content
    local gcfg = FRT.DB.global
    local themeCfg = gcfg.theme
    local qbCfg = gcfg.quickBar
    local srCfg = gcfg.specRules
    local y = 0

    local function AddHeader(text)
        local h = W.CreateSectionHeader(c, text)
        h:SetPoint("TOPLEFT", 0, -y)
        h:SetPoint("TOPRIGHT", -8, -y)
        y = y + 28
    end

    local function AddRow(title, subtitle, ctrl, idx)
        local r = W.CreateSettingRow(c, title, subtitle, ctrl, idx, 50)
        r:SetPoint("TOPLEFT", 0, -y)
        r:SetPoint("TOPRIGHT", -8, -y)
        y = y + 52
        return r
    end

    -- Language Section
    AddHeader(FRT.L.SET_SEC_LANG)

    local langHolder = CreateFrame("Frame", nil, c)
    langHolder:SetSize(288, 26)
    local reloadBtn = W.CreateButton(langHolder, FRT.L.RELOAD_UI, 90, 26, function()
        if type(_G.ReloadUI) == "function" then _G.ReloadUI() end
    end, "accent")
    reloadBtn:Hide()

    local function GetLangLabel(code)
        if code == "zhCN" then return FRT.L.SET_LANG_ZH end
        if code == "enUS" then return FRT.L.SET_LANG_EN end
        return FRT.L.SET_LANG_AUTO
    end

    local langDrop
    langDrop = W.CreateDropdown(langHolder, 190, 26, function()
        return {
            { text = FRT.L.SET_LANG_AUTO, value = "AUTO", selected = (gcfg.locale == "AUTO" or not gcfg.locale) },
            { text = FRT.L.SET_LANG_ZH,   value = "zhCN", selected = (gcfg.locale == "zhCN") },
            { text = FRT.L.SET_LANG_EN,   value = "enUS", selected = (gcfg.locale == "enUS") },
        }
    end, function(val)
        local prev = FRT.Locale.current
        gcfg.locale = val
        FRT.Locale:Refresh()
        langDrop:SetText(GetLangLabel(val))
        if FRT.Locale.current ~= prev then
            reloadBtn:Show()
            Compat.Print(FRT.L.SET_LANG_CHANGED)
        end
    end, GetLangLabel(gcfg.locale))
    langDrop:SetPoint("RIGHT", 0, 0)
    reloadBtn:SetPoint("RIGHT", langDrop, "LEFT", -8, 0)

    AddRow(
        FRT.L.SET_LANG_TITLE,
        FRT.Locale:Format("SET_LANG_SUB", FRT.Locale:GetClientLocale()),
        langHolder, 1
    )

    y = y + 10
    AddHeader(FRT.L.SET_SEC_THEME)

    local presetDrop
    presetDrop = W.CreateDropdown(c, 190, 26, function()
        local items = {}
        for _, p in ipairs(Theme.PRESETS) do
            items[#items + 1] = {
                text = p.name,
                value = p.id,
                selected = (themeCfg.preset == p.id),
            }
        end
        return items
    end, function(val, item)
        themeCfg.preset = val
        presetDrop:SetText(item.text or val)
        Theme:NotifyChanged()
    end, FRT.Locale:Pick("选择强调色...", "Select accent..."))
    for _, p in ipairs(Theme.PRESETS) do
        if p.id == themeCfg.preset then presetDrop:SetText(p.name) end
    end
    AddRow(FRT.L.SET_THEME_PRESET, FRT.L.SET_THEME_PRESET_SUB, presetDrop, 1)

    local syncRow = AddRow(
        FRT.L.SET_THEME_SYNC,
        Theme:GetSyncStatusText(),
        W.CreateToggle(c, themeCfg.syncEllesmereUI ~= false, function(v)
            themeCfg.syncEllesmereUI = v
            if v then Theme:TrySyncEllesmereUI(true) end
            Theme:NotifyChanged()
        end),
        2
    )
    Theme:RegisterCallback(function()
        if syncRow.subtitleLabel then
            syncRow.subtitleLabel:SetText(Theme:GetSyncStatusText())
        end
    end)

    y = y + 10
    AddHeader(FRT.L.SET_SEC_HUD)
    AddRow(
        FRT.L.SET_QB_ENABLE,
        FRT.L.SET_QB_SUB,
        W.CreateToggle(c, qbCfg.enabled ~= false, function(v)
            qbCfg.enabled = v
            if FRT.UnlockMode then FRT.UnlockMode:ApplyQuickBarVisibility() end
        end), 1
    )
    AddRow(
        FRT.L.SET_UNLOCK_TITLE,
        FRT.L.SET_UNLOCK_SUB,
        W.CreateButton(c, FRT.L.UNLOCK_FLOAT, 102, 26, function()
            if FRT.UnlockMode then FRT.UnlockMode:SetActive(true) end
        end, "accent"), 2
    )

    AddRow(
        FRT.L.SET_MM_ENABLE,
        FRT.L.SET_MM_SUB,
        W.CreateToggle(c, gcfg.minimap.enabled ~= false, function(v)
            gcfg.minimap.enabled = v
            if FRT.MinimapButton then FRT.MinimapButton:ApplyVisibility() end
        end), 3
    )
    AddRow(
        FRT.L.SET_MM_LOCK,
        FRT.L.SET_MM_LOCK_SUB,
        W.CreateToggle(c, gcfg.minimap.locked == true, function(v)
            gcfg.minimap.locked = v
        end), 4
    )

    y = y + 10
    AddHeader(FRT.L.SET_SEC_AUTO)
    AddRow(
        FRT.L.SET_AUTO_OPEN,
        FRT.L.SET_AUTO_OPEN_SUB,
        W.CreateToggle(c, srCfg.autoScanOnOpen ~= false, function(v)
            srCfg.autoScanOnOpen = v
        end), 1
    )
    AddRow(
        FRT.L.SET_AUTO_ROSTER,
        FRT.L.SET_AUTO_ROSTER_SUB,
        W.CreateToggle(c, srCfg.autoScanOnRosterChange ~= false, function(v)
            srCfg.autoScanOnRosterChange = v
        end), 2
    )

    y = y + 10
    AddHeader(FRT.L.SET_SEC_MAINT)
    AddRow(
        FRT.L.SET_WIZARD_TITLE,
        FRT.L.SET_WIZARD_SUB,
        W.CreateButton(c, FRT.L.SET_WIZARD_BTN, 102, 26, function()
            if FRT.SetupWizard then FRT.SetupWizard:Show(true) end
        end, "accent"), 1
    )
    AddRow(
        FRT.L.SET_CL_AUTO,
        FRT.L.SET_CL_AUTO_SUB,
        W.CreateToggle(c, gcfg.showChangelogOnUpdate ~= false, function(v)
            gcfg.showChangelogOnUpdate = v
        end), 2
    )
    AddRow(
        FRT.L.SET_CL_VIEW,
        FRT.L.SET_CL_VIEW_SUB,
        W.CreateButton(c, FRT.L.SET_CL_VIEW_BTN, 102, 26, function()
            if FRT.ChangelogPopup then FRT.ChangelogPopup:Show() end
        end, "default"), 3
    )
    AddRow(
        FRT.L.SET_CLEAR_MANUAL,
        FRT.L.SET_CLEAR_MANUAL_SUB,
        W.CreateButton(c, FRT.L.SET_CLEAR_MANUAL_BTN, 102, 26, function()
            FRT.DB:ClearManualSpecs()
            Compat.Print(FRT.Locale:Pick("已清除所有手动专精锁定。", "Cleared all manual spec locks."))
        end, "default"), 4
    )
    AddRow(
        FRT.L.SET_RESET_UI,
        FRT.L.SET_RESET_UI_SUB,
        W.CreateButton(c, FRT.L.SET_RESET_UI_BTN, 102, 26, function()
            FRT.DB:ResetThemeAndPositions()
            Compat.Print(FRT.Locale:Pick("已重置外观与浮窗位置。", "Reset theme and HUD frame positions."))
        end, "danger"), 5
    )

    c:SetHeight(y + 20)
    sf:UpdateThumb()
end
