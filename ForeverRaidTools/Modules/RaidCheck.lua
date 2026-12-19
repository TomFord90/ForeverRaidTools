local _, FRT = ...

local RaidCheck = {}
FRT.RaidCheck = RaidCheck

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

local MANA_CLASSES = {
    MAGE = true, WARLOCK = true, PRIEST = true, SHAMAN = true, PALADIN = true, DRUID = true, HUNTER = true,
}

local function IsManaClass(classToken)
    return (classToken and MANA_CLASSES[classToken]) == true
end

-- Verified WoW Forever buff spell IDs (sourced from EllesmereUI_BuffPresets.lua)
local BUFF_FAMILIES = {
    { key = "fort", nameZH = "耐力", nameEN = "Fort", labelZH = "真言术：韧", labelEN = "Power Word: Fortitude", ids = {
        [1243]=true,[1244]=true,[1245]=true,[2791]=true,[10937]=true,[10938]=true,
        [21562]=true,[21564]=true,[450086]=true,
    }},
    { key = "mark", nameZH = "爪子", nameEN = "MotW", labelZH = "野性印记", labelEN = "Mark of the Wild", ids = {
        [1126]=true,[5232]=true,[6756]=true,[5234]=true,[8907]=true,[9884]=true,[9885]=true,
        [21849]=true,[21850]=true,
    }},
    { key = "ai", nameZH = "智力", nameEN = "Int", labelZH = "奥术智慧", labelEN = "Arcane Intellect", manaOnly = true, ids = {
        [1459]=true,[1460]=true,[1461]=true,[10156]=true,[10157]=true,[23028]=true,
    }},
    { key = "spirit", nameZH = "精神", nameEN = "Spirit", labelZH = "神圣之灵", labelEN = "Divine Spirit", manaOnly = true, ids = {
        [14752]=true,[14818]=true,[14819]=true,[27841]=true,[27681]=true,
    }},
    { key = "kings", nameZH = "王者", nameEN = "Kings", labelZH = "王者祝福", labelEN = "Blessing of Kings", ids = {
        [20217]=true,[25898]=true,[1213408]=true,
    }},
    { key = "might_wis", nameZH = "力量/回蓝", nameEN = "Might/Wis", labelZH = "力量/智慧祝福(回蓝)", labelEN = "Might / Wisdom", ids = {
        [19740]=true,[19834]=true,[19835]=true,[19836]=true,[19837]=true,[19838]=true,[25291]=true,[25782]=true,[25916]=true,
        [19742]=true,[19850]=true,[19852]=true,[19853]=true,[19854]=true,[25290]=true,[25894]=true,[25918]=true,
    }},
}

