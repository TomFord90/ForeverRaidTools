local _, FRT = ...

local Theme = {}
FRT.Theme = Theme

local Compat = FRT.Compat

-- Exact EllesmereUI warm charcoal palette (defaults when EllesmereUI is unavailable or sync off)
Theme.COLORS = {
    BG_MAIN      = { 0.069, 0.058, 0.047, 0.96 }, -- #120F0C warm dark panel
    BG_SIDEBAR   = { 0.052, 0.044, 0.036, 0.98 }, -- deeper sidebar strip
    BG_HEADER    = { 0.060, 0.051, 0.042, 0.98 },
    BG_CARD      = { 0.095, 0.085, 0.078, 0.92 }, -- card surface
    BG_CARD_ALT  = { 0.115, 0.104, 0.095, 0.92 },
    BG_SLOT      = { 0.062, 0.055, 0.048, 0.95 },
    BG_HOVER     = { 1.000, 1.000, 1.000, 0.07 },
    BG_ROW_ODD   = { 0.000, 0.000, 0.000, 0.12 },
    BG_ROW_EVEN  = { 0.000, 0.000, 0.000, 0.24 },

    BORDER       = { 1.000, 1.000, 1.000, 0.07 },
    BORDER_LIGHT = { 1.000, 1.000, 1.000, 0.14 },
    BORDER_FOCUS = { 1.000, 1.000, 1.000, 0.28 },

    TEXT         = { 0.920, 0.930, 0.950, 1.00 }, -- primary crisp white
    TEXT_DIM     = { 1.000, 1.000, 1.000, 0.54 }, -- secondary description
    TEXT_MUTED   = { 1.000, 1.000, 1.000, 0.36 }, -- section headers

    OK           = { 0.240, 0.850, 0.520, 1.00 },
    WARN         = { 0.960, 0.720, 0.240, 1.00 },
    DANGER       = { 0.940, 0.360, 0.360, 1.00 },
    INFO         = { 0.380, 0.680, 0.980, 1.00 },
}

Theme.PRESETS = {
    { id = "ellesmere_teal",    nameZH = "Ellesmere 青绿", nameEN = "Ellesmere Teal",  r = 12/255,  g = 210/255, b = 157/255 },
    { id = "ellesmere_forever", nameZH = "无限暖铜",       nameEN = "Forever Bronze",  r = 220/255, g = 167/255, b = 127/255 },
    { id = "midnight",          nameZH = "暗夜紫",         nameEN = "Midnight Purple", r = 120/255, g = 65/255,  b = 200/255 },
    { id = "dark",              nameZH = "极简深灰",       nameEN = "Minimal Slate",   r = 225/255, g = 228/255, b = 235/255 },
    { id = "class",             nameZH = "当前职业色",     nameEN = "Class Color",     r = nil,     g = nil,     b = nil     },
    { id = "horde",             nameZH = "部落橙红",       nameEN = "Horde Crimson",   r = 255/255, g = 90/255,  b = 31/255  },
    { id = "alliance",          nameZH = "联盟冰蓝",       nameEN = "Alliance Blue",   r = 63/255,  g = 167/255, b = 255/255 },
}

function Theme.RefreshLocale()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    for i = 1, #Theme.PRESETS do
        local p = Theme.PRESETS[i]
        p.name = isZH and p.nameZH or p.nameEN
    end
end
Theme.RefreshLocale()

Theme.accent = { r = 12/255, g = 210/255, b = 157/255 }
Theme.panelColor = { 0.069, 0.058, 0.047, 0.96 }
Theme.euiAccent = nil
Theme.euiPanelColor = nil
Theme.euiActiveThemeName = nil
Theme.callbacks = {}

local function ResolveFontPath()
    if _G.STANDARD_TEXT_FONT then
        return _G.STANDARD_TEXT_FONT
    end
    return "Fonts\\ARHei.ttf"
end

function Theme:Init()
    self.fontPath = ResolveFontPath()
    self:TrySyncEllesmereUI(true)
    self:RefreshAccent()
end

function Theme:IsEllesmereUIAvailable()
    return (_G.EllesmereUI ~= nil) and true or false
end

function Theme:ReadEllesmereUICore()
    local E = _G.EllesmereUI
    local db = _G.EllesmereUIDB
    if not E then return false end

    local changed = false
    if db and type(db.activeTheme) == "string" and db.activeTheme ~= self.euiActiveThemeName then
        self.euiActiveThemeName = db.activeTheme
        changed = true
    elseif not self.euiActiveThemeName and type(E.DEFAULT_THEME) == "string" then
        self.euiActiveThemeName = E.DEFAULT_THEME
    end

    -- Read live accent directly from EllesmereUI core global if available
    local c = E.ELLESMERE_GREEN
    if type(c) == "table" and tonumber(c.r) and tonumber(c.g) and tonumber(c.b) then
        if not self.euiAccent
            or math.abs(self.euiAccent.r - c.r) > 0.002
            or math.abs(self.euiAccent.g - c.g) > 0.002
            or math.abs(self.euiAccent.b - c.b) > 0.002 then
            self.euiAccent = { r = c.r, g = c.g, b = c.b }
            changed = true
        end
    elseif db and db.activeTheme == "Custom Color" and type(db.accentColor) == "table" then
        local ac = db.accentColor
        if tonumber(ac.r) and tonumber(ac.g) and tonumber(ac.b) then
            self.euiAccent = { r = ac.r, g = ac.g, b = ac.b }
            changed = true
        end
    end

    return changed
