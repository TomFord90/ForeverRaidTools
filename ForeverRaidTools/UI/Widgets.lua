local _, FRT = ...

local W = {}
FRT.Widgets = W

local Theme = FRT.Theme
local Compat = FRT.Compat

function W.CreateLabel(parent, text, size, color, justifyH)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    Theme:SetFont(fs, size or 12)
    color = color or Theme.COLORS.TEXT
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
    if justifyH then fs:SetJustifyH(justifyH) end
    fs:SetText(text or "")
    return fs
end

function W.CreateCard(parent, width, height, bgColor, borderColor)
    local f = CreateFrame("Frame", nil, parent)
    if width then f:SetWidth(width) end
    if height then f:SetHeight(height) end
    Theme:SetBackdrop(f, bgColor or Theme.COLORS.BG_CARD, borderColor or Theme.COLORS.BORDER, 1)
    return f
end

function W.CreateSectionHeader(parent, text)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(24)
    local label = W.CreateLabel(f, text, 11, Theme.COLORS.TEXT_MUTED)
    label:SetPoint("LEFT", 2, 0)
    local line = f:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("LEFT", label, "RIGHT", 10, 0)
    line:SetPoint("RIGHT", 0, 0)
    line:SetColorTexture(1, 1, 1, 0.06)
    f.label = label
    f.line = line
    return f
end

-- Flat EllesmereUI Button
-- style: "default" | "accent" | "danger" | "ghost"
function W.CreateButton(parent, text, width, height, onClick, style)
    style = style or "default"
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 92, height or 26)
    b.style = style

    local label = W.CreateLabel(b, text, 11, Theme.COLORS.TEXT, "CENTER")
    label:SetPoint("CENTER", 0, 0)
    b.label = label

    local function ApplyVisual(hovered)
        if not b:IsEnabled() then
            Theme:SetBackdrop(b, { 0.08, 0.075, 0.07, 0.45 }, { 1, 1, 1, 0.04 }, 1)
            label:SetTextColor(1, 1, 1, 0.25)
            return
        end
        if b.style == "accent" then
            local ar, ag, ab = Theme:GetAccent()
            Theme:SetBackdrop(b, { ar, ag, ab, hovered and 0.28 or 0.18 }, { ar, ag, ab, hovered and 0.90 or 0.65 }, 1)
            label:SetTextColor(1, 1, 1, 1)
        elseif b.style == "danger" then
            Theme:SetBackdrop(b, { 0.85, 0.24, 0.24, hovered and 0.30 or 0.16 }, { 0.92, 0.34, 0.34, hovered and 0.85 or 0.50 }, 1)
            label:SetTextColor(1, 0.86, 0.86, 1)
        elseif b.style == "ghost" then
            Theme:SetBackdrop(b, { 1, 1, 1, hovered and 0.08 or 0.00 }, { 1, 1, 1, hovered and 0.12 or 0.00 }, 1)
            label:SetTextColor(1, 1, 1, hovered and 0.95 or 0.65)
        else
            Theme:SetBackdrop(b, { 0.14, 0.125, 0.112, hovered and 0.95 or 0.78 }, { 1, 1, 1, hovered and 0.24 or 0.11 }, 1)
            label:SetTextColor(1, 1, 1, hovered and 1.00 or 0.82)
        end
    end

    ApplyVisual(false)
    b.RefreshTheme = function() ApplyVisual(b:IsMouseOver()) end
    Theme:RegisterCallback(b.RefreshTheme)

    b:SetScript("OnEnter", function(self)
        ApplyVisual(true)
        if self.tooltipText then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.tooltipText, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        ApplyVisual(false)
        if self.tooltipText then GameTooltip:Hide() end
    end)
    b:SetScript("OnDisable", function() ApplyVisual(false) end)
    b:SetScript("OnEnable", function() ApplyVisual(false) end)
    if onClick then
        b:SetScript("OnClick", onClick)
    end
    b.SetText = function(self, t) self.label:SetText(t or "") end
    b.GetText = function(self) return self.label:GetText() end
    b.SetStyle = function(self, s)
        self.style = s
        ApplyVisual(self:IsMouseOver())
    end
    return b
end