local CHECK_ITEMS = {
    { key = "flask", nameZH = "合剂/药剂", nameEN = "Flask/Elixir" },
    { key = "food",  nameZH = "食物",      nameEN = "Food" },
}
for _, fam in ipairs(BUFF_FAMILIES) do
    CHECK_ITEMS[#CHECK_ITEMS + 1] = fam
end

local FLASK_IDS = {
    [17626]=true,[17627]=true,[17628]=true,[17629]=true,
    [17538]=true,[17539]=true,[17535]=true,[11474]=true,[11348]=true,[11371]=true,
    [11405]=true,[11406]=true,[26276]=true,[21920]=true,
    [1213886]=true,[1213892]=true,[1213901]=true,[1213897]=true,[1213904]=true,[1213914]=true,
}

local FOOD_IDS = {
    [18192]=true,[24799]=true,[18194]=true,[22730]=true,[25661]=true,[18141]=true,[18125]=true,
    [22790]=true,[22789]=true,[25804]=true,[18222]=true,[19705]=true,[19706]=true,[19708]=true,
    [19709]=true,[19710]=true,[19711]=true,[24870]=true,[25694]=true,[25941]=true,
}

RaidCheck.results = {}
RaidCheck.rows = {}

local function ScanUnitBuffs(unit)
    local found = { flask = false, food = false, buffs = {} }
    if not unit or not UnitExists(unit) then return found end
    if not _G.C_UnitAuras or type(_G.C_UnitAuras.GetBuffDataByIndex) ~= "function" then return found end

    for i = 1, 40 do
        local ok, aura = pcall(_G.C_UnitAuras.GetBuffDataByIndex, unit, i, "HELPFUL")
        if not ok or not aura then break end
        local sid = Compat.SafeValue(aura.spellId)
        local nm = Compat.SafeValue(aura.name) or ""
        if sid then
            if FLASK_IDS[sid] then found.flask = true end
            if FOOD_IDS[sid] then found.food = true end
            for _, fam in ipairs(BUFF_FAMILIES) do
                if fam.ids[sid] then found.buffs[fam.key] = true end
            end
        end
        -- Fallback name check for any Forever-new consumable IDs
        if type(nm) == "string" and nm ~= "" then
            if not found.flask and (nm:find("合剂") or nm:find("药剂") or nm:find("Flask") or nm:find("Elixir")) then
                found.flask = true
            end
            if not found.food and (nm:find("进食充分") or nm:find("Well Fed")) then
                found.food = true
            end
        end
    end
    return found
end

function RaidCheck:Init()
    FRT.MainFrame:RegisterPage({
        key = "check",
        title = FRT.L.PAGE_CHECK,
        section = "core",
        build = function(parent) self:BuildUI(parent) end,
        onShow = function() self:RunCheck(false) end,
    })

    FRT:RegisterEvent("READY_CHECK", function()
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.raidCheck
        if cfg and cfg.autoScanOnReadyCheck ~= false and not Compat.InCombat() then
            if FRT.MainFrame and FRT.MainFrame.frame and FRT.MainFrame.frame:IsShown() and FRT.MainFrame.activeKey == "check" then
                self:RunCheck(false)
            end
        end
    end)
end

function RaidCheck:FormatSelectedItems(itemsMap)
    local picked = {}
    if type(itemsMap) == "table" then
        for i = 1, #CHECK_ITEMS do
            local it = CHECK_ITEMS[i]
            if itemsMap[it.key] then
                picked[#picked + 1] = P(it.nameZH, it.nameEN)
            end
        end
    end
    if #picked == 0 then
        return P("请勾选通报项...", "Select buffs...")
    elseif #picked == #CHECK_ITEMS then
        return P("全部 (" .. #CHECK_ITEMS .. "项)", "All (" .. #CHECK_ITEMS .. ")")
    elseif #picked <= 2 then
        return table.concat(picked, ", ")
    end
    return picked[1] .. ", " .. picked[2] .. " +" .. (#picked - 2)
end

local function ComputeRowHasMissing(res, itemsMap)
    if type(itemsMap) ~= "table" then
        return (not res.flask) or (not res.food)
    end
    if itemsMap.flask and not res.flask then return true end
    if itemsMap.food and not res.food then return true end
    for _, fam in ipairs(BUFF_FAMILIES) do
        if itemsMap[fam.key] then
            local applicable = (not fam.manaOnly) or IsManaClass(res.member and res.member.class)
            if applicable and not res.buffs[fam.key] then
                return true
            end
        end
    end
    return false
end

function RaidCheck:RunCheck(announce)
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.raidCheck or {}
    cfg.announceItems = cfg.announceItems or { flask = true, food = true }
    local members = FRT.TalentScanner and FRT.TalentScanner:GetRaidMembers() or {}
    wipe(self.results)

    for i = 1, #members do
        local m = members[i]
        local status
        if m.isMock then
            status = {
                flask = (i % 3 ~= 0),
                food = (i % 4 ~= 0),
                buffs = {
                    fort = (i % 5 ~= 0),
                    mark = true,
                    ai = IsManaClass(m.class) and (i % 6 ~= 1) or false,
                    spirit = IsManaClass(m.class) and (i % 4 ~= 1) or false,
                    kings = true,
                    might_wis = (i % 6 ~= 0),
                },
            }
        else
            status = ScanUnitBuffs(m.unit)
        end

        local row = {
            member = m,
            flask = status.flask,
            food = status.food,
            buffs = status.buffs,
            hasMissing = false,
        }
        row.hasMissing = ComputeRowHasMissing(row, cfg.announceItems)
        self.results[#self.results + 1] = row
    end

    if self.RenderRows then self:RenderRows() end

    if announce then
        self:AnnounceResults()
    end
end

function RaidCheck:AnnounceResults()
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.raidCheck or {}
    local itemsMap = cfg.announceItems or {}
    local hasAnySelected = false
    for _, it in ipairs(CHECK_ITEMS) do
        if itemsMap[it.key] then hasAnySelected = true; break end
    end
    if not hasAnySelected then
        Compat.Print(P("请先在「通报内容」中勾选至少一项要通报的 Buff/药剂/食物。", "Please select at least one item to announce."))
        return
    end

    local lines = {}
    local prefix = FRT.L.RC_ANN_PREFIX
    for _, it in ipairs(CHECK_ITEMS) do
        if itemsMap[it.key] then
            local missing = {}
            for i = 1, #self.results do
                local res = self.results[i]
                if it.key == "flask" then
                    if not res.flask then missing[#missing + 1] = res.member.shortName end
                elseif it.key == "food" then
                    if not res.food then missing[#missing + 1] = res.member.shortName end
                else
                    local applicable = (not it.manaOnly) or IsManaClass(res.member.class)
                    if applicable and not res.buffs[it.key] then
                        missing[#missing + 1] = res.member.shortName
                    end
                end
            end
            if #missing > 0 then
                local label = P("缺" .. it.nameZH, "Missing " .. it.nameEN) .. "(" .. #missing .. "): "
                local chunked = Compat.ChunkNames(prefix .. label, missing, 225)
                for ci = 1, #chunked do
                    lines[#lines + 1] = chunked[ci]
                end
            end
        end
    end

    if #lines == 0 then
        lines[1] = prefix .. P("已勾选项目全员已齐！", "All selected buffs are covered!")
    end

    Compat.SendChatLines(cfg.announceChannel or "AUTO", lines)
end

function RaidCheck:BuildUI(parent)
    local cfg = FRT.DB.global.raidCheck
    cfg.announceItems = cfg.announceItems or { flask = true, food = true }
    cfg.announceChannel = cfg.announceChannel or "AUTO"

    local bar = W.CreateCard(parent, nil, 78, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    bar:SetPoint("TOPLEFT", 16, -12)
    bar:SetPoint("TOPRIGHT", -16, -12)

    -- Row 1: Actions
    local scanBtn = W.CreateButton(bar, FRT.L.RC_BTN_SCAN, 86, 26, function()
        self:RunCheck(false)
    end, "accent")
    scanBtn:SetPoint("TOPLEFT", 10, -10)

    local rcBtn = W.CreateButton(bar, FRT.L.RC_BTN_READY, 102, 26, function()
        if _G.C_PartyInfo and type(_G.C_PartyInfo.DoReadyCheck) == "function" then
            pcall(_G.C_PartyInfo.DoReadyCheck)
        elseif type(_G.DoReadyCheck) == "function" then
            pcall(_G.DoReadyCheck)
        end
    end, "default")
    rcBtn:SetPoint("LEFT", scanBtn, "RIGHT", 8, 0)

    local annBtn = W.CreateButton(bar, FRT.L.RC_BTN_ANNOUNCE, 102, 26, function()
        self:RunCheck(true)
    end, "accent")
    annBtn:SetPoint("LEFT", rcBtn, "RIGHT", 8, 0)

    local onlyMissLbl = W.CreateLabel(bar, FRT.L.RC_ONLY_MISSING, 11, Theme.COLORS.TEXT_DIM)
    onlyMissLbl:SetPoint("TOPRIGHT", -56, -16)

    local onlyMissToggle = W.CreateToggle(bar, cfg.onlyShowMissing == true, function(v)
        cfg.onlyShowMissing = v
        if self.RenderRows then self:RenderRows() end
    end)
    onlyMissToggle:SetPoint("TOPRIGHT", -10, -12)

    local function RefreshMissingFlags()
        for i = 1, #self.results do
            self.results[i].hasMissing = ComputeRowHasMissing(self.results[i], cfg.announceItems)
        end
        if self.RenderRows then self:RenderRows() end
    end

    -- Row 2: Selectable Buffs + Target Channel + Quick Presets
    local itemsLbl = W.CreateLabel(bar, P("通报内容:", "Buffs:"), 11, Theme.COLORS.TEXT_DIM)
    itemsLbl:SetPoint("TOPLEFT", 12, -49)

    local itemsDrop
    itemsDrop = W.CreateMultiDropdown(bar, 200, 24, function()
        local out = {}
        for i = 1, #CHECK_ITEMS do
            local it = CHECK_ITEMS[i]
            out[#out + 1] = {
                text = P(it.nameZH, it.nameEN),
                value = it.key,
                checked = cfg.announceItems[it.key] == true,
            }
        end
        return out
    end, function(key, isChecked)
        cfg.announceItems[key] = isChecked and true or false
        RefreshMissingFlags()
    end, function()
        return self:FormatSelectedItems(cfg.announceItems)
    end, self:FormatSelectedItems(cfg.announceItems))
    itemsDrop:SetPoint("LEFT", itemsLbl, "RIGHT", 6, 0)

    local chLbl = W.CreateLabel(bar, P("频道:", "Channel:"), 11, Theme.COLORS.TEXT_DIM)
    chLbl:SetPoint("LEFT", itemsDrop, "RIGHT", 14, 0)

    local chDrop
    chDrop = W.CreateDropdown(bar, 152, 24, function()
        local out = {}
        for i = 1, #Compat.ANNOUNCE_CHANNELS do
            local ch = Compat.ANNOUNCE_CHANNELS[i]
            out[#out + 1] = {
                text = P(ch.labelZH, ch.labelEN),
                value = ch.key,
                selected = (cfg.announceChannel == ch.key),
            }
        end
        return out
    end, function(val, item)
        cfg.announceChannel = val
        chDrop:SetText(item.text or Compat.GetChannelLabel(val))
    end, Compat.GetChannelLabel(cfg.announceChannel))
    chDrop:SetPoint("LEFT", chLbl, "RIGHT", 6, 0)

    local presetConsBtn = W.CreateButton(bar, P("仅药剂食物", "Flask+Food"), 84, 24, function()
        for i = 1, #CHECK_ITEMS do
            local k = CHECK_ITEMS[i].key
            cfg.announceItems[k] = (k == "flask" or k == "food")
        end
        itemsDrop:SetText(self:FormatSelectedItems(cfg.announceItems))
        RefreshMissingFlags()
    end, "default")
    presetConsBtn:SetPoint("BOTTOMRIGHT", -10, 10)

    local presetAllBtn = W.CreateButton(bar, P("全选", "All"), 54, 24, function()
        for i = 1, #CHECK_ITEMS do
            cfg.announceItems[CHECK_ITEMS[i].key] = true
        end
        itemsDrop:SetText(self:FormatSelectedItems(cfg.announceItems))
        RefreshMissingFlags()
    end, "default")
    presetAllBtn:SetPoint("RIGHT", presetConsBtn, "LEFT", -6, 0)

    -- Table header
    local hdr = W.CreateCard(parent, nil, 26, { 0.055, 0.048, 0.042, 0.96 }, Theme.COLORS.BORDER)
    hdr:SetPoint("TOPLEFT", 16, -98)
    hdr:SetPoint("TOPRIGHT", -16, -98)

    local hName = W.CreateLabel(hdr, FRT.L.RC_COL_MEMBER, 11, Theme.COLORS.TEXT_MUTED)
    hName:SetPoint("LEFT", 12, 0)
    local hFlask = W.CreateLabel(hdr, FRT.L.RC_COL_FLASK, 11, Theme.COLORS.TEXT_MUTED, "CENTER")
    hFlask:SetPoint("LEFT", 196, 0); hFlask:SetWidth(76)
    local hFood = W.CreateLabel(hdr, FRT.L.RC_COL_FOOD, 11, Theme.COLORS.TEXT_MUTED, "CENTER")
    hFood:SetPoint("LEFT", 274, 0); hFood:SetWidth(54)

    for i, fam in ipairs(BUFF_FAMILIES) do
        local lb = W.CreateLabel(hdr, P(fam.nameZH, fam.nameEN), 11, Theme.COLORS.TEXT_MUTED, "CENTER")
        lb:SetPoint("LEFT", 336 + (i - 1) * 76, 0)
        lb:SetWidth(74)
    end

    local listCard = W.CreateCard(parent, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    listCard:SetPoint("TOPLEFT", 16, -126)
    listCard:SetPoint("BOTTOMRIGHT", -16, 14)

    local sf = W.CreateScrollFrame(listCard)
    sf:SetPoint("TOPLEFT", 4, -4)
    sf:SetPoint("BOTTOMRIGHT", -4, 4)
    self.sf = sf

    self.RenderRows = function()
        for i = 1, #self.rows do self.rows[i]:Hide() end
        local y = 0
        local count = 0
        for _, res in ipairs(self.results) do
            if not cfg.onlyShowMissing or res.hasMissing then
                count = count + 1
                local r = self.rows[count]
                if not r then
                    r = CreateFrame("Frame", nil, sf.content)
                    r:SetHeight(26)
                    r.nameLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT)
                    r.nameLbl:SetPoint("LEFT", 8, 0)
                    r.flaskLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
                    r.flaskLbl:SetPoint("LEFT", 192, 0); r.flaskLbl:SetWidth(76)
                    r.foodLbl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
                    r.foodLbl:SetPoint("LEFT", 270, 0); r.foodLbl:SetWidth(54)
                    r.buffLbls = {}
                    for bi = 1, #BUFF_FAMILIES do
                        local bl = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "CENTER")
                        bl:SetPoint("LEFT", 332 + (bi - 1) * 76, 0)
                        bl:SetWidth(74)
                        r.buffLbls[bi] = bl
                    end
                    self.rows[count] = r
                end
                r:SetPoint("TOPLEFT", 0, -y)
                r:SetPoint("TOPRIGHT", -6, -y)
                Theme:SetBackdrop(r, (count % 2 == 1) and Theme.COLORS.BG_ROW_ODD or Theme.COLORS.BG_ROW_EVEN, { 1, 1, 1, 0.03 }, 1)

                local m = res.member
                local grpTag = P(m.subgroup .. "队", "G" .. m.subgroup)
                r.nameLbl:SetText(Compat.ColorText(m.shortName, m.class) .. " |cff888888(" .. grpTag .. ")|r")
                r.flaskLbl:SetText(res.flask and Compat.ICON_OK or Compat.ICON_MISS)
                r.foodLbl:SetText(res.food and Compat.ICON_OK or Compat.ICON_MISS)
                for bi, fam in ipairs(BUFF_FAMILIES) do
                    if fam.manaOnly and not IsManaClass(m.class) then
                        r.buffLbls[bi]:SetText("|cff555555-|r")
                    else
                        r.buffLbls[bi]:SetText(res.buffs[fam.key] and Compat.ICON_OK or Compat.ICON_MISS)
                    end
                end
                r:Show()
                y = y + 28
            end
        end
        sf.content:SetHeight(math.max(60, y + 8))
        sf:UpdateThumb()
    end
end
