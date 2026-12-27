local _, FRT = ...

local RosterUI = {}
FRT.RosterUI = RosterUI

local Compat = FRT.Compat
local SpecRules = FRT.SpecRules
local ForeverBuffs = FRT.ForeverBuffs
local DefaultTemplates = FRT.DefaultTemplates
local Matcher = FRT.Matcher
local Serializer = FRT.Serializer
local Theme = FRT.Theme
local W = FRT.Widgets

RosterUI.activeTpl = nil
RosterUI.assignments = {}
RosterUI.unassigned = {}
RosterUI.missingSlots = {}
RosterUI.auditReport = nil
RosterUI.activeSubTab = "current"
RosterUI.rightTab = "pool"
RosterUI.presetRaidFilter = "all"
RosterUI.presetSearchQuery = ""
RosterUI.dragFromSlot = nil

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

local function GetSourceBadgeColor(source)
    if source == "manual" then return "fffbbf24" end
    if source == "talent" then return "ff34d399" end
    if source == "comm" then return "ff38bdf8" end
    if source == "aura" then return "ffc084fc" end
    if source == "role" then return "fffb923c" end
    return "ff888888"
end

function RosterUI:Init()
    local charDB = FRT.DB and FRT.DB.char
    local lastId = charDB and charDB.lastTemplateId or "tpl_hyjal_general"
    local tpl = FRT.DB:FindAnyTemplate(lastId) or DefaultTemplates:GetById("tpl_hyjal_general") or DefaultTemplates:GetAll()[1]
    self:LoadTemplate(tpl, true)

    FRT.MainFrame:RegisterPage({
        key = "roster",
        title = FRT.L.PAGE_ROSTER,
        section = "core",
        build = function(parent) self:Build(parent) end,
        onShow = function(subTab)
            if subTab and self.subTabs then
                self.subTabs:SetActive(subTab)
                self:SwitchSubTab(subTab)
            end
            self:OnPanelShown()
        end,
    })

    FRT:RegisterCallback("FRT_SPEC_UPDATED", function()
        self:ScheduleRefresh()
    end)
    FRT:RegisterCallback("FRT_ROSTER_CHANGED", function()
        self:ScheduleRefresh()
    end)
    FRT:RegisterCallback("FRT_SCAN_PROGRESS", function(done, total)
        if self.scanStatus then
            if total > 0 then
                self.scanStatus:SetText("正在扫描专精: " .. done .. "/" .. total)
            else
                self.scanStatus:SetText("扫描就绪（暂无待观察队友）")
            end
        end
    end)
    FRT:RegisterCallback("FRT_SCAN_DONE", function()
        if self:IsCurrentTabVisible() then
            self:RefreshMatchAndUI()
        else
            self._dirty = true
        end
        if self.scanStatus then
            local members = FRT.TalentScanner:GetRaidMembers()
            local scanned, fb = 0, 0
            for i = 1, #members do
                local s = members[i].source
                if s == "talent" or s == "comm" or s == "manual" then
                    scanned = scanned + 1
                elseif s == "role" or s == "aura" then
                    fb = fb + 1
                end
            end
            self.scanStatus:SetText(string.format("已识别 %d/%d（职责兜底 %d）", scanned, #members, fb))
        end
    end)
    FRT:RegisterCallback("FRT_TEMPLATES_CHANGED", function()
        if self.RefreshCustomList then self:RefreshCustomList() end
        if self.UpdateTemplateDropdownText then self:UpdateTemplateDropdownText() end
    end)
    FRT:RegisterCallback("FRT_COMM_TEMPLATE_RECEIVED", function(sender, encoded)
        local tplObj, err = Serializer.Decode(encoded)
        if tplObj then
            FRT.DB:SaveCustomTemplate(tplObj)
            Compat.Print("收到来自 " .. Compat.ColorText(sender, nil) .. " 的阵容模板：「" .. tplObj.name .. "」，已存入【我的模板】。")
        else
            Compat.Print("收到无效模板字符串(" .. tostring(sender) .. "): " .. tostring(err))
        end
    end)
    FRT:RegisterCallback("FRT_SORT_PROGRESS", function(step, total)
        if self.scanStatus then
            self.scanStatus:SetText("正在调组: 第 " .. step .. " 步 / 预计 " .. total .. " 人")
        end
    end)
    FRT:RegisterCallback("FRT_SORT_DONE", function(ok, msg)
        if self.scanStatus then self.scanStatus:SetText(msg or "分队结束") end
        self:RefreshMatchAndUI()
    end)
end

function RosterUI:IsCurrentTabVisible()
    return FRT.MainFrame and FRT.MainFrame.frame and FRT.MainFrame.frame:IsShown()
        and FRT.MainFrame.activeKey == "roster" and self.activeSubTab == "current"
end

function RosterUI:ScheduleRefresh()
    if not self:IsCurrentTabVisible() then
        self._dirty = true
        return
    end
    if self._refreshTimer then return end
    self._refreshTimer = C_Timer.NewTimer(0.12, function()
        self._refreshTimer = nil
        if self:IsCurrentTabVisible() then
            self._dirty = false
            self:RefreshMatchAndUI()
        else
            self._dirty = true
        end
    end)
end

function RosterUI:OnPanelShown()
    if self._refreshTimer then
        self._refreshTimer:Cancel()
        self._refreshTimer = nil
    end
    self._dirty = false
    if FRT.DB and FRT.DB.global and FRT.DB.global.specRules and FRT.DB.global.specRules.autoScanOnOpen then
        if FRT.TalentScanner and not Compat.InCombat() then
            FRT.TalentScanner:ScanRaid(false)
        end
    end
    self:RefreshMatchAndUI()
end

function RosterUI:LoadTemplate(tpl, silent)
    if not tpl then return end
    self.activeTpl = Compat.DeepCopy(tpl)
    if FRT.DB and FRT.DB.char then
        FRT.DB.char.lastTemplateId = tpl.id
        FRT.DB.char.lastTemplateSource = tpl.isBuiltin and "builtin" or "custom"
        FRT.DB.char.lastRaidSize = tpl.size or 10
    end
    if FRT.UnlockMode then
        FRT.UnlockMode:UpdateQuickBarTitle(tpl.name)
    end
    if not silent then
        self:RefreshMatchAndUI()
        if self.UpdateTemplateDropdownText then self:UpdateTemplateDropdownText() end
    end
end

function RosterUI:RefreshMatchAndUI()
    if not self.activeTpl then return end
    local members = FRT.TalentScanner and FRT.TalentScanner:GetRaidMembers() or {}
    self.assignments, self.unassigned, self.missingSlots = Matcher.MatchTemplate(self.activeTpl, members)
    self.auditReport = ForeverBuffs.EvaluateComposition(self.activeTpl.groups or {}, self.assignments)
    if self.RenderGroups then self:RenderGroups() end
    if self.RenderRightPanel then self:RenderRightPanel() end
    if self.UpdateTemplateDropdownText then self:UpdateTemplateDropdownText() end
end

function RosterUI:ApplyActiveTemplate()
    if not self.activeTpl then
        Compat.Print("尚未选择阵容模板。")
        return
    end
    local members = FRT.TalentScanner and FRT.TalentScanner:GetRaidMembers() or {}
    local assignments = Matcher.MatchTemplate(self.activeTpl, members)
    local targetMap, movesNeeded, lockedMap, desiredGroups = Matcher.BuildMovePlan(assignments, members)
    local useNative = not (FRT.DB and FRT.DB.global and FRT.DB.global.roster and FRT.DB.global.roster.sortIntraGroup == false)
    local ok, msg = FRT.GroupSorter:Start(targetMap, lockedMap, desiredGroups, {
        sortIntraGroup = useNative,
    })
    if not ok then
        Compat.Print("|cffff6666" .. tostring(msg) .. "|r")
    else
        Compat.Print(tostring(msg) .. "（目标变更 " .. movesNeeded .. " 人）")
    end
end

function RosterUI:ApplyTemplateByName(query)
    query = (query or ""):lower()
    local all = {}
    for _, t in ipairs(DefaultTemplates:GetAll()) do all[#all + 1] = t end
    for _, t in ipairs(FRT.DB:GetCustomTemplates()) do all[#all + 1] = t end
    for _, t in ipairs(all) do
        if (t.name or ""):lower():find(query, 1, true) then
            self:LoadTemplate(t)
            self:ApplyActiveTemplate()
            return
        end
    end
    Compat.Print("未找到包含「" .. query .. "」的模板。")
end

function RosterUI:ShowExportModal(tpl)
    local encoded, err = Serializer.Encode(tpl)
    if not encoded then
        Compat.Print("导出失败：" .. tostring(err))
        return
    end
    if not self.exportModal then
        local m = W.CreateModal("导出阵容模板字符串", 520, 220)
        local hint = W.CreateLabel(m.body, "按 Ctrl+C 复制以下字符串，可发到微信/QQ群或直接导入：", 11, Theme.COLORS.TEXT_DIM)
        hint:SetPoint("TOPLEFT", 0, -2)
        local ebHolder = W.CreateEditBox(m.body, 488, 100, "")
        ebHolder:SetPoint("TOPLEFT", 0, -26)
        ebHolder.editBox:SetMultiLine(true)
        ebHolder.editBox:SetMaxLetters(0)
        m.eb = ebHolder
        local closeBtn = W.CreateButton(m.body, "关闭", 80, 26, function() m:Hide() end, "accent")
        closeBtn:SetPoint("BOTTOMRIGHT", 0, 0)
        self.exportModal = m
    end
    self.exportModal:SetTitle("导出：" .. (tpl.name or "模板"))
    self.exportModal.eb:SetText(encoded)
    self.exportModal:Show()
    self.exportModal.eb.editBox:HighlightText()
    self.exportModal.eb.editBox:SetFocus()
end

function RosterUI:ShowImportModal()
    if not self.importModal then
        local m = W.CreateModal("导入阵容模板字符串", 520, 260)
        local hint = W.CreateLabel(m.body, "粘贴 !FRT:TPL:v1:... 字符串，点击解析导入到【我的模板】：", 11, Theme.COLORS.TEXT_DIM)
        hint:SetPoint("TOPLEFT", 0, -2)
        local ebHolder = W.CreateEditBox(m.body, 488, 110, "!FRT:TPL:v1:...")
        ebHolder:SetPoint("TOPLEFT", 0, -26)
        ebHolder.editBox:SetMultiLine(true)
        ebHolder.editBox:SetMaxLetters(0)
        local statusLbl = W.CreateLabel(m.body, "", 10, Theme.COLORS.WARN)
        statusLbl:SetPoint("TOPLEFT", 0, -144)

        local cancelBtn = W.CreateButton(m.body, "取消", 80, 26, function() m:Hide() end, "default")
        cancelBtn:SetPoint("BOTTOMRIGHT", -90, 0)
        local okBtn = W.CreateButton(m.body, "导入并保存", 84, 26, function()
            local raw = ebHolder:GetText()
            local tplObj, err = Serializer.Decode(raw)
            if not tplObj then
                statusLbl:SetText("导入失败：" .. tostring(err))
                return
            end
            local saved = FRT.DB:SaveCustomTemplate(tplObj)
            m:Hide()
            ebHolder:SetText("")
            statusLbl:SetText("")
            Compat.Print("已导入模板：「" .. saved.name .. "」")
            self:LoadTemplate(saved)
        end, "accent")
        okBtn:SetPoint("BOTTOMRIGHT", 0, 0)
        self.importModal = m
    end
    self.importModal:Show()
end

function RosterUI:ShowCaptureModal()
    if not self.captureModal then
        local m = W.CreateModal("从当前团队捕获模板", 440, 240)
        local hint = W.CreateLabel(m.body, "模板名称：", 11, Theme.COLORS.TEXT_DIM)
        hint:SetPoint("TOPLEFT", 0, -4)
        local nameBox = W.CreateEditBox(m.body, 404, 28, "例如：周五海加尔峰标准团")
        nameBox:SetPoint("TOPLEFT", 0, -26)

        local modeLbl = W.CreateLabel(m.body, "选择捕获方式：", 11, Theme.COLORS.TEXT_DIM)
        modeLbl:SetPoint("TOPLEFT", 0, -70)

        local btnSpec = W.CreateButton(m.body, "存为专精占位模板（推荐 · 免填人名）", 404, 34, function()
            local nm = nameBox:GetText()
            local tpl = Matcher.CaptureFromCurrentRaid(nm ~= "" and nm or nil, "spec")
            local saved = FRT.DB:SaveCustomTemplate(tpl)
            m:Hide()
            Compat.Print("已捕获专精模板：「" .. saved.name .. "」")
            self:LoadTemplate(saved)
        end, "accent")
        btnSpec:SetPoint("TOPLEFT", 0, -92)

        local btnPlayer = W.CreateButton(m.body, "存为固定名单模板（类似 MRT 保留人名）", 404, 32, function()
            local nm = nameBox:GetText()
            local tpl = Matcher.CaptureFromCurrentRaid(nm ~= "" and nm or nil, "player")
            local saved = FRT.DB:SaveCustomTemplate(tpl)
            m:Hide()
            Compat.Print("已捕获名单模板：「" .. saved.name .. "」")
            self:LoadTemplate(saved)
        end, "default")
        btnPlayer:SetPoint("TOPLEFT", 0, -134)

        m.nameBox = nameBox
        self.captureModal = m
    end
    self.captureModal.nameBox:SetText("")
    self.captureModal:Show()
end

function RosterUI:ShowSaveAsModal(baseTpl)
    if not self.saveAsModal then
        local m = W.CreateModal("保存为我的模板", 400, 180)
        local lbl = W.CreateLabel(m.body, "模板名称：", 11, Theme.COLORS.TEXT_DIM)
        lbl:SetPoint("TOPLEFT", 0, -6)
        local nameBox = W.CreateEditBox(m.body, 366, 28, "输入新模板名...")
        nameBox:SetPoint("TOPLEFT", 0, -28)
        local cancelBtn = W.CreateButton(m.body, "取消", 76, 26, function() m:Hide() end, "default")
        cancelBtn:SetPoint("BOTTOMRIGHT", -86, 0)
        local okBtn = W.CreateButton(m.body, "保存", 78, 26, function()
            local target = m.targetTpl or self.activeTpl
            if not target then return end
            local nm = nameBox:GetText()
            if nm == "" then nm = (target.name or "自定义") .. " (副本)" end
            local saved = FRT.DB:DuplicateTemplate(target, nm)
            m:Hide()
            Compat.Print("已保存到【我的模板】：「" .. saved.name .. "」")
            self:LoadTemplate(saved)
        end, "accent")
        okBtn:SetPoint("BOTTOMRIGHT", 0, 0)
        m.nameBox = nameBox
        self.saveAsModal = m
    end
    self.saveAsModal.targetTpl = baseTpl or self.activeTpl
    self.saveAsModal.nameBox:SetText(((baseTpl or self.activeTpl).name or "模板") .. " - 我的")
    self.saveAsModal:Show()
end

function RosterUI:Build(parent)
    local tabs = W.CreateSubTabs(parent, {
        { key = "current",  label = FRT.L.TAB_CURRENT },
        { key = "builtins", label = FRT.L.TAB_BUILTINS },
        { key = "custom",   label = FRT.L.TAB_CUSTOM },
        { key = "rules",    label = FRT.L.TAB_RULES },
    }, function(key)
        self:SwitchSubTab(key)
    end)
    tabs:SetPoint("TOPLEFT", 16, -6)
    tabs:SetPoint("TOPRIGHT", -16, -6)
    self.subTabs = tabs

    local pCurrent = CreateFrame("Frame", nil, parent)
    pCurrent:SetPoint("TOPLEFT", 16, -46)
    pCurrent:SetPoint("BOTTOMRIGHT", -16, 12)
    self:BuildCurrentTab(pCurrent)

    local pBuiltins = CreateFrame("Frame", nil, parent)
    pBuiltins:SetPoint("TOPLEFT", 16, -46)
    pBuiltins:SetPoint("BOTTOMRIGHT", -16, 12)
    self:BuildBuiltinsTab(pBuiltins)

    local pCustom = CreateFrame("Frame", nil, parent)
    pCustom:SetPoint("TOPLEFT", 16, -46)
    pCustom:SetPoint("BOTTOMRIGHT", -16, 12)
    self:BuildCustomTab(pCustom)

    local pRules = CreateFrame("Frame", nil, parent)
    pRules:SetPoint("TOPLEFT", 16, -46)
    pRules:SetPoint("BOTTOMRIGHT", -16, 12)
    self:BuildRulesTab(pRules)

    self.tabPages = {
        current = pCurrent,
        builtins = pBuiltins,
        custom = pCustom,
        rules = pRules,
    }
    self:SwitchSubTab("current")
end

function RosterUI:SwitchSubTab(key)
    self.activeSubTab = key
    for k, f in pairs(self.tabPages or {}) do
        f:SetShown(k == key)
    end
    if key == "current" then
        if self._refreshTimer then
            self._refreshTimer:Cancel()
            self._refreshTimer = nil
        end
        self._dirty = false
        self:RefreshMatchAndUI()
    elseif key == "builtins" then
        if self.RefreshBuiltinsList then self:RefreshBuiltinsList() end
    elseif key == "custom" then
        if self.RefreshCustomList then self:RefreshCustomList() end
    elseif key == "rules" then
        if self.RefreshCustomRulesList then self:RefreshCustomRulesList() end
    end
end

-- Sub-tab 1: Current Roster & Auto Sort Workspace
function RosterUI:BuildCurrentTab(parent)
    -- Top Toolbar Card
    local toolbar = W.CreateCard(parent, nil, 96, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    toolbar:SetPoint("TOPLEFT", 0, 0)
    toolbar:SetPoint("TOPRIGHT", 0, 0)

    local tplLbl = W.CreateLabel(toolbar, FRT.L.ROSTER_CUR_TPL, 11, Theme.COLORS.TEXT_DIM)
    tplLbl:SetPoint("TOPLEFT", 12, -12)

    local tplDropdown = W.CreateDropdown(toolbar, 260, 24, function()
        local items = {}
        local raidOrder = {
            { "barrow_deeps", P("- 深穴 (10人) -", "- Barrow Deeps (10m) -") },
            { "hyjal",        P("- 海加尔峰 (20人) -", "- Hyjal Summit (20m) -") },
            { "onyxia",       P("- 奥妮克希亚 (40人) -", "- Onyxia's Lair (40m) -") },
        }
        for _, ro in ipairs(raidOrder) do
            local rList = DefaultTemplates:GetByRaid(ro[1], "")
            if #rList > 0 then
                items[#items + 1] = { text = ro[2], isHeader = true }
                for _, t in ipairs(rList) do
                    items[#items + 1] = {
                        text = t.name,
                        value = t,
                        selected = self.activeTpl and self.activeTpl.id == t.id,
                    }
                end
            end
        end
        local customs = FRT.DB:GetCustomTemplates()
        if #customs > 0 then
            items[#items + 1] = { text = P("- 我的模板 (自定义) -", "- My Templates -"), isHeader = true }
            for _, t in ipairs(customs) do
                items[#items + 1] = {
                    text = t.name,
                    value = t,
                    selected = self.activeTpl and self.activeTpl.id == t.id,
                }
            end
        end
        return items
    end, function(tpl)
        self:LoadTemplate(tpl)
    end, FRT.L.ROSTER_PICK_TPL)
    tplDropdown:SetPoint("LEFT", tplLbl, "RIGHT", 8, 0)
    self.tplDropdown = tplDropdown

    self.UpdateTemplateDropdownText = function()
        if self.tplDropdown and self.activeTpl then
            local prefix = self.activeTpl.isBuiltin and FRT.L.ROSTER_PREFIX_BUILTIN or FRT.L.ROSTER_PREFIX_CUSTOM
            self.tplDropdown:SetText(prefix .. (self.activeTpl.name or P("未命名", "Untitled")))
        end
    end

    -- Size quick switcher
    local sizes = { 10, 20, 25, 40 }
    local sx = 350
    local szSuffix = P("人", "m")
    for _, sz in ipairs(sizes) do
        local b = W.CreateButton(toolbar, sz .. szSuffix, 42, 24, function()
            if not self.activeTpl then return end
            local numG = math.ceil(sz / 5)
            self.activeTpl.size = sz
            self.activeTpl.groups = self.activeTpl.groups or {}
            while #self.activeTpl.groups < numG do
                local idx = #self.activeTpl.groups + 1
                self.activeTpl.groups[idx] = { title = idx .. "队", slots = {} }
            end
            while #self.activeTpl.groups > numG do
                table.remove(self.activeTpl.groups)
            end
            self:RefreshMatchAndUI()
        end, "default")
        b:SetPoint("TOPLEFT", sx, -8)
        sx = sx + 46
    end

    -- Right-side status text
    local scanStatus = W.CreateLabel(toolbar, FRT.L.ROSTER_SCAN_HINT, 10, Theme.COLORS.TEXT_DIM, "RIGHT")
    scanStatus:SetPoint("TOPRIGHT", -12, -13)
    self.scanStatus = scanStatus

    -- Second row action buttons
    local scanBtn = W.CreateButton(toolbar, FRT.L.ROSTER_BTN_SCAN, 78, 24, function()
        FRT.TalentScanner:ScanRaid(true)
    end, "default")
    scanBtn:SetPoint("TOPLEFT", 12, -40)

    local previewBtn = W.CreateButton(toolbar, FRT.L.ROSTER_BTN_PREVIEW, 96, 24, function()
        self:RefreshMatchAndUI()
        local moves = 0
        local members = FRT.TalentScanner:GetRaidMembers()
        _, moves = Matcher.BuildMovePlan(self.assignments, members)
        Compat.Print(P(
            "匹配完成：共需移动 " .. moves .. " 人，空缺槽位 " .. #self.missingSlots .. " 个，未分配 " .. #self.unassigned .. " 人。",
            "Matched: " .. moves .. " move(s), " .. #self.missingSlots .. " open slot(s), " .. #self.unassigned .. " unassigned."
        ))
    end, "default")
    previewBtn:SetPoint("LEFT", scanBtn, "RIGHT", 6, 0)

    local applyBtn = W.CreateButton(toolbar, FRT.L.ROSTER_BTN_APPLY, 98, 24, function()
        self:ApplyActiveTemplate()
    end, "accent")
    applyBtn:SetPoint("LEFT", previewBtn, "RIGHT", 6, 0)

    local captureBtn = W.CreateButton(toolbar, FRT.L.ROSTER_BTN_CAPTURE, 94, 24, function()
        self:ShowCaptureModal()
    end, "default")
    captureBtn:SetPoint("LEFT", applyBtn, "RIGHT", 6, 0)

    local saveBtn = W.CreateButton(toolbar, FRT.L.ROSTER_BTN_SAVE, 76, 24, function()
        if not self.activeTpl then return end
        if self.activeTpl.isBuiltin then
            self:ShowSaveAsModal(self.activeTpl)
        else
            local saved = FRT.DB:SaveCustomTemplate(self.activeTpl)
            self:LoadTemplate(saved)
            Compat.Print(P("已保存模板：「", "Saved template: \"") .. saved.name .. P("」", "\""))
        end
    end, "default")
    saveBtn:SetPoint("LEFT", captureBtn, "RIGHT", 6, 0)

    local mockBtn
    mockBtn = W.CreateDropdown(toolbar, 104, 24, function()
        local active = FRT.MockRaid and FRT.MockRaid:IsActive()
        local items = {
            { text = FRT.L.ROSTER_MOCK_HEADER, isHeader = true },
            { text = FRT.L.ROSTER_MOCK_10, value = "10" },
            { text = FRT.L.ROSTER_MOCK_20, value = "20" },
            { text = FRT.L.ROSTER_MOCK_40, value = "40" },
        }
        if active then
            items[#items + 1] = { text = FRT.L.ROSTER_MOCK_SHUFFLE, value = "shuffle" }
            items[#items + 1] = { text = FRT.L.ROSTER_MOCK_OFF, value = "off" }
        end
        return items
    end, function(val)
        if not FRT.MockRaid then
            Compat.Print("|cffff6666" .. P("模拟模块未加载，请同步插件后重启客户端。", "Mock module not loaded. Sync addon and restart client.") .. "|r")
            return
        end
        if val == "off" then
            FRT.MockRaid:Stop()
        elseif val == "shuffle" then
            FRT.MockRaid:Shuffle()
        else
            FRT.MockRaid:Start(tonumber(val) or 10)
            local tplId = (val == "40" and "tpl_onyxia_std") or (val == "20" and "tpl_hyjal_general") or "tpl_bd_general_prog"
            local tpl = DefaultTemplates:GetById(tplId)
            if tpl then self:LoadTemplate(tpl) end
        end
    end, FRT.L.ROSTER_BTN_MOCK)
    mockBtn:SetPoint("LEFT", saveBtn, "RIGHT", 6, 0)
    self.mockBtn = mockBtn

    FRT:RegisterCallback("FRT_MOCK_CHANGED", function(active, sz)
        if self.mockBtn then
            self.mockBtn:SetText(active and ("模拟中·" .. tostring(sz) .. "人") or "模拟测试")
            if active then
                local ar, ag, ab = Theme:GetAccent()
                Theme:SetBorderColor(self.mockBtn, ar, ag, ab, 0.85)
            else
                Theme:SetBorderColor(self.mockBtn, 1, 1, 1, 0.12)
            end
        end
        if self.scanStatus then
            if active then
                self.scanStatus:SetText("|cff38bdf8[模拟模式 · " .. tostring(sz) .. "人]|r 可直接测试扫专精与分队")
            else
                self.scanStatus:SetText("点击「刷新专精」读取全团天赋点数与职责")
            end
        end
    end)

    local announceBtn = W.CreateDropdown(toolbar, 94, 24, function()
        local out = { { text = P("- 选择通报频道 -", "- Announce To -"), isHeader = true } }
        for i = 1, #Compat.ANNOUNCE_CHANNELS do
            local ch = Compat.ANNOUNCE_CHANNELS[i]
            out[#out + 1] = {
                text = P(ch.labelZH, ch.labelEN),
                value = ch.key,
            }
        end
        return out
    end, function(chKey)
        local txt = ForeverBuffs.BuildGapAnnouncement(self.auditReport, self.activeTpl and self.activeTpl.name)
        Compat.SendChatLines(chKey, { txt })
    end, FRT.L.ROSTER_BTN_ANNOUNCE)
    announceBtn:SetPoint("TOPRIGHT", -12, -40)

    -- Third row: Native 1-5 intra-group ordering toggle
    FRT.DB.global.roster = FRT.DB.global.roster or { sortIntraGroup = true }
    local nativeSlotToggle = W.CreateToggle(toolbar, FRT.DB.global.roster.sortIntraGroup ~= false, function(v)
        FRT.DB.global.roster.sortIntraGroup = v
    end)
    nativeSlotToggle:SetPoint("TOPLEFT", 12, -70)

    local nativeSlotLbl = W.CreateLabel(toolbar, FRT.L.ROSTER_SORT_NATIVE_SLOT, 11, Theme.COLORS.TEXT_DIM)
    nativeSlotLbl:SetPoint("LEFT", nativeSlotToggle, "RIGHT", 6, 0)

    local nativeHint = W.CreateLabel(toolbar, P(
        "通过三步借位直接排好暴雪原生 1-1 ~ 8-5 顺位（兼容原生/EUI/ElvUI/Cell）",
        "Reorders real Blizzard 1-1~8-5 slots via 3-swap pivots (Blizzard/EUI/ElvUI/Cell)"
    ), 10, Theme.COLORS.TEXT_MUTED, "RIGHT")
    nativeHint:SetPoint("TOPRIGHT", -12, -73)

    -- Main Split: Left Group Grid Scroll + Right Pool/Buff Audit Panel
    local rightPanel = W.CreateCard(parent, 250, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    rightPanel:SetPoint("TOPRIGHT", 0, -104)
    rightPanel:SetPoint("BOTTOMRIGHT", 0, 0)
    self.rightPanel = rightPanel

    local rTabs = W.CreateSubTabs(rightPanel, {
        { key = "pool",  label = FRT.L.ROSTER_TAB_POOL },
        { key = "buffs", label = FRT.L.ROSTER_TAB_BUFFS },
    }, function(k)
        self.rightTab = k
        if FRT.DB and FRT.DB.global and FRT.DB.global.ui then
            FRT.DB.global.ui.lastRightTab = k
        end
        self:RenderRightPanel()
    end)
    rTabs:SetPoint("TOPLEFT", 6, -2)
    rTabs:SetPoint("TOPRIGHT", -6, -2)
    self.rightSubTabs = rTabs

    local rScroll = W.CreateScrollFrame(rightPanel)
    rScroll:SetPoint("TOPLEFT", 6, -40)
    rScroll:SetPoint("BOTTOMRIGHT", -6, 6)
    self.rightScroll = rScroll
    self.rightRows = {}

    local gridCard = W.CreateCard(parent, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    gridCard:SetPoint("TOPLEFT", 0, -104)
    gridCard:SetPoint("BOTTOMRIGHT", rightPanel, "BOTTOMLEFT", -10, 0)

    local gScroll = W.CreateScrollFrame(gridCard)
    gScroll:SetPoint("TOPLEFT", 8, -8)
    gScroll:SetPoint("BOTTOMRIGHT", -8, 8)
    self.gridScroll = gScroll
    self.groupCards = {}
end

function RosterUI:RenderGroups()
    if not self.gridScroll or not self.activeTpl then return end
    local content = self.gridScroll.content
    for i = 1, #self.groupCards do self.groupCards[i]:Hide() end

    local groups = self.activeTpl.groups or {}
    local availW = math.max(500, self.gridScroll:GetWidth() - 12)
    local cardW = math.floor((availW - 10) / 2)
    local cardH = 188

    for g = 1, #groups do
        local grp = groups[g]
        local col = (g - 1) % 2
        local row = math.floor((g - 1) / 2)

        local gc = self.groupCards[g]
        if not gc then
            gc = W.CreateCard(content, cardW, cardH, { 0.072, 0.064, 0.056, 0.96 }, Theme.COLORS.BORDER_LIGHT)
            gc.titleLabel = W.CreateLabel(gc, "", 12, Theme.COLORS.TEXT)
            gc.titleLabel:SetPoint("TOPLEFT", 10, -8)

            gc.manaBadge = W.CreateLabel(gc, "", 9, Theme.COLORS.TEXT_DIM, "RIGHT")
            gc.manaBadge:SetPoint("TOPRIGHT", -10, -9)

            gc.slots = {}
            for s = 1, 5 do
                local btn = CreateFrame("Button", nil, gc)
                btn:SetHeight(28)
                btn:SetPoint("TOPLEFT", 8, -28 - (s - 1) * 31)
                btn:SetPoint("TOPRIGHT", -8, -28 - (s - 1) * 31)
                btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                btn:RegisterForDrag("LeftButton")
                Theme:SetBackdrop(btn, Theme.COLORS.BG_SLOT, { 1, 1, 1, 0.06 }, 1)

                local numLbl = W.CreateLabel(btn, tostring(s), 10, Theme.COLORS.TEXT_MUTED)
                numLbl:SetPoint("LEFT", 6, 0)
                btn.numLbl = numLbl

                local specLbl = W.CreateLabel(btn, "", 11, Theme.COLORS.TEXT)
                specLbl:SetPoint("LEFT", 20, 0)
                btn.specLbl = specLbl

                local matchLbl = W.CreateLabel(btn, "", 10, Theme.COLORS.TEXT_DIM, "RIGHT")
                matchLbl:SetPoint("RIGHT", -6, 0)
                btn.matchLbl = matchLbl

                btn:SetScript("OnEnter", function(self)
                    local ar, ag, ab = Theme:GetAccent()
                    Theme:SetBorderColor(self, ar, ag, ab, 0.65)
                    if self.tooltipLines and #self.tooltipLines > 0 then
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        GameTooltip:SetText(self.tooltipLines[1], 1, 1, 1)
                        for i = 2, #self.tooltipLines do
                            GameTooltip:AddLine(self.tooltipLines[i], 0.85, 0.88, 0.92, true)
                        end
                        GameTooltip:Show()
                    end
                end)
                btn:SetScript("OnLeave", function(self)
                    Theme:SetBorderColor(self, 1, 1, 1, 0.06)
                    GameTooltip:Hide()
                end)
                btn:SetScript("OnDragStart", function(self)
                    RosterUI.dragFromSlot = { group = self.gIdx, pos = self.sIdx }
                end)
                btn:SetScript("OnReceiveDrag", function(self)
                    if RosterUI.dragFromSlot then
                        RosterUI:SwapTemplateSlots(RosterUI.dragFromSlot.group, RosterUI.dragFromSlot.pos, self.gIdx, self.sIdx)
                        RosterUI.dragFromSlot = nil
                    end
                end)
                btn:SetScript("OnClick", function(self, button)
                    if RosterUI.dragFromSlot then
                        RosterUI:SwapTemplateSlots(RosterUI.dragFromSlot.group, RosterUI.dragFromSlot.pos, self.gIdx, self.sIdx)
                        RosterUI.dragFromSlot = nil
                        return
                    end
                    local targetGrp = RosterUI.activeTpl and RosterUI.activeTpl.groups[self.gIdx]
                    if not targetGrp then return end
                    targetGrp.slots = targetGrp.slots or {}
                    if button == "RightButton" then
                        targetGrp.slots[self.sIdx] = nil
                        RosterUI:RefreshMatchAndUI()
                    else
                        W.ShowSlotPicker(self, targetGrp.slots[self.sIdx], function(newSlot)
                            targetGrp.slots[self.sIdx] = newSlot
                            RosterUI:RefreshMatchAndUI()
                        end)
                    end
                end)

                gc.slots[s] = btn
            end
            self.groupCards[g] = gc
        end

        gc:SetSize(cardW, cardH)
        gc:ClearAllPoints()
        gc:SetPoint("TOPLEFT", col * (cardW + 10), -row * (cardH + 10))
        gc.titleLabel:SetText(grp.title or (g .. "队"))

        local manaOk = self.auditReport and self.auditReport.counts and self.auditReport.counts.partyManaSpring[g]
        local manaNeed = self.auditReport and self.auditReport.counts and self.auditReport.counts.partyNeedsMana[g]
        if manaOk then
            gc.manaBadge:SetText("|cff34d399回蓝图腾|r " .. Compat.ICON_OK)
        elseif manaNeed then
            gc.manaBadge:SetText(Compat.ICON_WARN .. " |cfffbbf24缺萨满回蓝|r")
        else
            gc.manaBadge:SetText("|cff888888物理/无回蓝需求|r")
        end

        grp.slots = grp.slots or {}
        for s = 1, 5 do
            local btn = gc.slots[s]
            btn.gIdx = g
            btn.sIdx = s
            local slot = grp.slots[s]
            local slotIdx = (g - 1) * 5 + s
            local assigned = self.assignments[slotIdx]
            local slotText, slotHex = SpecRules.FormatSlotLabel(slot)

            btn.specLbl:SetText("|c" .. slotHex .. slotText .. "|r")
            btn.tooltipLines = {}

            if assigned and assigned.member then
                local m = assigned.member
                local iconTex = m.icon and (Compat.FormatIcon(m.icon, 13) .. " ") or ""
                local _, _, _, mHex = Compat.GetClassColor(m.class)
                local srcHex = GetSourceBadgeColor(m.source)
                btn.specLbl:SetText(iconTex .. "|c" .. slotHex .. slotText .. "|r")
                btn.matchLbl:SetText("|c" .. mHex .. m.shortName .. "|r |c" .. srcHex .. "[" .. (m.sourceLabel or "?") .. "]|r")
                btn.tooltipLines = {
                    m.name .. " (" .. (m.specName or Compat.GetClassName(m.class)) .. ")",
                    "识别来源: " .. (m.sourceLabel or "未知"),
                    "依据: " .. (m.detailText or "无"),
                    "当前小队: " .. m.subgroup .. "队 -> 目标: " .. g .. "队",
                    "左键修改槽位 · 右键清空 · 拖动互换",
                }
            elseif slot and slot.kind then
                btn.matchLbl:SetText("|cfff87171空缺|r")
                btn.tooltipLines = {
                    "槽位要求: " .. slotText,
                    "当前团队暂无匹配的未分配成员",
                    "左键修改槽位 · 右键清空",
                }
            else
                btn.matchLbl:SetText("|cff555555点击设置|r")
                btn.tooltipLines = { "空槽位", "左键选择专精/职业/职责/玩家" }
            end
        end

        gc:Show()
    end

    local totalRows = math.ceil(#groups / 2)
    content:SetHeight(totalRows * (cardH + 10) + 12)
    self.gridScroll:UpdateThumb()
end

function RosterUI:SwapTemplateSlots(g1, s1, g2, s2)
    if not self.activeTpl or (g1 == g2 and s1 == s2) then return end
    local grp1 = self.activeTpl.groups[g1]
    local grp2 = self.activeTpl.groups[g2]
    if not grp1 or not grp2 then return end
    grp1.slots = grp1.slots or {}
    grp2.slots = grp2.slots or {}
    local tmp = grp1.slots[s1]
    grp1.slots[s1] = grp2.slots[s2]
    grp2.slots[s2] = tmp
    self:RefreshMatchAndUI()
end

function RosterUI:RenderRightPanel()
    if not self.rightScroll then return end
    local content = self.rightScroll.content
    for i = 1, #self.rightRows do self.rightRows[i]:Hide() end

    local y = 0
    local rowIdx = 0
    local function AcquireRow(h)
        rowIdx = rowIdx + 1
        local r = self.rightRows[rowIdx]
        if not r then
            r = CreateFrame("Button", nil, content)
            r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            r.lbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT)
            r.lbl:SetPoint("LEFT", 6, 0)
            r.sub = W.CreateLabel(r, "", 9, Theme.COLORS.TEXT_DIM, "RIGHT")
            r.sub:SetPoint("RIGHT", -6, 0)
            self.rightRows[rowIdx] = r
        end
        r:SetHeight(h or 24)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -y)
        r:SetPoint("TOPRIGHT", -6, -y)
        r:SetScript("OnClick", nil)
        r:SetScript("OnEnter", nil)
        r:SetScript("OnLeave", nil)
        Theme:SetBackdrop(r, (rowIdx % 2 == 1) and Theme.COLORS.BG_ROW_ODD or Theme.COLORS.BG_ROW_EVEN, { 1, 1, 1, 0.03 }, 1)
        r:Show()
        y = y + (h or 24) + 2
        return r
    end

    if self.rightTab == "pool" then
        local hdr = AcquireRow(20)
        hdr.lbl:SetText("|cff9ca3af未分配成员 (" .. #self.unassigned .. ")|r")
        hdr.sub:SetText("右键锁专精")

        for _, m in ipairs(self.unassigned) do
            local r = AcquireRow(26)
            local _, _, _, cHex = Compat.GetClassColor(m.class)
            r.lbl:SetText("|c" .. cHex .. m.shortName .. "|r · " .. (m.specShort or ""))
            r.sub:SetText("|c" .. GetSourceBadgeColor(m.source) .. "[" .. (m.sourceLabel or "?") .. "]|r")
            r:SetScript("OnClick", function(selfBtn, button)
                if button == "RightButton" then
                    local menu = { { text = "临时锁定「" .. m.shortName .. "」专精：", isHeader = true } }
                    local specs = SpecRules.GetSpecsForClass(m.class)
                    for _, info in ipairs(specs) do
                        menu[#menu + 1] = {
                            text = info.name,
                            value = info.key,
                            selected = (m.specKey == info.key and m.source == "manual"),
                            onClick = function(val)
                                FRT.DB:SetManualSpec(m.name, val)
                                RosterUI:RefreshMatchAndUI()
                            end,
                        }
                    end
                    menu[#menu + 1] = {
                        text = "清除手动锁定（恢复自动识别）",
                        onClick = function()
                            FRT.DB:SetManualSpec(m.name, nil)
                            RosterUI:RefreshMatchAndUI()
                        end,
                    }
                    W.ShowMenu(selfBtn, menu, 190)
                end
            end)
        end

        local members = FRT.TalentScanner:GetRaidMembers()
        local hdr2 = AcquireRow(20)
        hdr2.lbl:SetText("|cff9ca3af全团已识别概览 (" .. #members .. ")|r")
        hdr2.sub:SetText("")

        local tC, hC, dC = 0, 0, 0
        for _, m in ipairs(members) do
            if m.role == "TANK" then tC = tC + 1
            elseif m.role == "HEALER" then hC = hC + 1
            else dC = dC + 1 end
        end
        local stat = AcquireRow(24)
        stat.lbl:SetText(string.format("坦克 %d · 治疗 %d · DPS %d", tC, hC, dC))
        stat.sub:SetText("L1天赋优先")
    else
        local rep = self.auditReport
        if rep then
            local c = rep.counts
            local sum = AcquireRow(24)
            sum.lbl:SetText(string.format("配置 %d人 (%dT / %dN / %dDPS)", c.total, c.tanks, c.healers, c.dps))
            sum.sub:SetText("无限服规则")

            local h1 = AcquireRow(20)
            h1.lbl:SetText("|cff9ca3af全团增益 (Buff)|r")
            h1.sub:SetText("")
            for _, b in ipairs(rep.buffs) do
                local r = AcquireRow(23)
                local col = (b.status == "ok" and "ff34d399") or (b.status == "warn" and "fffbbf24") or "fff87171"
                local mark = (b.status == "ok" and Compat.ICON_OK) or (b.status == "warn" and Compat.ICON_WARN) or Compat.ICON_MISS
                r.lbl:SetText(mark .. " " .. b.name)
                r.sub:SetText("|c" .. col .. b.detail .. "|r")
            end

            local h2 = AcquireRow(20)
            h2.lbl:SetText("|cff9ca3af首领减益与冲突|r")
            h2.sub:SetText("")
            for _, d in ipairs(rep.debuffs) do
                local r = AcquireRow(23)
                local col = (d.status == "ok" and "ff34d399") or (d.status == "warn" and "fffbbf24") or "fff87171"
                local mark = (d.status == "ok" and Compat.ICON_OK) or (d.status == "warn" and Compat.ICON_WARN) or Compat.ICON_MISS
                r.lbl:SetText(mark .. " " .. d.name)
                r.sub:SetText("|c" .. col .. d.detail .. "|r")
            end

            if #rep.manaWarnings > 0 then
                local h3 = AcquireRow(20)
                h3.lbl:SetText("|cfffbbf24小队回蓝提示|r")
                h3.sub:SetText("")
                for _, mw in ipairs(rep.manaWarnings) do
                    local r = AcquireRow(22)
                    r.lbl:SetText("|cfffbbf24! " .. mw .. "|r")
                    r.sub:SetText("")
                end
            end
        end
    end

    content:SetHeight(y + 8)
    self.rightScroll:UpdateThumb()
end

-- Sub-tab 2: Built-in Generic & Boss Templates
function RosterUI:BuildBuiltinsTab(parent)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(32)
    bar:SetPoint("TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", 0, 0)

    local filters = {
        { "all",          FRT.L.ALL },
        { "barrow_deeps", FRT.L.RAID_BARROW_DEEPS_FULL },
        { "hyjal",        FRT.L.RAID_HYJAL_FULL },
        { "onyxia",       FRT.L.RAID_ONYXIA_FULL },
    }
    local filterBtns = {}
    local function UpdateFilterVisual()
        local ar, ag, ab = Theme:GetAccent()
        for _, fb in ipairs(filterBtns) do
            if fb.raidKey == self.presetRaidFilter then
                Theme:SetBorderColor(fb, ar, ag, ab, 0.90)
                Theme:SetBGColor(fb, ar, ag, ab, 0.16)
            else
                Theme:SetBorderColor(fb, 1, 1, 1, 0.12)
                Theme:SetBGColor(fb, 0.08, 0.072, 0.065, 0.90)
            end
        end
    end

    local x = 0
    for _, f in ipairs(filters) do
        local w = (f[1] == "all") and 62 or 126
        local b = W.CreateButton(bar, f[2], w, 26, function()
            self.presetRaidFilter = f[1]
            UpdateFilterVisual()
            self:RefreshBuiltinsList()
        end, "default")
        b.raidKey = f[1]
        b:SetPoint("LEFT", x, 0)
        filterBtns[#filterBtns + 1] = b
        x = x + w + 6
    end
    UpdateFilterVisual()

    local searchBox = W.CreateEditBox(bar, 200, 26, FRT.L.ROSTER_SEARCH_BOSS)
    searchBox:SetPoint("RIGHT", 0, 0)
    searchBox.onTextChanged = function(q)
        self.presetSearchQuery = q or ""
        self:RefreshBuiltinsList()
    end

    local sf = W.CreateScrollFrame(parent)
    sf:SetPoint("TOPLEFT", 0, -40)
    sf:SetPoint("BOTTOMRIGHT", 0, 0)
    self.builtinScroll = sf
    self.builtinCards = {}

    self.RefreshBuiltinsList = function()
        for i = 1, #self.builtinCards do self.builtinCards[i]:Hide() end
        local list = DefaultTemplates:GetByRaid(self.presetRaidFilter, self.presetSearchQuery)
        local y = 0
        for i, tpl in ipairs(list) do
            local card = self.builtinCards[i]
            if not card then
                card = W.CreateCard(sf.content, nil, 90, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER_LIGHT)
                card.nameLbl = W.CreateLabel(card, "", 13, Theme.COLORS.TEXT)
                card.nameLbl:SetPoint("TOPLEFT", 14, -10)
                card.tagLbl = W.CreateLabel(card, "", 10, Theme.COLORS.INFO)
                card.tagLbl:SetPoint("LEFT", card.nameLbl, "RIGHT", 10, 0)
                card.mechLbl = W.CreateLabel(card, "", 10, Theme.COLORS.OK)
                card.mechLbl:SetPoint("TOPLEFT", 14, -30)
                card.mechLbl:SetPoint("TOPRIGHT", -220, -30)
                card.mechLbl:SetJustifyH("LEFT")
                card.descLbl = W.CreateLabel(card, "", 10, Theme.COLORS.TEXT_DIM)
                card.descLbl:SetPoint("TOPLEFT", 14, -48)
                card.descLbl:SetPoint("TOPRIGHT", -220, -48)
                card.descLbl:SetJustifyH("LEFT")
                card.summaryLbl = W.CreateLabel(card, "", 10, Theme.COLORS.TEXT_MUTED)
                card.summaryLbl:SetPoint("BOTTOMLEFT", 14, 9)

                card.useBtn = W.CreateButton(card, FRT.L.ROSTER_BTN_LOAD, 82, 26, nil, "accent")
                card.useBtn:SetPoint("RIGHT", -112, 0)
                card.copyBtn = W.CreateButton(card, FRT.L.ROSTER_BTN_COPY_MINE, 92, 26, nil, "default")
                card.copyBtn:SetPoint("RIGHT", -12, 0)
                self.builtinCards[i] = card
            end
            card:SetPoint("TOPLEFT", 0, -y)
            card:SetPoint("TOPRIGHT", -8, -y)
            card.nameLbl:SetText(tpl.name)
            card.tagLbl:SetText("[" .. (tpl.tag or (tpl.size .. P("人", "m"))) .. "]")
            card.mechLbl:SetText(tpl.mechHint or "")
            card.descLbl:SetText(tpl.desc or "")
            local rep = ForeverBuffs.EvaluateComposition(tpl.groups, nil)
            card.summaryLbl:SetText(P(
                string.format("预设 %dT / %dN / %dDPS  |  缺口增益: %d", rep.counts.tanks, rep.counts.healers, rep.counts.dps, #rep.missing),
                string.format("Preset %dT / %dH / %dDPS  |  Missing Buffs: %d", rep.counts.tanks, rep.counts.healers, rep.counts.dps, #rep.missing)
            ))

            card.useBtn:SetScript("OnClick", function()
                self:LoadTemplate(tpl)
                self.subTabs:SetActive("current")
                self:SwitchSubTab("current")
            end)
            card.copyBtn:SetScript("OnClick", function()
                self:ShowSaveAsModal(tpl)
            end)
            card:Show()
            y = y + 98
        end
        sf.content:SetHeight(math.max(120, y + 10))
        sf:UpdateThumb()
    end
end

-- Sub-tab 3: User Custom Templates
function RosterUI:BuildCustomTab(parent)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(32)
    bar:SetPoint("TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", 0, 0)

    local newBtn = W.CreateButton(bar, FRT.L.ROSTER_BTN_NEW, 112, 26, function()
        local tpl = FRT.DB:CreateEmptyTemplate(P("新自定义阵容", "New Custom Roster"), 10, P("自定义", "Custom"))
        local saved = FRT.DB:SaveCustomTemplate(tpl)
        self:LoadTemplate(saved)
        self.subTabs:SetActive("current")
        self:SwitchSubTab("current")
    end, "accent")
    newBtn:SetPoint("LEFT", 0, 0)

    local capBtn = W.CreateButton(bar, FRT.L.ROSTER_BTN_CAPTURE, 100, 26, function()
        self:ShowCaptureModal()
    end, "default")
    capBtn:SetPoint("LEFT", newBtn, "RIGHT", 8, 0)

    local impBtn = W.CreateButton(bar, FRT.L.ROSTER_BTN_IMPORT, 96, 26, function()
        self:ShowImportModal()
    end, "default")
    impBtn:SetPoint("LEFT", capBtn, "RIGHT", 8, 0)

    local sf = W.CreateScrollFrame(parent)
    sf:SetPoint("TOPLEFT", 0, -40)
    sf:SetPoint("BOTTOMRIGHT", 0, 0)
    self.customScroll = sf
    self.customCards = {}

    local emptyLbl = W.CreateLabel(sf.content, FRT.L.ROSTER_CUSTOM_EMPTY, 12, Theme.COLORS.TEXT_DIM, "CENTER")
    emptyLbl:SetPoint("TOP", 0, -60)
    self.customEmptyLbl = emptyLbl

    self.RefreshCustomList = function()
        for i = 1, #self.customCards do self.customCards[i]:Hide() end
        local list = FRT.DB:GetCustomTemplates()
        self.customEmptyLbl:SetShown(#list == 0)
        local y = 0
        for i, tpl in ipairs(list) do
            local card = self.customCards[i]
            if not card then
                card = W.CreateCard(sf.content, nil, 72, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER_LIGHT)
                card.nameLbl = W.CreateLabel(card, "", 13, Theme.COLORS.TEXT)
                card.nameLbl:SetPoint("TOPLEFT", 14, -12)
                card.metaLbl = W.CreateLabel(card, "", 10, Theme.COLORS.TEXT_DIM)
                card.metaLbl:SetPoint("TOPLEFT", 14, -36)

                card.delBtn = W.CreateButton(card, FRT.L.DELETE, 54, 24, nil, "danger")
                card.delBtn:SetPoint("RIGHT", -10, 0)
                card.shareBtn = W.CreateButton(card, FRT.L.SHARE, 54, 24, nil, "default")
                card.shareBtn:SetPoint("RIGHT", card.delBtn, "LEFT", -6, 0)
                card.expBtn = W.CreateButton(card, FRT.L.EXPORT, 54, 24, nil, "default")
                card.expBtn:SetPoint("RIGHT", card.shareBtn, "LEFT", -6, 0)
                card.dupBtn = W.CreateButton(card, FRT.L.DUPLICATE, 54, 24, nil, "default")
                card.dupBtn:SetPoint("RIGHT", card.expBtn, "LEFT", -6, 0)
                card.loadBtn = W.CreateButton(card, FRT.L.ROSTER_BTN_EDIT_APPLY, 78, 24, nil, "accent")
                card.loadBtn:SetPoint("RIGHT", card.dupBtn, "LEFT", -6, 0)
                self.customCards[i] = card
            end
            card:SetPoint("TOPLEFT", 0, -y)
            card:SetPoint("TOPRIGHT", -8, -y)
            card.nameLbl:SetText(tpl.name or "未命名模板")
            card.metaLbl:SetText(string.format("%d人 · %s · %d个小队", tpl.size or 10, tpl.tag or "自定义", #(tpl.groups or {})))

            card.loadBtn:SetScript("OnClick", function()
                self:LoadTemplate(tpl)
                self.subTabs:SetActive("current")
                self:SwitchSubTab("current")
            end)
            card.dupBtn:SetScript("OnClick", function()
                FRT.DB:DuplicateTemplate(tpl)
            end)
            card.expBtn:SetScript("OnClick", function()
                self:ShowExportModal(tpl)
            end)
            card.shareBtn:SetScript("OnClick", function()
                local enc = Serializer.Encode(tpl)
                local ok, msg = FRT.Comm:ShareTemplateString(enc, tpl.name)
                Compat.Print(msg or (ok and "已分享" or "分享失败"))
            end)
            card.delBtn:SetScript("OnClick", function()
                FRT.DB:DeleteCustomTemplate(tpl.id)
            end)
            card:Show()
            y = y + 80
        end
        sf.content:SetHeight(math.max(120, y + 10))
        sf:UpdateThumb()
    end
end

-- Sub-tab 4: Spec Recognition Rules (EllesmereUI horizontal setting rows)
function RosterUI:BuildRulesTab(parent)
    local sf = W.CreateScrollFrame(parent)
    sf:SetAllPoints()
    local c = sf.content
    local sr = FRT.DB.global.specRules
    local y = 0

    local function AddHeader(text)
        local h = W.CreateSectionHeader(c, text)
        h:SetPoint("TOPLEFT", 0, -y)
        h:SetPoint("TOPRIGHT", -8, -y)
        y = y + 28
    end

    local function AddRow(title, subtitle, ctrl, idx)
        local r = W.CreateSettingRow(c, title, subtitle, ctrl, idx, 48)
        r:SetPoint("TOPLEFT", 0, -y)
        r:SetPoint("TOPRIGHT", -8, -y)
        y = y + 50
    end

    AddHeader("德鲁伊 · 野性战斗 (熊T / 猫德) 天赋判定")
    AddRow(
        "熊T · 自然反射 (SpellID: 417051) 点数阈值",
        "野性为主系且自然反射 >= 此点数时判为熊T；默认 5 点（满点）",
        W.CreateSlider(c, 180, 1, 5, 1, sr.bearNaturalReactionMinRank or 5, function(v)
            sr.bearNaturalReactionMinRank = v
            self:RefreshMatchAndUI()
        end), 1
    )
    AddRow(
        "猫德 · 撕碎攻击 (SpellID: 16966) 点数阈值",
        "未满足熊T条件时，撕碎攻击 >= 此点数判为猫德；否则回退职责",
        W.CreateSlider(c, 180, 1, 3, 1, sr.catShreddingMinRank or 3, function(v)
            sr.catShreddingMinRank = v
            self:RefreshMatchAndUI()
        end), 2
    )

    y = y + 8
    AddHeader("其他混合职业与兜底策略")
    AddRow(
        "战士 · 检测狂暴T (Fury-Prot)",
        "武器/狂暴为主系但防护 >= 15点 且点了挑衅3/破釜/盾猛 时判为防战",
        W.CreateToggle(c, sr.detectFuryProtWarrior ~= false, function(v)
            sr.detectFuryProtWarrior = v
            self:RefreshMatchAndUI()
        end), 1
    )
    AddRow(
        "圣骑士 · 检测混合防骑",
        "神圣/惩戒为主系但点了神圣之盾(20925)或强化正义之怒3时判为防骑",
        W.CreateToggle(c, sr.detectHybridProtPaladin ~= false, function(v)
            sr.detectHybridProtPaladin = v
            self:RefreshMatchAndUI()
        end), 2
    )
    AddRow(
        "萨满 · 检测增强萨满T",
        "增强系点出预知3+坚韧5+灵魂武器1 或 团队职责标为坦克 时判为萨满T",
        W.CreateToggle(c, sr.detectShamanTank ~= false, function(v)
            sr.detectShamanTank = v
            self:RefreshMatchAndUI()
        end), 3
    )
    AddRow(
        "脱战光环辅助提示 (L2)",
        "未扫到天赋时参考熊形态/正义之怒/暗影形态做临时推测",
        W.CreateToggle(c, sr.useAuraHints ~= false, function(v)
            sr.useAuraHints = v
            self:RefreshMatchAndUI()
        end), 4
    )
    AddRow(
        "职责兜底 (L3)",
        "超出观察距离或无法读取天赋时，回退使用团队框架职责(T/奶/DPS)",
        W.CreateToggle(c, sr.useRoleFallback ~= false, function(v)
            sr.useRoleFallback = v
            self:RefreshMatchAndUI()
        end), 5
    )

    y = y + 8
    AddHeader("实时诊断测试（验证你的天赋读取结果）")
    local diagCard = W.CreateCard(c, nil, 74, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER_LIGHT)
    diagCard:SetPoint("TOPLEFT", 0, -y)
    diagCard:SetPoint("TOPRIGHT", -8, -y)
    local diagText = W.CreateLabel(diagCard, "点击右侧按钮查看当前角色或目标的三系点数与标志天赋读取结果。", 11, Theme.COLORS.TEXT_DIM)
    diagText:SetPoint("LEFT", 14, 0)
    diagText:SetPoint("RIGHT", -200, 0)
    diagText:SetJustifyH("LEFT")

    local function FormatDiagResult(d, errNote)
        if not d then
            if errNote then
                return "|cfffbbf24" .. errNote .. "|r"
            end
            return P("目标不存在或尚无缓存数据。", "Target not found or no cached data.")
        end
        local spList = {}
        for sid, rk in pairs(d.spellRanks or {}) do
            spList[#spList + 1] = SpecRules.GetSpellDisplayName(sid) .. "(" .. tostring(rk) .. ")"
        end
        local txt = string.format(
            P(
                "%s · 判定: |cff34d399%s|r [%s]  三系点数: %s  标志天赋: %s",
                "%s - Spec: |cff34d399%s|r [%s]  Trees: %s  Signatures: %s"
            ),
            d.name or "?",
            d.result and d.result.name or "?",
            d.result and d.result.sourceLabel or "?",
            (d.result and d.result.treeSummary ~= "" and d.result.treeSummary) or P("未读取", "Unscanned"),
            (#spList > 0 and table.concat(spList, ", ")) or P("无命中", "None")
        )
        if errNote then
            txt = txt .. "  |cfffbbf24(" .. errNote .. ")|r"
        end
        return txt
    end

    local function RunDiag(unit)
        if unit == "player" then
            FRT.TalentScanner:ScanPlayer()
            diagText:SetText(FormatDiagResult(FRT.TalentScanner:InspectUnitDiagnostic("player"), nil))
            return
        end
        local targetName = UnitExists("target") and (Compat.NormalizeName(UnitName("target")) or "") or ""
        diagText:SetText(
            P("正在观察目标天赋: ", "Inspecting target talents: ")
            .. (targetName ~= "" and targetName or "...")
        )
        FRT.TalentScanner:InspectUnitNow("target", function(d, err)
            diagText:SetText(FormatDiagResult(d, err))
        end)
    end

    local selfBtn = W.CreateButton(diagCard, P("测自己", "Test Self"), 74, 26, function() RunDiag("player") end, "accent")
    selfBtn:SetPoint("RIGHT", -92, 0)
    local tgtBtn = W.CreateButton(diagCard, P("测目标", "Test Target"), 74, 26, function() RunDiag("target") end, "default")
    tgtBtn:SetPoint("RIGHT", -12, 0)
    y = y + 86

    AddHeader("自定义 SpellID 识别规则（可选扩展）")
    local addCard = W.CreateCard(c, nil, 46, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    addCard:SetPoint("TOPLEFT", 0, -y)
    addCard:SetPoint("TOPRIGHT", -8, -y)
    local spBox = W.CreateEditBox(addCard, 110, 26, "SpellID")
    spBox:SetPoint("LEFT", 10, 0)
    local rkBox = W.CreateEditBox(addCard, 72, 26, "最少点数")
    rkBox:SetPoint("LEFT", spBox, "RIGHT", 8, 0)
    rkBox:SetText("1")
    local pickedSpec = "DRUID_BEAR"
    local specBtn
    specBtn = W.CreateDropdown(addCard, 140, 26, function()
        local items = {}
        for _, key in ipairs(SpecRules.SPEC_ORDER) do
            local info = SpecRules.SPECS[key]
            items[#items + 1] = {
                text = Compat.GetClassName(info.class) .. " · " .. info.name,
                value = key,
                selected = (pickedSpec == key),
            }
        end
        return items
    end, function(val, item)
        pickedSpec = val
        specBtn:SetText(item.text or SpecRules.GetSpecName(val))
    end, "德鲁伊 · 熊T")
    specBtn:SetPoint("LEFT", rkBox, "RIGHT", 8, 0)
    local addRuleBtn = W.CreateButton(addCard, "+ 添加规则", 88, 26, function()
        local sid = tonumber(spBox:GetText())
        local mr = tonumber(rkBox:GetText()) or 1
        if not sid then
            Compat.Print("请输入有效的数字 SpellID。")
            return
        end
        sr.customRules = sr.customRules or {}
        sr.customRules[#sr.customRules + 1] = { spellID = sid, minRank = mr, specKey = pickedSpec }
        if FRT.TalentScanner and FRT.TalentScanner.InvalidateWatchedCache then
            FRT.TalentScanner:InvalidateWatchedCache()
        end
        spBox:SetText("")
        self:RefreshCustomRulesList()
        self:RefreshMatchAndUI()
    end, "accent")
    addRuleBtn:SetPoint("LEFT", specBtn, "RIGHT", 8, 0)
    y = y + 54

    local rulesContainer = CreateFrame("Frame", nil, c)
    rulesContainer:SetPoint("TOPLEFT", 0, -y)
    rulesContainer:SetPoint("TOPRIGHT", -8, -y)
    rulesContainer:SetHeight(160)
    self.customRuleRows = {}

    self.RefreshCustomRulesList = function()
        for i = 1, #self.customRuleRows do self.customRuleRows[i]:Hide() end
        local rules = sr.customRules or {}
        for i, rule in ipairs(rules) do
            local row = self.customRuleRows[i]
            if not row then
                row = W.CreateCard(rulesContainer, nil, 30, Theme.COLORS.BG_ROW_ODD, Theme.COLORS.BORDER)
                row.lbl = W.CreateLabel(row, "", 11, Theme.COLORS.TEXT)
                row.lbl:SetPoint("LEFT", 12, 0)
                row.delBtn = W.CreateButton(row, "删除", 54, 20, nil, "danger")
                row.delBtn:SetPoint("RIGHT", -8, 0)
                self.customRuleRows[i] = row
            end
            row:SetPoint("TOPLEFT", 0, -(i - 1) * 34)
            row:SetPoint("TOPRIGHT", 0, -(i - 1) * 34)
            row.lbl:SetText(string.format("SpellID: %s  点数 >= %s  ->  %s", tostring(rule.spellID), tostring(rule.minRank), SpecRules.GetSpecName(rule.specKey)))
            row.delBtn:SetScript("OnClick", function()
                table.remove(sr.customRules, i)
                if FRT.TalentScanner and FRT.TalentScanner.InvalidateWatchedCache then
                    FRT.TalentScanner:InvalidateWatchedCache()
                end
                self:RefreshCustomRulesList()
                self:RefreshMatchAndUI()
            end)
            row:Show()
        end
        c:SetHeight(y + math.max(80, #rules * 34 + 30))
        sf:UpdateThumb()
    end

    c:SetHeight(y + 120)
    sf:UpdateThumb()
end
