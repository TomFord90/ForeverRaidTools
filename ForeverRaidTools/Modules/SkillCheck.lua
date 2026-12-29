local _, FRT = ...

local SkillCheck = {}
FRT.SkillCheck = SkillCheck

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets
local SpellRanks = FRT.SpellRanks

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

SkillCheck.rows = {}
SkillCheck.filterStatus = "issues" -- "issues" | "underRank" | "unlearned" | "maxed" | "ignored" | "all"
SkillCheck.filterTab = "ALL"
SkillCheck.searchText = ""
SkillCheck.lastResult = nil
SkillCheck.alertFrame = nil
SkillCheck._loginCheckDone = false
SkillCheck._deferredLoginAlert = false
SkillCheck._refreshPending = false

local function GetGlobalCfg()
    local g = FRT.DB and FRT.DB.global
    if not g then return {} end
    if type(g.skillCheck) ~= "table" then
        g.skillCheck = {
            loginAlert = true,
            alertIncludeUnlearned = false,
            onlyShowIssues = true,
        }
    end
    return g.skillCheck
end

local function GetCharCfg()
    local c = FRT.DB and FRT.DB.char
    if not c then return {} end
    if type(c.skillCheck) ~= "table" then
        c.skillCheck = {
            ignored = {},
        }
    end
    if type(c.skillCheck.ignored) ~= "table" then
        c.skillCheck.ignored = {}
    end
    return c.skillCheck
end

local function BuildAlertList(res, cfg)
    local alertList = {}
    if not res or not res.rows then return alertList end
    local includeUnlearned = cfg and cfg.alertIncludeUnlearned == true
    for i = 1, #res.rows do
        local r = res.rows[i]
        if not r.isIgnored then
            if r.status == "underRank" then
                alertList[#alertList + 1] = r
            elseif includeUnlearned and r.status == "unlearned" and not r.optional then
                alertList[#alertList + 1] = r
            end
        end
    end
    return alertList
end

function SkillCheck:Evaluate()
    if not SpellRanks or not SpellRanks.EvaluatePlayerSpells then
        return nil
    end
    local cfg = GetGlobalCfg()
    local charCfg = GetCharCfg()
    local res = SpellRanks.EvaluatePlayerSpells({
        ignored = charCfg.ignored,
    })
    self.lastResult = res
    return res
end

function SkillCheck:ScheduleRefresh()
    if self._refreshPending then return end
    self._refreshPending = true
    C_Timer.After(0.4, function()
        self._refreshPending = false
        local res = self:Evaluate()
        if self.alertFrame and self.alertFrame:IsShown() and not self.alertFrame._isPreview then
            local cfg = GetGlobalCfg()
            local alerts = BuildAlertList(res, cfg)
            if #alerts == 0 then
                self.alertFrame:Hide()
            else
                self:ShowLoginAlert(false, res, alerts)
            end
        end
        if self.container and self.container:IsVisible() then
            self:Refresh(res)
        end
    end)
end

function SkillCheck:Init()
    local cfg = GetGlobalCfg()
    self.filterStatus = (cfg.onlyShowIssues == false) and "all" or "issues"

    if FRT.MainFrame and FRT.MainFrame.RegisterPage then
        FRT.MainFrame:RegisterPage({
            key = "skills",
            section = "prep",
            title = FRT.L.PAGE_SKILLS,
            build = function(parent) self:BuildUI(parent) end,
            onShow = function() self:Refresh() end,
        })
    end

    local function OnSpellEvent()
        self:ScheduleRefresh()
    end
    FRT:RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE", OnSpellEvent)
    FRT:RegisterEvent("SPELLS_CHANGED", OnSpellEvent)
    FRT:RegisterEvent("PLAYER_LEVEL_UP", OnSpellEvent)

    FRT:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if self.alertFrame and self.alertFrame:IsShown() then
            self.alertFrame:Hide()
            if not self.alertFrame._isPreview and not self._dismissedThisSession then
                self._deferredLoginAlert = true
            end
        end
    end)

    FRT:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if self._deferredLoginAlert and not self._dismissedThisSession then
            self._deferredLoginAlert = false
            C_Timer.After(0.6, function()
                if not InCombatLockdown() and not self._dismissedThisSession then
                    local c = GetGlobalCfg()
                    if c.loginAlert ~= false then
                        local res = self:Evaluate()
                        local alerts = BuildAlertList(res, c)
                        if #alerts > 0 then
                            self:ShowLoginAlert(false, res, alerts)
                        end
                    end
                end
            end)
        end
    end)
