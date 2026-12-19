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
    { key = "ai", nameZH = "智力", nameEN = "Int", labelZH = "奥术智慧", labelEN = "Arcane Intellect", ids = {
        [1459]=true,[1460]=true,[1461]=true,[10156]=true,[10157]=true,[23028]=true,
    }},
    { key = "spirit", nameZH = "精神", nameEN = "Spirit", labelZH = "神圣之灵", labelEN = "Divine Spirit", ids = {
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

function RaidCheck:RunCheck(announce)
    local members = FRT.TalentScanner and FRT.TalentScanner:GetRaidMembers() or {}
    wipe(self.results)

    local missFlask, missFood = {}, {}
    for i = 1, #members do
        local m = members[i]
        local status
        if m.isMock then
            -- Deterministic preview data when using MockRaid
            status = {
                flask = (i % 3 ~= 0),
                food = (i % 4 ~= 0),
                buffs = {
                    fort = (i % 5 ~= 0),
                    mark = true,
                    ai = (m.class == "MAGE" or m.class == "WARLOCK" or m.class == "PRIEST" or m.class == "SHAMAN" or m.class == "PALADIN" or m.class == "DRUID"),
                    spirit = (i % 4 ~= 1),
                    kings = true,
                    might_wis = (i % 6 ~= 0),
                },
            }
        else
            status = ScanUnitBuffs(m.unit)
        end
        local hasMissing = (not status.flask) or (not status.food)
        if not status.flask then missFlask[#missFlask + 1] = m.shortName end
        if not status.food then missFood[#missFood + 1] = m.shortName end

        self.results[#self.results + 1] = {
            member = m,
            flask = status.flask,
            food = status.food,
            buffs = status.buffs,
            hasMissing = hasMissing,
        }
    end

    if self.RenderRows then self:RenderRows() end

    if announce then
        local parts = {}
        if #missFlask > 0 then parts[#parts + 1] = FRT.L.RC_ANN_MISS_FLASK .. "(" .. #missFlask .. "): " .. table.concat(missFlask, ", ") end
        if #missFood > 0 then parts[#parts + 1] = FRT.L.RC_ANN_MISS_FOOD .. "(" .. #missFood .. "): " .. table.concat(missFood, ", ") end
        local msg = (#parts > 0) and (FRT.L.RC_ANN_PREFIX .. table.concat(parts, " | ")) or (FRT.L.RC_ANN_PREFIX .. FRT.L.RC_ANN_ALL_OK)
        if IsInRaid() then
            SendChatMessage(msg, "RAID")
        elseif IsInGroup() then
            SendChatMessage(msg, "PARTY")
        else
            Compat.Print(msg)
        end
    end
end

function RaidCheck:BuildUI(parent)
    local cfg = FRT.DB.global.raidCheck

    local bar = W.CreateCard(parent, nil, 46, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    bar:SetPoint("TOPLEFT", 16, -12)
    bar:SetPoint("TOPRIGHT", -16, -12)

    local scanBtn = W.CreateButton(bar, FRT.L.RC_BTN_SCAN, 86, 26, function()
        self:RunCheck(false)
    end, "accent")
    scanBtn:SetPoint("LEFT", 10, 0)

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
    end, "default")
    annBtn:SetPoint("LEFT", rcBtn, "RIGHT", 8, 0)

    local onlyMissLbl = W.CreateLabel(bar, FRT.L.RC_ONLY_MISSING, 11, Theme.COLORS.TEXT_DIM)
    onlyMissLbl:SetPoint("RIGHT", -56, 0)

    local onlyMissToggle = W.CreateToggle(bar, cfg.onlyShowMissing == true, function(v)
        cfg.onlyShowMissing = v
        self:RenderRows()
    end)
    onlyMissToggle:SetPoint("RIGHT", -10, 0)

    -- Table header
    local hdr = W.CreateCard(parent, nil, 26, { 0.055, 0.048, 0.042, 0.96 }, Theme.COLORS.BORDER)
    hdr:SetPoint("TOPLEFT", 16, -66)
    hdr:SetPoint("TOPRIGHT", -16, -66)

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
    listCard:SetPoint("TOPLEFT", 16, -94)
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
                    r.buffLbls[bi]:SetText(res.buffs[fam.key] and Compat.ICON_OK or Compat.ICON_MISS)
                end
                r:Show()
                y = y + 28
            end
        end
        sf.content:SetHeight(math.max(60, y + 8))
        sf:UpdateThumb()
    end
end
