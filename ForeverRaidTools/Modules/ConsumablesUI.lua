local _, FRT = ...

local UI = {}
FRT.ConsumablesUI = UI

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets
local Consumables = FRT.Consumables
local AH = FRT.ConsumablesAH

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

UI.workingList = {}
UI.rows = {}
UI.activeQueueMode = false
UI.queuePending = nil   -- { itemID, qty, ctx }
UI.directBoughtSet = {} -- tracks purchased items during direct-buy queue runs
UI.sessionBought = {}   -- [itemID] = qty bought in AH waiting in mailbox
UI.lastBagCounts = {}   -- [itemID] = bag count snapshot for delta reconciliation
UI.queueSkippedSet = {} -- [itemID] = true skipped during current AH session
UI.autoAdvanceTimer = nil
UI.refreshPending = false
UI.isCustomDirty = false
UI.lastAutoSpecKey = nil

local function GetEffectiveBuyQty(target, owned, buyMode, sessionBought)
    target = math.max(0, math.floor(tonumber(target) or 0))
    owned = math.max(0, math.floor(tonumber(owned) or 0))
    if buyMode == "direct" then
        return target
    end
    local bought = math.max(0, math.floor(tonumber(sessionBought) or 0))
    return math.max(0, target - (owned + bought))
end

function UI:GetSessionBought(itemID)
    if not itemID then return 0 end
    return tonumber(self.sessionBought[itemID]) or 0
end

function UI:ReconcileSessionBought()
    local removeIDs = nil
    for itemID, pendingQty in pairs(self.sessionBought) do
        local curBag = Consumables.GetStockInfo(itemID).bag
        local prevBag = self.lastBagCounts[itemID]
        if prevBag ~= nil and curBag > prevBag then
            local delta = curBag - prevBag
            local left = math.max(0, (tonumber(pendingQty) or 0) - delta)
            if left <= 0 then
                if not removeIDs then removeIDs = {} end
                removeIDs[#removeIDs + 1] = itemID
            else
                self.sessionBought[itemID] = left
                self.lastBagCounts[itemID] = curBag
            end
        else
            self.lastBagCounts[itemID] = curBag
        end
    end
    if removeIDs then
        for i = 1, #removeIDs do
            local id = removeIDs[i]
            self.sessionBought[id] = nil
            self.lastBagCounts[id] = nil
        end
    end
end

local function GetGlobalCfg()
    local g = FRT.DB and FRT.DB.global
    if not g then return {} end
    if type(g.prep) ~= "table" then
        g.prep = {
            priceCache = {},
            customTemplates = {},
            spikeThresholdPct = 30,
            highSpendGold = 200,
            includeBombs = true,
        }
    end
    return g.prep
end

local function GetCharCfg()
    local c = FRT.DB and FRT.DB.char
    if not c then return {} end
    if type(c.prep) ~= "table" then
        c.prep = {
            sourceKind = "auto",
            specKey = nil,
            customTemplateId = nil,
            tier = "farm",
            raid = "hyjal",
            ammoOverride = "auto",
            flaskOverride = "auto",
            oilOverride = "auto",
            buyMode = "fill",
            missingBuffs = { spirit = false, intellect = false, stamina = false },
            bankCache = { items = {}, updatedAt = 0 },
            specTemplates = {},
            appliedSyncRev = 0,
        }
    end
    if not c.prep.flaskOverride then c.prep.flaskOverride = "auto" end
    if not c.prep.oilOverride then c.prep.oilOverride = "auto" end
    if type(c.prep.missingBuffs) ~= "table" then
        c.prep.missingBuffs = { spirit = false, intellect = false, stamina = false }
    end
    if not c.prep.buyMode then c.prep.buyMode = "fill" end
    if type(c.prep.bankCache) ~= "table" then c.prep.bankCache = { items = {}, updatedAt = 0 } end
    if type(c.prep.specTemplates) ~= "table" then c.prep.specTemplates = {} end
    if type(c.prep.appliedSyncRev) ~= "number" then c.prep.appliedSyncRev = 0 end
    return c.prep
end

function UI:Init()
    FRT.MainFrame:RegisterPage({
        key = "prep",
        title = FRT.L.PAGE_PREP,
        section = "prep",
        build = function(parent) self:BuildUI(parent) end,
        onShow = function()
            if FRT.DB and FRT.DB._appliedSpecSyncNotice then
                local n = FRT.DB._appliedSpecSyncNotice
                FRT.DB._appliedSpecSyncNotice = nil
                Compat.Print(P(
                    "已自动同步来自 " .. tostring(n.fromChar or "?") .. " 的专精消耗品模板（共 " .. tostring(n.count or 0) .. " 个专精）。",
                    "Auto-synced " .. tostring(n.count or 0) .. " spec consumable template(s) from " .. tostring(n.fromChar or "?") .. "."
                ))
            end
            local c = GetCharCfg()
            if c.sourceKind == "auto" then
                local curSpec = Consumables.GetCurrentPlayerSpecKey()
                if (not self._loadedOnce) or (not self.isCustomDirty and self.lastAutoSpecKey ~= curSpec) then
                    self:LoadFromSource()
                end
            else
                self:EnsureLoaded()
            end
            self:RefreshAll()
        end,
    })

    local function ScheduleRefresh()
        if self.refreshPending then return end
        if not (FRT.MainFrame and FRT.MainFrame.frame and FRT.MainFrame.frame:IsShown() and FRT.MainFrame.activeKey == "prep") then
            return
        end
        self.refreshPending = true
        _G.C_Timer.After(0.15, function()
            self.refreshPending = false
            if FRT.MainFrame and FRT.MainFrame.frame and FRT.MainFrame.frame:IsShown() and FRT.MainFrame.activeKey == "prep" then
                self:RefreshAll()
            end
        end)
    end

    FRT:RegisterEvent("BAG_UPDATE_DELAYED", function()
        self:ReconcileSessionBought()
        ScheduleRefresh()
    end)
    FRT:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", function(_, slot)
        if slot == 18 then
            local c = GetCharCfg()
            if c.sourceKind == "auto" and c.ammoOverride == "auto" then
                self:LoadFromSource()
            end
        end
        ScheduleRefresh()
    end)
    FRT:RegisterEvent("SKILL_LINES_CHANGED", function()
        local c = GetCharCfg()
        if c.sourceKind == "auto" then
            self:LoadFromSource()
        end
        ScheduleRefresh()
    end)
    FRT:RegisterEvent("GET_ITEM_INFO_RECEIVED", ScheduleRefresh)

    FRT:RegisterCallback("FRT_PREP_AH_CHANGED", function(isOpen)
        if not isOpen then
            if self.autoAdvanceTimer then
                self.autoAdvanceTimer:Cancel()
                self.autoAdvanceTimer = nil
            end
            self.activeQueueMode = false
            self.queuePending = nil
            wipe(self.directBoughtSet)
            wipe(self.queueSkippedSet)
            if self.confirmModal and self.confirmModal:IsShown() then
                self.confirmModal:Hide()
            end
        end
        ScheduleRefresh()
    end)

    FRT:RegisterCallback("FRT_PREP_BANK_UPDATED", function()
        ScheduleRefresh()
    end)

    FRT:RegisterCallback("FRT_PREP_SCAN_STOPPED", function()
        if self.scanBtn then
            self.scanBtn:SetEnabled(true)
            self.scanBtn:SetText(P("刷新AH", "Scan AH"))
        end
    end)

    FRT:RegisterCallback("FRT_SPEC_UPDATED", function(updatedName)
        local c = GetCharCfg()
        if c.sourceKind ~= "auto" then return end
        local myName = Compat.NormalizeName(Compat.SafeValue(_G.UnitName("player")))
        if updatedName ~= nil and updatedName ~= myName then return end
        local newSpec = Consumables.GetCurrentPlayerSpecKey()
        if newSpec ~= self.lastAutoSpecKey and not self.isCustomDirty then
            self:LoadFromSource()
            ScheduleRefresh()
        end
    end)

    FRT:RegisterCallback("FRT_PREP_PURCHASE_DONE", function(ok, itemID, qty, errReason, isItemAuction)
        if self.autoAdvanceTimer then
            self.autoAdvanceTimer:Cancel()
            self.autoAdvanceTimer = nil
        end
        self.queuePending = nil

        local nm = Consumables.GetItemName(itemID)
        if ok == true then
            if itemID then
                if self.lastBagCounts[itemID] == nil then
                    self.lastBagCounts[itemID] = Consumables.GetStockInfo(itemID).bag
                end
                self.sessionBought[itemID] = (self.sessionBought[itemID] or 0) + (tonumber(qty) or 0)
                if GetCharCfg().buyMode == "direct" then
                    local targetQty = 0
                    for i = 1, #self.workingList do
                        if self.workingList[i].itemID == itemID then
                            targetQty = math.floor(tonumber(self.workingList[i].qty) or 0)
                            break
                        end
                    end
                    if self:GetSessionBought(itemID) >= targetQty then
                        self.directBoughtSet[itemID] = true
                    end
                end
            end
            Compat.Print(P(
                "购买成功: " .. nm .. " x" .. tostring(qty) .. "（已发往邮箱）",
                "Purchased: " .. nm .. " x" .. tostring(qty) .. " (sent to mailbox)"
            ))
            self:UpdateQueueButton()
            ScheduleRefresh()

            if self.activeQueueMode and AH:IsAHOpen() then
                local advDelay = isItemAuction and 0.12 or 0.05
                self.autoAdvanceTimer = _G.C_Timer.NewTimer(advDelay, function()
                    self.autoAdvanceTimer = nil
                    if not self.activeQueueMode or not AH:IsAHOpen() or AH.pendingPurchase then return end
                    local nextE, _, nextNeed = self:GetNextMissingEntry()
                    if nextE then
                        self:TriggerPurchaseFlow(nextE.itemID, nextNeed, nextE.qty, true, true)
                    else
                        self.activeQueueMode = false
                        self:UpdateQueueButton()
                        Compat.Print(P(
                            "本轮消耗品已全部购买完成，请前往邮箱查收！",
                            "All queued consumables purchased! Check your mailbox."
                        ))
                    end
                end)
            end
        else
            local reasonTxt = (errReason == "BUY_TIMEOUT") and P("超时未确认", "Timed out")
                or (errReason == "THROTTLED") and P("拍卖行请求过于频繁，请稍后重试", "AH throttled, please retry")
                or (errReason == "BID_FAILED") and P("出价/一口价接口调用失败", "PlaceBid call failed")
                or P("未购买成功", "Failed")
            Compat.Print(P(
                "|cffff6b6b购买失败:|r " .. nm .. " x" .. tostring(qty) .. "（" .. reasonTxt .. "，队列停留在当前项，请重试或跳过）。",
                "|cffff6b6bPurchase failed:|r " .. nm .. " x" .. tostring(qty) .. " (" .. reasonTxt .. ", queue paused on this item)."
            ))
            self:UpdateQueueButton()
            ScheduleRefresh()
        end
    end)
end

function UI:GetActiveSpecKey()
    local c = GetCharCfg()
    if c.sourceKind == "custom" and c.customTemplateId then
        local tpl = FRT.DB and FRT.DB.FindPrepTemplate and FRT.DB:FindPrepTemplate(c.customTemplateId)
        if tpl and tpl.baseSpecKey then
            return tpl.baseSpecKey
        end
    elseif c.sourceKind == "spec" and c.specKey then
        return c.specKey
    end
    return Consumables.GetCurrentPlayerSpecKey()
end

function UI:GetActiveTemplateClass()
    local specKey = self:GetActiveSpecKey()
    local info = FRT.SpecRules and FRT.SpecRules.SPECS and FRT.SpecRules.SPECS[specKey]
    return info and info.class or nil
end

function UI:HasSavedActiveSpec()
    local c = GetCharCfg()
    if c.sourceKind == "custom" then return false end
    if not (FRT.DB and FRT.DB.GetCharSpecTemplate) then return false end
    return FRT.DB:GetCharSpecTemplate(self:GetActiveSpecKey()) ~= nil
end

function UI:GetSourceDisplayText()
    local c = GetCharCfg()
    if c.sourceKind == "custom" and c.customTemplateId then
        local tpl = FRT.DB and FRT.DB.FindPrepTemplate and FRT.DB:FindPrepTemplate(c.customTemplateId)
        if tpl then
            return P("[自定义] ", "[Custom] ") .. (tpl.name or "?")
        end
    elseif c.sourceKind == "spec" and c.specKey then
        local info = FRT.SpecRules and FRT.SpecRules.SPECS and FRT.SpecRules.SPECS[c.specKey]
        if info then
            local badge = self:HasSavedActiveSpec() and (" |cff0cd29f" .. P("[已保存]", "[Saved]") .. "|r") or ""
            return Compat.ColorText(info.name, info.class) .. badge
        end
    end
    local autoSpec = Consumables.GetCurrentPlayerSpecKey()
    local info = FRT.SpecRules and FRT.SpecRules.SPECS and FRT.SpecRules.SPECS[autoSpec]
    local sName = info and info.name or autoSpec
    local badge = self:HasSavedActiveSpec() and (" |cff0cd29f" .. P("[已保存]", "[Saved]") .. "|r") or ""
    return P("自动: ", "Auto: ") .. (info and Compat.ColorText(sName, info.class) or sName) .. badge
end

function UI:LoadFromSource(forcePreset)
    local g = GetGlobalCfg()
    local c = GetCharCfg()
    self._loadedOnce = true
    self.isCustomDirty = false
    self.queuePending = nil
    wipe(self.directBoughtSet)

    if c.sourceKind == "custom" and c.customTemplateId then
        local tpl = FRT.DB and FRT.DB.FindPrepTemplate and FRT.DB:FindPrepTemplate(c.customTemplateId)
        if tpl and type(tpl.items) == "table" then
            self.workingList = Compat.DeepCopy(tpl.items)
            return
        else
            c.sourceKind = "auto"
            c.customTemplateId = nil
        end
    end

    local specKey = (c.sourceKind == "spec" and c.specKey) or Consumables.GetCurrentPlayerSpecKey()
    self.lastAutoSpecKey = (c.sourceKind == "auto") and specKey or nil
    if not forcePreset and FRT.DB and FRT.DB.GetCharSpecTemplate then
        local savedSpec = FRT.DB:GetCharSpecTemplate(specKey)
        if savedSpec and type(savedSpec.items) == "table" then
            self.workingList = Compat.DeepCopy(savedSpec.items)
            return
        end
    end

    self.workingList = Consumables.BuildSpecEntries(specKey, c.tier or "farm", c.raid or "hyjal", {
        includeBombs = (g.includeBombs ~= false),
        ammoOverride = c.ammoOverride or "auto",
        missingBuffs = c.missingBuffs,
    })
end

function UI:GetMissingBuffSummaryText()
    local c = GetCharCfg()
    local mb = c.missingBuffs or {}
    local n = 0
    for i = 1, #Consumables.MISSING_BUFF_ELIXIRS do
        if mb[Consumables.MISSING_BUFF_ELIXIRS[i].key] then n = n + 1 end
    end
    if n > 0 then
        return P("缺Buff补剂(" .. n .. ")", "Buffs(" .. n .. ")")
    end
    return P("缺Buff补剂", "Missing Buffs")
end