end

function SkillCheck:ScheduleLoginCheck()
    if self._loginCheckDone then return end
    self._loginCheckDone = true
    C_Timer.After(2.5, function()
        local cfg = GetGlobalCfg()
        if cfg.loginAlert == false then return end
        local res = self:Evaluate()
        local alerts = BuildAlertList(res, cfg)
        if #alerts == 0 then return end
        if InCombatLockdown() then
            self._deferredLoginAlert = true
            return
        end
        self:ShowLoginAlert(false, res, alerts)
    end)
end

function SkillCheck:EnsureAlertFrame()
    if self.alertFrame then return self.alertFrame end
    local f = CreateFrame("Frame", "FRT_SkillAlertBanner", UIParent)
    f:SetSize(480, 176)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(180)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:Hide()
    Theme:SetBackdrop(f, { 0.06, 0.055, 0.05, 0.97 }, { 0.96, 0.62, 0.16, 0.90 }, 1)

    local stripe = f:CreateTexture(nil, "OVERLAY")
    stripe:SetHeight(3)
    stripe:SetPoint("TOPLEFT", 1, -1)
    stripe:SetPoint("TOPRIGHT", -1, -1)
    stripe:SetColorTexture(0.96, 0.62, 0.16, 1)

    local dragBar = CreateFrame("Frame", nil, f)
    dragBar:SetHeight(40)
    dragBar:SetPoint("TOPLEFT", 0, 0)
    dragBar:SetPoint("TOPRIGHT", 0, 0)
    dragBar:EnableMouse(true)
    dragBar:RegisterForDrag("LeftButton")
    dragBar:SetScript("OnDragStart", function() f:StartMoving() end)
    dragBar:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(28, 28)
    icon:SetPoint("TOPLEFT", 14, -12)
    icon:SetTexture(Compat.ADDON_ICON)
    icon:SetTexCoord(0.04, 0.96, 0.04, 0.96)

    local title = W.CreateLabel(f, P("FRT 技能等级提醒", "FRT Spell Rank Alert"), 14, { 0.98, 0.72, 0.28, 1 }, "LEFT")
    title:SetPoint("TOPLEFT", 50, -16)
    title:SetPoint("TOPRIGHT", -44, -16)
    f.title = title

    local closeBtn = W.CreateButton(f, "X", 24, 24, function()
        if not f._isPreview then self._dismissedThisSession = true end
        f:Hide()
    end, "ghost")
    closeBtn:SetPoint("TOPRIGHT", -10, -10)

    local headline = W.CreateLabel(f, "", 12, Theme.COLORS.TEXT, "LEFT")
    headline:SetPoint("TOPLEFT", 16, -48)
    headline:SetPoint("TOPRIGHT", -16, -48)
    f.headline = headline

    local previewRows = {}
    for i = 1, 4 do
        local row = CreateFrame("Frame", nil, f)
        row:SetHeight(20)
        row:SetPoint("TOPLEFT", 18, -70 - (i - 1) * 22)
        row:SetPoint("TOPRIGHT", -18, -70 - (i - 1) * 22)

        local rIcon = row:CreateTexture(nil, "ARTWORK")
        rIcon:SetSize(18, 18)
        rIcon:SetPoint("LEFT", 0, 0)
        rIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.icon = rIcon

        local rText = W.CreateLabel(row, "", 11, Theme.COLORS.TEXT, "LEFT")
        rText:SetPoint("LEFT", 24, 0)
        rText:SetPoint("RIGHT", 0, 0)
        row.text = rText

        row:Hide()
        previewRows[i] = row
    end
    f.previewRows = previewRows

    local moreLbl = W.CreateLabel(f, "", 11, Theme.COLORS.TEXT_DIM, "LEFT")
    moreLbl:SetPoint("TOPLEFT", 18, -160)
    moreLbl:SetPoint("TOPRIGHT", -18, -160)
    f.moreLbl = moreLbl

    local viewBtn = W.CreateButton(f, P("立即查看", "View Details"), 112, 28, function()
        f:Hide()
        if FRT.MainFrame and FRT.MainFrame.ShowPage then
            FRT.MainFrame:ShowPage("skills")
        end
    end, "accent")
    viewBtn:SetPoint("BOTTOMRIGHT", -16, 12)
    f.viewBtn = viewBtn

    local okBtn = W.CreateButton(f, P("知道了", "Dismiss"), 90, 28, function()
        if not f._isPreview then self._dismissedThisSession = true end
        f:Hide()
    end, "default")
    okBtn:SetPoint("RIGHT", viewBtn, "LEFT", -10, 0)
    f.okBtn = okBtn

    self.alertFrame = f
    return f