-- EllesmereUI pill toggle switch
function W.CreateToggle(parent, initial, onChange)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(40, 20)
    b.checked = initial and true or false

    local track = b:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    b.track = track

    local border = CreateFrame("Frame", nil, b)
    border:SetAllPoints()
    Theme:SetBackdrop(border, { 0, 0, 0, 0 }, { 1, 1, 1, 0.12 }, 1)
    b.border = border

    local knob = b:CreateTexture(nil, "OVERLAY")
    knob:SetSize(14, 14)
    b.knob = knob

    local function UpdateVisual()
        knob:ClearAllPoints()
        if b.checked then
            local ar, ag, ab = Theme:GetAccent()
            track:SetColorTexture(ar, ag, ab, 0.72)
            Theme:SetBorderColor(border, ar, ag, ab, 0.90)
            knob:SetColorTexture(1, 1, 1, 0.98)
            knob:SetPoint("RIGHT", -3, 0)
        else
            track:SetColorTexture(0.24, 0.22, 0.20, 0.80)
            Theme:SetBorderColor(border, 1, 1, 1, 0.12)
            knob:SetColorTexture(1, 1, 1, 0.55)
            knob:SetPoint("LEFT", 3, 0)
        end
    end

    UpdateVisual()
    Theme:RegisterCallback(UpdateVisual)

    b.SetChecked = function(self, val, silent)
        self.checked = val and true or false
        UpdateVisual()
        if not silent and onChange then onChange(self.checked) end
    end
    b.GetChecked = function(self) return self.checked end

    b:SetScript("OnClick", function(self)
        self:SetChecked(not self.checked)
    end)
    return b
end

-- Flat EditBox
function W.CreateEditBox(parent, width, height, placeholder)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width or 180, height or 26)
    Theme:SetBackdrop(holder, { 0.04, 0.034, 0.028, 0.95 }, { 1, 1, 1, 0.11 }, 1)

    local eb = CreateFrame("EditBox", nil, holder)
    eb:SetPoint("LEFT", 8, 0)
    eb:SetPoint("RIGHT", -8, 0)
    eb:SetHeight(height or 26)
    eb:SetAutoFocus(false)
    Theme:SetFont(eb, 11)
    eb:SetTextColor(0.94, 0.95, 0.97, 1)

    local ph = W.CreateLabel(eb, placeholder or "", 11, Theme.COLORS.TEXT_MUTED)
    ph:SetPoint("LEFT", 0, 0)
    eb.placeholder = ph

    local function UpdatePH()
        ph:SetShown((eb:GetText() or "") == "" and not eb:HasFocus())
    end

    eb:SetScript("OnEditFocusGained", function()
        local ar, ag, ab = Theme:GetAccent()
        Theme:SetBorderColor(holder, ar, ag, ab, 0.75)
        UpdatePH()
    end)
    eb:SetScript("OnEditFocusLost", function()
        Theme:SetBorderColor(holder, 1, 1, 1, 0.11)
        UpdatePH()
    end)
    eb:SetScript("OnTextChanged", function()
        UpdatePH()
        if holder.onTextChanged then holder.onTextChanged(eb:GetText() or "") end
    end)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        if holder.onEnterPressed then holder.onEnterPressed(self:GetText() or "") end
    end)

    holder.editBox = eb
    holder.SetText = function(self, t) eb:SetText(t or ""); UpdatePH() end
    holder.GetText = function(self) return eb:GetText() or "" end
    holder.ClearFocus = function() eb:ClearFocus() end
    holder.SetFocus = function() eb:SetFocus() end
    UpdatePH()
    return holder
end

-- Flat Slider (value + numeric readout)
function W.CreateSlider(parent, width, minVal, maxVal, step, initial, onChange)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(width or 170, 22)

    local sl = CreateFrame("Slider", nil, f)
    sl:SetPoint("LEFT", 0, 0)
    sl:SetPoint("RIGHT", -38, 0)
    sl:SetHeight(6)
    sl:SetOrientation("HORIZONTAL")
    sl:SetMinMaxValues(minVal, maxVal)
    sl:SetValueStep(step or 1)
    if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end

    local bg = sl:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1, 1, 1, 0.14)

    local fill = sl:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("LEFT", 0, 0)
    fill:SetHeight(6)
    local ar, ag, ab = Theme:GetAccent()
    fill:SetColorTexture(ar, ag, ab, 0.80)

    local thumb = sl:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(12, 12)
    thumb:SetColorTexture(1, 1, 1, 0.95)
    sl:SetThumbTexture(thumb)

    local valText = W.CreateLabel(f, tostring(initial or minVal), 11, Theme.COLORS.TEXT, "RIGHT")
    valText:SetPoint("RIGHT", 0, 0)
    valText:SetWidth(32)

    local function UpdateFill(v)
        local ratio = (maxVal > minVal) and ((v - minVal) / (maxVal - minVal)) or 0
        local tw = sl:GetWidth()
        if tw <= 0 then tw = (width or 170) - 38 end
        fill:SetWidth(math.max(2, tw * math.max(0, math.min(1, ratio))))
        if (step or 1) < 1 then
            valText:SetText(string.format("%.2f", v))
        else
            valText:SetText(tostring(math.floor(v + 0.5)))
        end
    end

    Theme:RegisterCallback(function()
        local r, g, b = Theme:GetAccent()
        fill:SetColorTexture(r, g, b, 0.80)
    end)

    sl:SetScript("OnValueChanged", function(_, val)
        local s = step or 1
        val = math.floor(val / s + 0.5) * s
        UpdateFill(val)
        if onChange then onChange(val) end
    end)
    sl:SetValue(initial or minVal)
    C_Timer.After(0, function() UpdateFill(sl:GetValue()) end)

    f.slider = sl
    f.SetValue = function(_, v) sl:SetValue(v); UpdateFill(v) end
    f.GetValue = function() return sl:GetValue() end
    return f