end

function Theme:SyncFromFacade(S)
    if not S then return false end
    local changed = false
    if type(S.GetAccentColor) == "function" then
        local ok, r, g, b = pcall(S.GetAccentColor)
        if ok and tonumber(r) and tonumber(g) and tonumber(b) then
            if not self.euiAccent
                or math.abs(self.euiAccent.r - r) > 0.002
                or math.abs(self.euiAccent.g - g) > 0.002
                or math.abs(self.euiAccent.b - b) > 0.002 then
                self.euiAccent = { r = r, g = g, b = b }
                changed = true
            end
        end
    end
    if type(S.GetPanelColor) == "function" then
        local ok, r, g, b, a = pcall(S.GetPanelColor)
        if ok and tonumber(r) and tonumber(g) and tonumber(b) then
            local na = tonumber(a) or 0.96
            if not self.euiPanelColor
                or math.abs(self.euiPanelColor[1] - r) > 0.002
                or math.abs(self.euiPanelColor[2] - g) > 0.002
                or math.abs(self.euiPanelColor[3] - b) > 0.002 then
                self.euiPanelColor = { r, g, b, math.max(0.88, na) }
                changed = true
            end
        end
    end
    return changed
end

function Theme:TrySyncEllesmereUI(silent)
    local E = _G.EllesmereUI
    if not E then
        self.euiActiveThemeName = nil
        self:RefreshAccent()
        return false
    end

    local changed = self:ReadEllesmereUICore()

    -- Hook EllesmereUI Blizzard Skins+ public facade (GetAccentColor / GetPanelColor / OnLooksChanged)
    if type(E.RegisterSkin) == "function" and not self._euiHooked then
        self._euiHooked = true
        pcall(E.RegisterSkin, "ForeverRaidTools", function(S)
            self._euiFacade = S
            if self:SyncFromFacade(S) then
                self:RefreshAccent()
                self:NotifyChanged()
            end
            if type(S.OnLooksChanged) == "function" then
                pcall(S.OnLooksChanged, function()
                    self:ReadEllesmereUICore()
                    self:SyncFromFacade(S)
                    self:RefreshAccent()
                    self:NotifyChanged()
                end)
            end
        end)
    elseif self._euiFacade then
        if self:SyncFromFacade(self._euiFacade) then
            changed = true
        end
    end

    -- Optional direct RegAccent listener if exposed by EllesmereUI core
    if type(E.RegAccent) == "function" and not self._euiAccentRegged then
        self._euiAccentRegged = true
        pcall(E.RegAccent, {
            type = "callback",
            fn = function()
                if self:ReadEllesmereUICore() then
                    self:RefreshAccent()
                    self:NotifyChanged()
                end
            end,
        })
    end

    self:RefreshAccent()
    if changed and not silent then
        self:NotifyChanged()
    end
    return true
end

function Theme:GetSyncStatusText()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.theme
    if not self:IsEllesmereUIAvailable() then
        return isZH and "未检测到 EllesmereUI，已自动启用下方内置主题" or "EllesmereUI not detected; using built-in preset below"
    end
    local themeName = self.euiActiveThemeName or (isZH and "默认主题" or "Default")
    if cfg and cfg.syncEllesmereUI ~= false then
        return (isZH and "已检测到 EllesmereUI · 正在同步主题：" or "EllesmereUI detected - Syncing theme: ") .. themeName
    end
    return isZH
        and ("已检测到 EllesmereUI（" .. themeName .. "），当前使用自定义内置主题")
        or ("EllesmereUI detected (" .. themeName .. "); using custom built-in preset")
end

function Theme:RefreshAccent()
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.theme
    local useEUI = (not cfg or cfg.syncEllesmereUI ~= false) and self:IsEllesmereUIAvailable()

    if useEUI and self.euiAccent then
        self.accent.r = self.euiAccent.r
        self.accent.g = self.euiAccent.g
        self.accent.b = self.euiAccent.b
        if self.euiPanelColor then
            self.panelColor[1] = self.euiPanelColor[1]
            self.panelColor[2] = self.euiPanelColor[2]
            self.panelColor[3] = self.euiPanelColor[3]
            self.panelColor[4] = self.euiPanelColor[4]
        else
            self.panelColor[1] = self.COLORS.BG_MAIN[1]
            self.panelColor[2] = self.COLORS.BG_MAIN[2]
            self.panelColor[3] = self.COLORS.BG_MAIN[3]
            self.panelColor[4] = self.COLORS.BG_MAIN[4]
        end
        return
    end

    -- Fallback to built-in preset
    self.panelColor[1] = self.COLORS.BG_MAIN[1]
    self.panelColor[2] = self.COLORS.BG_MAIN[2]
    self.panelColor[3] = self.COLORS.BG_MAIN[3]
    self.panelColor[4] = self.COLORS.BG_MAIN[4]

    local presetId = (cfg and cfg.preset) or "ellesmere_teal"
    if presetId == "class" then
        local _, token = UnitClass("player")
        local r, g, b = Compat.GetClassColor(token)
        self.accent.r, self.accent.g, self.accent.b = r, g, b
        return
    end

    for i = 1, #self.PRESETS do
        local p = self.PRESETS[i]
        if p.id == presetId and p.r then
            self.accent.r, self.accent.g, self.accent.b = p.r, p.g, p.b
            return
        end
    end

    self.accent.r, self.accent.g, self.accent.b = 12/255, 210/255, 157/255
