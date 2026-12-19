local _, FRT = ...

local UnlockMode = {}
FRT.UnlockMode = UnlockMode

local Theme = FRT.Theme
local W = FRT.Widgets
local Compat = FRT.Compat

UnlockMode.active = false
UnlockMode.frames = {} -- { { frame, label, dbKey, targetPage, targetTab, overlay } }

function UnlockMode:Init()
    self:CreateQuickBar()
    self:CreateTopBanner()
    FRT:RegisterCallback("FRT_POSITIONS_RESET", function()
        self:RestorePositions()
    end)
    FRT:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if self.active then self:SetActive(false) end
    end)
end

function UnlockMode:RegisterMovable(frame, info)
    if not frame or not info then return end
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)

    local overlay = CreateFrame("Button", nil, frame)
    overlay:SetAllPoints()
    overlay:SetFrameLevel((frame:GetFrameLevel() or 1) + 20)
    overlay:RegisterForDrag("LeftButton")
    overlay:Hide()

    local bg = overlay:CreateTexture(nil, "OVERLAY")
    bg:SetAllPoints()
    local ar, ag, ab = Theme:GetAccent()
    bg:SetColorTexture(ar, ag, ab, 0.22)
    overlay.bg = bg

    local bd = CreateFrame("Frame", nil, overlay)
    bd:SetAllPoints()
    Theme:SetBackdrop(bd, { 0, 0, 0, 0 }, { ar, ag, ab, 0.90 }, 1)
    overlay.bd = bd

    local lbl = W.CreateLabel(overlay, (info.label or FRT.L.QUICKBAR_TITLE) .. "\n|cffd0d8e0" .. FRT.L.UNLOCK_HINT .. "|r", 10, Theme.COLORS.TEXT, "CENTER")
    lbl:SetPoint("CENTER")

    Theme:RegisterCallback(function()
        local r, g, b = Theme:GetAccent()
        bg:SetColorTexture(r, g, b, 0.22)
        Theme:SetBorderColor(bd, r, g, b, 0.90)
    end)

    overlay:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    overlay:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local point, _, relPoint, x, y = frame:GetPoint(1)
        -- Snap to 4px grid for clean EllesmereUI-style alignment
        x = math.floor((x or 0) / 4 + 0.5) * 4
        y = math.floor((y or 0) / 4 + 0.5) * 4
        frame:ClearAllPoints()
        frame:SetPoint(point or "TOP", UIParent, relPoint or "TOP", x, y)
        local store = FRT.DB and FRT.DB.global and FRT.DB.global[info.dbKey]
        if store then
            store.point = point or "TOP"
            store.relPoint = relPoint or "TOP"
            store.x = x
            store.y = y
        end
    end)
    overlay:SetScript("OnClick", function()
        if info.targetPage and FRT.MainFrame then
            UnlockMode:SetActive(false)
            FRT.MainFrame:ShowPage(info.targetPage, info.targetTab)
        end
    end)

    self.frames[#self.frames + 1] = {
        frame = frame,
        info = info,
        overlay = overlay,
    }
    self:RestoreFramePosition(frame, info.dbKey)
end

function UnlockMode:RestoreFramePosition(frame, dbKey)
    local store = FRT.DB and FRT.DB.global and FRT.DB.global[dbKey]
    if not store then return end
    frame:ClearAllPoints()
    frame:SetPoint(store.point or "TOP", UIParent, store.relPoint or "TOP", store.x or 0, store.y or -80)
    if store.scale then frame:SetScale(store.scale) end
end

function UnlockMode:RestorePositions()
    for i = 1, #self.frames do
        local entry = self.frames[i]
        self:RestoreFramePosition(entry.frame, entry.info.dbKey)
    end
end

