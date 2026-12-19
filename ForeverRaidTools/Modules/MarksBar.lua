local _, FRT = ...

local MarksBar = {}
FRT.MarksBar = MarksBar

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

local WM_COLORS = {
    { 0.25, 0.62, 1.00 }, -- 1 Blue Square
    { 0.20, 0.85, 0.35 }, -- 2 Green Triangle
    { 0.72, 0.32, 0.92 }, -- 3 Purple Diamond
    { 0.95, 0.28, 0.24 }, -- 4 Red Cross
    { 0.96, 0.86, 0.26 }, -- 5 Yellow Star
    { 0.96, 0.52, 0.14 }, -- 6 Orange Circle
    { 0.78, 0.86, 0.96 }, -- 7 Silver Moon
    { 0.96, 0.96, 0.92 }, -- 8 White Skull
}

function MarksBar:Init()
    self:CreateBar()

    FRT.MainFrame:RegisterPage({
        key = "marks",
        title = FRT.L.PAGE_MARKS,
        section = "prep",
        build = function(parent) self:BuildUI(parent) end,
    })

    FRT:RegisterEvent("GROUP_ROSTER_UPDATE", function() self:UpdateVisibility() end)
    FRT:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if self._pendingLayout then
            self._pendingLayout = false
            self:LayoutBar()
        end
    end)
    Theme:RegisterCallback(function()
        if self.bar then
            Theme:SetBackdrop(self.bar, { Theme:GetPanelColor(0.90) }, Theme.COLORS.BORDER_LIGHT, 1)
        end
    end)

    self:LayoutBar()
    self:UpdateVisibility()
end

function MarksBar:CreateBar()
    local cfg = FRT.DB.global.marksBar
    local bar = CreateFrame("Frame", "FRT_MarksBar", UIParent)
    bar:SetSize(460, 32)
    bar:SetFrameStrata("MEDIUM")
    Theme:SetBackdrop(bar, { Theme:GetPanelColor(0.90) }, Theme.COLORS.BORDER_LIGHT, 1)
    bar.targetBtns = {}
    bar.worldBtns = {}
    bar.utilBtns = {}

    -- 8 Target Marker buttons (SecureActionButtonTemplate to stay taint-free in Forever)
    for i = 1, 8 do
        local b = CreateFrame("Button", "FRT_TargetMarkBtn" .. i, bar, "SecureActionButtonTemplate")
        b:SetSize(22, 22)
        b:RegisterForClicks("AnyDown", "AnyUp")
        b:SetAttribute("type", "macro")
        b:SetAttribute("macrotext1", "/tm !" .. i)
        b:SetAttribute("macrotext2", "/tm 0")
        local tex = b:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints()
        tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. i)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.22)
        bar.targetBtns[i] = b
    end

    -- 8 World Marker buttons + Clear World Marker button
    for i = 1, 8 do
        local b = CreateFrame("Button", "FRT_WorldMarkBtn" .. i, bar, "SecureActionButtonTemplate")
        b:SetSize(18, 22)
        b:RegisterForClicks("AnyDown", "AnyUp")
        b:SetAttribute("type", "macro")
        b:SetAttribute("macrotext1", "/wm " .. i)
        b:SetAttribute("macrotext2", "/cwm " .. i)
        local c = WM_COLORS[i]
        Theme:SetBackdrop(b, { c[1], c[2], c[3], 0.45 }, { c[1], c[2], c[3], 0.90 }, 1)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.25)
        bar.worldBtns[i] = b
    end

    local clearWM = CreateFrame("Button", "FRT_ClearWMBtn", bar, "SecureActionButtonTemplate")
    clearWM:SetSize(24, 22)
    clearWM:RegisterForClicks("AnyDown", "AnyUp")
    clearWM:SetAttribute("type", "macro")
    clearWM:SetAttribute("macrotext1", "/cwm 0")
    Theme:SetBackdrop(clearWM, { 0.35, 0.14, 0.14, 0.85 }, { 0.90, 0.34, 0.34, 0.70 }, 1)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local cLbl = W.CreateLabel(clearWM, isZH and "清" or "C", 10, Theme.COLORS.TEXT, "CENTER")
    cLbl:SetPoint("CENTER")
    bar.clearWM = clearWM

    local rcBtn = W.CreateButton(bar, isZH and "就位" or "RC", 38, 22, function()
        if _G.C_PartyInfo and type(_G.C_PartyInfo.DoReadyCheck) == "function" then
            pcall(_G.C_PartyInfo.DoReadyCheck)
        elseif type(_G.DoReadyCheck) == "function" then
            pcall(_G.DoReadyCheck)
        end
    end, "default")
    local pullBtn = W.CreateButton(bar, isZH and "倒数" or "Pull", 38, 22, function()
        local sec = tonumber(cfg.pullSeconds) or 10
        if _G.C_PartyInfo and type(_G.C_PartyInfo.DoCountdown) == "function" then
            pcall(_G.C_PartyInfo.DoCountdown, sec)
        end
    end, "accent")
    bar.utilBtns = { rcBtn, pullBtn }

    self.bar = bar

    if FRT.UnlockMode then
        FRT.UnlockMode:RegisterMovable(bar, {
            label = isZH and "FRT 标记条" or "FRT Marks Bar",
            dbKey = "marksBar",
            targetPage = "marks",
        })
    end