end

-- Shared floating dropdown menu (scrollable when tall)
local sharedMenu
local function GetSharedMenu()
    if sharedMenu then return sharedMenu end
    local m = CreateFrame("Frame", "FRT_SharedDropdownMenu", UIParent)
    m:SetFrameStrata("TOOLTIP")
    m:SetFrameLevel(200)
    Theme:SetBackdrop(m, { 0.06, 0.052, 0.045, 0.99 }, { 1, 1, 1, 0.16 }, 1)
    m:Hide()
    m:EnableMouse(true)
    m.rows = {}

    local sf = W.CreateScrollFrame(m)
    sf:SetPoint("TOPLEFT", 2, -2)
    sf:SetPoint("BOTTOMRIGHT", -2, 2)
    m.sf = sf

    local closer = CreateFrame("Frame", nil, m)
    closer:SetFrameStrata("TOOLTIP")
    closer:SetFrameLevel(190)
    closer:SetAllPoints(UIParent)
    closer:EnableMouse(true)
    closer:SetScript("OnMouseDown", function() m:Hide() end)
    closer:Hide()

    m:SetScript("OnShow", function() closer:Show() end)
    m:SetScript("OnHide", function()
        closer:Hide()
        m.anchor = nil
    end)

    sharedMenu = m
    return m
end

function W.ShowMenu(anchor, items, minWidth)
    local m = GetSharedMenu()
    if m:IsShown() and m.anchor == anchor then
        m:Hide()
        return
    end
    m.anchor = anchor
    for i = 1, #m.rows do m.rows[i]:Hide() end

    local rowH = 24
    local totalH = #items * rowH + 4
    local maxH = 340
    local menuH = math.min(maxH, math.max(32, totalH + 4))
    local rightPad = (totalH > maxH) and -12 or -4

    local maxTextW = 0
    local y = -2
    for i = 1, #items do
        local item = items[i]
        local row = m.rows[i]
        if not row then
            row = CreateFrame("Button", nil, m.sf.content)
            row:SetHeight(rowH)
            local hl = row:CreateTexture(nil, "BACKGROUND")
            hl:SetAllPoints()
            hl:SetColorTexture(1, 1, 1, 0.09)
            hl:Hide()
            row.hl = hl
            local lbl = W.CreateLabel(row, "", 11, Theme.COLORS.TEXT)
            lbl:SetPoint("LEFT", 10, 0)
            lbl:SetPoint("RIGHT", -10, 0)
            lbl:SetJustifyH("LEFT")
            if lbl.SetWordWrap then lbl:SetWordWrap(false) end
            row.lbl = lbl
            row:SetScript("OnEnter", function(self) self.hl:Show() end)
            row:SetScript("OnLeave", function(self) self.hl:Hide() end)
            m.rows[i] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 2, y)
        row:SetPoint("TOPRIGHT", rightPad, y)
        row.lbl:SetText(item.text or "")
        local sw = row.lbl.GetStringWidth and (row.lbl:GetStringWidth() or 0) or 0
        if sw > maxTextW then maxTextW = sw end

        if item.isHeader then
            row.lbl:SetTextColor(1, 1, 1, 0.42)
            row:Disable()
            row.hl:Hide()
            row:SetScript("OnClick", nil)
        elseif item.disabled then
            row.lbl:SetTextColor(0.42, 0.42, 0.42, 1)
            row:Disable()
            row.hl:Hide()
            row:SetScript("OnClick", nil)
        else
            if item.selected then
                local ar, ag, ab = Theme:GetAccent()
                row.lbl:SetTextColor(ar, ag, ab, 1)
            else
                row.lbl:SetTextColor(0.92, 0.93, 0.95, 1)
            end
            row:Enable()
            row:SetScript("OnClick", function()
                if not item.keepOpen then m:Hide() end
                if item.onClick then item.onClick(item.value, item, row) end
            end)
        end
        row:Show()
        y = y - rowH
    end

    local pad = (totalH > maxH) and 38 or 28
    local width = math.min(360, math.max(minWidth or 140, anchor:GetWidth() or 140, math.ceil(maxTextW) + pad))

    m:SetSize(width, menuH)
    m.sf.content:SetWidth(width - 8)
    m.sf.content:SetHeight(totalH)
    m.sf:SetVerticalScroll(0)
    m.sf:UpdateThumb()
    m:ClearAllPoints()

    local anchorLeft = anchor.GetLeft and anchor:GetLeft() or nil
    local rightBound = UIParent.GetRight and UIParent:GetRight() or nil
    if FRT.MainFrame and FRT.MainFrame.frame and FRT.MainFrame.frame.IsShown and FRT.MainFrame.frame:IsShown() then
        local mfRight = FRT.MainFrame.frame.GetRight and FRT.MainFrame.frame:GetRight() or nil
        if mfRight and (not rightBound or mfRight < rightBound) then
            rightBound = mfRight
        end
    end
    if anchorLeft and rightBound and (anchorLeft + width > rightBound - 8) then
        m:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -2)
    else
        m:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    end
    m:Show()