function UnlockMode:CreateTopBanner()
    local b = CreateFrame("Frame", "FRT_UnlockBanner", UIParent)
    b:SetSize(360, 44)
    b:SetPoint("TOP", UIParent, "TOP", 0, -18)
    b:SetFrameStrata("FULLSCREEN_DIALOG")
    Theme:SetBackdrop(b, Theme.COLORS.BG_MAIN, { Theme:GetAccent() }, 1)
    b:Hide()

    local lbl = W.CreateLabel(b, FRT.L.UNLOCK_BANNER, 12, Theme.COLORS.TEXT)
    lbl:SetPoint("LEFT", 16, 0)

    local doneBtn = W.CreateButton(b, FRT.L.UNLOCK_DONE, 84, 26, function()
        self:SetActive(false)
    end, "accent")
    doneBtn:SetPoint("RIGHT", -10, 0)

    Theme:RegisterCallback(function()
        Theme:SetBorderColor(b, Theme:GetAccent())
    end)
    self.banner = b
end

function UnlockMode:CreateQuickBar()
    local bar = CreateFrame("Frame", "FRT_QuickBar", UIParent)
    bar:SetSize(320, 34)
    bar:SetFrameStrata("MEDIUM")
    Theme:SetBackdrop(bar, { Theme:GetPanelColor(0.92) }, Theme.COLORS.BORDER_LIGHT, 1)
    Theme:RegisterCallback(function()
        Theme:SetBGColor(bar, Theme:GetPanelColor(0.92))
    end)

    local title = W.CreateLabel(bar, FRT.L.QUICKBAR_TITLE, 11, Theme.COLORS.TEXT)
    title:SetPoint("LEFT", 10, 0)
    title:SetPoint("RIGHT", -176, 0)
    title:SetJustifyH("LEFT")
    bar.title = title

    local scanBtn = W.CreateButton(bar, FRT.L.SCAN_SPEC, 52, 22, function()
        if FRT.TalentScanner then
            local n = FRT.TalentScanner:ScanRaid(true)
            Compat.Print(FRT.Locale:Format("MSG_SCAN_STARTED", tostring(n)))
        end
    end, "default")
    scanBtn:SetPoint("RIGHT", -118, 0)

    local applyBtn = W.CreateButton(bar, FRT.L.QUICKBAR_APPLY, 48, 22, function()
        if FRT.RosterUI and FRT.RosterUI.ApplyActiveTemplate then
            FRT.RosterUI:ApplyActiveTemplate()
        end
    end, "accent")
    applyBtn:SetPoint("RIGHT", -64, 0)

    local openBtn = W.CreateButton(bar, FRT.L.QUICKBAR_PANEL, 48, 22, function()
        if FRT.MainFrame then FRT.MainFrame:ShowPage("roster", "current") end
    end, "default")
    openBtn:SetPoint("RIGHT", -10, 0)

    self.quickBar = bar
    self:RegisterMovable(bar, {
        label = FRT.L.QUICKBAR_TITLE,
        dbKey = "quickBar",
        targetPage = "roster",
        targetTab = "current",
    })

    self:ApplyQuickBarVisibility()
end

function UnlockMode:ApplyQuickBarVisibility()
    if not self.quickBar then return end
    local enabled = FRT.DB and FRT.DB.global and FRT.DB.global.quickBar and FRT.DB.global.quickBar.enabled
    self.quickBar:SetShown((enabled or self.active) and true or false)
end

function UnlockMode:UpdateQuickBarTitle(tplName)
    if self.quickBar and self.quickBar.title then
        self.quickBar.title:SetText(tplName or FRT.L.QUICKBAR_TITLE)
    end
end

function UnlockMode:SetActive(active)
    if active and Compat.InCombat() then
        Compat.Print(FRT.L.MSG_UNLOCK_COMBAT)
        return
    end
    self.active = active and true or false
    if self.banner then self.banner:SetShown(self.active) end
    if self.active and FRT.MainFrame and FRT.MainFrame.frame then
        self._reopenMain = FRT.MainFrame.frame:IsShown()
        FRT.MainFrame.frame:Hide()
    elseif not self.active and self._reopenMain and FRT.MainFrame and FRT.MainFrame.frame then
        self._reopenMain = false
        FRT.MainFrame.frame:Show()
    end

    for i = 1, #self.frames do
        local entry = self.frames[i]
        entry.overlay:SetShown(self.active)
    end
    self:ApplyQuickBarVisibility()
    FRT:FireCallback("FRT_UNLOCK_CHANGED", self.active)
end

function UnlockMode:Toggle()
    self:SetActive(not self.active)
end