end

function MarksBar:LayoutBar()
    if not self.bar then return end
    if Compat.InCombat() then
        self._pendingLayout = true
        return
    end
    local cfg = FRT.DB.global.marksBar
    local bar = self.bar
    local vert = (cfg.orientation == "VERTICAL")
    local x, y = 5, -5
    local maxW, maxH = 0, 0

    local function Place(f, w, h, gap)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", x, y)
        f:Show()
        if vert then
            y = y - h - (gap or 3)
            if w > maxW then maxW = w end
            maxH = math.abs(y) + 2
        else
            x = x + w + (gap or 3)
            maxW = x + 2
            if h > maxH then maxH = h end
        end
    end

    for i = 1, 8 do
        if cfg.showTargetMarks ~= false then
            Place(bar.targetBtns[i], 22, 22, 2)
        else
            bar.targetBtns[i]:Hide()
        end
    end
    if cfg.showTargetMarks ~= false and (cfg.showWorldMarks ~= false or cfg.showUtilities ~= false) then
        if vert then y = y - 5 else x = x + 5 end
    end

    for i = 1, 8 do
        if cfg.showWorldMarks ~= false then
            Place(bar.worldBtns[i], 18, 22, 2)
        else
            bar.worldBtns[i]:Hide()
        end
    end
    if cfg.showWorldMarks ~= false then
        Place(bar.clearWM, 24, 22, 4)
    else
        bar.clearWM:Hide()
    end

    if cfg.showUtilities ~= false then
        Place(bar.utilBtns[1], 38, 22, 2)
        Place(bar.utilBtns[2], 38, 22, 2)
    else
        bar.utilBtns[1]:Hide()
        bar.utilBtns[2]:Hide()
    end

    bar:SetSize(math.max(32, vert and (maxW + 10) or maxW), math.max(32, vert and maxH or (maxH + 10)))
    if cfg.scale then bar:SetScale(cfg.scale) end
end

function MarksBar:UpdateVisibility()
    if not self.bar then return end
    if Compat.InCombat() then return end
    local cfg = FRT.DB.global.marksBar
    if FRT.UnlockMode and FRT.UnlockMode.active then
        self.bar:Show()
        return
    end
    if cfg.enabled == false then
        self.bar:Hide()
        return
    end
    if cfg.onlyInGroup then
        self.bar:SetShown(IsInGroup())
    else
        self.bar:Show()
    end
end