end

function W.CreateDropdown(parent, width, height, getItems, onSelect, placeholder)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 190, height or 26)
    Theme:SetBackdrop(b, { 0.045, 0.040, 0.035, 0.95 }, { 1, 1, 1, 0.12 }, 1)

    local lbl = W.CreateLabel(b, placeholder or "请选择...", 11, Theme.COLORS.TEXT)
    lbl:SetPoint("LEFT", 10, 0)
    lbl:SetPoint("RIGHT", -22, 0)
    lbl:SetJustifyH("LEFT")
    b.lbl = lbl

    local arrow = W.CreateLabel(b, "v", 10, Theme.COLORS.TEXT_DIM)
    arrow:SetPoint("RIGHT", -8, 0)

    b:SetScript("OnEnter", function()
        Theme:SetBorderColor(b, 1, 1, 1, 0.25)
    end)
    b:SetScript("OnLeave", function()
        Theme:SetBorderColor(b, 1, 1, 1, 0.12)
    end)
    b:SetScript("OnClick", function(self)
        local raw = (type(getItems) == "function") and getItems() or {}
        local menuItems = {}
        for i = 1, #raw do
            local r = raw[i]
            menuItems[#menuItems + 1] = {
                text = r.text,
                value = r.value,
                isHeader = r.isHeader,
                disabled = r.disabled,
                selected = r.selected,
                onClick = function(val, it)
                    if onSelect then onSelect(val, r) end
                end,
            }
        end
        W.ShowMenu(self, menuItems, math.max(140, self:GetWidth() or 140))
    end)

    b.SetText = function(self, text) self.lbl:SetText(text or "") end
    return b
end

function W.CreateMultiDropdown(parent, width, height, getItems, onToggle, getSummaryText, placeholder)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 190, height or 26)
    Theme:SetBackdrop(b, { 0.045, 0.040, 0.035, 0.95 }, { 1, 1, 1, 0.12 }, 1)

    local lbl = W.CreateLabel(b, placeholder or "请选择...", 11, Theme.COLORS.TEXT)
    lbl:SetPoint("LEFT", 10, 0)
    lbl:SetPoint("RIGHT", -22, 0)
    lbl:SetJustifyH("LEFT")
    b.lbl = lbl

    local arrow = W.CreateLabel(b, "v", 10, Theme.COLORS.TEXT_DIM)
    arrow:SetPoint("RIGHT", -8, 0)

    b:SetScript("OnEnter", function()
        Theme:SetBorderColor(b, 1, 1, 1, 0.25)
    end)
    b:SetScript("OnLeave", function()
        Theme:SetBorderColor(b, 1, 1, 1, 0.12)
    end)
    b:SetScript("OnClick", function(self)
        local raw = (type(getItems) == "function") and getItems() or {}
        local menuItems = {}
        local function FormatCheckLabel(labelText, isChecked)
            if isChecked then
                return Compat.ICON_OK .. " " .. (labelText or "")
            end
            return "|cff666666[ ]|r " .. (labelText or "")
        end
        for i = 1, #raw do
            local r = raw[i]
            if r.isHeader then
                menuItems[#menuItems + 1] = {
                    text = r.text,
                    isHeader = true,
                }
            elseif r.isAction then
                menuItems[#menuItems + 1] = {
                    text = r.text,
                    value = r.value,
                    selected = r.selected == true,
                    keepOpen = false,
                    onClick = function(val)
                        if onToggle then onToggle(val, true) end
                    end,
                }
            else
                local state = { checked = r.checked == true, text = r.text or "" }
                menuItems[#menuItems + 1] = {
                    text = FormatCheckLabel(state.text, state.checked),
                    value = r.value,
                    selected = state.checked,
                    keepOpen = true,
                    onClick = function(val, _, row)
                        state.checked = not state.checked
                        if onToggle then onToggle(val, state.checked) end
                        if row and row.lbl then
                            row.lbl:SetText(FormatCheckLabel(state.text, state.checked))
                            if state.checked then
                                local ar, ag, ab = Theme:GetAccent()
                                row.lbl:SetTextColor(ar, ag, ab, 1)
                            else
                                row.lbl:SetTextColor(0.92, 0.93, 0.95, 1)
                            end
                        end
                        if type(getSummaryText) == "function" then
                            self:SetText(getSummaryText())
                        end
                    end,
                }
            end
        end
        W.ShowMenu(self, menuItems, self:GetWidth())
    end)

    b.SetText = function(self, text) self.lbl:SetText(text or "") end
    return b
