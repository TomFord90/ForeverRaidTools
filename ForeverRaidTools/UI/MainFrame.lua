local _, FRT = ...

local MainFrame = {}
FRT.MainFrame = MainFrame

local Theme = FRT.Theme
local W = FRT.Widgets
local Compat = FRT.Compat

MainFrame.pages = {}
MainFrame.navButtons = {}
MainFrame.navButtonPool = {}
MainFrame.sectionLabelPool = {}
MainFrame.activeKey = nil

function MainFrame:Init()
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.ui or {}
    local winW = cfg.windowW or 1080
    local winH = cfg.windowH or 680

    local f = CreateFrame("Frame", "FRT_MainFrame", UIParent)
    f:SetSize(winW, winH)
    f:SetPoint(cfg.point or "CENTER", UIParent, cfg.relPoint or "CENTER", cfg.x or 0, cfg.y or 0)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(100)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:Hide()
    Theme:SetBackdrop(f, Theme.COLORS.BG_MAIN, Theme.COLORS.BORDER_LIGHT, 1)

    tinsert(_G.UISpecialFrames, "FRT_MainFrame")

    f:SetScript("OnShow", function()
        if Theme.TrySyncEllesmereUI then
            Theme:TrySyncEllesmereUI()
        end
    end)

    Theme:RegisterCallback(function()
        local pr, pg, pb, pa = Theme:GetPanelColor()
        Theme:SetBGColor(f, pr, pg, pb, pa)
        local hr, hg, hb, ha = Theme:GetHeaderColor()
        if self.header then Theme:SetBGColor(self.header, hr, hg, hb, ha) end
        local sr, sg, sb, sa = Theme:GetSidebarColor()
        if self.sidebar then Theme:SetBGColor(self.sidebar, sr, sg, sb, sa) end
    end)

    -- Top Header (52px)
    local header = CreateFrame("Frame", nil, f)
    header:SetHeight(52)
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetPoint("TOPRIGHT", 0, 0)
    Theme:SetBackdrop(header, { Theme:GetHeaderColor() }, Theme.COLORS.BORDER, 1)
    self.header = header
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() f:StartMoving() end)
    header:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local point, _, relPoint, x, y = f:GetPoint(1)
        if FRT.DB and FRT.DB.global and FRT.DB.global.ui then
            FRT.DB.global.ui.point = point or "CENTER"
            FRT.DB.global.ui.relPoint = relPoint or "CENTER"
            FRT.DB.global.ui.x = x or 0
            FRT.DB.global.ui.y = y or 0
        end
    end)

    -- Brand Mark (Custom Addon Icon)
    local brandBar = header:CreateTexture(nil, "OVERLAY")
    brandBar:SetSize(3, 28)
    brandBar:SetPoint("LEFT", 10, 0)
    local ar, ag, ab = Theme:GetAccent()
    brandBar:SetColorTexture(ar, ag, ab, 1)
    Theme:RegisterCallback(function()
        local r, g, b = Theme:GetAccent()
        brandBar:SetColorTexture(r, g, b, 1)
    end)

    local brandIcon = header:CreateTexture(nil, "ARTWORK")
    brandIcon:SetSize(28, 28)
    brandIcon:SetPoint("LEFT", 18, 0)
    brandIcon:SetTexture(Compat.ADDON_ICON)
    brandIcon:SetTexCoord(0.04, 0.96, 0.04, 0.96)

    local brandTitle = W.CreateLabel(header, "ForeverRaidTools", 15, Theme.COLORS.TEXT)
    brandTitle:SetPoint("LEFT", 54, 6)
    local brandSub = W.CreateLabel(header, FRT.L.BRAND_SUB .. FRT.version, 10, Theme.COLORS.TEXT_DIM)
    brandSub:SetPoint("LEFT", 54, -9)

    local pageTitle = W.CreateLabel(header, FRT.L.PAGE_ROSTER, 13, Theme.COLORS.TEXT)
    pageTitle:SetPoint("LEFT", 224, 0)
    self.pageTitle = pageTitle

    local closeBtn = W.CreateButton(header, "X", 28, 28, function() f:Hide() end, "ghost")
    closeBtn:SetPoint("RIGHT", -12, 0)

    local syncBtn = W.CreateButton(header, FRT.L.SCAN_SPEC, 66, 26, function()
        if FRT.TalentScanner then
            local n = FRT.TalentScanner:ScanRaid(true)
            Compat.Print(FRT.Locale:Format("MSG_SCAN_STARTED", tostring(n)))
        end
    end, "default")
    syncBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
    syncBtn.tooltipText = FRT.L.TIP_SCAN_SPEC

    local unlockBtn = W.CreateButton(header, FRT.L.UNLOCK_FLOAT, 82, 26, function()
        if FRT.UnlockMode then FRT.UnlockMode:Toggle() end
    end, "accent")
    unlockBtn:SetPoint("RIGHT", syncBtn, "LEFT", -8, 0)
    unlockBtn.tooltipText = FRT.L.TIP_UNLOCK

    -- Left Sidebar (210px)
    local sidebar = CreateFrame("Frame", nil, f)
    sidebar:SetWidth(210)
    sidebar:SetPoint("TOPLEFT", 0, -52)
    sidebar:SetPoint("BOTTOMLEFT", 0, 0)
    Theme:SetBackdrop(sidebar, { Theme:GetSidebarColor() }, Theme.COLORS.BORDER, 1)
    self.sidebar = sidebar

    local searchBox = W.CreateEditBox(sidebar, 182, 26, FRT.L.SEARCH_MODULE)
    searchBox:SetPoint("TOPLEFT", 14, -12)
    self.searchBox = searchBox

    local navContainer = CreateFrame("Frame", nil, sidebar)
    navContainer:SetPoint("TOPLEFT", 0, -48)
    navContainer:SetPoint("BOTTOMRIGHT", 0, 12)
    self.navContainer = navContainer

    searchBox.onTextChanged = function(q)
        self:FilterSidebar(q)
    end

    -- Content Area
    local content = CreateFrame("Frame", nil, f)
    content:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 0, 0)
    content:SetPoint("BOTTOMRIGHT", 0, 0)
    self.content = content

    self.frame = f