end

function Theme:GetAccent(alpha)
    return self.accent.r, self.accent.g, self.accent.b, alpha or 1
end

function Theme:GetPanelColor(alpha)
    return self.panelColor[1], self.panelColor[2], self.panelColor[3], alpha or self.panelColor[4] or 0.96
end

function Theme:GetSidebarColor(alpha)
    return math.max(0, self.panelColor[1] * 0.76), math.max(0, self.panelColor[2] * 0.76), math.max(0, self.panelColor[3] * 0.76), alpha or 0.98
end

function Theme:GetHeaderColor(alpha)
    return math.max(0, self.panelColor[1] * 0.88), math.max(0, self.panelColor[2] * 0.88), math.max(0, self.panelColor[3] * 0.88), alpha or 0.98
end

function Theme:GetAccentHex()
    local r = math.floor(self.accent.r * 255 + 0.5)
    local g = math.floor(self.accent.g * 255 + 0.5)
    local b = math.floor(self.accent.b * 255 + 0.5)
    return string.format("ff%02x%02x%02x", r, g, b)
end

function Theme:RegisterCallback(fn)
    if type(fn) ~= "function" then return end
    self.callbacks[#self.callbacks + 1] = fn
end

function Theme:NotifyChanged()
    self:RefreshAccent()
    for i = 1, #self.callbacks do
        pcall(self.callbacks[i], self)
    end
end

function Theme:SetFont(fs, size, flags)
    if not fs then return fs end
    local path = self.fontPath or ResolveFontPath()
    fs:SetFont(path, size or 12, flags or "")
    fs:SetShadowOffset(0, -1)
    fs:SetShadowColor(0, 0, 0, 0.5)
    return fs
end

function Theme:SetBackdrop(frame, bgColor, borderColor, thickness)
    if not frame then return frame end
    bgColor = bgColor or self.COLORS.BG_CARD
    borderColor = borderColor or self.COLORS.BORDER
    thickness = thickness or 1

    if not frame._frtBg then
        local bg = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        bg:SetAllPoints()
        frame._frtBg = bg
    end
    frame._frtBg:SetColorTexture(bgColor[1], bgColor[2], bgColor[3], bgColor[4] or 1)

    if not frame._frtBorder then
        local b = {}
        b.top = frame:CreateTexture(nil, "BORDER", nil, 6)
        b.bottom = frame:CreateTexture(nil, "BORDER", nil, 6)
        b.left = frame:CreateTexture(nil, "BORDER", nil, 6)
        b.right = frame:CreateTexture(nil, "BORDER", nil, 6)

        b.top:SetPoint("TOPLEFT", 0, 0)
        b.top:SetPoint("TOPRIGHT", 0, 0)
        b.bottom:SetPoint("BOTTOMLEFT", 0, 0)
        b.bottom:SetPoint("BOTTOMRIGHT", 0, 0)
        b.left:SetPoint("TOPLEFT", 0, -thickness)
        b.left:SetPoint("BOTTOMLEFT", 0, thickness)
        b.right:SetPoint("TOPRIGHT", 0, -thickness)
        b.right:SetPoint("BOTTOMRIGHT", 0, thickness)
        frame._frtBorder = b
    end

    frame._frtBorder.top:SetHeight(thickness)
    frame._frtBorder.bottom:SetHeight(thickness)
    frame._frtBorder.left:SetWidth(thickness)
    frame._frtBorder.right:SetWidth(thickness)

    self:SetBorderColor(frame, borderColor[1], borderColor[2], borderColor[3], borderColor[4] or 1)
    return frame
end

function Theme:SetBorderColor(frame, r, g, b, a)
    if not frame or not frame._frtBorder then return end
    local bd = frame._frtBorder
    bd.top:SetColorTexture(r, g, b, a or 1)
    bd.bottom:SetColorTexture(r, g, b, a or 1)
    bd.left:SetColorTexture(r, g, b, a or 1)
    bd.right:SetColorTexture(r, g, b, a or 1)
end

function Theme:SetBGColor(frame, r, g, b, a)
    if not frame or not frame._frtBg then return end
    frame._frtBg:SetColorTexture(r, g, b, a or 1)
end