function MarksBar:BuildUI(parent)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local cfg = FRT.DB.global.marksBar
    local y = 12

    local function AddRow(title, subtitle, ctrl, idx)
        local r = W.CreateSettingRow(parent, title, subtitle, ctrl, idx, 48)
        r:SetPoint("TOPLEFT", 16, -y)
        r:SetPoint("TOPRIGHT", -16, -y)
        y = y + 50
    end

    AddRow(isZH and "启用标记条" or "Enable Marks Bar", isZH and "左键标记目标/放置光柱，右键清除" or "Left-click to mark/place, right-click to clear", W.CreateToggle(parent, cfg.enabled ~= false, function(v)
        cfg.enabled = v; self:UpdateVisibility()
    end), 1)
    AddRow(isZH and "仅在队伍/团队中显示" or "Only Show in Group/Raid", isZH and "单人时自动隐藏标记条" or "Auto-hide when solo", W.CreateToggle(parent, cfg.onlyInGroup == true, function(v)
        cfg.onlyInGroup = v; self:UpdateVisibility()
    end), 2)
    AddRow(isZH and "显示目标标记 (1-8)" or "Show Target Marks (1-8)", isZH and "骷髅/叉叉/方块/月亮/三角/菱形/大饼/星星" or "Skull/Cross/Square/Moon/Triangle/Diamond/Circle/Star", W.CreateToggle(parent, cfg.showTargetMarks ~= false, function(v)
        cfg.showTargetMarks = v; self:LayoutBar()
    end), 3)
    AddRow(isZH and "显示世界光柱 (1-8 + 清)" or "Show World Markers (1-8 + Clear)", isZH and "快速在地面放置或清除世界光柱" or "Quickly place or clear world markers", W.CreateToggle(parent, cfg.showWorldMarks ~= false, function(v)
        cfg.showWorldMarks = v; self:LayoutBar()
    end), 4)
    AddRow(isZH and "显示就位与开怪倒数按钮" or "Show Ready Check & Pull Buttons", isZH and "一键发起就位确认和开怪倒计时" or "One-click ready check and pull timer", W.CreateToggle(parent, cfg.showUtilities ~= false, function(v)
        cfg.showUtilities = v; self:LayoutBar()
    end), 5)
    AddRow(isZH and "开怪倒计时秒数" or "Pull Countdown Seconds", isZH and "点击标记条「倒数」按钮或 /frt pull 时的默认秒数" or "Default seconds for Pull button or /frt pull", W.CreateSlider(parent, 170, 3, 20, 1, cfg.pullSeconds or 10, function(v)
        cfg.pullSeconds = v
    end), 6)

    local orientDrop
    orientDrop = W.CreateDropdown(parent, 140, 26, function()
        return {
            { text = isZH and "横向排列" or "Horizontal", value = "HORIZONTAL", selected = cfg.orientation ~= "VERTICAL" },
            { text = isZH and "纵向排列" or "Vertical",   value = "VERTICAL",   selected = cfg.orientation == "VERTICAL" },
        }
    end, function(val, item)
        cfg.orientation = val
        orientDrop:SetText(item.text)
        self:LayoutBar()
    end, cfg.orientation == "VERTICAL" and (isZH and "纵向排列" or "Vertical") or (isZH and "横向排列" or "Horizontal"))
    AddRow(isZH and "排列方向" or "Orientation", isZH and "切换横向或纵向布局" or "Switch horizontal or vertical layout", orientDrop, 7)

    AddRow(isZH and "整体缩放" or "Scale", isZH and "调整标记条大小比例" or "Adjust marks bar scale", W.CreateSlider(parent, 170, 0.7, 1.5, 0.05, cfg.scale or 1.0, function(v)
        cfg.scale = v; self:LayoutBar()
    end), 8)
    AddRow(isZH and "拖动位置" or "Move Frame", isZH and "开启解锁模式拖动标记条" or "Enter unlock mode to reposition", W.CreateButton(parent, FRT.L.UNLOCK_FLOAT, 96, 26, function()
        if FRT.UnlockMode then FRT.UnlockMode:SetActive(true) end
    end, "accent"), 9)
end
