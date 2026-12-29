local _, FRT = ...

local MinimapButton = {}
FRT.MinimapButton = MinimapButton

local Compat = FRT.Compat
local W = FRT.Widgets

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

function MinimapButton:Init()
    if self.button or not _G.Minimap then return end

    local btn = CreateFrame("Button", "FRT_MinimapButton", _G.Minimap)
    btn:SetSize(32, 32)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:SetClampedToScreen(true)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(22, 22)
    bg:SetPoint("CENTER", 0, 0)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 0)
    icon:SetTexture(Compat.ADDON_ICON)
    if type(icon.SetMaskTexture) == "function" then
        icon:SetMaskTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    else
        icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
    btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    hl:SetBlendMode("ADD")

    btn:SetScript("OnEnter", function(selfBtn)
        if not _G.GameTooltip then return end
        GameTooltip:SetOwner(selfBtn, "ANCHOR_LEFT")
        GameTooltip:ClearLines()
        local iconTag = Compat.FormatIcon(Compat.ADDON_ICON, 14) .. " "
        GameTooltip:AddLine(iconTag .. "|cff0cd29fForeverRaidTools|r |cff9ca3afv" .. FRT.version .. "|r")
        local activeTpl = FRT.RosterUI and FRT.RosterUI.activeTpl
        if activeTpl and activeTpl.name then
            GameTooltip:AddLine(P("当前模板: ", "Template: ") .. "|cffffffff" .. activeTpl.name .. "|r", 0.78, 0.82, 0.88)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(FRT.L.MM_TIP_LEFT, 0.88, 0.92, 0.96)
        GameTooltip:AddLine(FRT.L.MM_TIP_RIGHT, 0.88, 0.92, 0.96)
        GameTooltip:AddLine(FRT.L.MM_TIP_SHIFT, 0.88, 0.92, 0.96)
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.minimap
        if not cfg or not cfg.locked then
            GameTooltip:AddLine(FRT.L.MM_TIP_DRAG, 0.65, 0.70, 0.76)
        end
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        if _G.GameTooltip then GameTooltip:Hide() end
    end)

    btn:SetScript("OnClick", function(selfBtn, button)
        if button == "RightButton" then
            MinimapButton:ShowMenu(selfBtn)
        elseif _G.IsShiftKeyDown and _G.IsShiftKeyDown() then
            if FRT.UnlockMode then FRT.UnlockMode:Toggle() end
        else
            if FRT.MainFrame then FRT.MainFrame:Toggle() end
        end
    end)

    btn:SetScript("OnDragStart", function(selfBtn)
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.minimap
        if cfg and cfg.locked then return end
        selfBtn._dragging = true
        selfBtn:SetScript("OnUpdate", function()
            if not selfBtn._dragging or not _G.Minimap then return end
            local mx, my = _G.Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = _G.Minimap:GetEffectiveScale() or 1
            cx = cx / scale
            cy = cy / scale
            local angle = math.deg(math.atan2(cy - my, cx - mx))
            if angle < 0 then angle = angle + 360 end
            if FRT.DB and FRT.DB.global and FRT.DB.global.minimap then
                FRT.DB.global.minimap.angle = angle
            end
            MinimapButton:UpdatePosition()
        end)
    end)

    btn:SetScript("OnDragStop", function(selfBtn)
        selfBtn._dragging = false
        selfBtn:SetScript("OnUpdate", nil)
    end)

    self.button = btn
    self:UpdatePosition()
    self:ApplyVisibility()
end

function MinimapButton:UpdatePosition()
    if not self.button or not _G.Minimap then return end
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.minimap or {}
    local angle = tonumber(cfg.angle) or 225
    local rad = math.rad(angle)
    local cosA, sinA = math.cos(rad), math.sin(rad)

    local mw = (_G.Minimap.GetWidth and _G.Minimap:GetWidth()) or 140
    local radius = (mw / 2) + 8
    local x, y = cosA * radius, sinA * radius

    if type(_G.GetMinimapShape) == "function" then
        local ok, shape = pcall(_G.GetMinimapShape)
        if ok and shape == "SQUARE" then
            local limit = (mw / 2) + 6
            x = math.max(-limit, math.min(limit, cosA * limit * 1.4142))
            y = math.max(-limit, math.min(limit, sinA * limit * 1.4142))
        end
    end

    self.button:ClearAllPoints()
    self.button:SetPoint("CENTER", _G.Minimap, "CENTER", x, y)
end

function MinimapButton:ApplyVisibility()
    if not self.button then return end
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.minimap
    local enabled = (not cfg) or (cfg.enabled ~= false)
    self.button:SetShown(enabled)
end

function MinimapButton:ShowMenu(anchor)
    local items = {
        { text = "ForeverRaidTools", isHeader = true },
        { text = FRT.L.BLIZZ_OPEN_MAIN, onClick = function()
            if FRT.MainFrame then FRT.MainFrame:ShowPage("roster", "current") end
        end },
        { text = FRT.L.PAGE_ROSTER, onClick = function()
            if FRT.MainFrame then FRT.MainFrame:ShowPage("roster", "current") end
        end },
        { text = FRT.L.PAGE_CHECK, onClick = function()
            if FRT.MainFrame then FRT.MainFrame:ShowPage("check", "status") end
        end },
        { text = FRT.L.RC_TAB_ASSIGN, onClick = function()
            if FRT.MainFrame then FRT.MainFrame:ShowPage("check", "assign") end
        end },
        { text = FRT.L.PAGE_NOTE, onClick = function()
            if FRT.MainFrame then FRT.MainFrame:ShowPage("note") end
        end },
        { text = FRT.L.PAGE_PREP, onClick = function()
            if FRT.MainFrame then FRT.MainFrame:ShowPage("prep") end
        end },
        { text = FRT.L.PAGE_SKILLS, onClick = function()
            if FRT.MainFrame then FRT.MainFrame:ShowPage("skills") end
        end },
        { text = FRT.L.PAGE_FIGHTLOG, onClick = function()
            if FRT.MainFrame then FRT.MainFrame:ShowPage("fightlog") end
        end },
        { text = FRT.L.SCAN_SPEC, onClick = function()
            if FRT.TalentScanner then
                local n = FRT.TalentScanner:ScanRaid(true)
                Compat.Print(FRT.Locale:Format("MSG_SCAN_STARTED", tostring(n)))
            end
        end },
        { text = FRT.L.UNLOCK_FLOAT, onClick = function()
            if FRT.UnlockMode then FRT.UnlockMode:Toggle() end
        end },
        { text = FRT.L.SET_CL_VIEW, onClick = function()
            if FRT.ChangelogPopup then FRT.ChangelogPopup:Show() end
        end },
        { text = FRT.L.SET_WIZARD_BTN, onClick = function()
            if FRT.SetupWizard then FRT.SetupWizard:Show(true) end
        end },
        { text = FRT.L.MM_HIDE, onClick = function()
            if FRT.DB and FRT.DB.global and FRT.DB.global.minimap then
                FRT.DB.global.minimap.enabled = false
            end
            MinimapButton:ApplyVisibility()
            Compat.Print(P("小地图按钮已隐藏，可在 /frt 外观与配置 中重新开启。", "Minimap button hidden. Re-enable it in /frt Appearance settings."))
        end },
    }
    W.ShowMenu(anchor, items, 168)
end