end

-- EllesmereUI horizontal setting row (Title + subtitle on left, control on right)
function W.CreateSettingRow(parent, title, subtitle, control, rowIndex, height)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(height or 48)
    local bgCol = ((rowIndex or 1) % 2 == 1) and Theme.COLORS.BG_ROW_ODD or Theme.COLORS.BG_ROW_EVEN
    Theme:SetBackdrop(row, bgCol, { 1, 1, 1, 0.04 }, 1)

    local tLbl = W.CreateLabel(row, title or "", 12, Theme.COLORS.TEXT)
    tLbl:SetPoint("LEFT", 14, subtitle and 7 or 0)

    if subtitle and subtitle ~= "" then
        local sLbl = W.CreateLabel(row, subtitle, 10, Theme.COLORS.TEXT_DIM)
        sLbl:SetPoint("LEFT", 14, -9)
        sLbl:SetPoint("RIGHT", -220, -9)
        sLbl:SetJustifyH("LEFT")
        row.subtitleLabel = sLbl
    end

    if control then
        control:SetParent(row)
        control:ClearAllPoints()
        control:SetPoint("RIGHT", -14, 0)
        row.control = control
    end
    row.titleLabel = tLbl
    return row
end

-- Underline Sub-Tab bar
function W.CreateSubTabs(parent, tabs, onSelect)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(34)

    local line = bar:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", 0, 0)
    line:SetColorTexture(1, 1, 1, 0.08)

    bar.buttons = {}
    bar.activeKey = nil

    local function UpdateVisual()
        local ar, ag, ab = Theme:GetAccent()
        for i = 1, #bar.buttons do
            local b = bar.buttons[i]
            if b.key == bar.activeKey then
                b.lbl:SetTextColor(1, 1, 1, 1)
                b.underline:SetColorTexture(ar, ag, ab, 1)
                b.underline:Show()
            else
                b.lbl:SetTextColor(1, 1, 1, 0.50)
                b.underline:Hide()
            end
        end
    end

    Theme:RegisterCallback(UpdateVisual)

    local x = 4
    for i = 1, #tabs do
        local info = tabs[i]
        local b = CreateFrame("Button", nil, bar)
        b.key = info.key
        local lbl = W.CreateLabel(b, info.label, 12, Theme.COLORS.TEXT_DIM)
        lbl:SetPoint("CENTER", 0, 1)
        b.lbl = lbl
        local w = math.max(76, lbl:GetStringWidth() + 26)
        b:SetSize(w, 34)
        b:SetPoint("LEFT", x, 0)

        local ul = b:CreateTexture(nil, "OVERLAY")
        ul:SetHeight(2)
        ul:SetPoint("BOTTOMLEFT", 6, 0)
        ul:SetPoint("BOTTOMRIGHT", -6, 0)
        ul:Hide()
        b.underline = ul

        b:SetScript("OnEnter", function(self)
            if self.key ~= bar.activeKey then
                self.lbl:SetTextColor(1, 1, 1, 0.85)
            end
        end)
        b:SetScript("OnLeave", function(self)
            if self.key ~= bar.activeKey then
                self.lbl:SetTextColor(1, 1, 1, 0.50)
            end
        end)
        b:SetScript("OnClick", function(self)
            bar:SetActive(self.key)
            if onSelect then onSelect(self.key) end
        end)

        bar.buttons[#bar.buttons + 1] = b
        x = x + w + 6
    end

    bar.SetActive = function(self, key)
        self.activeKey = key
        UpdateVisual()
    end

    if tabs[1] then bar:SetActive(tabs[1].key) end
    return bar
end

-- Simple ScrollFrame with slim modern scrollbar
function W.CreateScrollFrame(parent)
    local sf = CreateFrame("ScrollFrame", nil, parent)
    sf:EnableMouseWheel(true)

    local child = CreateFrame("Frame", nil, sf)
    child:SetWidth(600)
    child:SetHeight(1)
    sf:SetScrollChild(child)

    local track = sf:CreateTexture(nil, "BACKGROUND")
    track:SetWidth(4)
    track:SetPoint("TOPRIGHT", 0, -2)
    track:SetPoint("BOTTOMRIGHT", 0, 2)
    track:SetColorTexture(1, 1, 1, 0.04)

    local thumb = sf:CreateTexture(nil, "OVERLAY")
    thumb:SetWidth(4)
    thumb:SetColorTexture(1, 1, 1, 0.22)
    thumb:Hide()

    local function UpdateThumb()
        local maxScroll = sf:GetVerticalScrollRange() or 0
        if maxScroll <= 1 then
            thumb:Hide()
            track:Hide()
            return
        end
        track:Show()
        thumb:Show()
        local viewH = sf:GetHeight()
        local contentH = child:GetHeight()
        local thumbH = math.max(24, viewH * (viewH / math.max(1, contentH)))
        local ratio = (sf:GetVerticalScroll() or 0) / maxScroll
        local offset = ratio * (viewH - thumbH - 4)
        thumb:SetHeight(thumbH)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPRIGHT", 0, -2 - offset)
    end

    sf:SetScript("OnSizeChanged", function(self, w)
        child:SetWidth(math.max(100, w - 10))
        UpdateThumb()
    end)
    sf:SetScript("OnScrollRangeChanged", UpdateThumb)
    sf:SetScript("OnVerticalScroll", UpdateThumb)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll() or 0
        local maxS = self:GetVerticalScrollRange() or 0
        local nxt = math.max(0, math.min(maxS, cur - delta * 36))
        self:SetVerticalScroll(nxt)
    end)

    sf.content = child
    sf.UpdateThumb = UpdateThumb
    return sf