end

function SkillCheck:ShowLoginAlert(isPreview, res, alertList)
    local f = self:EnsureAlertFrame()
    f._isPreview = isPreview == true
    local cfg = GetGlobalCfg()
    if not res then res = self:Evaluate() end
    if not alertList then alertList = BuildAlertList(res, cfg) end

    if #alertList == 0 then
        f.title:SetText(P("FRT 技能等级提醒 (预览)", "FRT Spell Rank Alert (Preview)"))
        f.headline:SetText("|cff0cd29f" .. P("当前角色所有可学技能均已学至最高级！", "All trainable spells are at max rank!") .. "|r")
        for i = 1, 4 do f.previewRows[i]:Hide() end
        f.moreLbl:SetText(P("若后续升级或遗漏技能，登录时将在此位置醒目提示。", "When you miss a max-rank spell, this alert will appear here on login."))
        f.moreLbl:ClearAllPoints()
        f.moreLbl:SetPoint("TOPLEFT", 16, -74)
        f.moreLbl:SetPoint("TOPRIGHT", -16, -74)
        f.moreLbl:Show()
        f:SetHeight(146)
        f:Show()
        return
    end

    local underN = res and res.underRankCount or 0
    local unlearnN = res and res.coreUnlearnedCount or 0
    local head
    if isPreview then
        f.title:SetText(P("FRT 技能等级提醒 (预览)", "FRT Spell Rank Alert (Preview)"))
    else
        f.title:SetText(P("FRT 技能等级提醒", "FRT Spell Rank Alert"))
    end
    if underN > 0 and cfg.alertIncludeUnlearned and unlearnN > 0 then
        head = P(
            string.format("当前角色有 |cffff5555%d|r 个技能未学至最高级（另有 |cffff9f43%d|r 个未学习）：", underN, unlearnN),
            string.format("|cffff5555%d|r spell(s) below max rank (|cffff9f43%d|r unlearned):", underN, unlearnN)
        )
    elseif underN > 0 then
        head = P(
            string.format("当前角色有 |cffff5555%d|r 个技能未学至最高级！", underN),
            string.format("|cffff5555%d|r spell(s) below max rank!", underN)
        )
    else
        head = P(
            string.format("当前角色有 |cffff9f43%d|r 个技能尚未学习！", #alertList),
            string.format("|cffff9f43%d|r trainable spell(s) not learned!", #alertList)
        )
    end
    f.headline:SetText(head)

    local showN = math.min(4, #alertList)
    for i = 1, 4 do
        local row = f.previewRows[i]
        if i <= showN then
            local r = alertList[i]
            row.icon:SetTexture(SpellRanks.GetSpellIcon(r.targetSpellID or r.id))
            if r.status == "underRank" then
                row.text:SetText(string.format("%s  |cffff6b6bR%d -> R%d (Lv%d)|r", r.name, r.learnedRank, r.targetRank, r.targetLv))
            else
                row.text:SetText(string.format("%s  |cffff9f43%s R%d (Lv%d)|r", r.name, P("未学习", "Unlearned"), r.targetRank, r.targetLv))
            end
            row:Show()
        else
            row:Hide()
        end
    end

    local h = 122 + showN * 22
    if #alertList > 4 then
        f.moreLbl:SetText(P(
            string.format("...等共 %d 项，点击「立即查看」前往排查。", #alertList),
            string.format("...and %d more. Click View Details to inspect.", #alertList)
        ))
        f.moreLbl:ClearAllPoints()
        f.moreLbl:SetPoint("TOPLEFT", 18, -70 - showN * 22 - 4)
        f.moreLbl:SetPoint("TOPRIGHT", -18, -70 - showN * 22 - 4)
        f.moreLbl:Show()
        h = h + 18
    else
        f.moreLbl:Hide()
    end

    f:SetHeight(math.max(146, math.min(234, h)))
    f:Show()
end

local function StatusFilterLabel(val)
    if val == "issues" then return P("全部异常", "All Issues") end
    if val == "underRank" then return P("仅未学满", "Under Max") end
    if val == "unlearned" then return P("仅未学习", "Unlearned") end
    if val == "maxed" then return P("已满级", "Maxed") end
    if val == "ignored" then return P("已忽略", "Ignored") end
    return P("全部技能", "All Spells")
end

local function GetTabDisplayName(tabZH, tabEN)
    return (FRT.Locale and not FRT.Locale:IsChinese()) and (tabEN or tabZH) or (tabZH or tabEN)
end

local function AddInlineToggle(parent, x, labelText, initial, onChange)
    local t = W.CreateToggle(parent, initial, onChange)
    t:SetPoint("LEFT", x, 0)
    local lbl = W.CreateLabel(parent, labelText, 11, Theme.COLORS.TEXT_DIM, "LEFT")
    lbl:SetPoint("LEFT", t, "RIGHT", 6, 0)
    local w = 40 + 6 + math.max(60, (lbl.GetStringWidth and lbl:GetStringWidth() or 70)) + 16
    return t, lbl, x + w
end

function SkillCheck:BuildUI(parent)
    self.container = parent
    local cfg = GetGlobalCfg()

    -- Top summary card
    local sumCard = W.CreateCard(parent, nil, 54)
    sumCard:SetPoint("TOPLEFT", 14, -12)
    sumCard:SetPoint("TOPRIGHT", -14, -12)

    local classLine = W.CreateLabel(sumCard, "", 13, Theme.COLORS.TEXT, "LEFT")
    classLine:SetPoint("TOPLEFT", 14, -9)
    classLine:SetPoint("TOPRIGHT", -200, -9)
    self.classLine = classLine

    local summaryLine = W.CreateLabel(sumCard, "", 11, Theme.COLORS.TEXT_DIM, "LEFT")
    summaryLine:SetPoint("TOPLEFT", 14, -30)
    summaryLine:SetPoint("TOPRIGHT", -200, -30)
    self.summaryLine = summaryLine

    local previewBtn = W.CreateButton(sumCard, P("预览提醒", "Preview Alert"), 88, 26, function()
        self:ShowLoginAlert(true)
    end, "default")
    previewBtn:SetPoint("RIGHT", -12, 0)

    local rescanBtn = W.CreateButton(sumCard, P("重新扫描", "Rescan"), 84, 26, function()
        self:Refresh()
    end, "accent")
    rescanBtn:SetPoint("RIGHT", previewBtn, "LEFT", -8, 0)

    -- Compact toggle bar
    local optCard = W.CreateCard(parent, nil, 36)
    optCard:SetPoint("TOPLEFT", 14, -74)
    optCard:SetPoint("TOPRIGHT", -14, -74)

    local tx = 12
    local t1, _, nx1 = AddInlineToggle(optCard, tx, P("登录中心提醒", "Login Alert"), cfg.loginAlert ~= false, function(v)
        GetGlobalCfg().loginAlert = v
    end)
    self.toggleLogin = t1

    local t2, _, nx2 = AddInlineToggle(optCard, nx1, P("提醒含未学", "Alert Unlearned"), cfg.alertIncludeUnlearned == true, function(v)
        GetGlobalCfg().alertIncludeUnlearned = v
    end)
    self.toggleAlertUnlearned = t2

    local t3 = AddInlineToggle(optCard, nx2, P("仅看异常", "Issues Only"), cfg.onlyShowIssues ~= false, function(v)
        GetGlobalCfg().onlyShowIssues = v
        self.filterStatus = v and "issues" or "all"
        if self.statusDrop then
            self.statusDrop:SetText(StatusFilterLabel(self.filterStatus))
        end
        self:RenderList()
    end)
    self.toggleIssues = t3

    -- Filter bar
    local filterBar = CreateFrame("Frame", nil, parent)
    filterBar:SetHeight(30)
    filterBar:SetPoint("TOPLEFT", 14, -118)
    filterBar:SetPoint("TOPRIGHT", -14, -118)

    local statusDrop = W.CreateDropdown(filterBar, 126, 26, function()
        local opts = { "issues", "underRank", "unlearned", "maxed", "ignored", "all" }
        local items = {}
        for i = 1, #opts do
            local v = opts[i]
            items[#items + 1] = {
                text = StatusFilterLabel(v),
                value = v,
                selected = (self.filterStatus == v),
            }
        end
        return items
    end, function(val)
        self.filterStatus = val
        local onlyIssues = (val == "issues")
        if val == "all" then onlyIssues = false end
        if val == "issues" or val == "all" then
            GetGlobalCfg().onlyShowIssues = onlyIssues
            if self.toggleIssues then self.toggleIssues:SetChecked(onlyIssues, true) end
        end
        self.statusDrop:SetText(StatusFilterLabel(val))
        self:RenderList()
    end, StatusFilterLabel(self.filterStatus))
    statusDrop:SetPoint("LEFT", 0, 0)
    self.statusDrop = statusDrop

    local tabDrop = W.CreateDropdown(filterBar, 136, 26, function()
        local items = {
            { text = P("全部天赋系", "All Trees"), value = "ALL", selected = (self.filterTab == "ALL") },
        }
        local tabs = (self.lastResult and self.lastResult.tabs) or {}
        for i = 1, #tabs do
            local t = tabs[i]
            items[#items + 1] = {
                text = GetTabDisplayName(t.zh, t.en),
                value = t.zh,
                selected = (self.filterTab == t.zh),
            }
        end
        return items
    end, function(val, item)
        self.filterTab = val
        self.tabDrop:SetText(item.text or P("全部天赋系", "All Trees"))
        self:RenderList()
    end, P("全部天赋系", "All Trees"))
    tabDrop:SetPoint("LEFT", statusDrop, "RIGHT", 8, 0)
    self.tabDrop = tabDrop

    local searchBox = W.CreateEditBox(filterBar, 210, 26, P("搜索技能名...", "Search spell..."))
    searchBox:SetPoint("LEFT", tabDrop, "RIGHT", 8, 0)
    searchBox.onTextChanged = function(txt)
        self.searchText = (txt or ""):lower()
        self:RenderList()
    end
    self.searchBox = searchBox

    local clearIgnBtn = W.CreateButton(filterBar, P("清空忽略", "Clear Ignored"), 80, 26, function()
        local cc = GetCharCfg()
        wipe(cc.ignored)
        self:Refresh()
    end, "ghost")
    clearIgnBtn:SetPoint("RIGHT", 0, 0)
    self.clearIgnBtn = clearIgnBtn

    -- List card
    local listCard = W.CreateCard(parent, nil, nil)
    listCard:SetPoint("TOPLEFT", 14, -154)
    listCard:SetPoint("BOTTOMRIGHT", -14, 14)

    local sf = W.CreateScrollFrame(listCard)
    sf:SetPoint("TOPLEFT", 6, -6)
    sf:SetPoint("BOTTOMRIGHT", -6, 6)
    self.sf = sf

    local emptyLbl = W.CreateLabel(listCard, "", 12, Theme.COLORS.TEXT_DIM, "CENTER")
    emptyLbl:SetPoint("CENTER", 0, 0)
    emptyLbl:Hide()
    self.emptyLbl = emptyLbl

    self:Refresh()
end

function SkillCheck:GetOrCreateRow(idx)
    local row = self.rows[idx]
    if row then return row end
    row = CreateFrame("Frame", nil, self.sf.content)
    row:SetHeight(42)
    Theme:SetBackdrop(row, { 0.085, 0.075, 0.068, 0.92 }, Theme.COLORS.BORDER, 1)

    local bar = row:CreateTexture(nil, "OVERLAY")
    bar:SetWidth(3)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("BOTTOMLEFT", 1, 1)
    row.bar = bar

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(26, 26)
    icon:SetPoint("LEFT", 10, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.icon = icon

    local line1 = W.CreateLabel(row, "", 12, Theme.COLORS.TEXT, "LEFT")
    line1:SetPoint("TOPLEFT", 44, -6)
    line1:SetPoint("TOPRIGHT", -86, -6)
    row.line1 = line1

    local line2 = W.CreateLabel(row, "", 10, Theme.COLORS.TEXT_DIM, "LEFT")
    line2:SetPoint("TOPLEFT", 44, -24)
    line2:SetPoint("TOPRIGHT", -86, -24)
    row.line2 = line2

    local ignBtn = W.CreateButton(row, P("忽略", "Ignore"), 58, 24, function()
        local data = row.data
        if not data then return end
        local cc = GetCharCfg()
        if cc.ignored[data.id] then
            cc.ignored[data.id] = nil
        else
            cc.ignored[data.id] = true
        end
        self:Refresh()
    end, "ghost")
    ignBtn:SetPoint("RIGHT", -10, 0)
    row.ignBtn = ignBtn

    row:EnableMouse(true)
    row:SetScript("OnEnter", function(selfRow)
        local d = selfRow.data
        if not d then return end
        Theme:SetBorderColor(selfRow, 1, 1, 1, 0.24)
        GameTooltip:SetOwner(selfRow, "ANCHOR_RIGHT")
        local tipId = d.targetSpellID or d.id
        local ok = pcall(GameTooltip.SetSpellByID, GameTooltip, tipId)
        if not ok then
            GameTooltip:SetText(d.name or tostring(tipId), 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        if d.learnedRank and d.learnedRank > 0 then
            GameTooltip:AddLine(P(
                string.format("当前已学：等级 %d", d.learnedRank),
                string.format("Learned: Rank %d", d.learnedRank)
            ), 0.85, 0.90, 0.95)
        else
            GameTooltip:AddLine(P("当前已学：未学习", "Learned: Not learned"), 1, 0.65, 0.30)
        end
        GameTooltip:AddLine(P(
            string.format("目标最高：等级 %d (需要 Lv%d)", d.targetRank or 1, d.targetLv or 0),
            string.format("Max Trainable: Rank %d (Req Lv%d)", d.targetRank or 1, d.targetLv or 0)
        ), 0.05, 0.82, 0.62)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(selfRow)
        Theme:SetBorderColor(selfRow, Theme.COLORS.BORDER[1], Theme.COLORS.BORDER[2], Theme.COLORS.BORDER[3], Theme.COLORS.BORDER[4] or 1)
        GameTooltip:Hide()
    end)

    self.rows[idx] = row
    return row
end

function SkillCheck:Refresh(res)
    if not res then res = self:Evaluate() end
    if not res then return end

    if self.classLine then
        local locClass, clsToken = UnitClass("player")
        local coloredClass = Compat.ColorText(string.format("Lv.%d %s", res.playerLevel or 60, locClass or clsToken or ""), clsToken)
        self.classLine:SetText(string.format("%s  |cff888888%s|r",
            coloredClass,
            P("仅检测当前已学最高等级（不检测动作条/宏低级技能）", "Checks learned max ranks only (no action-bar/macro checks)")))
    end
    if self.summaryLine then
        self.summaryLine:SetText(P(
            string.format("未学满 |cffff5555%d|r  |  未学习 |cffff9f43%d|r  |  已满级 |cff0cd29f%d|r  |  已忽略 |cff888888%d|r",
                res.underRankCount or 0, res.unlearnedCount or 0, res.maxedCount or 0, res.ignoredCount or 0),
            string.format("Under Max |cffff5555%d|r  |  Unlearned |cffff9f43%d|r  |  Maxed |cff0cd29f%d|r  |  Ignored |cff888888%d|r",
                res.underRankCount or 0, res.unlearnedCount or 0, res.maxedCount or 0, res.ignoredCount or 0)
        ))
    end
    if self.clearIgnBtn then
        self.clearIgnBtn:SetEnabled((res.ignoredCount or 0) > 0)
    end
    self:RenderList()
end

function SkillCheck:RenderList()
    if not self.sf then return end
    local res = self.lastResult
    local filtered = {}
    local rows = (res and res.rows) or {}
    local q = self.searchText or ""

    for i = 1, #rows do
        local r = rows[i]
        local matchStatus = false
        if self.filterStatus == "all" then
            matchStatus = true
        elseif self.filterStatus == "ignored" then
            matchStatus = r.isIgnored
        elseif self.filterStatus == "issues" then
            matchStatus = (not r.isIgnored) and (r.status == "underRank" or r.status == "unlearned")
        else
            matchStatus = (not r.isIgnored) and (r.status == self.filterStatus)
        end

        local matchTab = (self.filterTab == "ALL") or (r.tabZH == self.filterTab)
        local matchText = true
        if q ~= "" then
            local n1 = (r.name or ""):lower()
            local n2 = (r.nameZH or ""):lower()
            local n3 = (r.nameEN or ""):lower()
            matchText = n1:find(q, 1, true) or n2:find(q, 1, true) or n3:find(q, 1, true)
        end

        if matchStatus and matchTab and matchText then
            filtered[#filtered + 1] = r
        end
    end

    for i = 1, #self.rows do self.rows[i]:Hide() end

    local y = 0
    local gap = 4
    for i = 1, #filtered do
        local d = filtered[i]
        local row = self:GetOrCreateRow(i)
        row.data = d
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -y)
        row:SetPoint("TOPRIGHT", -14, -y)

        if d.isIgnored then
            row.bar:SetColorTexture(0.45, 0.45, 0.45, 0.7)
        elseif d.status == "underRank" then
            row.bar:SetColorTexture(0.95, 0.34, 0.34, 1)
        elseif d.status == "unlearned" then
            row.bar:SetColorTexture(0.96, 0.62, 0.16, 1)
        else
            row.bar:SetColorTexture(0.05, 0.82, 0.62, 1)
        end

        row.icon:SetTexture(SpellRanks.GetSpellIcon(d.targetSpellID or d.id))

        local tags = ""
        if d.isTalent then tags = tags .. " |cffc792ea[" .. P("天赋", "Talent") .. "]|r" end
        if d.optional then tags = tags .. " |cff888888[" .. P("可选", "Optional") .. "]|r" end
        local tabName = GetTabDisplayName(d.tabZH, d.tabEN)
        row.line1:SetText(string.format("%s%s  |cff777777(%s)|r", d.name or "", tags, tabName or ""))

        if d.isIgnored then
            row.line2:SetText("|cff888888" .. P("已忽略 - ", "Ignored - ") .. string.format("R%d / R%d (Lv%d)", d.learnedRank or 0, d.targetRank or 1, d.targetLv or 0) .. "|r")
            row.ignBtn:SetText(P("恢复", "Restore"))
            row.ignBtn:SetStyle("default")
        elseif d.status == "underRank" then
            row.line2:SetText(string.format("|cffff6b6b%s R%d -> %s R%d (Lv%d)|r",
                P("已学", "Learned"), d.learnedRank or 0, P("可学最高", "Max"), d.targetRank or 1, d.targetLv or 0))
            row.ignBtn:SetText(P("忽略", "Ignore"))
            row.ignBtn:SetStyle("ghost")
        elseif d.status == "unlearned" then
            row.line2:SetText(string.format("|cffff9f43%s -> %s R%d (Lv%d)|r",
                P("未学习", "Unlearned"), P("可学最高", "Max"), d.targetRank or 1, d.targetLv or 0))
            row.ignBtn:SetText(P("忽略", "Ignore"))
            row.ignBtn:SetStyle("ghost")
        else
            row.line2:SetText(string.format("|cff0cd29f%s R%d|r", P("已学至当前最高级", "Learned max rank"), d.targetRank or 1))
            row.ignBtn:SetText(P("忽略", "Ignore"))
            row.ignBtn:SetStyle("ghost")
        end

        row:Show()
        y = y + 42 + gap
    end

    self.sf.content:SetHeight(math.max(10, y))
    if self.sf.UpdateThumb then self.sf:UpdateThumb() end

    if self.emptyLbl then
        if #filtered == 0 then
            if self.filterStatus == "issues" then
                self.emptyLbl:SetText("|cff0cd29f" .. P("当前没有未学满或未学习的技能！", "No unlearned or under-ranked spells found!") .. "|r")
            else
                self.emptyLbl:SetText(P("当前筛选条件下没有匹配的技能。", "No spells match the current filter."))
            end
            self.emptyLbl:Show()
        else
            self.emptyLbl:Hide()
        end
    end
end