function UI:DisableConflictingItems(itemID, quiet)
    local grp = Consumables.GetMutualExclusionGroup(itemID)
    if not grp then return {} end
    local c = GetCharCfg()
    local disabled = {}
    for i = 1, #self.workingList do
        local e = self.workingList[i]
        if e and e.enabled ~= false and e.itemID and e.itemID ~= itemID and grp.items[e.itemID] then
            e.enabled = false
            if e.missingBuffTag and type(c.missingBuffs) == "table" then
                c.missingBuffs[e.missingBuffTag] = false
            end
            disabled[#disabled + 1] = Consumables.GetItemName(e.itemID)
        end
    end
    if #disabled > 0 and not quiet then
        Compat.Print(P(
            "【" .. Consumables.GetItemName(itemID) .. "】与【" .. table.concat(disabled, "、") .. "】互斥会顶掉，已自动取消勾选冲突项。",
            "[" .. Consumables.GetItemName(itemID) .. "] conflicts with [" .. table.concat(disabled, ", ") .. "]; auto-unchecked conflicting item(s)."
        ))
    end
    return disabled
end

function UI:SyncMissingBuffElixirs()
    local c = GetCharCfg()
    local mb = c.missingBuffs
    if type(mb) ~= "table" then
        mb = { spirit = false, intellect = false, stamina = false }
        c.missingBuffs = mb
    end
    local t = Consumables.TIERS[c.tier or "farm"] or Consumables.TIERS.farm
    for i = 1, #Consumables.MISSING_BUFF_ELIXIRS do
        local def = Consumables.MISSING_BUFF_ELIXIRS[i]
        local foundIdx = nil
        for j = 1, #self.workingList do
            local e = self.workingList[j]
            if e.itemID == def.itemID or e.missingBuffTag == def.key then
                foundIdx = j
                break
            end
        end
        if mb[def.key] then
            self:DisableConflictingItems(def.itemID, false)
            if foundIdx then
                self.workingList[foundIdx].enabled = true
            else
                local insertAt = #self.workingList + 1
                for j = #self.workingList, 1, -1 do
                    local m = Consumables.GetItemMeta(self.workingList[j].itemID)
                    if m and m.cat == "elixir" then
                        insertAt = j + 1
                        break
                    end
                end
                table.insert(self.workingList, insertAt, {
                    itemID = def.itemID,
                    qty = math.floor(t.elixir),
                    enabled = true,
                    missingBuffTag = def.key,
                })
            end
        else
            if foundIdx and self.workingList[foundIdx].missingBuffTag == def.key then
                table.remove(self.workingList, foundIdx)
            end
        end
    end
end

function UI:AutoDetectMissingBuffs()
    local g = Consumables.DetectGroupMissingBuffs()
    if not g.inGroup then
        Compat.Print(P(
            "当前未在队伍或团队中，请进团后再自动识别，或手动勾选缺项。",
            "Not in a party/raid. Join a group to auto-detect, or check options manually."
        ))
        return
    end
    local c = GetCharCfg()
    local mb = c.missingBuffs
    if type(mb) ~= "table" then
        mb = { spirit = false, intellect = false, stamina = false }
        c.missingBuffs = mb
    end
    local specKey = self:GetActiveSpecKey()
    local want = {}
    for i = 1, #Consumables.MISSING_BUFF_ELIXIRS do
        local def = Consumables.MISSING_BUFF_ELIXIRS[i]
        local need = (g.missing[def.key] == true) and Consumables.SpecBenefitsFromMissingBuff(specKey, def.key)
        if need then
            local grp = Consumables.GetMutualExclusionGroup(def.itemID)
            if grp then
                for j = 1, #self.workingList do
                    local e = self.workingList[j]
                    if e and e.enabled ~= false and not e.missingBuffTag and e.itemID and e.itemID ~= def.itemID and grp.items[e.itemID] then
                        need = false
                        break
                    end
                end
            end
        end
        want[def.key] = need
    end
    if want.spirit and want.intellect then
        if specKey == "PRIEST_DISC" or specKey == "PRIEST_HOLY" or specKey == "DRUID_REST" then
            want.intellect = false
        else
            want.spirit = false
        end
    end
    local added = {}
    for i = 1, #Consumables.MISSING_BUFF_ELIXIRS do
        local def = Consumables.MISSING_BUFF_ELIXIRS[i]
        local need = (want[def.key] == true)
        mb[def.key] = need
        if need then
            added[#added + 1] = P(def.labelZH, def.labelEN)
        end
    end
    self:SyncMissingBuffElixirs()
    self:RefreshAll()
    if #added > 0 then
        Compat.Print(P(
            "已按当前团队缺口自动补充: " .. table.concat(added, "、"),
            "Auto-added for missing raid buffs: " .. table.concat(added, ", ")
        ))
    else
        Compat.Print(P(
            "当前团队已齐全牧师/法师核心 Buff（或当前专精无需补充）。",
            "Core Priest/Mage buffs are covered (or not needed for your spec)."
        ))
    end
end

function UI:EnsureLoaded()
    local c = GetCharCfg()
    if not self._loadedOnce then
        self:LoadFromSource()
        return
    end
    if c.sourceKind == "custom" and c.customTemplateId then
        local tpl = FRT.DB and FRT.DB.FindPrepTemplate and FRT.DB:FindPrepTemplate(c.customTemplateId)
        if tpl and type(tpl.items) == "table" then
            return
        end
        c.sourceKind = "auto"
        c.customTemplateId = nil
        self:LoadFromSource()
        return
    end
    if #self.workingList == 0 and not self:HasSavedActiveSpec() then
        self:LoadFromSource()
    end
end

function UI:ReplaceRowItem(entryIndex, newItemID)
    local e = entryIndex and self.workingList[entryIndex]
    if not e or not newItemID or e.itemID == newItemID then return false end
    local dupIdx = nil
    for i = 1, #self.workingList do
        if i ~= entryIndex and self.workingList[i].itemID == newItemID then
            dupIdx = i
            break
        end
    end
    if dupIdx then
        self.workingList[dupIdx].qty = (tonumber(self.workingList[dupIdx].qty) or 0) + (tonumber(e.qty) or 0)
        self.workingList[dupIdx].enabled = (self.workingList[dupIdx].enabled ~= false) or (e.enabled ~= false)
        table.remove(self.workingList, entryIndex)
    else
        e.itemID = newItemID
    end
    self.isCustomDirty = true
    self:RefreshAll()
    return true
end

function UI:SwapEntryToItem(entryIndex, newItemID)
    local e = entryIndex and self.workingList[entryIndex]
    if not e or not newItemID or e.itemID == newItemID then return false end
    local oldName = Consumables.GetItemName(e.itemID)
    local newName = Consumables.GetItemName(newItemID)
    local ok = self:ReplaceRowItem(entryIndex, newItemID)
    if ok then
        Compat.Print(P(
            "已将【" .. oldName .. "】替换为低价同效【" .. newName .. "】。",
            "Replaced [" .. oldName .. "] with cheaper [" .. newName .. "]."
        ))
    end
    return ok
end

function UI:BuildUI(parent)
    local g = GetGlobalCfg()
    local c = GetCharCfg()

    -- Row 1: Source, Raid, Tier, Bombs, Template Actions
    local bar1 = W.CreateCard(parent, nil, 36, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    bar1:SetPoint("TOPLEFT", 12, -10)
    bar1:SetPoint("TOPRIGHT", -12, -10)

    local srcDrop
    srcDrop = W.CreateDropdown(bar1, 186, 24, function()
        local out = {}
        local autoSpec = Consumables.GetCurrentPlayerSpecKey()
        local autoInfo = FRT.SpecRules and FRT.SpecRules.SPECS and FRT.SpecRules.SPECS[autoSpec]
        local autoName = autoInfo and Compat.ColorText(autoInfo.name, autoInfo.class) or autoSpec
        local autoSaved = (FRT.DB and FRT.DB.GetCharSpecTemplate and FRT.DB:GetCharSpecTemplate(autoSpec) ~= nil)
            and (" |cff0cd29f" .. P("[已保存]", "[Saved]") .. "|r") or ""
        out[#out + 1] = {
            text = P("当前角色 (", "Auto (") .. autoName .. ")" .. autoSaved,
            value = "auto",
            selected = (c.sourceKind == "auto"),
        }

        local customs = (FRT.DB and FRT.DB.GetPrepTemplates and FRT.DB:GetPrepTemplates()) or {}
        for i = 1, #customs do
            local tpl = customs[i]
            out[#out + 1] = {
                text = "|cff0cd29f" .. P("[自定义] ", "[Custom] ") .. "|r" .. (tpl.name or "?"),
                value = "custom:" .. tpl.id,
                selected = (c.sourceKind == "custom" and c.customTemplateId == tpl.id),
            }
        end

        if FRT.SpecRules and type(FRT.SpecRules.GetSpecsForClass) == "function" then
            for _, cls in ipairs(Compat.CLASS_ORDER) do
                local specs = FRT.SpecRules.GetSpecsForClass(cls)
                for _, sp in ipairs(specs) do
                    local spSaved = (FRT.DB and FRT.DB.GetCharSpecTemplate and FRT.DB:GetCharSpecTemplate(sp.key) ~= nil)
                        and (" |cff0cd29f" .. P("[已保存]", "[Saved]") .. "|r") or ""
                    out[#out + 1] = {
                        text = Compat.ColorText(Compat.GetClassName(cls) .. " - " .. sp.name, cls) .. spSaved,
                        value = "spec:" .. sp.key,
                        selected = (c.sourceKind == "spec" and c.specKey == sp.key),
                    }
                end
            end
        end
        return out
    end, function(val)
        if val == "auto" then
            c.sourceKind = "auto"
            c.customTemplateId = nil
        elseif val:find("^custom:") then
            c.sourceKind = "custom"
            c.customTemplateId = val:sub(8)
        elseif val:find("^spec:") then
            c.sourceKind = "spec"
            c.specKey = val:sub(6)
            c.customTemplateId = nil
        end
        self:LoadFromSource()
        self:RefreshAll()
    end, self:GetSourceDisplayText())
    srcDrop:SetPoint("LEFT", 8, 0)
    self.srcDrop = srcDrop

    local raidDrop
    raidDrop = W.CreateDropdown(bar1, 96, 24, function()
        local out = {}
        for i = 1, #Consumables.RAIDS do
            local r = Consumables.RAIDS[i]
            out[#out + 1] = {
                text = P(r.labelZH, r.labelEN),
                value = r.key,
                selected = (c.raid == r.key),
            }
        end
        return out
    end, function(val, item)
        c.raid = val
        raidDrop:SetText(item.text or Consumables.GetRaidLabel(val))
        if c.sourceKind ~= "custom" and not self:HasSavedActiveSpec() then
            self:LoadFromSource()
        end
        self:RefreshAll()
    end, Consumables.GetRaidLabel(c.raid))
    raidDrop:SetPoint("LEFT", srcDrop, "RIGHT", 6, 0)
    self.raidDrop = raidDrop

    local farmBtn = W.CreateButton(bar1, P("速通/伐木", "Farm"), 66, 24, function()
        c.tier = "farm"
        if c.sourceKind ~= "custom" and not self:HasSavedActiveSpec() then self:LoadFromSource() end
        self:RefreshAll()
    end, (c.tier ~= "prog") and "accent" or "default")
    farmBtn:SetPoint("LEFT", raidDrop, "RIGHT", 6, 0)
    self.farmBtn = farmBtn

    local progBtn = W.CreateButton(bar1, P("开荒", "Prog"), 46, 24, function()
        c.tier = "prog"
        if c.sourceKind ~= "custom" and not self:HasSavedActiveSpec() then self:LoadFromSource() end
        self:RefreshAll()
    end, (c.tier == "prog") and "accent" or "default")
    progBtn:SetPoint("LEFT", farmBtn, "RIGHT", 4, 0)
    self.progBtn = progBtn

    local bombToggle = W.CreateToggle(bar1, g.includeBombs ~= false, function(v)
        g.includeBombs = v
        if c.sourceKind ~= "custom" and not self:HasSavedActiveSpec() then self:LoadFromSource() end
        self:RefreshAll()
    end)
    bombToggle:SetPoint("LEFT", progBtn, "RIGHT", 8, 0)
    self.bombToggle = bombToggle

    local bombLbl = W.CreateLabel(bar1, P("炸药", "Bombs"), 11, Theme.COLORS.TEXT_DIM)
    bombLbl:SetPoint("LEFT", bombToggle, "RIGHT", 4, 0)

    local manageBtn
    manageBtn = W.CreateDropdown(bar1, 60, 24, function()
        local isCustom = (c.sourceKind == "custom" and c.customTemplateId ~= nil)
        return {
            { text = P("新建空白模板", "New Blank Template"), value = "new_blank" },
            { text = P("保存修改到当前模板", "Save Changes"), value = "save" },
            { text = P("重命名模板", "Rename Template"), value = "rename", disabled = not isCustom },
            { text = P("复制为新模板", "Duplicate Template"), value = "dup" },
            { text = P("删除当前自定义模板", "Delete Template"), value = "delete", disabled = not isCustom },
            { text = P("导出模板字符串", "Export Template"), value = "export" },
            { text = P("导入模板字符串", "Import Template"), value = "import" },
            { text = P("恢复预设默认", "Reset to Preset"), value = "reset" },
        }
    end, function(val)
        self:HandleTemplateAction(val)
        manageBtn:SetText(P("管理", "Menu"))
    end, P("管理", "Menu"))
    manageBtn:SetPoint("RIGHT", -8, 0)

    local saveAsBtn = W.CreateButton(bar1, P("另存", "Save As"), 52, 24, function()
        self:ShowSaveTemplateModal()
    end, "default")
    saveAsBtn:SetPoint("RIGHT", manageBtn, "LEFT", -4, 0)

    local saveBtn = W.CreateButton(bar1, P("保存", "Save"), 52, 24, function()
        self:SaveCurrentTemplate()
    end, "default")
    saveBtn.tooltipText = P(
        "保存当前清单到当前专精模板（自定义模式下直接覆盖当前自定义模板）",
        "Save current list to the active spec template (or overwrite current custom template)"
    )
    saveBtn:SetPoint("RIGHT", saveAsBtn, "LEFT", -4, 0)
    self.saveBtn = saveBtn

    local addItemBtn = W.CreateButton(bar1, P("+ 物品", "+ Add"), 64, 24, function()
        self:ShowAddItemModal()
    end, "default")
    addItemBtn:SetPoint("RIGHT", saveBtn, "LEFT", -4, 0)

    -- Row 2: Context Strip + AH Actions
    local bar2 = W.CreateCard(parent, nil, 36, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    bar2:SetPoint("TOPLEFT", 12, -50)
    bar2:SetPoint("TOPRIGHT", -12, -50)

    local ctxLbl = W.CreateLabel(bar2, "", 10, Theme.COLORS.TEXT_DIM, "LEFT")
    ctxLbl:SetPoint("LEFT", 10, 0)
    self.ctxLbl = ctxLbl

    local chatBtn = W.CreateButton(bar2, P("发到聊天", "Share"), 60, 24, function()
        self:AnnounceSummary()
    end, "default")
    chatBtn:SetPoint("RIGHT", -8, 0)

    local exportBtn = W.CreateButton(bar2, P("导出清单", "Export"), 64, 24, function()
        self:ExportMissingToAuctionator()
    end, "default")
    exportBtn:SetPoint("RIGHT", chatBtn, "LEFT", -4, 0)

    local queueBtn = W.CreateButton(bar2, P("一键补货队列", "Queue Buy"), 118, 24, function()
        self:OnQueueButtonClick()
    end, "accent")
    queueBtn:EnableMouseWheel(true)
    queueBtn:SetScript("OnMouseWheel", function()
        self:OnQueueButtonClick()
    end)
    queueBtn.tooltipText = P(
        "点击或鼠标悬停并连续滚动滚轮，即可快速连买完整个清单（受暴雪客户端硬件事件限制，每件需 1 次点击/滚轮确认，高价黑单仍会自动弹窗拦截）",
        "Click or hover and scroll mouse wheel to rapidly buy the whole queue (1 hardware click/scroll per item; high-price risk modal still protects you)"
    )
    queueBtn:SetPoint("RIGHT", exportBtn, "LEFT", -4, 0)
    self.queueBtn = queueBtn

    local scanBtn = W.CreateButton(bar2, P("刷新AH", "Scan AH"), 62, 24, function()
        self:StartScanPrices()
    end, "default")
    scanBtn:SetPoint("RIGHT", queueBtn, "LEFT", -4, 0)
    self.scanBtn = scanBtn

    local directBtn = W.CreateButton(bar2, P("直接买", "Direct"), 52, 24, function()
        c.buyMode = "direct"
        wipe(self.directBoughtSet)
        self:RefreshAll()
    end, (c.buyMode == "direct") and "accent" or "default")
    directBtn.tooltipText = P("忽略背包与银行库存，直接按「计划数量」全额购买", "Ignore bag/bank stock and buy full target quantity")
    directBtn:SetPoint("RIGHT", scanBtn, "LEFT", -4, 0)
    self.directBtn = directBtn

    local fillBtn = W.CreateButton(bar2, P("补齐", "Fill"), 44, 24, function()
        c.buyMode = "fill"
        wipe(self.directBoughtSet)
        self:RefreshAll()
    end, (c.buyMode ~= "direct") and "accent" or "default")
    fillBtn.tooltipText = P("按「计划数量 - (背包 + 已保存银行库存)」仅买缺口", "Buy only missing quantity: Target - (Bag + Bank)")
    fillBtn:SetPoint("RIGHT", directBtn, "LEFT", -2, 0)
    self.fillBtn = fillBtn

    local missingBuffDrop
    missingBuffDrop = W.CreateMultiDropdown(bar2, 108, 24, function()
        local mb = GetCharCfg().missingBuffs or {}
        local out = {
            { text = P("按当前团自动识别", "Auto-detect Group"), value = "_auto_detect", isAction = true },
            { text = P("手动勾选 (10人缺Buff)", "Missing Raid Buffs"), isHeader = true },
        }
        for i = 1, #Consumables.MISSING_BUFF_ELIXIRS do
            local def = Consumables.MISSING_BUFF_ELIXIRS[i]
            out[#out + 1] = {
                text = P(def.labelZH, def.labelEN),
                value = def.key,
                checked = (mb[def.key] == true),
            }
        end
        return out
    end, function(val, checked)
        if val == "_auto_detect" then
            self:AutoDetectMissingBuffs()
            return
        end
        local mb = GetCharCfg().missingBuffs
        if type(mb) ~= "table" then
            mb = { spirit = false, intellect = false, stamina = false }
            GetCharCfg().missingBuffs = mb
        end
        mb[val] = checked
        if checked then
            if val == "spirit" then
                mb.intellect = false
            elseif val == "intellect" then
                mb.spirit = false
            end
        end
        self:SyncMissingBuffElixirs()
        self:RefreshAll()
    end, function()
        return self:GetMissingBuffSummaryText()
    end, P("缺Buff补剂", "Missing Buffs"))
    missingBuffDrop:SetPoint("RIGHT", fillBtn, "LEFT", -6, 0)
    self.missingBuffDrop = missingBuffDrop

    -- Table Header (Flask / Oil / Ammo selectors now live inline on each item cell)
    local hdr = W.CreateCard(parent, nil, 26, { 0.055, 0.048, 0.042, 0.96 }, Theme.COLORS.BORDER)
    hdr:SetPoint("TOPLEFT", 12, -92)
    hdr:SetPoint("TOPRIGHT", -12, -92)

    local function MakeCol(text, x, w, align)
        local l = W.CreateLabel(hdr, text, 10, Theme.COLORS.TEXT_MUTED, align or "LEFT")
        l:SetPoint("LEFT", x, 0)
        l:SetWidth(w)
        return l
    end
    MakeCol(P("选", "On"), 6, 24, "CENTER")
    MakeCol(P("消耗品 (合剂/暴击药/油/弹药可切换)", "Consumable (click to switch)"), 34, 226, "LEFT")
    MakeCol(P("分类", "Cat"), 262, 40, "CENTER")
    MakeCol(P("计划数量", "Target Qty"), 306, 84, "CENTER")
    MakeCol(P("已有(包+库)", "Owned"), 394, 48, "CENTER")
    local needHdrLbl = MakeCol(P("需补", "Need"), 444, 44, "CENTER")
    self.needHdrLbl = needHdrLbl
    MakeCol(P("单价", "Unit"), 492, 82, "RIGHT")
    MakeCol(P("缺口小计", "Subtotal"), 578, 88, "RIGHT")
    MakeCol(P("操作", "Action"), 674, 132, "CENTER")

    -- Scrollable Table Body
    local listCard = W.CreateCard(parent, nil, nil, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    listCard:SetPoint("TOPLEFT", 12, -120)
    listCard:SetPoint("BOTTOMRIGHT", -12, 52)

    local sf = W.CreateScrollFrame(listCard)
    sf:SetPoint("TOPLEFT", 4, -4)
    sf:SetPoint("BOTTOMRIGHT", -4, 4)
    self.sf = sf

    local emptyLbl = W.CreateLabel(sf.content, P("当前模板为空，点击右上角「+ 添加物品」自由添加消耗品。", "Template is empty. Click \"+ Add\" to add consumables."), 11, Theme.COLORS.TEXT_MUTED, "CENTER")
    emptyLbl:SetPoint("TOP", 0, -40)
    emptyLbl:Hide()
    self.emptyLbl = emptyLbl

    -- Bottom Summary Footer
    local foot = W.CreateCard(parent, nil, 38, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER)
    foot:SetPoint("BOTTOMLEFT", 12, 8)
    foot:SetPoint("BOTTOMRIGHT", -12, 8)

    local sumLbl = W.CreateLabel(foot, "", 11, Theme.COLORS.TEXT, "LEFT")
    sumLbl:SetPoint("LEFT", 12, 0)
    self.sumLbl = sumLbl

    local resetBtn = W.CreateButton(foot, P("重置清单", "Reset"), 68, 24, function()
        wipe(self.sessionBought)
        wipe(self.lastBagCounts)
        wipe(self.queueSkippedSet)
        wipe(self.directBoughtSet)
        self:LoadFromSource()
        self:RefreshAll()
    end, "default")
    resetBtn:SetPoint("RIGHT", -8, 0)

    local riskBtn = W.CreateButton(foot, P("风控阈值", "Limits"), 68, 24, function()
        self:ShowRiskSettingsModal()
    end, "default")
    riskBtn:SetPoint("RIGHT", resetBtn, "LEFT", -6, 0)

    local swapAllBtn = W.CreateButton(foot, P("一键换低价", "Swap Cheaper"), 96, 24, function()
        local count = 0
        local i = 1
        while i <= #self.workingList do
            local e = self.workingList[i]
            local pInfo = AH:GetPriceInfo(e.itemID, 1)
            if pInfo and pInfo.unitPrice and pInfo.unitPrice > 0 then
                local alt = Consumables.FindCheaperEquivalent(e.itemID, pInfo.unitPrice, function(pid)
                    return AH:GetPriceInfo(pid, 1)
                end)
                if alt and alt.itemID then
                    local beforeLen = #self.workingList
                    self:SwapEntryToItem(i, alt.itemID)
                    count = count + 1
                    if #self.workingList < beforeLen then
                        i = i - 1
                    end
                end
            end
            i = i + 1
        end
        if count == 0 then
            Compat.Print(P("当前清单中没有发现更低价的同属性可替换项。", "No cheaper equivalent items found."))
        else
            Compat.Print(P("已一键替换 " .. count .. " 项为更低价同属性物品。", "Replaced " .. count .. " item(s) with cheaper equivalents."))
        end
    end, "default")
    swapAllBtn:SetPoint("RIGHT", riskBtn, "LEFT", -6, 0)
    self.swapAllBtn = swapAllBtn

    local syncAllBtn = W.CreateButton(foot, P("同步到所有角色", "Sync All Chars"), 108, 24, function()
        self:ShowSyncAllCharsModal()
    end, "default")
    syncAllBtn.tooltipText = P(
        "将当前角色所有已保存的专精模板覆盖同步到本子账号下的所有角色（无法恢复）",
        "Overwrite all characters on this sub-account with this character's saved spec templates (irreversible)"
    )
    syncAllBtn:SetPoint("RIGHT", swapAllBtn, "LEFT", -6, 0)
    self.syncAllBtn = syncAllBtn
end

function UI:UpdateContextStrip()
    local c = GetCharCfg()
    local eng = Consumables.GetPlayerEngineering()
    local cls = Consumables.GetPlayerClass()
    local isHunter = (cls == "HUNTER")
    local specKey = self:GetActiveSpecKey()
    local isHunterSpec = (specKey == "HUNTER_BM" or specKey == "HUNTER_MM" or specKey == "HUNTER_SURV")

    local parts = {}
    if eng.hasEng then
        parts[#parts + 1] = P("工程: |cff0cd29f" .. eng.skill .. "|r", "Eng: |cff0cd29f" .. eng.skill .. "|r")
    else
        parts[#parts + 1] = P("工程: |cff888888无|r", "Eng: |cff888888No|r")
    end

    if isHunter then
        local wType = Consumables.GetPlayerRangedWeaponType()
        local wText = (wType == "bullet") and P("枪(弹)", "Gun(Shells)")
            or (wType == "arrow") and P("弓/弩(箭)", "Bow(Arrows)")
            or (wType == "none") and P("|cffff6b6b未装远程|r", "|cffff6b6bNo Ranged|r")
            or P("未知", "Unknown")
        parts[#parts + 1] = P("武器: ", "Wep: ") .. wText
    end

    local ahOpen = AH:IsAHOpen()
    parts[#parts + 1] = ahOpen
        and P("AH: |cff0cd29f开|r", "AH: |cff0cd29fOn|r")
        or P("AH: |cff888888关|r", "AH: |cff888888Off|r")

    local bc = c.bankCache
    if bc and (bc.updatedAt or 0) > 0 then
        parts[#parts + 1] = P("银行: |cff0cd29f已存|r", "Bank: |cff0cd29fSaved|r")
    else
        parts[#parts + 1] = P("银行: |cff888888未读|r", "Bank: |cff888888None|r")
    end

    if self.ctxLbl then
        self.ctxLbl:SetText(table.concat(parts, " | "))
    end
    if self.ammoBtn then
        self.ammoBtn:SetShown(isHunter or isHunterSpec)
        local m = c.ammoOverride or "auto"
        local mTxt = (m == "arrow") and P("弹药: 弓箭", "Ammo: Arrow")
            or (m == "bullet") and P("弹药: 子弹", "Ammo: Bullet")
            or P("弹药: 自动", "Ammo: Auto")
        self.ammoBtn:SetText(mTxt)
    end
end

function UI:GetNextMissingEntry()
    local buyMode = GetCharCfg().buyMode or "fill"
    for i = 1, #self.workingList do
        local e = self.workingList[i]
        if e.enabled ~= false and e.itemID and (e.qty or 0) > 0 and not self.queueSkippedSet[e.itemID] then
            if buyMode == "direct" then
                if not self.directBoughtSet[e.itemID] then
                    local owned = Consumables.GetEffectiveOwnedCount(e.itemID)
                    local rem = math.max(0, math.floor(e.qty) - self:GetSessionBought(e.itemID))
                    if rem > 0 then
                        return e, owned, rem
                    end
                end
            else
                local owned = Consumables.GetEffectiveOwnedCount(e.itemID)
                local need = GetEffectiveBuyQty(e.qty, owned, "fill", self:GetSessionBought(e.itemID))
                if need > 0 then
                    return e, owned, need
                end
            end
        end
    end
    return nil, 0, 0
end

function UI:UpdateQueueButton()
    if not self.queueBtn then return end
    if not AH:IsAHOpen() then
        self.queueBtn:SetText(P("一键补货队列", "Queue Buy"))
        self.queueBtn:SetEnabled(false)
        return
    end

    local p = AH.pendingPurchase
    if p and p.state == "buying" then
        self.queueBtn:SetText(P("购买中...", "Buying..."))
        self.queueBtn:SetEnabled(false)
        return
    end
    self.queueBtn:SetEnabled(true)

    if self.queuePending and p and p.state == "quoted" then
        local nm = Compat.TruncateUTF8(Consumables.GetItemName(p.itemID), 8)
        if self.queuePending.isItemAuction and (self.queuePending.requestedQty or 0) > p.qty then
            self.queueBtn:SetText(P("确认: ", "Confirm: ") .. nm .. " x" .. p.qty .. " (" .. P("需", "need ") .. self.queuePending.requestedQty .. ")")
        else
            self.queueBtn:SetText(P("确认: ", "Confirm: ") .. nm .. " x" .. p.qty)
        end
        return
    elseif p and p.state == "prequery" then
        self.queueBtn:SetText(P("查询中...", "Querying..."))
        return
    elseif p and p.state == "quoting" then
        self.queueBtn:SetText(P("锁价中...", "Quoting..."))
        return
    end

    local nextE, _, nextNeed = self:GetNextMissingEntry()
    if not nextE then
        self.queueBtn:SetText(P("已全部齐备", "All Stocked"))
        return
    end
    local nm = Compat.TruncateUTF8(Consumables.GetItemName(nextE.itemID), 10)
    self.queueBtn:SetText(P("补货: ", "Buy: ") .. nm .. " x" .. nextNeed)
end

function UI:BuildRestrictionContext(itemID, targetQty, ownedQty, priceInfo, liveUnitPrice, liveTotalPrice)
    local g = GetGlobalCfg()
    local c = GetCharCfg()
    local baseRec = AH:GetBaselineInfo(itemID)
    local basePrice = baseRec and baseRec.baseline or nil
    local refUnit = (liveUnitPrice and liveUnitPrice > 0) and liveUnitPrice or (priceInfo and priceInfo.unitPrice) or nil
    local cheaperAlt = Consumables.FindCheaperEquivalent(itemID, refUnit, function(peerID)
        return AH:GetPriceInfo(peerID, 1)
    end)
    if cheaperAlt then
        cheaperAlt.unitText = AH.FormatMoney(cheaperAlt.unitPrice)
    end
    return {
        isAHOpen = AH:IsAHOpen(),
        engInfo = Consumables.GetPlayerEngineering(),
        playerClass = Consumables.GetPlayerClass(),
        templateClass = self:GetActiveTemplateClass(),
        raidKey = c.raid or "hyjal",
        buyMode = c.buyMode or "fill",
        targetQty = targetQty,
        ownedQty = ownedQty,
        availableQty = priceInfo and priceInfo.available or nil,
        previewUnitPrice = priceInfo and priceInfo.unitPrice or nil,
        minUnitPrice = priceInfo and priceInfo.minUnit or nil,
        maxUnitPrice = priceInfo and priceInfo.maxUnit or nil,
        liveUnitPrice = liveUnitPrice,
        liveTotalPrice = liveTotalPrice,
        baselinePrice = basePrice,
        baselineText = basePrice and AH.FormatMoney(basePrice) or nil,
        liveUnitText = (liveUnitPrice and liveUnitPrice > 0) and AH.FormatMoney(liveUnitPrice) or nil,
        cheaperAlt = cheaperAlt,
        groupBuffs = Consumables.DetectGroupMissingBuffs(),
        workingList = self.workingList,
        spikeThresholdPct = g.spikeThresholdPct or 30,
        highSpendGold = g.highSpendGold or 200,
    }
end

function UI:TriggerPurchaseFlow(itemID, buyQty, targetQty, isFromQueue, isAutoAdvance)
    if not AH:IsAHOpen() then
        Compat.Print(P("请先打开拍卖行界面后再购买。", "Open the Auction House first."))
        return
    end
    buyQty = math.floor(tonumber(buyQty) or 0)
    if buyQty <= 0 then
        buyQty = math.max(1, math.floor(tonumber(targetQty) or 1))
    end

    local ownedQty = Consumables.GetEffectiveOwnedCount(itemID)
    local priceInfo = AH:GetPriceInfo(itemID, buyQty)
    local preCtx = self:BuildRestrictionContext(itemID, targetQty, ownedQty, priceInfo, nil, nil)

    if isFromQueue then
        self.queuePending = { itemID = itemID, qty = buyQty }
        self:UpdateQueueButton()
    end

    AH:StartQuote(itemID, buyQty, preCtx, function(ok, res)
        if not ok then
            self.queuePending = nil
            self:UpdateQueueButton()
            if isAutoAdvance then
                Compat.Print(P(
                    "已切至下一项: " .. Consumables.GetItemName(itemID) .. " x" .. buyQty .. "，点击「补货队列」继续。",
                    "Next item ready: " .. Consumables.GetItemName(itemID) .. " x" .. buyQty .. ". Click Queue Buy to continue."
                ))
                return
            end
            local itemName = Consumables.GetItemName(itemID)
            local msg
            if res == "ONLY_OWN_AUCTIONS" then
                msg = P("当前拍卖行仅有你自己账号的挂单，无法购买。", "Only your own auctions are listed.")
            elseif res == "NO_STOCK" then
                msg = P("当前拍卖行暂无该物品在售（itemID=" .. tostring(itemID) .. "）。", "No listings found on AH (itemID=" .. tostring(itemID) .. ").")
            elseif res == "PRICE_UNAVAILABLE" then
                msg = P("当前拍卖行报价不可用（可能刚被抢购或库存变动，请重试）。", "Price unavailable (stock may have changed, please retry).")
            elseif res == "TIMEOUT" then
                msg = P("拍卖行查询/锁价超时，请重试。", "AH query/quote timed out. Please retry.")
            elseif res == "THROTTLED" then
                msg = P("拍卖行请求过于频繁被节流，请稍等 1 秒重试。", "AH request throttled. Wait a moment and retry.")
            elseif res == "AH_ERROR" then
                msg = P("拍卖行返回错误，请重试。", "AH returned an error. Please retry.")
            else
                msg = P("无法发起购买请求: ", "Failed to start quote: ") .. tostring(res)
            end
            Compat.Print("|cffff6b6b" .. itemName .. " x" .. tostring(buyQty) .. "：|r" .. msg)
            return
        end

        priceInfo = AH:GetPriceInfo(itemID, buyQty)
        local actualQty = tonumber(res.qty) or buyQty
        local liveUnit = res.liveUnitPrice or 0
        local liveTotal = res.liveTotalPrice or 0
        local ctx = self:BuildRestrictionContext(itemID, targetQty, ownedQty, priceInfo, liveUnit, liveTotal)
        local blocks, warnings = Consumables.EvaluatePurchaseRestrictions(itemID, buyQty, ctx)

        if res.isItemAuction and buyQty > actualQty and ((not isFromQueue) or #warnings > 0) then
            warnings[#warnings + 1] = {
                code = "NON_COMMODITY_SINGLE",
                msg = P(
                    "非堆叠拍卖品，每次点击购买 " .. actualQty .. " 件（本次计划需 " .. buyQty .. " 件）",
                    "Non-commodity auction: buys " .. actualQty .. " per click (need " .. buyQty .. ")"
                ),
            }
        end

        if #blocks > 0 then
            AH:CancelPendingPurchase()
            self.queuePending = nil
            self:UpdateQueueButton()
            self:ShowRestrictionModal(itemID, actualQty, liveUnit, liveTotal, blocks, warnings, true, ctx.cheaperAlt, isFromQueue)
            return
        end

        if #warnings > 0 then
            self.queuePending = nil
            self:UpdateQueueButton()
            self:ShowRestrictionModal(itemID, actualQty, liveUnit, liveTotal, blocks, warnings, false, ctx.cheaperAlt, isFromQueue)
            return
        end

        if isFromQueue then
            self.queuePending = {
                itemID = itemID,
                qty = actualQty,
                requestedQty = buyQty,
                isItemAuction = (res.isItemAuction == true),
            }
            self:UpdateQueueButton()
            if res.isItemAuction and buyQty > actualQty then
                Compat.Print(P(
                    "已锁价(非堆叠单件): " .. Consumables.GetItemName(itemID) .. " x" .. actualQty .. " (" .. AH.FormatMoney(liveTotal) .. ")，本次仍需 " .. buyQty .. " 件，再次点击「补货队列」确认购买。",
                    "Quoted (single item): " .. Consumables.GetItemName(itemID) .. " x" .. actualQty .. " (" .. AH.FormatMoney(liveTotal) .. "), still need " .. buyQty .. ". Click Queue Buy again to confirm."
                ))
            else
                Compat.Print(P(
                    "已锁价: " .. Consumables.GetItemName(itemID) .. " x" .. actualQty .. " (" .. AH.FormatMoney(liveTotal) .. ")，再次点击「补货队列」确认购买。",
                    "Quoted: " .. Consumables.GetItemName(itemID) .. " x" .. actualQty .. " (" .. AH.FormatMoney(liveTotal) .. "). Click Queue Buy again to confirm."
                ))
            end
        else
            self:ShowRestrictionModal(itemID, actualQty, liveUnit, liveTotal, blocks, warnings, false, ctx.cheaperAlt, isFromQueue)
        end
    end)
    self:UpdateQueueButton()
end

function UI:OnQueueButtonClick()
    if not AH:IsAHOpen() then
        Compat.Print(P("请先打开拍卖行界面。", "Please open the Auction House first."))
        return
    end
    if self.confirmModal and self.confirmModal:IsShown() then return end
    local p = AH.pendingPurchase
    if p and p.state == "buying" then
        return
    end
    self.activeQueueMode = true
    if self.queuePending and p and p.state == "quoted" then
        AH:ConfirmPendingPurchase()
        self.queuePending = nil
        self:UpdateQueueButton()
        return
    end
    if p and (p.state == "quoting" or p.state == "prequery") then
        return
    end

    local nextE, _, need = self:GetNextMissingEntry()
    if not nextE then
        self.activeQueueMode = false
        Compat.Print(P("当前清单已勾选项目已全部齐备！", "All checked items in the list are already stocked!"))
        return
    end
    self:TriggerPurchaseFlow(nextE.itemID, need, nextE.qty, true, false)
end

function UI:StartScanPrices()
    if not AH:IsAHOpen() then
        Compat.Print(P("请先打开拍卖行界面后再刷新实时价格。", "Open the Auction House before scanning live prices."))
        return
    end
    local ids = {}
    for i = 1, #self.workingList do
        local e = self.workingList[i]
        if e.itemID then
            ids[#ids + 1] = e.itemID
            local peers = Consumables.GetEquivalentItems(e.itemID)
            for j = 1, #peers do
                ids[#ids + 1] = peers[j]
            end
        end
    end
    if #ids == 0 then return end
    if self.scanBtn then self.scanBtn:SetEnabled(false) end

    AH:ScanItems(ids, function(idx, total)
        if self.scanBtn then
            self.scanBtn:SetText(P("扫描 ", "Scan ") .. idx .. "/" .. total)
        end
    end, function(ok, res)
        if self.scanBtn then
            self.scanBtn:SetEnabled(true)
            self.scanBtn:SetText(P("刷新AH", "Scan AH"))
        end
        if ok then
            Compat.Print(P("拍卖行价格已刷新 (共 " .. tostring(res) .. " 种)。", "AH prices refreshed (" .. tostring(res) .. " items)."))
        else
            Compat.Print(P("|cffff6b6b扫描中断:|r " .. tostring(res), "|cffff6b6bScan stopped:|r " .. tostring(res)))
        end
        self:RefreshAll()
    end)
end

function UI:RefreshAll()
    if not self.sf then return end
    self:ReconcileSessionBought()
    local c = GetCharCfg()
    local buyMode = c.buyMode or "fill"

    if self.srcDrop then self.srcDrop:SetText(self:GetSourceDisplayText()) end
    if self.raidDrop then self.raidDrop:SetText(Consumables.GetRaidLabel(c.raid)) end
    if self.farmBtn then self.farmBtn:SetStyle((c.tier ~= "prog") and "accent" or "default") end
    if self.progBtn then self.progBtn:SetStyle((c.tier == "prog") and "accent" or "default") end
    if self.saveBtn then self.saveBtn:SetStyle(self.isCustomDirty and "accent" or "default") end
    if self.fillBtn then self.fillBtn:SetStyle((buyMode ~= "direct") and "accent" or "default") end
    if self.directBtn then self.directBtn:SetStyle((buyMode == "direct") and "accent" or "default") end
    if self.needHdrLbl then self.needHdrLbl:SetText((buyMode == "direct") and P("买量", "Buy") or P("需补", "Need")) end
    if self.emptyLbl then self.emptyLbl:SetShown(#self.workingList == 0) end
    if self.missingBuffDrop then self.missingBuffDrop:SetText(self:GetMissingBuffSummaryText()) end
    self:UpdateContextStrip()
    self:UpdateQueueButton()

    for i = 1, #self.rows do self.rows[i]:Hide() end

    local activeSpecKey = self:GetActiveSpecKey()
    local eng = Consumables.GetPlayerEngineering()
    local playerClass = Consumables.GetPlayerClass()
    local rangedType = (playerClass == "HUNTER") and Consumables.GetPlayerRangedWeaponType() or "unknown"
    local rowCtx = { engInfo = eng, playerClass = playerClass, rangedType = rangedType, raidKey = c.raid, workingList = self.workingList }

    local y = 0
    local checkedCount = 0
    local fullTotal = 0
    local missTotal = 0
    local sourcesSeen = {}
    local noPriceCount = 0
    local cheaperCount = 0

    for i = 1, #self.workingList do
        local e = self.workingList[i]
        local meta = Consumables.GetItemMeta(e.itemID)
        local stock = Consumables.GetEffectiveStockInfo(e.itemID)
        local owned = stock.total
        local target = math.max(0, math.floor(tonumber(e.qty) or 0))
        local bought = self:GetSessionBought(e.itemID)
        local need = GetEffectiveBuyQty(target, owned, buyMode, bought)
        local priceInfo = AH:GetPriceInfo(e.itemID, (need > 0) and need or target)

        if e.enabled ~= false then
            checkedCount = checkedCount + 1
            if priceInfo and priceInfo.unitPrice then
                fullTotal = fullTotal + priceInfo.unitPrice * target
                if need > 0 then
                    missTotal = missTotal + (priceInfo.totalCost or (priceInfo.unitPrice * need))
                end
                sourcesSeen[priceInfo.source] = true
            else
                noPriceCount = noPriceCount + 1
            end
        end

        local r = self.rows[i]
        if not r then
            r = self:CreateTableRow(self.sf.content)
            self.rows[i] = r
        end

        r.entryIndex = i
        r.entry = e
        r:SetPoint("TOPLEFT", 0, -y)
        r:SetPoint("TOPRIGHT", -6, -y)
        Theme:SetBackdrop(r, (i % 2 == 1) and Theme.COLORS.BG_ROW_ODD or Theme.COLORS.BG_ROW_EVEN, { 1, 1, 1, 0.03 }, 1)

        r.chk:SetChecked(e.enabled ~= false, true)
        r.icon:SetTexture(Consumables.GetItemIcon(e.itemID))

        local nm = Consumables.GetItemName(e.itemID)
        local badgeParts = {}
        if e.missingBuffTag then
            for bIdx = 1, #Consumables.MISSING_BUFF_ELIXIRS do
                local def = Consumables.MISSING_BUFF_ELIXIRS[bIdx]
                if def.key == e.missingBuffTag then
                    badgeParts[#badgeParts + 1] = "|cff38bdf8[" .. P(def.badgeZH, def.badgeEN) .. "]|r"
                    break
                end
            end
        end
        rowCtx.entryEnabled = (e.enabled ~= false)
        local warnTag = Consumables.GetItemRowWarnings(e.itemID, rowCtx)
        if warnTag then
            badgeParts[#badgeParts + 1] = "|cffff9f43[" .. warnTag .. "]|r"
        end
        local cheaperAlt = nil
        if priceInfo and priceInfo.unitPrice and priceInfo.unitPrice > 0 then
            local spikePct = tonumber(GetGlobalCfg().spikeThresholdPct) or 30
            local baseRec = AH:GetBaselineInfo(e.itemID)
            if baseRec and baseRec.baseline and baseRec.baseline > 0
                and priceInfo.unitPrice > baseRec.baseline * (1 + spikePct / 100) then
                local bPct = math.floor(((priceInfo.unitPrice - baseRec.baseline) / baseRec.baseline) * 100 + 0.5)
                badgeParts[#badgeParts + 1] = "|cffff5555[" .. P("高价+", "High+") .. bPct .. "%]|r"
            end
            cheaperAlt = Consumables.FindCheaperEquivalent(e.itemID, priceInfo.unitPrice, function(pid)
                return AH:GetPriceInfo(pid, 1)
            end)
            if cheaperAlt then
                badgeParts[#badgeParts + 1] = "|cffffb347[" .. P("有更低同效", "Cheaper Alt") .. "]|r"
            end
        end
        if #badgeParts > 0 then
            r.nameLbl:SetText(nm .. " " .. table.concat(badgeParts, " "))
        else
            r.nameLbl:SetText(nm)
        end
        local switchKind, switchOpts = Consumables.GetRowSwitchOptions(e.itemID, activeSpecKey)
        r.switchKind = switchKind
        r.switchOptions = switchOpts
        if r.dropBg and r.dropArrow then
            if switchKind then
                r.dropBg:Show()
                r.dropArrow:Show()
                r.nameLbl:SetWidth(178)
            else
                r.dropBg:Hide()
                r.dropArrow:Hide()
                r.nameLbl:SetWidth(194)
            end
        end
        r.cheaperAlt = cheaperAlt
        if cheaperAlt and cheaperAlt.itemID then
            cheaperCount = cheaperCount + 1
        end
        if r.swapBtn then
            if cheaperAlt and cheaperAlt.itemID then
                r.swapBtn.tooltipText = P(
                    "点击将【" .. nm .. "】替换为同效低价【" .. (cheaperAlt.name or "?") .. "】(" .. AH.FormatMoney(cheaperAlt.unitPrice) .. ", 省" .. tostring(cheaperAlt.savePct or 0) .. "%)",
                    "Click to swap [" .. nm .. "] -> [" .. (cheaperAlt.name or "?") .. "] (" .. AH.FormatMoney(cheaperAlt.unitPrice) .. ", -" .. tostring(cheaperAlt.savePct or 0) .. "%)"
                )
                r.swapBtn:SetStyle("accent")
                r.swapBtn:Show()
            else
                r.swapBtn.tooltipText = nil
                r.swapBtn:Hide()
            end
        end

        local catKey = meta and meta.cat or "other"
        r.catLbl:SetText(Consumables.GetCategoryLabel(catKey))

        if not r.qtyBox.editBox:HasFocus() then
            r.qtyBox:SetText(tostring(target))
        end

        local equivMark = ((stock.equivTotal or 0) > 0) and "|cff0cd29f*|r" or ""
        if stock.bank > 0 then
            r.ownedLbl:SetText(tostring(stock.bag) .. "|cff66c2ff+" .. tostring(stock.bank) .. "|r" .. equivMark)
        else
            r.ownedLbl:SetText(tostring(stock.bag) .. equivMark)
        end
        if need == 0 then
            if bought > 0 then
                r.needLbl:SetText("|cff0cd29f" .. P("已买(邮)", "Mailed") .. "|r")
            else
                r.needLbl:SetText("|cff0cd29f" .. P("已齐", "OK") .. "|r")
            end
        else
            r.needLbl:SetText("|cffffb347" .. tostring(need) .. "|r")
        end

        if priceInfo and priceInfo.unitPrice then
            r.unitLbl:SetText(AH.FormatMoney(priceInfo.unitPrice))
        else
            r.unitLbl:SetText("|cff666666" .. P("无价", "N/A") .. "|r")
        end

        if need == 0 then
            r.subLbl:SetText("|cff666666-|r")
        elseif priceInfo and priceInfo.totalCost then
            r.subLbl:SetText(AH.FormatMoney(priceInfo.totalCost))
        elseif priceInfo and priceInfo.unitPrice then
            r.subLbl:SetText(AH.FormatMoney(priceInfo.unitPrice * need))
        else
            r.subLbl:SetText("|cff666666-|r")
        end

        r.buyBtn:SetEnabled(AH:IsAHOpen())
        r.buyBtn:SetText(need > 0 and P("购买", "Buy") or P("加购", "More"))

        r:Show()
        y = y + 32
    end

    self.sf.content:SetHeight(math.max(60, y + 6))
    self.sf:UpdateThumb()

    if self.swapAllBtn then
        if cheaperCount > 0 then
            self.swapAllBtn:SetText(P("一键换低价(" .. cheaperCount .. ")", "Swap (" .. cheaperCount .. ")"))
            self.swapAllBtn:SetStyle("accent")
        else
            self.swapAllBtn:SetText(P("一键换低价", "Swap Cheaper"))
            self.swapAllBtn:SetStyle("default")
        end
    end

    local srcParts = {}
    for s in pairs(sourcesSeen) do srcParts[#srcParts + 1] = AH.GetSourceLabel(s) end
    local srcText = (#srcParts > 0) and table.concat(srcParts, "/") or P("无数据(请在AH刷新)", "No Data")
    if noPriceCount > 0 then
        srcText = srcText .. P(" (" .. noPriceCount .. "项缺价)", " (" .. noPriceCount .. " unpriced)")
    end

    if self.sumLbl then
        local modeCostLbl = (buyMode == "direct") and P("直接买需花: ", "Direct: ") or P("补齐缺口: ", "Missing: ")
        self.sumLbl:SetText(P(
            "已选 " .. checkedCount .. " 项  |  整场总价: " .. AH.FormatMoney(fullTotal) .. "  |  " .. modeCostLbl .. AH.FormatMoney(missTotal) .. "  |  来源: |cffaaaaaa" .. srcText .. "|r",
            checkedCount .. " items  |  Full: " .. AH.FormatMoney(fullTotal) .. "  |  " .. modeCostLbl .. AH.FormatMoney(missTotal) .. "  |  Src: |cffaaaaaa" .. srcText .. "|r"
        ))
    end
end

function UI:CreateTableRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetHeight(30)

    local chk = W.CreateToggle(r, true, function(val)
        if r.entry then
            r.entry.enabled = val
            if val then
                self:DisableConflictingItems(r.entry.itemID, false)
            end
            self.isCustomDirty = true
            self:RefreshAll()
        end
    end)
    chk:SetSize(28, 16)
    chk:SetPoint("LEFT", 2, 0)
    r.chk = chk

    local itemBtn = CreateFrame("Button", nil, r)
    itemBtn:SetPoint("LEFT", 32, 0)
    itemBtn:SetSize(226, 24)

    local dropBg = CreateFrame("Frame", nil, itemBtn)
    dropBg:SetAllPoints()
    dropBg:SetFrameLevel(math.max(0, itemBtn:GetFrameLevel() - 1))
    Theme:SetBackdrop(dropBg, { 0.045, 0.040, 0.035, 0.92 }, { 1, 1, 1, 0.16 }, 1)
    dropBg:Hide()
    r.dropBg = dropBg

    local iconFrame = CreateFrame("Frame", nil, itemBtn)
    iconFrame:SetSize(20, 20)
    iconFrame:SetPoint("LEFT", 3, 0)
    local icon = iconFrame:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.icon = icon

    local nameLbl = W.CreateLabel(itemBtn, "", 11, Theme.COLORS.TEXT, "LEFT")
    nameLbl:SetPoint("LEFT", 27, 0)
    nameLbl:SetWidth(194)
    if nameLbl.SetWordWrap then nameLbl:SetWordWrap(false) end
    r.nameLbl = nameLbl

    local dropArrow = W.CreateLabel(itemBtn, "v", 10, Theme.COLORS.TEXT_DIM, "CENTER")
    dropArrow:SetPoint("RIGHT", -6, 0)
    dropArrow:Hide()
    r.dropArrow = dropArrow

    itemBtn:SetScript("OnEnter", function()
        if not r.entry or not r.entry.itemID then return end
        if r.switchKind and r.dropBg then
            Theme:SetBorderColor(r.dropBg, 1, 1, 1, 0.34)
        end
        _G.GameTooltip:SetOwner(itemBtn, "ANCHOR_RIGHT")
        _G.GameTooltip:SetItemByID(r.entry.itemID)
        local meta = Consumables.GetItemMeta(r.entry.itemID)
        if meta and (meta.noteZH or meta.noteEN) then
            _G.GameTooltip:AddLine(" ")
            _G.GameTooltip:AddLine("FRT: " .. P(meta.noteZH or "", meta.noteEN or ""), 0.45, 0.85, 0.72, true)
        end
        if r.switchKind then
            _G.GameTooltip:AddLine(P("点击下拉切换同类物品（仅修改本行）", "Click to switch item (this row only)"), 0.25, 0.88, 0.72, true)
        end
        local stock = Consumables.GetEffectiveStockInfo(r.entry.itemID)
        if stock.hasBankCache then
            _G.GameTooltip:AddLine(P(
                "本品库存: 背包 " .. stock.selfBag .. " + 银行 " .. stock.selfBank .. " = 共 " .. stock.selfTotal,
                "Item Stock: Bag " .. stock.selfBag .. " + Bank " .. stock.selfBank .. " = " .. stock.selfTotal
            ), 0.45, 0.78, 1.0, true)
        else
            _G.GameTooltip:AddLine(P(
                "本品库存: 背包 " .. stock.selfBag .. " (打开银行后自动记录银行库存)",
                "Item Stock: Bag " .. stock.selfBag .. " (open bank to cache bank stock)"
            ), 0.7, 0.7, 0.7, true)
        end
        if (stock.equivTotal or 0) > 0 and stock.equivDetails then
            local eqParts = {}
            for ei = 1, #stock.equivDetails do
                local d = stock.equivDetails[ei]
                eqParts[#eqParts + 1] = d.name .. "x" .. tostring(d.total)
            end
            _G.GameTooltip:AddLine(P(
                "含同效库存: " .. table.concat(eqParts, ", ") .. " (合计 " .. stock.total .. "，补货自动计入)",
                "Equiv Stock: " .. table.concat(eqParts, ", ") .. " (total " .. stock.total .. ", counted)"
            ), 0.05, 0.82, 0.62, true)
        end
        local bought = self:GetSessionBought(r.entry.itemID)
        if bought > 0 then
            _G.GameTooltip:AddLine(P(
                "本次AH已买(待取信): " .. bought,
                "Bought this session (in mail): " .. bought
            ), 0.15, 0.90, 0.65, true)
        end
        local wTag = Consumables.GetItemRowWarnings(r.entry.itemID, { raidKey = GetCharCfg().raid })
        if wTag then
            _G.GameTooltip:AddLine(P("限制提示: ", "Restriction: ") .. wTag, 1.0, 0.55, 0.25, true)
        end
        local baseRec = AH:GetBaselineInfo(r.entry.itemID)
        local pInfo = AH:GetPriceInfo(r.entry.itemID, 1)
        if baseRec and baseRec.baseline and baseRec.baseline > 0 then
            local spikePct = tonumber(GetGlobalCfg().spikeThresholdPct) or 30
            local isSpiked = pInfo and pInfo.unitPrice and (pInfo.unitPrice > baseRec.baseline * (1 + spikePct / 100))
            if isSpiked then
                local bPct = math.floor(((pInfo.unitPrice - baseRec.baseline) / baseRec.baseline) * 100 + 0.5)
                _G.GameTooltip:AddLine(P("历史参考价: ", "Baseline: ") .. AH.FormatMoney(baseRec.baseline) .. P(" (当前高出 " .. bPct .. "%)", " (+" .. bPct .. "% now)"), 1.0, 0.35, 0.35, true)
            else
                _G.GameTooltip:AddLine(P("历史参考价: ", "Baseline: ") .. AH.FormatMoney(baseRec.baseline), 0.72, 0.82, 0.72, true)
            end
        end
        if pInfo and pInfo.unitPrice and pInfo.unitPrice > 0 then
            local alt = Consumables.FindCheaperEquivalent(r.entry.itemID, pInfo.unitPrice, function(pid)
                return AH:GetPriceInfo(pid, 1)
            end)
            if alt then
                _G.GameTooltip:AddLine(P(
                    "同类更低: " .. alt.name .. " (" .. AH.FormatMoney(alt.unitPrice) .. ", 省" .. tostring(alt.savePct) .. "%)",
                    "Cheaper Peer: " .. alt.name .. " (" .. AH.FormatMoney(alt.unitPrice) .. ", -" .. tostring(alt.savePct) .. "%)"
                ), 1.0, 0.75, 0.28, true)
            end
        end
        _G.GameTooltip:Show()
    end)
    itemBtn:SetScript("OnLeave", function()
        if r.switchKind and r.dropBg then
            Theme:SetBorderColor(r.dropBg, 1, 1, 1, 0.16)
        end
        _G.GameTooltip:Hide()
    end)
    itemBtn:SetScript("OnClick", function(selfBtn)
        if not r.entryIndex or not r.switchOptions or not r.entry then return end
        local menuItems = {}
        for j = 1, #r.switchOptions do
            local opt = r.switchOptions[j]
            local nm = Consumables.GetItemName(opt.id)
            local tag = (opt.tagZH or opt.tagEN) and (" (" .. P(opt.tagZH or "", opt.tagEN or "") .. ")") or ""
            local pInfo = AH:GetPriceInfo(opt.id, 1)
            local priceTxt = (pInfo and pInfo.unitPrice) and ("  " .. AH.FormatMoney(pInfo.unitPrice)) or ""
            local optID = opt.id
            menuItems[#menuItems + 1] = {
                text = nm .. tag .. priceTxt,
                value = optID,
                selected = (optID == r.entry.itemID),
                onClick = function()
                    self:ReplaceRowItem(r.entryIndex, optID)
                end,
            }
        end
        W.ShowMenu(selfBtn, menuItems, 236)
    end)
    r.itemBtn = itemBtn

    local catLbl = W.CreateLabel(r, "", 10, Theme.COLORS.TEXT_DIM, "CENTER")
    catLbl:SetPoint("LEFT", 262, 0)
    catLbl:SetWidth(40)
    r.catLbl = catLbl

    local function StepAmount(itemID)
        local m = Consumables.GetItemMeta(itemID)
        return (m and m.cat == "ammo") and 200 or 1
    end

    local minusBtn = W.CreateButton(r, "-", 20, 20, function()
        if not r.entry then return end
        local step = StepAmount(r.entry.itemID)
        r.entry.qty = math.max(0, (tonumber(r.entry.qty) or 0) - step)
        self.isCustomDirty = true
        self:RefreshAll()
    end, "default")
    minusBtn:SetPoint("LEFT", 306, 0)

    local qtyBox = W.CreateEditBox(r, 40, 20, "0")
    qtyBox:SetPoint("LEFT", minusBtn, "RIGHT", 2, 0)
    qtyBox.editBox:SetJustifyH("CENTER")
    qtyBox.onEnterPressed = function(txt)
        if not r.entry then return end
        local n = math.floor(tonumber(txt) or 0)
        if n < 0 then n = 0 end
        r.entry.qty = n
        self.isCustomDirty = true
        self:RefreshAll()
    end
    qtyBox.editBox:HookScript("OnEditFocusLost", function(eb)
        if not r.entry then return end
        local n = math.floor(tonumber(eb:GetText() or "") or r.entry.qty or 0)
        if n < 0 then n = 0 end
        if n ~= r.entry.qty then
            r.entry.qty = n
            self.isCustomDirty = true
            self:RefreshAll()
        end
    end)
    r.qtyBox = qtyBox

    local plusBtn = W.CreateButton(r, "+", 20, 20, function()
        if not r.entry then return end
        local step = StepAmount(r.entry.itemID)
        r.entry.qty = (tonumber(r.entry.qty) or 0) + step
        self.isCustomDirty = true
        self:RefreshAll()
    end, "default")
    plusBtn:SetPoint("LEFT", qtyBox, "RIGHT", 2, 0)

    local ownedLbl = W.CreateLabel(r, "0", 11, Theme.COLORS.TEXT_DIM, "CENTER")
    ownedLbl:SetPoint("LEFT", 394, 0)
    ownedLbl:SetWidth(48)
    r.ownedLbl = ownedLbl

    local needLbl = W.CreateLabel(r, "0", 11, Theme.COLORS.TEXT, "CENTER")
    needLbl:SetPoint("LEFT", 444, 0)
    needLbl:SetWidth(44)
    r.needLbl = needLbl

    local unitLbl = W.CreateLabel(r, "-", 10, Theme.COLORS.TEXT_DIM, "RIGHT")
    unitLbl:SetPoint("LEFT", 492, 0)
    unitLbl:SetWidth(82)
    r.unitLbl = unitLbl

    local subLbl = W.CreateLabel(r, "-", 10, Theme.COLORS.TEXT, "RIGHT")
    subLbl:SetPoint("LEFT", 578, 0)
    subLbl:SetWidth(88)
    r.subLbl = subLbl

    local swapBtn = W.CreateButton(r, P("换低价", "Swap"), 52, 20, function()
        if r.entryIndex and r.cheaperAlt and r.cheaperAlt.itemID then
            self:SwapEntryToItem(r.entryIndex, r.cheaperAlt.itemID)
        end
    end, "default")
    swapBtn:SetPoint("LEFT", 674, 0)
    swapBtn:Hide()
    r.swapBtn = swapBtn

    local buyBtn = W.CreateButton(r, P("购买", "Buy"), 48, 20, function()
        if not r.entry then return end
        local buyMode = GetCharCfg().buyMode or "fill"
        local owned = Consumables.GetEffectiveOwnedCount(r.entry.itemID)
        local target = math.max(1, math.floor(tonumber(r.entry.qty) or 1))
        local buyQty = GetEffectiveBuyQty(target, owned, buyMode, self:GetSessionBought(r.entry.itemID))
        self:TriggerPurchaseFlow(r.entry.itemID, (buyQty > 0) and buyQty or target, target, false, false)
    end, "accent")
    buyBtn:SetPoint("LEFT", 730, 0)
    r.buyBtn = buyBtn

    local delBtn = W.CreateButton(r, "X", 22, 20, function()
        if r.entryIndex and self.workingList[r.entryIndex] then
            table.remove(self.workingList, r.entryIndex)
            self.isCustomDirty = true
            self:RefreshAll()
        end
    end, "danger")
    delBtn:SetPoint("LEFT", buyBtn, "RIGHT", 4, 0)

    return r
end

function UI:ExportMissingToAuctionator()
    local c = GetCharCfg()
    local buyMode = c.buyMode or "fill"
    local listName = P("[FRT] ", "[FRT] ") .. Consumables.GetRaidLabel(c.raid) .. "-" .. (c.tier == "prog" and P("开荒", "Prog") or P("伐木", "Farm"))
    local entries = {}
    for i = 1, #self.workingList do
        local e = self.workingList[i]
        if e.enabled ~= false and e.itemID and (e.qty or 0) > 0 then
            local owned = Consumables.GetEffectiveOwnedCount(e.itemID)
            local need = GetEffectiveBuyQty(e.qty, owned, buyMode, self:GetSessionBought(e.itemID))
            if need > 0 then
                entries[#entries + 1] = {
                    itemID = e.itemID,
                    name = Consumables.GetItemName(e.itemID),
                    need = need,
                }
            end
        end
    end
    AH:ExportShoppingList(listName, entries)
end

function UI:AnnounceSummary()
    local c = GetCharCfg()
    local total = 0
    local miss = 0
    local parts = {}
    for i = 1, #self.workingList do
        local e = self.workingList[i]
        if e.enabled ~= false and e.itemID and (e.qty or 0) > 0 then
            local owned = Consumables.GetEffectiveOwnedCount(e.itemID)
            local need = GetEffectiveBuyQty(e.qty, owned, "fill", self:GetSessionBought(e.itemID))
            local p = AH:GetPriceInfo(e.itemID, (need > 0) and need or e.qty)
            if p and p.unitPrice then
                total = total + p.unitPrice * e.qty
                if need > 0 then
                    miss = miss + (p.totalCost or (p.unitPrice * need))
                end
            end
            if need > 0 and #parts < 6 then
                parts[#parts + 1] = Consumables.GetItemName(e.itemID) .. "x" .. need
            end
        end
    end
    local line = "[FRT] " .. Consumables.GetRaidLabel(c.raid)
        .. "(" .. (c.tier == "prog" and P("开荒", "Prog") or P("伐木", "Farm")) .. ") "
        .. P("总价:", "Full:") .. math.floor(total / 10000) .. "g "
        .. P("缺口:", "Miss:") .. math.floor(miss / 10000) .. "g"
    if #parts > 0 then
        line = line .. " | " .. table.concat(parts, ", ")
    end
    Compat.Print(line)
end

-- Restriction & Purchase Confirmation Modal
function UI:ShowRestrictionModal(itemID, qty, unitPrice, totalPrice, blocks, warnings, isBlocked, cheaperAlt, isFromQueue)
    if not self.confirmModal then
        local m = W.CreateModal(P("购买确认与限制提示", "Purchase Confirmation"), 480, 320)

        local itemLbl = W.CreateLabel(m.body, "", 13, Theme.COLORS.TEXT, "LEFT")
        itemLbl:SetPoint("TOPLEFT", 0, -2)
        itemLbl:SetPoint("TOPRIGHT", 0, -2)
        m.itemLbl = itemLbl

        local priceLbl = W.CreateLabel(m.body, "", 11, Theme.COLORS.TEXT_DIM, "LEFT")
        priceLbl:SetPoint("TOPLEFT", 0, -24)
        priceLbl:SetPoint("TOPRIGHT", 0, -24)
        m.priceLbl = priceLbl

        local stockLbl = W.CreateLabel(m.body, "", 10, Theme.COLORS.TEXT_DIM, "LEFT")
        stockLbl:SetPoint("TOPLEFT", 0, -40)
        stockLbl:SetPoint("TOPRIGHT", 0, -40)
        m.stockLbl = stockLbl

        local box = W.CreateCard(m.body, nil, nil, { 0.04, 0.036, 0.032, 0.96 }, Theme.COLORS.BORDER)
        box:SetPoint("TOPLEFT", 0, -58)
        box:SetPoint("BOTTOMRIGHT", 0, 42)

        local msgLbl = W.CreateLabel(box, "", 11, Theme.COLORS.TEXT, "LEFT")
        msgLbl:SetPoint("TOPLEFT", 10, -10)
        msgLbl:SetPoint("TOPRIGHT", -10, -10)
        if msgLbl.SetJustifyV then msgLbl:SetJustifyV("TOP") end
        if msgLbl.SetWordWrap then msgLbl:SetWordWrap(true) end
        m.msgLbl = msgLbl

        local cancelBtn = W.CreateButton(m.body, P("取消购买", "Cancel"), 74, 28, function()
            if self.autoAdvanceTimer then
                self.autoAdvanceTimer:Cancel()
                self.autoAdvanceTimer = nil
            end
            self.activeQueueMode = false
            AH:CancelPendingPurchase()
            m:Hide()
            self:UpdateQueueButton()
        end, "default")
        cancelBtn:SetPoint("BOTTOMRIGHT", 0, 0)
        m.cancelBtn = cancelBtn

        local okBtn = W.CreateButton(m.body, P("确认仍然购买", "Confirm & Buy"), 104, 28, function()
            m._confirming = true
            AH:ConfirmPendingPurchase()
            m:Hide()
            m._confirming = false
            self:UpdateQueueButton()
        end, "accent")
        okBtn:SetPoint("RIGHT", cancelBtn, "LEFT", -6, 0)
        m.okBtn = okBtn

        local skipBtn = W.CreateButton(m.body, P("跳过此项", "Skip"), 72, 28, function()
            local skipID = m.currentItemID
            m._confirming = false
            AH:CancelPendingPurchase()
            m:Hide()
            if skipID then
                self.queueSkippedSet[skipID] = true
            end
            self:RefreshAll()
            local nextE, _, nextNeed = self:GetNextMissingEntry()
            if nextE then
                self:TriggerPurchaseFlow(nextE.itemID, nextNeed, nextE.qty, true, false)
            else
                self.activeQueueMode = false
                self:UpdateQueueButton()
                Compat.Print(P("队列中已无其他待购项目。", "No more pending items in queue."))
            end
        end, "default")
        skipBtn:SetPoint("RIGHT", okBtn, "LEFT", -6, 0)
        skipBtn:Hide()
        m.skipBtn = skipBtn

        local switchBtn = W.CreateButton(m.body, "", 156, 28, function()
            if m.switchAction then
                m._confirming = false
                m:Hide()
                m.switchAction()
            end
        end, "default")
        switchBtn:SetPoint("BOTTOMLEFT", 0, 0)
        switchBtn:Hide()
        m.switchBtn = switchBtn

        m:SetScript("OnHide", function()
            if not m._confirming and AH.pendingPurchase and AH.pendingPurchase.state == "quoted" then
                AH:CancelPendingPurchase()
            end
        end)

        self.confirmModal = m
    end

    local m = self.confirmModal
    m._confirming = false
    m.currentItemID = itemID
    if m.skipBtn then
        m.skipBtn:SetShown(isFromQueue == true)
    end
    local nm = Consumables.GetItemName(itemID)
    local stock = Consumables.GetEffectiveStockInfo(itemID)
    local buyMode = GetCharCfg().buyMode or "fill"
    local modeTxt = (buyMode == "direct") and P("直接买", "Direct") or P("补齐", "Fill")
    local targetQty = 0
    for i = 1, #self.workingList do
        if self.workingList[i].itemID == itemID then
            targetQty = math.max(1, math.floor(tonumber(self.workingList[i].qty) or 1))
            break
        end
    end
    local fillQty = math.max(0, targetQty - stock.total)

    m.itemLbl:SetText(nm .. "  x" .. tostring(qty))
    m.priceLbl:SetText(P(
        "实时单价: " .. AH.FormatMoney(unitPrice) .. "    总价: " .. AH.FormatMoney(totalPrice),
        "Unit: " .. AH.FormatMoney(unitPrice) .. "    Total: " .. AH.FormatMoney(totalPrice)
    ))
    if stock.hasBankCache then
        m.stockLbl:SetText(P(
            "库存: 背包 " .. stock.bag .. " + 银行 " .. stock.bank .. " = 共 " .. stock.total .. "  |  模式: " .. modeTxt,
            "Stock: Bag " .. stock.bag .. " + Bank " .. stock.bank .. " = " .. stock.total .. "  |  Mode: " .. modeTxt
        ))
    else
        m.stockLbl:SetText(P(
            "库存: 背包 " .. stock.bag .. " (未读取银行)  |  模式: " .. modeTxt,
            "Stock: Bag " .. stock.bag .. " (no bank cache)  |  Mode: " .. modeTxt
        ))
    end

    if not isBlocked and cheaperAlt and cheaperAlt.itemID then
        local aName = Compat.TruncateUTF8(cheaperAlt.name or "?", 10)
        m.switchBtn:SetText(P("改买【" .. aName .. "】", "Buy " .. aName))
        m.switchBtn:SetWidth(156)
        m.switchAction = function()
            self:TriggerPurchaseFlow(cheaperAlt.itemID, qty, targetQty, false)
        end
        m.switchBtn:Show()
    elseif not isBlocked and targetQty > 0 and stock.total > 0 and fillQty > 0 and fillQty ~= targetQty then
        m.switchBtn:SetWidth(136)
        if qty == fillQty then
            m.switchBtn:SetText(P("改为直接买 (x" .. targetQty .. ")", "Buy Full (x" .. targetQty .. ")"))
            m.switchAction = function()
                self:TriggerPurchaseFlow(itemID, targetQty, targetQty, false)
            end
        else
            m.switchBtn:SetText(P("改为补齐 (x" .. fillQty .. ")", "Fill Only (x" .. fillQty .. ")"))
            m.switchAction = function()
                self:TriggerPurchaseFlow(itemID, fillQty, targetQty, false)
            end
        end
        m.switchBtn:Show()
    else
        m.switchAction = nil
        m.switchBtn:Hide()
    end

    local lines = {}
    for i = 1, #blocks do
        local msgText = (type(blocks[i]) == "table" and blocks[i].msg) or tostring(blocks[i])
        lines[#lines + 1] = "|cffff5555" .. P("[无法购买] ", "[Blocked] ") .. msgText .. "|r"
    end
    for i = 1, #warnings do
        local msgText = (type(warnings[i]) == "table" and warnings[i].msg) or tostring(warnings[i])
        lines[#lines + 1] = "|cffffb347" .. P("[提醒] ", "[Warning] ") .. msgText .. "|r"
    end
    if #lines == 0 then
        lines[#lines + 1] = "|cff0cd29f" .. P("未发现限制或价格异常，点击确认即可完成购买。", "No restrictions detected. Click Confirm to purchase.") .. "|r"
    end
    m.msgLbl:SetText(table.concat(lines, "\n\n"))

    m.okBtn:SetShown(not isBlocked)
    m.okBtn:SetText((#warnings > 0) and P("确认仍然购买", "Confirm Anyway") or P("确认购买", "Confirm Buy"))
    m.okBtn:SetStyle((#warnings > 0) and "danger" or "accent")
    m:Show()
end

-- Custom Template Actions
function UI:SaveCurrentTemplate()
    local c = GetCharCfg()
    local g = GetGlobalCfg()
    if c.sourceKind == "custom" and c.customTemplateId then
        local tpl = FRT.DB and FRT.DB.FindPrepTemplate and FRT.DB:FindPrepTemplate(c.customTemplateId)
        if not tpl then return false end
        tpl.items = Compat.DeepCopy(self.workingList)
        tpl.raidKey = c.raid
        tpl.tierKey = c.tier
        tpl.includeBombs = (g.includeBombs ~= false)
        FRT.DB:SavePrepTemplate(tpl)
        self.isCustomDirty = false
        self:RefreshAll()
        Compat.Print(P("已保存修改至模板: ", "Saved template: ") .. (tpl.name or "?"))
        return true
    end

    local specKey = self:GetActiveSpecKey()
    if not (FRT.DB and FRT.DB.SaveCharSpecTemplate) then return false end
    FRT.DB:SaveCharSpecTemplate(specKey, {
        items = self.workingList,
        raidKey = c.raid,
        tierKey = c.tier,
        includeBombs = (g.includeBombs ~= false),
    })
    self.isCustomDirty = false
    self:RefreshAll()
    local info = FRT.SpecRules and FRT.SpecRules.SPECS and FRT.SpecRules.SPECS[specKey]
    local sName = info and info.name or specKey
    Compat.Print(P(
        "已保存专精模板: " .. sName .. "（共 " .. tostring(#self.workingList) .. " 项）。",
        "Saved spec template: " .. sName .. " (" .. tostring(#self.workingList) .. " items)."
    ))
    return true
end

function UI:ShowSyncAllCharsModal()
    if not self.syncAllModal then
        local m = W.CreateModal(P("确认同步到所有角色", "Confirm Sync to All Characters"), 460, 265)

        local summaryLbl = W.CreateLabel(m.body, "", 11, Theme.COLORS.TEXT, "LEFT")
        summaryLbl:SetPoint("TOPLEFT", 0, -4)
        summaryLbl:SetPoint("TOPRIGHT", 0, -4)
        summaryLbl:SetWordWrap(true)
        m.summaryLbl = summaryLbl

        local dirtyLbl = W.CreateLabel(m.body, "", 10, { 1.0, 0.72, 0.28, 1 }, "LEFT")
        dirtyLbl:SetPoint("TOPLEFT", summaryLbl, "BOTTOMLEFT", 0, -10)
        dirtyLbl:SetPoint("TOPRIGHT", summaryLbl, "BOTTOMRIGHT", 0, -10)
        dirtyLbl:SetWordWrap(true)
        m.dirtyLbl = dirtyLbl

        local warnLbl = W.CreateLabel(
            m.body,
            P(
                "确认将当前角色已保存的所有专精模板，同步覆盖到当前魔兽子账号下的所有角色吗？\n\n|cffff5555警告：其他角色上线后，其原有已保存的专精模板将被直接覆盖，且此操作无法恢复！|r\n\n（提示：受魔兽客户端存档机制限制，同步范围仅限当前同一魔兽子账号下的所有角色。）",
                "Sync all saved spec templates from this character to ALL characters on this WoW sub-account?\n\n|cffff5555Warning: Other characters' existing saved spec templates will be overwritten on login. This cannot be undone!|r\n\n(Note: Due to WoW SavedVariables limits, syncing applies only to characters on the same sub-account.)"
            ),
            11,
            Theme.COLORS.TEXT_DIM,
            "LEFT"
        )
        warnLbl:SetPoint("TOPLEFT", dirtyLbl, "BOTTOMLEFT", 0, -12)
        warnLbl:SetPoint("TOPRIGHT", dirtyLbl, "BOTTOMRIGHT", 0, -12)
        warnLbl:SetWordWrap(true)

        local cancelBtn = W.CreateButton(m.body, P("取消", "Cancel"), 80, 26, function()
            m:Hide()
        end, "default")
        cancelBtn:SetPoint("BOTTOMRIGHT", -124, 0)

        local confirmBtn = W.CreateButton(m.body, P("确认覆盖同步", "Overwrite All"), 116, 26, function()
            local cnt = FRT.DB and FRT.DB.SyncAllCharSpecTemplatesToAccount and FRT.DB:SyncAllCharSpecTemplatesToAccount() or 0
            m:Hide()
            Compat.Print(P(
                "已将当前角色的 " .. tostring(cnt) .. " 个专精模板同步至本子账号所有角色（其他角色上线后将自动覆盖生效，无法恢复）。",
                "Synced " .. tostring(cnt) .. " spec template(s) to all characters on this sub-account (irreversible)."
            ))
        end, "danger")
        confirmBtn:SetPoint("BOTTOMRIGHT", 0, 0)
        m.confirmBtn = confirmBtn

        self.syncAllModal = m
    end

    local m = self.syncAllModal
    local savedMap = (FRT.DB and FRT.DB.GetAllCharSpecTemplates and FRT.DB:GetAllCharSpecTemplates()) or {}
    local names = {}
    for k, v in pairs(savedMap) do
        if type(v) == "table" and type(v.items) == "table" then
            local info = FRT.SpecRules and FRT.SpecRules.SPECS and FRT.SpecRules.SPECS[k]
            names[#names + 1] = info and info.name or k
        end
    end
    table.sort(names)

    local count = #names
    if count == 0 then
        m.summaryLbl:SetText("|cffff6b6b" .. P("当前角色尚未保存任何专精模板，请先点击「保存」后再同步。", "No saved spec templates on this character yet. Click Save first.") .. "|r")
        m.confirmBtn:SetEnabled(false)
        m.confirmBtn:SetAlpha(0.45)
    else
        local preview = table.concat(names, "、")
        m.summaryLbl:SetText(P("当前角色已保存专精模板 (" .. count .. " 个): ", "Saved spec templates (" .. count .. "): ") .. "|cff0cd29f" .. preview .. "|r")
        m.confirmBtn:SetEnabled(true)
        m.confirmBtn:SetAlpha(1)
    end

    if self.isCustomDirty then
        m.dirtyLbl:SetText(P("注意：当前列表存在未保存修改，建议先点击「保存」后再同步。", "Note: You have unsaved changes. Save first before syncing."))
        m.dirtyLbl:Show()
    else
        m.dirtyLbl:SetText("")
        m.dirtyLbl:Hide()
    end

    m:Show()
end

function UI:HandleTemplateAction(action)
    local c = GetCharCfg()
    local g = GetGlobalCfg()

    if action == "new_blank" then
        self:ShowSaveTemplateModal(nil, true)
        return
    elseif action == "save" then
        self:SaveCurrentTemplate()

    elseif action == "rename" then
        if c.sourceKind ~= "custom" or not c.customTemplateId then return end
        local tpl = FRT.DB:FindPrepTemplate(c.customTemplateId)
        if not tpl then return end
        self:ShowSaveTemplateModal(tpl)

    elseif action == "dup" then
        local tpl = {
            name = P("复制模板", "Copy") .. " " .. date("%m%d"),
            baseSpecKey = self:GetActiveSpecKey(),
            raidKey = c.raid,
            tierKey = c.tier,
            includeBombs = (g.includeBombs ~= false),
            items = Compat.DeepCopy(self.workingList),
        }
        local saved = FRT.DB:SavePrepTemplate(tpl)
        c.sourceKind = "custom"
        c.customTemplateId = saved.id
        self:RefreshAll()
        Compat.Print(P("已复制为自定义模板: ", "Duplicated as: ") .. saved.name)

    elseif action == "delete" then
        if c.sourceKind ~= "custom" or not c.customTemplateId then return end
        FRT.DB:DeletePrepTemplate(c.customTemplateId)
        c.sourceKind = "auto"
        c.customTemplateId = nil
        self:LoadFromSource()
        self:RefreshAll()
        Compat.Print(P("已删除当前自定义模板。", "Deleted custom template."))

    elseif action == "export" then
        local lines = { "FRT_PREP_V1" }
        lines[#lines + 1] = "BASE:" .. tostring(self:GetActiveSpecKey())
        for i = 1, #self.workingList do
            local e = self.workingList[i]
            if e.itemID then
                lines[#lines + 1] = tostring(e.itemID) .. ":" .. tostring(e.qty or 0) .. ":" .. ((e.enabled ~= false) and "1" or "0")
            end
        end
        W.ShowScrollableTextModal(
            P("导出消耗品模板", "Export Consumables Template"),
            table.concat(lines, ";"),
            P("复制下方字符串发给队友，可在「管理 -> 导入模板字符串」中导入", "Copy and share this string to import under Menu -> Import Template")
        )

    elseif action == "import" then
        self:ShowImportTemplateModal()

    elseif action == "reset" then
        if c.sourceKind ~= "custom" then
            if FRT.DB and FRT.DB.DeleteCharSpecTemplate then
                FRT.DB:DeleteCharSpecTemplate(self:GetActiveSpecKey())
            end
            self:LoadFromSource(true)
            self:RefreshAll()
            Compat.Print(P("已恢复该专精的内置默认模板。", "Reset spec template to built-in defaults."))
        else
            self:LoadFromSource()
            self:RefreshAll()
        end
    end
end

function UI:ShowSaveTemplateModal(existingTpl, isBlank)
    local isRename = (existingTpl ~= nil)
    if not self.saveModal then
        local m = W.CreateModal(P("保存为自定义模板", "Save Custom Template"), 380, 170)
        local lbl = W.CreateLabel(m.body, P("输入模板名称:", "Template name:"), 11, Theme.COLORS.TEXT_DIM)
        lbl:SetPoint("TOPLEFT", 0, -4)
        local eb = W.CreateEditBox(m.body, 340, 28, P("例如: 我的海山防战开荒", "e.g. My Hyjal Prot"))
        eb:SetPoint("TOPLEFT", 0, -28)
        m.eb = eb

        local okBtn = W.CreateButton(m.body, P("保存", "Save"), 84, 26, function()
            local name = (eb:GetText() or ""):match("^%s*(.-)%s*$")
            if name == "" then return end
            local c = GetCharCfg()
            local g = GetGlobalCfg()
            if m.targetTpl then
                m.targetTpl.name = name
                FRT.DB:SavePrepTemplate(m.targetTpl)
            elseif m.isBlank then
                local saved = FRT.DB:SavePrepTemplate({
                    name = name,
                    baseSpecKey = self:GetActiveSpecKey(),
                    raidKey = c.raid,
                    tierKey = c.tier,
                    includeBombs = false,
                    items = {},
                })
                c.sourceKind = "custom"
                c.customTemplateId = saved.id
                self.workingList = {}
                self.isCustomDirty = false
            else
                local saved = FRT.DB:SavePrepTemplate({
                    name = name,
                    baseSpecKey = self:GetActiveSpecKey(),
                    raidKey = c.raid,
                    tierKey = c.tier,
                    includeBombs = (g.includeBombs ~= false),
                    items = Compat.DeepCopy(self.workingList),
                })
                c.sourceKind = "custom"
                c.customTemplateId = saved.id
                self.isCustomDirty = false
            end
            m:Hide()
            self:RefreshAll()
            Compat.Print(P("已保存消耗品模板: ", "Saved template: ") .. name)
        end, "accent")
        okBtn:SetPoint("BOTTOMRIGHT", 0, 0)
        eb.onEnterPressed = function() okBtn:Click() end

        self.saveModal = m
    end

    local m = self.saveModal
    m.targetTpl = existingTpl
    m.isBlank = (isBlank == true)
    if isRename then
        m:SetTitle(P("重命名模板", "Rename Template"))
    elseif isBlank then
        m:SetTitle(P("新建空白模板", "New Blank Template"))
    else
        m:SetTitle(P("另存为自定义模板", "Save Custom Template"))
    end
    m.eb:SetText(isRename and (existingTpl.name or "") or "")
    m:Show()
    m.eb:SetFocus()
end

function UI:ShowImportTemplateModal()
    if not self.importModal then
        local m = W.CreateModal(P("导入消耗品模板", "Import Consumables Template"), 460, 220)
        local lbl = W.CreateLabel(m.body, P("粘贴 FRT_PREP_V1 模板字符串:", "Paste FRT_PREP_V1 string:"), 11, Theme.COLORS.TEXT_DIM)
        lbl:SetPoint("TOPLEFT", 0, -2)
        local eb = W.CreateEditBox(m.body, 424, 30, "FRT_PREP_V1;BASE:...;13510:2:1;...")
        eb:SetPoint("TOPLEFT", 0, -26)
        local nameLbl = W.CreateLabel(m.body, P("导入后的模板名称:", "Template name:"), 11, Theme.COLORS.TEXT_DIM)
        nameLbl:SetPoint("TOPLEFT", 0, -68)
        local nameBox = W.CreateEditBox(m.body, 424, 28, P("导入模板", "Imported Template"))
        nameBox:SetPoint("TOPLEFT", 0, -90)

        local okBtn = W.CreateButton(m.body, P("导入", "Import"), 84, 26, function()
            local raw = (eb:GetText() or ""):match("^%s*(.-)%s*$")
            if not raw:find("^FRT_PREP_V1;") then
                Compat.Print(P("|cffff6b6b模板格式无效。|r", "|cffff6b6bInvalid template format.|r"))
                return
            end
            local baseSpec = self:GetActiveSpecKey()
            local items = {}
            for tok in raw:gmatch("[^;]+") do
                local b = tok:match("^BASE:(.+)$")
                if b then
                    baseSpec = b
                else
                    local idS, qS, enS = tok:match("^(%d+):(%d+):([01])$")
                    if idS and qS then
                        items[#items + 1] = {
                            itemID = tonumber(idS),
                            qty = tonumber(qS),
                            enabled = (enS == "1"),
                        }
                    end
                end
            end
            if #items == 0 then
                Compat.Print(P("|cffff6b6b未解析到有效物品。|r", "|cffff6b6bNo valid items found.|r"))
                return
            end
            local nm = (nameBox:GetText() or ""):match("^%s*(.-)%s*$")
            if nm == "" then nm = P("导入模板", "Imported Template") end
            local saved = FRT.DB:SavePrepTemplate({
                name = nm,
                baseSpecKey = baseSpec,
                raidKey = GetCharCfg().raid,
                tierKey = GetCharCfg().tier,
                items = items,
            })
            GetCharCfg().sourceKind = "custom"
            GetCharCfg().customTemplateId = saved.id
            self.workingList = Compat.DeepCopy(items)
            m:Hide()
            self:RefreshAll()
            Compat.Print(P("已导入模板: " .. nm .. " (" .. #items .. "项)", "Imported: " .. nm .. " (" .. #items .. " items)"))
        end, "accent")
        okBtn:SetPoint("BOTTOMRIGHT", 0, 0)
        self.importModal = m
    end
    self.importModal:Show()
end

-- Add Item Modal (Indexed >=25 catalog with level/category/tag/BoP filters, paging + custom ItemID/link)
function UI:ShowAddItemModal()
    if not self.addModal then
        local m = W.CreateModal(P("添加消耗品到当前清单", "Add Consumable"), 660, 500)
        m.filterCat = "all"
        m.filterTier = "all"
        m.filterTag = "all"
        m.hideBoP = false
        m.page = 1
        m.PAGE_SIZE = 40
        m.searchToken = 0
        m.lastAddedText = ""
        m.itemRows = {}

        local function TierColorHex(tier)
            if tier == "55-60" then return "f5b841" end
            if tier == "45-54" then return "0cd29f" end
            if tier == "35-44" then return "66b3ff" end
            return "a0a8b0"
        end

        local function BuildTagPreview(meta)
            if not meta or not meta.tags or not Consumables.GetTagLabel then return "" end
            local parts = {}
            local limit = 3
            for i = 1, #meta.tags do
                local tk = meta.tags[i]
                if tk ~= "raid" or #parts == 0 then
                    parts[#parts + 1] = Consumables.GetTagLabel(tk, true)
                    if #parts >= limit then break end
                end
            end
            return table.concat(parts, "/")
        end

        local function GetWorkingQty(itemID)
            local wl = self.workingList
            if not wl then return 0 end
            for i = 1, #wl do
                if wl[i].itemID == itemID then
                    return tonumber(wl[i].qty) or 0
                end
            end
            return 0
        end

        -- Row 1: Search + Category + Level Tier + Tag + Reset
        local searchBox = W.CreateEditBox(m.body, 210, 24, P("搜索名称/英文/标签/等级/ID...", "Search name/tag/Lv/ID..."))
        searchBox:SetPoint("TOPLEFT", 0, -2)
        m.searchBox = searchBox

        local catDrop, tierDrop, tagDrop
        catDrop = W.CreateDropdown(m.body, 104, 24, function()
            local stats = (Consumables.GetCatalogStats and Consumables.GetCatalogStats()) or { total = 0, byCat = {} }
            local out = { { text = P("全部分类", "All Cat") .. " (" .. tostring(stats.total or 0) .. ")", value = "all", selected = (m.filterCat == "all") } }
            for i = 1, #Consumables.CATEGORY_ORDER do
                local ck = Consumables.CATEGORY_ORDER[i]
                local cnt = (stats.byCat and stats.byCat[ck]) or 0
                if cnt > 0 then
                    out[#out + 1] = {
                        text = Consumables.GetCategoryLabel(ck) .. " (" .. tostring(cnt) .. ")",
                        value = ck,
                        selected = (m.filterCat == ck),
                    }
                end
            end
            return out
        end, function(val)
            m.filterCat = val
            m.page = 1
            catDrop:SetText((val == "all") and P("全部分类", "All Cat") or Consumables.GetCategoryLabel(val))
            m:RenderCatalog()
        end, P("全部分类", "All Cat"))
        catDrop:SetPoint("LEFT", searchBox, "RIGHT", 6, 0)

        tierDrop = W.CreateDropdown(m.body, 106, 24, function()
            local stats = (Consumables.GetCatalogStats and Consumables.GetCatalogStats()) or { total = 0, byTier = {} }
            local tiers = Consumables.LEVEL_TIERS or { { key = "all", zh = "全部等级", en = "All Lv" } }
            local out = {}
            for i = 1, #tiers do
                local ti = tiers[i]
                local cnt = (ti.key == "all") and (stats.total or 0) or ((stats.byTier and stats.byTier[ti.key]) or 0)
                out[#out + 1] = {
                    text = P(ti.zh, ti.en) .. " (" .. tostring(cnt) .. ")",
                    value = ti.key,
                    selected = (m.filterTier == ti.key),
                }
            end
            return out
        end, function(val)
            m.filterTier = val
            m.page = 1
            tierDrop:SetText(Consumables.GetLevelTierLabel and Consumables.GetLevelTierLabel(val) or P("全部等级", "All Lv"))
            m:RenderCatalog()
        end, P("全部等级", "All Lv"))
        tierDrop:SetPoint("LEFT", catDrop, "RIGHT", 6, 0)

        tagDrop = W.CreateDropdown(m.body, 106, 24, function()
            local stats = (Consumables.GetCatalogStats and Consumables.GetCatalogStats()) or { total = 0, byTag = {} }
            local tags = Consumables.CATALOG_TAGS or { { key = "all", zh = "全部标签", en = "All Tags" } }
            local out = {}
            for i = 1, #tags do
                local tg = tags[i]
                local cnt = (tg.key == "all") and (stats.total or 0) or ((stats.byTag and stats.byTag[tg.key]) or 0)
                out[#out + 1] = {
                    text = P(tg.zh, tg.en) .. " (" .. tostring(cnt) .. ")",
                    value = tg.key,
                    selected = (m.filterTag == tg.key),
                }
            end
            return out
        end, function(val)
            m.filterTag = val
            m.page = 1
            tagDrop:SetText(Consumables.GetTagLabel and Consumables.GetTagLabel(val, false) or P("全部标签", "All Tags"))
            m:RenderCatalog()
        end, P("全部标签", "All Tags"))
        tagDrop:SetPoint("LEFT", tierDrop, "RIGHT", 6, 0)

        local hideBoPToggle
        local resetBtn = W.CreateButton(m.body, P("重置", "Reset"), 52, 24, function()
            m.filterCat = "all"
            m.filterTier = "all"
            m.filterTag = "all"
            m.hideBoP = false
            m.page = 1
            m.lastAddedText = ""
            searchBox:SetText("")
            catDrop:SetText(P("全部分类", "All Cat"))
            tierDrop:SetText(P("全部等级", "All Lv"))
            tagDrop:SetText(P("全部标签", "All Tags"))
            if hideBoPToggle and hideBoPToggle.SetChecked then
                hideBoPToggle:SetChecked(false)
            end
            m:RenderCatalog()
        end, "default")
        resetBtn:SetPoint("LEFT", tagDrop, "RIGHT", 6, 0)

        -- Row 2: Stats line + Hide BoP toggle
        local statsLbl = W.CreateLabel(m.body, "", 10, Theme.COLORS.TEXT_DIM, "LEFT")
        statsLbl:SetPoint("TOPLEFT", 2, -35)
        statsLbl:SetWidth(490)
        m.statsLbl = statsLbl

        hideBoPToggle = W.CreateToggle(m.body, false, function(val)
            m.hideBoP = val and true or false
            m.page = 1
            m:RenderCatalog()
        end)
        hideBoPToggle:SetPoint("TOPRIGHT", -2, -32)
        local bopLbl = W.CreateLabel(m.body, P("仅可交易", "Tradable"), 10, Theme.COLORS.TEXT_DIM, "RIGHT")
        bopLbl:SetPoint("RIGHT", hideBoPToggle, "LEFT", -6, 0)

        -- List Card
        local listCard = W.CreateCard(m.body, nil, nil, { 0.035, 0.032, 0.028, 0.96 }, Theme.COLORS.BORDER)
        listCard:SetPoint("TOPLEFT", 0, -58)
        listCard:SetPoint("BOTTOMRIGHT", 0, 70)
        local sf = W.CreateScrollFrame(listCard)
        sf:SetPoint("TOPLEFT", 4, -4)
        sf:SetPoint("BOTTOMRIGHT", -4, 4)
        m.sf = sf

        -- Pagination bar
        local prevBtn = W.CreateButton(m.body, P("上一页", "Prev"), 68, 22, function()
            if m.page > 1 then
                m.page = m.page - 1
                m:RenderCatalog(true)
            end
        end, "default")
        prevBtn:SetPoint("BOTTOMLEFT", 0, 40)
        m.prevBtn = prevBtn

        local nextBtn = W.CreateButton(m.body, P("下一页", "Next"), 68, 22, function()
            if m.totalPages and m.page < m.totalPages then
                m.page = m.page + 1
                m:RenderCatalog(true)
            end
        end, "default")
        nextBtn:SetPoint("BOTTOMRIGHT", 0, 40)
        m.nextBtn = nextBtn

        local pageLbl = W.CreateLabel(m.body, "", 10, Theme.COLORS.TEXT_DIM, "CENTER")
        pageLbl:SetPoint("LEFT", prevBtn, "RIGHT", 8, 0)
        pageLbl:SetPoint("RIGHT", nextBtn, "LEFT", -8, 0)
        m.pageLbl = pageLbl

        -- Bottom custom ID / link bar
        local customLbl = W.CreateLabel(m.body, P("自定义ID/链接:", "Custom ID/Link:"), 10, Theme.COLORS.TEXT_DIM)
        customLbl:SetPoint("BOTTOMLEFT", 0, 8)
        local idBox = W.CreateEditBox(m.body, 190, 24, P("物品ID或链接", "ItemID or link"))
        idBox:SetPoint("LEFT", customLbl, "RIGHT", 6, 0)
        local qBox = W.CreateEditBox(m.body, 56, 24, "1")
        qBox:SetPoint("LEFT", idBox, "RIGHT", 6, 0)
        qBox:SetText("10")
        local addCustomBtn = W.CreateButton(m.body, P("添加", "Add"), 64, 24, function()
            local raw = idBox:GetText() or ""
            local id = tonumber(raw:match("item:(%d+)")) or tonumber(raw:match("(%d+)"))
            local qty = math.max(1, math.floor(tonumber(qBox:GetText()) or 1))
            if id and id > 0 then
                self:AddItemToWorkingList(id, qty)
                idBox:SetText("")
                m.lastAddedText = Consumables.GetItemName(id) .. " x" .. tostring(qty)
                m:RenderCatalog()
            end
        end, "accent")
        addCustomBtn:SetPoint("LEFT", qBox, "RIGHT", 6, 0)

        -- Debounced search (0.12s)
        searchBox.onTextChanged = function()
            m.searchToken = m.searchToken + 1
            local token = m.searchToken
            m.page = 1
            if _G.C_Timer and _G.C_Timer.After then
                _G.C_Timer.After(0.12, function()
                    if m.searchToken == token and m:IsShown() then
                        m:RenderCatalog(true)
                    end
                end)
            else
                m:RenderCatalog(true)
            end
        end

        m.RenderCatalog = function(_, resetScroll)
            for i = 1, #m.itemRows do m.itemRows[i]:Hide() end
            local list = Consumables.GetCatalogList(m.filterCat, searchBox:GetText() or "", {
                lvlTier = m.filterTier,
                tag = m.filterTag,
                hideBoP = m.hideBoP,
            })
            local stats = (Consumables.GetCatalogStats and Consumables.GetCatalogStats()) or { total = #list }
            local totalFound = #list
            local totalPages = math.max(1, math.ceil(totalFound / m.PAGE_SIZE))
            if m.page > totalPages then m.page = totalPages end
            if m.page < 1 then m.page = 1 end
            m.totalPages = totalPages

            local startIdx = (m.page - 1) * m.PAGE_SIZE + 1
            local endIdx = math.min(totalFound, startIdx + m.PAGE_SIZE - 1)

            local statMsg = P("索引命中 ", "Matched ") .. tostring(totalFound) .. " / " .. tostring(stats.total or totalFound) .. P(" 项", " items")
            if m.lastAddedText and m.lastAddedText ~= "" then
                statMsg = statMsg .. "  |cff0cd29f|  " .. P("已加入: ", "Added: ") .. m.lastAddedText .. "|r"
            end
            m.statsLbl:SetText(statMsg)

            if totalFound == 0 then
                m.pageLbl:SetText(P("无匹配项", "No matches"))
            else
                m.pageLbl:SetText(P("第 ", "Page ") .. tostring(m.page) .. " / " .. tostring(totalPages) .. P(" 页 (", " (") .. tostring(startIdx) .. "-" .. tostring(endIdx) .. " / " .. tostring(totalFound) .. ")")
            end
            m.prevBtn:SetEnabled(m.page > 1)
            m.prevBtn:SetAlpha((m.page > 1) and 1 or 0.45)
            m.nextBtn:SetEnabled(m.page < totalPages)
            m.nextBtn:SetAlpha((m.page < totalPages) and 1 or 0.45)

            local y = 0
            local rowIdx = 0
            for i = startIdx, endIdx do
                rowIdx = rowIdx + 1
                local meta = list[i]
                local r = m.itemRows[rowIdx]
                if not r then
                    r = CreateFrame("Frame", nil, sf.content)
                    r:SetHeight(26)
                    r:EnableMouse(true)
                    local hl = r:CreateTexture(nil, "BACKGROUND", nil, 1)
                    hl:SetAllPoints()
                    hl:SetColorTexture(1, 1, 1, 0.06)
                    hl:Hide()
                    r.hl = hl
                    r:SetScript("OnEnter", function(selfRow)
                        selfRow.hl:Show()
                        if not selfRow.meta then return end
                        local dm = selfRow.meta
                        _G.GameTooltip:SetOwner(selfRow, "ANCHOR_RIGHT")
                        _G.GameTooltip:SetItemByID(dm.id)
                        _G.GameTooltip:AddLine(" ")
                        local lvlStr = (dm.reqLevel and dm.reqLevel > 0) and ("Lv" .. dm.reqLevel) or ("iLvl " .. tostring(dm.ilvl or dm.lvl or 0))
                        local tagStr = BuildTagPreview(dm)
                        local metaLine = lvlStr .. " | " .. Consumables.GetCategoryLabel(dm.cat)
                        if tagStr ~= "" then metaLine = metaLine .. " | " .. tagStr end
                        _G.GameTooltip:AddLine("FRT: " .. metaLine, 0.95, 0.80, 0.35, true)
                        if dm.noteZH or dm.noteEN then
                            _G.GameTooltip:AddLine(P(dm.noteZH or "", dm.noteEN or ""), 0.45, 0.85, 0.72, true)
                        end
                        local pInfo = AH:GetPriceInfo(dm.id, 1)
                        if pInfo and pInfo.unitPrice then
                            _G.GameTooltip:AddLine(P("参考单价: ", "Price: ") .. AH.FormatMoney(pInfo.unitPrice) .. " (" .. AH.GetSourceLabel(pInfo.source) .. ")", 0.9, 0.9, 0.9, true)
                        end
                        local baseRec = AH:GetBaselineInfo(dm.id)
                        if baseRec and baseRec.baseline and baseRec.baseline > 0 then
                            _G.GameTooltip:AddLine(P("历史参考价: ", "Baseline: ") .. AH.FormatMoney(baseRec.baseline), 0.72, 0.82, 0.72, true)
                        end
                        _G.GameTooltip:Show()
                    end)
                    r:SetScript("OnLeave", function(selfRow)
                        selfRow.hl:Hide()
                        _G.GameTooltip:Hide()
                    end)
                    r.icon = r:CreateTexture(nil, "ARTWORK")
                    r.icon:SetSize(20, 20)
                    r.icon:SetPoint("LEFT", 6, 0)
                    r.lvl = W.CreateLabel(r, "", 10, Theme.COLORS.TEXT_DIM, "CENTER")
                    r.lvl:SetPoint("LEFT", 30, 0)
                    r.lvl:SetWidth(42)
                    r.name = W.CreateLabel(r, "", 11, Theme.COLORS.TEXT, "LEFT")
                    r.name:SetPoint("LEFT", 74, 0)
                    r.name:SetWidth(188)
                    r.cat = W.CreateLabel(r, "", 10, Theme.COLORS.TEXT_DIM, "LEFT")
                    r.cat:SetPoint("LEFT", 266, 0)
                    r.cat:SetWidth(278)
                    r.btn = W.CreateButton(r, P("加入", "Add"), 54, 20, function()
                        if r.meta then
                            local defQty = Consumables.GetDefaultAddQty and Consumables.GetDefaultAddQty(r.meta) or ((r.meta.cat == "ammo") and 200 or 10)
                            self:AddItemToWorkingList(r.meta.id, defQty)
                            m.lastAddedText = Consumables.GetItemName(r.meta.id) .. " x" .. tostring(defQty)
                            m:RenderCatalog()
                        end
                    end, "default")
                    r.btn:SetPoint("RIGHT", -6, 0)
                    m.itemRows[rowIdx] = r
                end
                r.meta = meta
                r:SetPoint("TOPLEFT", 0, -y)
                r:SetPoint("TOPRIGHT", -6, -y)
                Theme:SetBackdrop(r, (rowIdx % 2 == 1) and Theme.COLORS.BG_ROW_ODD or Theme.COLORS.BG_ROW_EVEN, { 1, 1, 1, 0.03 }, 1)
                r.icon:SetTexture(Consumables.GetItemIcon(meta.id))

                local lvlText
                if meta.reqLevel and meta.reqLevel > 0 then
                    lvlText = "Lv" .. tostring(meta.reqLevel)
                else
                    lvlText = "i" .. tostring(meta.ilvl or meta.lvl or 0)
                end
                r.lvl:SetText("|cff" .. TierColorHex(meta.lvlTier) .. lvlText .. "|r")

                local inQty = GetWorkingQty(meta.id)
                local dispName = Consumables.GetItemName(meta.id)
                if inQty > 0 then
                    r.name:SetText("|cff0cd29f" .. dispName .. "|r")
                    r.btn:SetText(P("再加", "Add+"))
                else
                    r.name:SetText(dispName)
                    r.btn:SetText(P("加入", "Add"))
                end

                local tagStr = BuildTagPreview(meta)
                local infoText = Consumables.GetCategoryLabel(meta.cat)
                if tagStr ~= "" then
                    infoText = infoText .. " | " .. tagStr
                end
                local note = P(meta.noteZH or "", meta.noteEN or "")
                if note ~= "" then
                    infoText = infoText .. " | " .. note
                end
                r.cat:SetText(infoText)
                r:Show()
                y = y + 28
            end
            sf.content:SetHeight(math.max(40, y + 6))
            if resetScroll and sf.SetVerticalScroll then
                sf:SetVerticalScroll(0)
            end
            sf:UpdateThumb()
        end

        self.addModal = m
    end

    self.addModal:RenderCatalog(true)
    self.addModal:Show()
end

function UI:AddItemToWorkingList(itemID, qty)
    self:DisableConflictingItems(itemID, false)
    for i = 1, #self.workingList do
        if self.workingList[i].itemID == itemID then
            self.workingList[i].qty = (tonumber(self.workingList[i].qty) or 0) + qty
            self.workingList[i].enabled = true
            self.isCustomDirty = true
            self:RefreshAll()
            return
        end
    end
    self.workingList[#self.workingList + 1] = {
        itemID = itemID,
        qty = qty,
        enabled = true,
    }
    self.isCustomDirty = true
    self:RefreshAll()
end

-- Risk threshold settings modal
function UI:ShowRiskSettingsModal()
    local g = GetGlobalCfg()
    if not self.riskModal then
        local m = W.CreateModal(P("购买风控阈值设置", "Safety Thresholds"), 380, 210)
        local l1 = W.CreateLabel(m.body, P("价格暴涨提醒阈值 (%):", "Price spike alert (%):"), 11, Theme.COLORS.TEXT_DIM)
        l1:SetPoint("TOPLEFT", 0, -8)
        local b1 = W.CreateEditBox(m.body, 80, 26, "30")
        b1:SetPoint("TOPRIGHT", 0, -4)
        m.b1 = b1

        local l2 = W.CreateLabel(m.body, P("单笔高额消费提醒 (金):", "High spend alert (gold):"), 11, Theme.COLORS.TEXT_DIM)
        l2:SetPoint("TOPLEFT", 0, -46)
        local b2 = W.CreateEditBox(m.body, 80, 26, "200")
        b2:SetPoint("TOPRIGHT", 0, -42)
        m.b2 = b2

        local hint = W.CreateLabel(m.body, P("超过阈值时，点击购买会弹出二次确认窗口，防止被高价单坑。", "Triggers a confirmation modal before purchasing if exceeded."), 10, Theme.COLORS.TEXT_MUTED, "LEFT")
        hint:SetPoint("TOPLEFT", 0, -82)
        hint:SetPoint("TOPRIGHT", 0, -82)

        local resetBaseBtn = W.CreateButton(m.body, P("重置历史参考价", "Reset Baselines"), 116, 26, function()
            AH:ResetPriceHistory()
            Compat.Print(P("已清空历史参考价记录，下次扫描 AH 时重新建立基准。", "Cleared historical price baselines."))
            self:RefreshAll()
        end, "default")
        resetBaseBtn:SetPoint("BOTTOMLEFT", 0, 0)

        local okBtn = W.CreateButton(m.body, P("保存", "Save"), 84, 26, function()
            local cfg = GetGlobalCfg()
            cfg.spikeThresholdPct = math.max(1, math.floor(tonumber(b1:GetText()) or 30))
            cfg.highSpendGold = math.max(0, math.floor(tonumber(b2:GetText()) or 200))
            m:Hide()
            Compat.Print(P("风控阈值已更新。", "Safety thresholds updated."))
        end, "accent")
        okBtn:SetPoint("BOTTOMRIGHT", 0, 0)
        self.riskModal = m
    end
    self.riskModal.b1:SetText(tostring(g.spikeThresholdPct or 30))
    self.riskModal.b2:SetText(tostring(g.highSpendGold or 200))
    self.riskModal:Show()
end