end

-- Simple Modal dialog
function W.CreateModal(title, width, height)
    local backdrop = CreateFrame("Frame", nil, UIParent)
    backdrop:SetFrameStrata("FULLSCREEN_DIALOG")
    backdrop:SetAllPoints(UIParent)
    backdrop:EnableMouse(true)
    local dim = backdrop:CreateTexture(nil, "BACKGROUND")
    dim:SetAllPoints()
    dim:SetColorTexture(0, 0, 0, 0.55)
    backdrop:Hide()

    local box = CreateFrame("Frame", nil, backdrop)
    box:SetSize(width or 420, height or 220)
    box:SetPoint("CENTER")
    Theme:SetBackdrop(box, Theme.COLORS.BG_MAIN, Theme.COLORS.BORDER_LIGHT, 1)

    local tLbl = W.CreateLabel(box, title or "提示", 13, Theme.COLORS.TEXT)
    tLbl:SetPoint("TOPLEFT", 16, -14)

    local closeBtn = W.CreateButton(box, "X", 24, 24, function() backdrop:Hide() end, "ghost")
    closeBtn:SetPoint("TOPRIGHT", -8, -8)

    local divider = box:CreateTexture(nil, "ARTWORK")
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", 12, -38)
    divider:SetPoint("TOPRIGHT", -12, -38)
    divider:SetColorTexture(1, 1, 1, 0.08)

    local body = CreateFrame("Frame", nil, box)
    body:SetPoint("TOPLEFT", 16, -46)
    body:SetPoint("BOTTOMRIGHT", -16, 16)

    backdrop.box = box
    backdrop.body = body
    backdrop.titleLabel = tLbl
    backdrop.SetTitle = function(_, t) tLbl:SetText(t or "") end
    backdrop:HookScript("OnHide", function()
        if sharedMenu and sharedMenu:IsShown() then
            sharedMenu:Hide()
        end
    end)
    return backdrop
end