end

function MainFrame:RegisterPage(def)
    if not def or not def.key then return end
    self.pages[#self.pages + 1] = def
    self:RebuildSidebar()
end

function MainFrame:RebuildSidebar()
    if not self.navContainer then return end
    for i = 1, #self.navButtonPool do
        self.navButtonPool[i]:Hide()
    end
    for i = 1, #self.sectionLabelPool do
        self.sectionLabelPool[i]:Hide()
    end
    wipe(self.navButtons)

    local filter = (self.searchBox and self.searchBox:GetText() or ""):lower()
    local sectionOrder = { "core", "prep", "records", "system" }
    local sectionLabels = {
        core = FRT.L.SEC_CORE,
        prep = FRT.L.SEC_PREP,
        records = FRT.L.SEC_RECORDS,
        system = FRT.L.SEC_SYSTEM,
    }
    local grouped = {}
    for _, sec in ipairs(sectionOrder) do grouped[sec] = {} end

    for i = 1, #self.pages do
        local p = self.pages[i]
        if filter == "" or (p.title and p.title:lower():find(filter, 1, true)) or (p.key:lower():find(filter, 1, true)) then
            local sec = p.section or "core"
            if not grouped[sec] then grouped[sec] = {} end
            grouped[sec][#grouped[sec] + 1] = p
        end
    end

    local y = 0
    local secIdx = 0
    local btnIdx = 0
    for _, sec in ipairs(sectionOrder) do
        local items = grouped[sec]
        if items and #items > 0 then
            secIdx = secIdx + 1
            local sLbl = self.sectionLabelPool[secIdx]
            if not sLbl then
                sLbl = W.CreateLabel(self.navContainer, "", 10, Theme.COLORS.TEXT_MUTED)
                self.sectionLabelPool[secIdx] = sLbl
            end
            sLbl:ClearAllPoints()
            sLbl:SetPoint("TOPLEFT", 16, -y - 6)
            sLbl:SetText(sectionLabels[sec] or sec)
            sLbl:Show()
            y = y + 24

            for _, p in ipairs(items) do
                btnIdx = btnIdx + 1
                local btn = self.navButtonPool[btnIdx]
                if not btn then
                    btn = CreateFrame("Button", nil, self.navContainer)
                    btn:SetHeight(32)

                    local hl = btn:CreateTexture(nil, "BACKGROUND")
                    hl:SetAllPoints()
                    hl:SetColorTexture(1, 1, 1, 0.04)
                    hl:Hide()
                    btn.hl = hl

                    local bar = btn:CreateTexture(nil, "OVERLAY")
                    bar:SetWidth(3)
                    bar:SetPoint("TOPLEFT", 0, -4)
                    bar:SetPoint("BOTTOMLEFT", 0, 4)
                    local ar, ag, ab = Theme:GetAccent()
                    bar:SetColorTexture(ar, ag, ab, 1)
                    bar:Hide()
                    btn.bar = bar

                    local lbl = W.CreateLabel(btn, "", 12, Theme.COLORS.TEXT_DIM)
                    lbl:SetPoint("LEFT", 18, 0)
                    btn.lbl = lbl

                    local badge = W.CreateLabel(btn, "", 9, Theme.COLORS.OK)
                    badge:SetPoint("RIGHT", -12, 0)
                    badge:Hide()
                    btn.badge = badge

                    btn:SetScript("OnEnter", function(self)
                        if self.pageKey ~= MainFrame.activeKey then
                            self.hl:Show()
                            self.lbl:SetTextColor(1, 1, 1, 0.85)
                        end
                    end)
                    btn:SetScript("OnLeave", function(self)
                        if self.pageKey ~= MainFrame.activeKey then
                            self.hl:Hide()
                            self.lbl:SetTextColor(1, 1, 1, 0.56)
                        end
                    end)
                    btn:SetScript("OnClick", function(self)
                        MainFrame:SelectPage(self.pageKey)
                    end)
                    self.navButtonPool[btnIdx] = btn
                end

                btn.pageKey = p.key
                btn:ClearAllPoints()
                btn:SetPoint("TOPLEFT", 0, -y)
                btn:SetPoint("TOPRIGHT", 0, -y)
                btn.lbl:SetText(p.title or "")

                if p.badge then
                    local bc = p.isSoon and Theme.COLORS.TEXT_MUTED or Theme.COLORS.OK
                    btn.badge:SetTextColor(bc[1], bc[2], bc[3], bc[4] or 1)
                    btn.badge:SetText(p.badge)
                    btn.badge:Show()
                else
                    btn.badge:Hide()
                end

                btn:Show()
                self.navButtons[#self.navButtons + 1] = btn
                y = y + 34
            end
            y = y + 8
        end
    end

    self:UpdateNavHighlight()
end

function MainFrame:FilterSidebar(_)
    self:RebuildSidebar()
end

function MainFrame:UpdateNavHighlight()
    local ar, ag, ab = Theme:GetAccent()
    for i = 1, #self.navButtons do
        local b = self.navButtons[i]
        if b.pageKey == self.activeKey then
            b.hl:Show()
            b.hl:SetColorTexture(ar, ag, ab, 0.10)
            b.bar:SetColorTexture(ar, ag, ab, 1)
            b.bar:Show()
            b.lbl:SetTextColor(1, 1, 1, 1)
        else
            b.hl:Hide()
            b.hl:SetColorTexture(1, 1, 1, 0.04)
            b.bar:Hide()
            b.lbl:SetTextColor(1, 1, 1, 0.56)
        end
    end
end

function MainFrame:SelectPage(key, subTab)
    local target
    for i = 1, #self.pages do
        local p = self.pages[i]
        if p.key == key then
            target = p
            break
        end
    end
    if not target then return end

    self.activeKey = key
    if self.pageTitle then self.pageTitle:SetText(target.title or "") end
    self:UpdateNavHighlight()

    for i = 1, #self.pages do
        local p = self.pages[i]
        if p.frame then p.frame:SetShown(p.key == key) end
    end

    if not target.frame then
        local pf = CreateFrame("Frame", nil, self.content)
        pf:SetAllPoints()
        target.frame = pf
        if target.build then target.build(pf) end
    end

    target.frame:Show()
    if target.onShow then target.onShow(subTab) end
end

function MainFrame:ShowPage(key, subTab)
    if not self.frame then return end
    self.frame:Show()
    self:SelectPage(key or "roster", subTab)
end

function MainFrame:Toggle()
    if not self.frame then return end
    if self.frame:IsShown() then
        self.frame:Hide()
    else
        self.frame:Show()
        if not self.activeKey then
            self:SelectPage("roster")
        elseif FRT.RosterUI and self.activeKey == "roster" and FRT.RosterUI.OnPanelShown then
            FRT.RosterUI:OnPanelShown()
        end
    end
end

Theme:RegisterCallback(function()
    if MainFrame.activeKey then MainFrame:UpdateNavHighlight() end
end)