-- Reusable clipped scrollable text modal (prevents multiline EditBox overflow)
local scrollableTextModal
function W.ShowScrollableTextModal(title, text, subtitle)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    if not scrollableTextModal then
        local m = W.CreateModal(title or (isZH and "导出文本" or "Export Text"), 600, 400)
        local subLbl = W.CreateLabel(m.body, "", 10, Theme.COLORS.TEXT_DIM, "LEFT")
        subLbl:SetPoint("TOPLEFT", 0, -2)
        subLbl:SetPoint("TOPRIGHT", 0, -2)
        m.subLbl = subLbl

        local wrap = W.CreateCard(m.body, nil, nil, { 0.035, 0.032, 0.028, 0.96 }, Theme.COLORS.BORDER)
        wrap:SetPoint("TOPLEFT", 0, -22)
        wrap:SetPoint("BOTTOMRIGHT", 0, 36)
        m.wrap = wrap

        local sf = W.CreateScrollFrame(wrap)
        sf:SetPoint("TOPLEFT", 6, -6)
        sf:SetPoint("BOTTOMRIGHT", -6, 6)
        m.sf = sf

        local eb = CreateFrame("EditBox", nil, sf.content)
        eb:SetPoint("TOPLEFT", 4, -4)
        eb:SetWidth(540)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetMaxLetters(0)
        eb:EnableMouseWheel(true)
        Theme:SetFont(eb, 11)
        eb:SetTextColor(0.92, 0.93, 0.95, 1)
        eb:SetScript("OnEscapePressed", function() m:Hide() end)
        eb:SetScript("OnMouseWheel", function(_, delta)
            local cur = sf:GetVerticalScroll() or 0
            local maxS = sf:GetVerticalScrollRange() or 0
            local nxt = math.max(0, math.min(maxS, cur - delta * 42))
            sf:SetVerticalScroll(nxt)
        end)

        local function SyncHeight()
            local minH = math.max(60, (sf:GetHeight() or 240) - 8)
            local eh = eb:GetHeight() or 0
            sf.content:SetHeight(math.max(minH, eh + 24))
            sf:UpdateThumb()
        end
        eb:SetScript("OnTextChanged", SyncHeight)
        sf:HookScript("OnSizeChanged", function(_, w)
            eb:SetWidth(math.max(200, w - 18))
            SyncHeight()
        end)
        m.eb = eb
        m.syncHeight = SyncHeight

        local selAllBtn = W.CreateButton(m.body, isZH and "全选 (Ctrl+C)" or "Select All", 110, 26, function()
            eb:SetFocus()
            eb:HighlightText()
        end, "default")
        selAllBtn:SetPoint("BOTTOMLEFT", 0, 0)

        local closeBtn = W.CreateButton(m.body, isZH and "关闭" or "Close", 76, 26, function() m:Hide() end, "accent")
        closeBtn:SetPoint("BOTTOMRIGHT", 0, 0)

        scrollableTextModal = m
    end

    local m = scrollableTextModal
    m:SetTitle(title or (isZH and "导出文本" or "Export Text"))
    if subtitle and subtitle ~= "" then
        m.subLbl:SetText(subtitle)
        m.subLbl:Show()
        m.wrap:ClearAllPoints()
        m.wrap:SetPoint("TOPLEFT", 0, -22)
        m.wrap:SetPoint("BOTTOMRIGHT", 0, 36)
    else
        m.subLbl:SetText("")
        m.subLbl:Hide()
        m.wrap:ClearAllPoints()
        m.wrap:SetPoint("TOPLEFT", 0, -4)
        m.wrap:SetPoint("BOTTOMRIGHT", 0, 36)
    end
    m.eb:SetText(tostring(text or ""))
    m.sf:SetVerticalScroll(0)
    m:Show()
    C_Timer.After(0, function()
        local w = m.sf:GetWidth() or 550
        m.eb:SetWidth(math.max(200, w - 18))
        m.syncHeight()
        m.eb:SetFocus()
        m.eb:HighlightText()
    end)
    return m
end

-- Slot Picker popover for Roster slots (Spec / Class / Role / Player / Clear)
local slotPickerFrame
function W.ShowSlotPicker(anchor, currentSlot, onPick)
    local SpecRules = FRT.SpecRules
    if not slotPickerFrame then
        local p = CreateFrame("Frame", "FRT_SlotPickerPopover", UIParent)
        p:SetSize(376, 330)
        p:SetFrameStrata("TOOLTIP")
        p:SetFrameLevel(220)
        p:EnableMouse(true)
        Theme:SetBackdrop(p, { 0.055, 0.048, 0.041, 0.99 }, Theme.COLORS.BORDER_LIGHT, 1)
        p:Hide()

        local closer = CreateFrame("Frame", nil, p)
        closer:SetFrameStrata("TOOLTIP")
        closer:SetFrameLevel(210)
        closer:SetAllPoints(UIParent)
        closer:EnableMouse(true)
        closer:SetScript("OnMouseDown", function() p:Hide() end)
        closer:Hide()
        p:SetScript("OnShow", function() closer:Show() end)
        p:SetScript("OnHide", function() closer:Hide() end)

        local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
        local tabs = W.CreateSubTabs(p, {
            { key = "spec",   label = isZH and "精准专精" or "Spec" },
            { key = "class",  label = isZH and "职业通配" or "Class" },
            { key = "role",   label = isZH and "泛化职责" or "Role" },
            { key = "player", label = isZH and "指定玩家" or "Player" },
        }, function(tabKey)
            p:RenderTab(tabKey)
        end)
        tabs:SetPoint("TOPLEFT", 10, -4)
        tabs:SetPoint("TOPRIGHT", -10, -4)
        p.tabs = tabs

        local body = CreateFrame("Frame", nil, p)
        body:SetPoint("TOPLEFT", 10, -44)
        body:SetPoint("BOTTOMRIGHT", -10, 42)
        p.body = body

        local clearBtn = W.CreateButton(p, isZH and "清空此槽位" or "Clear Slot", 100, 24, function()
            p:Hide()
            if p.onPick then p.onPick(nil) end
        end, "danger")
        clearBtn:SetPoint("BOTTOMLEFT", 12, 10)

        local cancelBtn = W.CreateButton(p, isZH and "取消" or "Cancel", 70, 24, function() p:Hide() end, "default")
        cancelBtn:SetPoint("BOTTOMRIGHT", -12, 10)

        -- Pre-build sub-pages
        local pageSpec = CreateFrame("Frame", nil, body)
        pageSpec:SetAllPoints()
        local sf = W.CreateScrollFrame(pageSpec)
        sf:SetAllPoints()
        local y = 0
        for _, classToken in ipairs(Compat.CLASS_ORDER) do
            local specs = SpecRules.GetSpecsForClass(classToken)
            local classLbl = W.CreateLabel(sf.content, Compat.ColorText(Compat.GetClassName(classToken), classToken), 10, Theme.COLORS.TEXT_DIM)
            classLbl:SetPoint("TOPLEFT", 2, -y)
            y = y + 16
            local col = 0
            for _, info in ipairs(specs) do
                local btn = W.CreateButton(sf.content, info.name, 82, 22, function()
                    p:Hide()
                    if p.onPick then p.onPick({ kind = "spec", value = info.key }) end
                end, "default")
                btn:SetPoint("TOPLEFT", col * 86, -y)
                local r, g, b = Compat.GetClassColor(info.class)
                btn.label:SetTextColor(r, g, b, 1)
                col = col + 1
                if col >= 4 then
                    col = 0
                    y = y + 26
                end
            end
            if col > 0 then y = y + 26 end
            y = y + 4
        end
        sf.content:SetHeight(y + 8)
        sf:UpdateThumb()

        local pageClass = CreateFrame("Frame", nil, body)
        pageClass:SetAllPoints()
        for i, classToken in ipairs(Compat.CLASS_ORDER) do
            local col = (i - 1) % 3
            local row = math.floor((i - 1) / 3)
            local short = Compat.CLASS_SHORT[classToken] or ""
            local btn = W.CreateButton(pageClass, Compat.GetClassName(classToken) .. " (" .. short .. ")", 112, 32, function()
                p:Hide()
                if p.onPick then p.onPick({ kind = "class", value = classToken }) end
            end, "default")
            btn:SetPoint("TOPLEFT", col * 118, -row * 38 - 10)
            local r, g, b = Compat.GetClassColor(classToken)
            btn.label:SetTextColor(r, g, b, 1)
        end

        local pageRole = CreateFrame("Frame", nil, body)
        pageRole:SetAllPoints()
        for i, roleKey in ipairs(SpecRules.ROLE_ORDER) do
            local info = SpecRules.GetRoleInfo(roleKey)
            local btn = W.CreateButton(pageRole, info.name, 340, 34, function()
                p:Hide()
                if p.onPick then p.onPick({ kind = "role", value = roleKey }) end
            end, "default")
            btn:SetPoint("TOPLEFT", 6, -(i - 1) * 40 - 6)
            btn.label:SetText("|c" .. info.color .. info.name .. "|r")
        end

        local pagePlayer = CreateFrame("Frame", nil, body)
        pagePlayer:SetAllPoints()
        local hint = W.CreateLabel(pagePlayer, isZH and "仅在需要固定绑定某位玩家时使用（推荐优先用专精/职业占位）：" or "Use only to lock a specific player name (Spec/Class slots recommended):", 10, Theme.COLORS.TEXT_DIM)
        hint:SetPoint("TOPLEFT", 4, -8)
        hint:SetPoint("TOPRIGHT", -4, -8)
        hint:SetJustifyH("LEFT")
        local nameBox = W.CreateEditBox(pagePlayer, 260, 28, isZH and "输入角色名..." or "Enter player name...")
        nameBox:SetPoint("TOPLEFT", 4, -36)
        local okBtn = W.CreateButton(pagePlayer, isZH and "确定" or "OK", 80, 28, function()
            local txt = Compat.NormalizeName(nameBox:GetText())
            if txt then
                p:Hide()
                if p.onPick then p.onPick({ kind = "player", value = txt }) end
            end
        end, "accent")
        okBtn:SetPoint("LEFT", nameBox, "RIGHT", 8, 0)
        nameBox.onEnterPressed = function() okBtn:Click() end
        p.nameBox = nameBox

        p.pages = {
            spec = pageSpec,
            class = pageClass,
            role = pageRole,
            player = pagePlayer,
        }
        p.RenderTab = function(self, key)
            for k, fr in pairs(self.pages) do
                fr:SetShown(k == key)
            end
        end
        slotPickerFrame = p
    end

    slotPickerFrame.onPick = onPick
    local initialTab = (currentSlot and currentSlot.kind) or "spec"
    slotPickerFrame.tabs:SetActive(initialTab)
    slotPickerFrame:RenderTab(initialTab)
    if currentSlot and currentSlot.kind == "player" then
        slotPickerFrame.nameBox:SetText(currentSlot.value or "")
    else
        slotPickerFrame.nameBox:SetText("")
    end

    slotPickerFrame:ClearAllPoints()
    slotPickerFrame:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
    slotPickerFrame:Show()
end
