local _, FRT = ...

local AH = {}
FRT.ConsumablesAH = AH

local Compat = FRT.Compat

AH.isAHOpen = false
AH.liveBooks = {}      -- [itemID] = { levels = { { price, qty }, ... }, available, buyableAvailable, isCommodity, auctions, minUnit, maxUnit, updatedAt }
AH.lastQueriedItemID = nil
AH.lastQueriedAt = 0
AH.scanning = false
AH.scanQueue = {}
AH.scanIndex = 0
AH.scanWatchdog = nil
AH.pendingPurchase = nil
AH.purchaseWatchdog = nil

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

local COMMODITY_SORTS = {
    { sortOrder = 0, reverseSort = false }, -- Price ascending
}

local ITEM_SORTS = {
    { sortOrder = 4, reverseSort = false }, -- Buyout ascending
    { sortOrder = 3, reverseSort = false }, -- Bid ascending
}

local function GetSortsForItem(self, itemID)
    local book = self.liveBooks and self.liveBooks[itemID]
    if book and book.isCommodity == false then
        return ITEM_SORTS
    end
    if FRT.Consumables and type(FRT.Consumables.IsWeaponOil) == "function" and FRT.Consumables.IsWeaponOil(itemID) then
        return ITEM_SORTS
    end
    if _G.C_Item and type(_G.C_Item.GetItemMaxStackSizeByID) == "function" then
        local ok, maxStack = pcall(_G.C_Item.GetItemMaxStackSizeByID, itemID)
        if ok and tonumber(maxStack) == 1 then
            return ITEM_SORTS
        end
    end
    return COMMODITY_SORTS
end

local function IsAuctionWonSystemMsg(text, itemName)
    text = Compat.SafeValue(text)
    if type(text) ~= "string" or text == "" then return false end
    local matched = false
    local fmt = _G.ERR_AUCTION_WON_S
    if type(fmt) == "string" and fmt ~= "" then
        local pat = fmt:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"):gsub("%%%%s", "(.+)")
        if text:match("^" .. pat .. "$") or text:match(pat) then
            matched = true
        end
    end
    if not matched then
        if text:find("你赢得了对", 1, true) or text:find("won an auction for", 1, true) then
            matched = true
        end
    end
    if not matched then return false end
    if itemName and itemName ~= "" and text:find(itemName, 1, true) then
        return true
    end
    return true
end

local function RemoveCachedAuction(self, itemID, auctionID)
    self.lastQueriedItemID = nil
    self.lastQueriedAt = 0
    if not itemID or not auctionID then return end
    local book = self.liveBooks and self.liveBooks[itemID]
    if not book or book.isCommodity ~= false or type(book.auctions) ~= "table" then return end
    local removed = false
    for i = #book.auctions, 1, -1 do
        local a = book.auctions[i]
        if a and a.auctionID == auctionID then
            local curQ = tonumber(a.qty) or 1
            if curQ > 1 then
                a.qty = curQ - 1
                if type(book.levels) == "table" and book.levels[i] then
                    book.levels[i][2] = math.max(0, (tonumber(book.levels[i][2]) or curQ) - 1)
                end
            else
                table.remove(book.auctions, i)
                if type(book.levels) == "table" and book.levels[i] then
                    table.remove(book.levels, i)
                end
            end
            removed = true
            break
        end
    end
    if removed then
        book.available = math.max(0, (tonumber(book.available) or 0) - 1)
        book.buyableAvailable = math.max(0, (tonumber(book.buyableAvailable) or 0) - 1)
    end
end

local function FinishItemPurchase(self, ok, errReason)
    local p = self.pendingPurchase
    if not p or p.state ~= "buying" or not p.isItemAuction then return false end
    local itemID, qty, aid = p.itemID, p.qty, p.auctionID
    RemoveCachedAuction(self, itemID, aid)
    self.pendingPurchase = nil
    if self.purchaseWatchdog then
        self.purchaseWatchdog:Cancel()
        self.purchaseWatchdog = nil
    end
    FRT:FireCallback("FRT_PREP_PURCHASE_DONE", ok, itemID, qty, errReason, true)
    return true
end

function AH:ClearThrottleQueue()
    self._throttlePendingFn = nil
    if self._throttleFallbackTimer then
        self._throttleFallbackTimer:Cancel()
        self._throttleFallbackTimer = nil
    end
end

local function IsLikelyCommodity(self, itemID)
    local book = itemID and self.liveBooks and self.liveBooks[itemID]
    if book then
        return book.isCommodity == true
    end
    if FRT.Consumables and type(FRT.Consumables.IsWeaponOil) == "function" and FRT.Consumables.IsWeaponOil(itemID) then
        return false
    end
    if itemID and _G.C_Item and type(_G.C_Item.GetItemMaxStackSizeByID) == "function" then
        local ok, maxStack = pcall(_G.C_Item.GetItemMaxStackSizeByID, itemID)
        if ok and type(maxStack) == "number" then
            return maxStack > 1
        end
    end
    return false
end

local function FallbackToPrequery(self, p)
    if not p or not p.skippedPrequery or self.pendingPurchase ~= p or not self:IsAHOpen() then
        return false
    end
    if not (_G.C_AuctionHouse and type(_G.C_AuctionHouse.SendSearchQuery) == "function") then
        return false
    end
    p.skippedPrequery = false
    p.state = "prequery"
    if self.purchaseWatchdog then
        self.purchaseWatchdog:Cancel()
        self.purchaseWatchdog = nil
    end
    self.purchaseWatchdog = _G.C_Timer.NewTimer(6.0, function()
        if self.pendingPurchase == p and (p.state == "prequery" or p.state == "quoting") then
            local cb = p.onResult
            self:CancelPendingPurchase()
            if cb then cb(false, "TIMEOUT") end
        end
    end)
    self:RunWhenThrottleReady(function()
        if self.pendingPurchase ~= p or p.state ~= "prequery" or not self:IsAHOpen() then return end
        local key = (_G.C_AuctionHouse.MakeItemKey and _G.C_AuctionHouse.MakeItemKey(p.itemID))
            or { itemID = p.itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
        local ok = pcall(_G.C_AuctionHouse.SendSearchQuery, key, GetSortsForItem(self, p.itemID), false)
        if not ok then
            local cb = p.onResult
            self:CancelPendingPurchase()
            if cb then cb(false, "START_FAILED") end
        end
    end)
    return true
end

function AH:RunWhenThrottleReady(fn)
    if type(fn) ~= "function" then return end
    local ahApi = _G.C_AuctionHouse
    local ready = true
    if ahApi and type(ahApi.IsThrottledMessageSystemReady) == "function" then
        local ok, res = pcall(ahApi.IsThrottledMessageSystemReady)
        if ok then
            ready = (res == true)
        end
    end
    if ready then
        self:ClearThrottleQueue()
        fn()
        return
    end
    self._throttlePendingFn = fn
    if self._throttleFallbackTimer then
        self._throttleFallbackTimer:Cancel()
        self._throttleFallbackTimer = nil
    end
    local function ScheduleCheck(tries)
        self._throttleFallbackTimer = _G.C_Timer.NewTimer(0.08, function()
            self._throttleFallbackTimer = nil
            local pending = self._throttlePendingFn
            if not pending then return end
            if not self:IsAHOpen() then
                self:ClearThrottleQueue()
                return
            end
            local isReady = false
            if ahApi and type(ahApi.IsThrottledMessageSystemReady) == "function" then
                local okR, resR = pcall(ahApi.IsThrottledMessageSystemReady)
                if okR then
                    isReady = (resR == true)
                end
            end
            if isReady or tries >= 6 then
                self:ClearThrottleQueue()
                pending()
            else
                ScheduleCheck(tries + 1)
            end
        end)
    end
    ScheduleCheck(1)
end

function AH:Init()
    FRT:RegisterEvent("AUCTION_HOUSE_SHOW", function()
        self.isAHOpen = true
        FRT:FireCallback("FRT_PREP_AH_CHANGED", true)
    end)

    FRT:RegisterEvent("AUCTION_HOUSE_CLOSED", function()
        self.isAHOpen = false
        self:CancelScan()
        self:CancelPendingPurchase()
        FRT:FireCallback("FRT_PREP_AH_CHANGED", false)
    end)

    FRT:RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", function()
        local pending = self._throttlePendingFn
        if pending then
            self:ClearThrottleQueue()
            if self:IsAHOpen() then
                pending()
            end
        end
    end)

    FRT:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED", function(_, itemID)
        if itemID then
            self:CaptureCommodityBook(itemID)
            self.lastQueriedItemID = itemID
            self.lastQueriedAt = Compat.TimeNow()
            if self.pendingPurchase and self.pendingPurchase.state == "prequery" and self.pendingPurchase.itemID == itemID then
                self:ContinueQuoteAfterSearch(self.pendingPurchase, true)
            end
        end
        if self.scanning and self.scanCurrentID and itemID == self.scanCurrentID then
            self:AdvanceScan()
        end
    end)

    FRT:RegisterEvent("ITEM_SEARCH_RESULTS_ADDED", function(_, itemKey)
        local itemID = itemKey and tonumber(Compat.SafeValue(itemKey.itemID))
        if itemID then
            self:CaptureItemBook(itemKey)
            self.lastQueriedItemID = itemID
            self.lastQueriedAt = Compat.TimeNow()
            if self.pendingPurchase and self.pendingPurchase.state == "prequery" and self.pendingPurchase.itemID == itemID then
                self:ContinueQuoteAfterSearch(self.pendingPurchase, false)
            end
        end
    end)

    FRT:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED", function(_, itemKey)
        local itemID = itemKey and tonumber(Compat.SafeValue(itemKey.itemID))
        if itemID then
            self:CaptureItemBook(itemKey)
            self.lastQueriedItemID = itemID
            self.lastQueriedAt = Compat.TimeNow()
            if self.pendingPurchase and self.pendingPurchase.state == "prequery" and self.pendingPurchase.itemID == itemID then
                self:ContinueQuoteAfterSearch(self.pendingPurchase, false)
            end
            if self.scanning and self.scanCurrentID and itemID == self.scanCurrentID then
                self:AdvanceScan()
            end
        end
    end)

    FRT:RegisterEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", function(_, auctionID)
        local p = self.pendingPurchase
        if not p or p.state ~= "buying" or not p.isItemAuction then return end
        if auctionID and p.auctionID and auctionID ~= p.auctionID then return end
        FinishItemPurchase(self, true, nil)
    end)

    FRT:RegisterEvent("CHAT_MSG_SYSTEM", function(_, msg)
        local p = self.pendingPurchase
        if not p or p.state ~= "buying" or not p.isItemAuction then return end
        local itemName = (FRT.Consumables and FRT.Consumables.GetItemName) and FRT.Consumables.GetItemName(p.itemID) or nil
        if IsAuctionWonSystemMsg(msg, itemName) then
            FinishItemPurchase(self, true, nil)
        end
    end)

    local AUCTION_WON_ENUM = (_G.Enum and _G.Enum.AuctionHouseNotification and _G.Enum.AuctionHouseNotification.AuctionWon) or 2
    FRT:RegisterEvent("AUCTION_HOUSE_SHOW_NOTIFICATION", function(_, notification)
        if notification == AUCTION_WON_ENUM then
            FinishItemPurchase(self, true, nil)
        end
    end)

    FRT:RegisterEvent("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", function(_, notification)
        if notification == AUCTION_WON_ENUM then
            FinishItemPurchase(self, true, nil)
        end
    end)

    FRT:RegisterEvent("AUCTION_HOUSE_SHOW_ERROR", function()
        local p = self.pendingPurchase
        if not p then return end
        if p.state == "buying" and p.isItemAuction then
            FinishItemPurchase(self, false, "PURCHASE_FAILED")
        elseif p.state == "prequery" or p.state == "quoting" then
            if p.state == "quoting" and p.skippedPrequery and FallbackToPrequery(self, p) then
                return
            end
            local cb = p.onResult
            self:CancelPendingPurchase()
            if cb then cb(false, "AH_ERROR") end
        end
    end)

    FRT:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED", function()
        local p = self.pendingPurchase
        if not p then return end
        if p.state == "prequery" then
            p.throttleRetries = (p.throttleRetries or 0) + 1
            if p.throttleRetries <= 2 and type(_G.C_AuctionHouse.SendSearchQuery) == "function" then
                self:RunWhenThrottleReady(function()
                    if self.pendingPurchase == p and p.state == "prequery" and self:IsAHOpen() then
                        local key = (_G.C_AuctionHouse.MakeItemKey and _G.C_AuctionHouse.MakeItemKey(p.itemID))
                            or { itemID = p.itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
                        pcall(_G.C_AuctionHouse.SendSearchQuery, key, GetSortsForItem(self, p.itemID), false)
                    end
                end)
            else
                local cb = p.onResult
                self:CancelPendingPurchase()
                if cb then cb(false, "THROTTLED") end
            end
        elseif p.state == "quoting" then
            p.throttleRetries = (p.throttleRetries or 0) + 1
            if p.throttleRetries <= 2 and type(_G.C_AuctionHouse.StartCommoditiesPurchase) == "function" then
                self:RunWhenThrottleReady(function()
                    if self.pendingPurchase == p and p.state == "quoting" and self:IsAHOpen() then
                        local ok = pcall(_G.C_AuctionHouse.StartCommoditiesPurchase, p.itemID, p.qty)
                        if not ok then
                            local cb = p.onResult
                            self:CancelPendingPurchase()
                            if cb then cb(false, "START_FAILED") end
                        end
                    end
                end)
            else
                local cb = p.onResult
                self:CancelPendingPurchase()
                if cb then cb(false, "THROTTLED") end
            end
        elseif p.state == "buying" then
            local itemID, qty, isItem = p.itemID, p.qty, p.isItemAuction
            self.pendingPurchase = nil
            if self.purchaseWatchdog then
                self.purchaseWatchdog:Cancel()
                self.purchaseWatchdog = nil
            end
            FRT:FireCallback("FRT_PREP_PURCHASE_DONE", false, itemID, qty, "THROTTLED", isItem)
        end
    end)

    FRT:RegisterEvent("COMMODITY_PRICE_UPDATED", function(_, newUnitPrice, newTotalPrice)
        local p = self.pendingPurchase
        if not p or p.state ~= "quoting" then return end
        if self.purchaseWatchdog then
            self.purchaseWatchdog:Cancel()
            self.purchaseWatchdog = nil
        end
        p.state = "quoted"
        p.liveUnitPrice = tonumber(newUnitPrice) or 0
        p.liveTotalPrice = tonumber(newTotalPrice) or 0
        if p.onResult then
            local cb = p.onResult
            p.onResult = nil
            cb(true, p)
        end
    end)

    FRT:RegisterEvent("COMMODITY_PRICE_UNAVAILABLE", function()
        local p = self.pendingPurchase
        if not p or p.state ~= "quoting" then return end
        if p.skippedPrequery and FallbackToPrequery(self, p) then
            return
        end
        local cb = p.onResult
        self:CancelPendingPurchase()
        if cb then cb(false, "PRICE_UNAVAILABLE") end
    end)

    FRT:RegisterEvent("COMMODITY_PURCHASE_SUCCEEDED", function()
        local p = self.pendingPurchase
        if not p or p.state ~= "buying" then return end
        local itemID, qty = p.itemID, p.qty
        self.pendingPurchase = nil
        if self.purchaseWatchdog then
            self.purchaseWatchdog:Cancel()
            self.purchaseWatchdog = nil
        end
        FRT:FireCallback("FRT_PREP_PURCHASE_DONE", true, itemID, qty)
    end)

    FRT:RegisterEvent("COMMODITY_PURCHASE_FAILED", function()
        local p = self.pendingPurchase
        if not p or p.state ~= "buying" then return end
        local itemID, qty = p.itemID, p.qty
        self.pendingPurchase = nil
        if self.purchaseWatchdog then
            self.purchaseWatchdog:Cancel()
            self.purchaseWatchdog = nil
        end
        FRT:FireCallback("FRT_PREP_PURCHASE_DONE", false, itemID, qty, "PURCHASE_FAILED")
    end)
end

function AH:IsAHOpen()
    if self.isAHOpen then return true end
    local f = _G.AuctionHouseFrame
    if f and f.IsShown and f:IsShown() then
        self.isAHOpen = true
        return true
    end
    return false
end

function AH.FormatMoney(copper)
    if copper == nil then
        return "|cff666666-|r"
    end
    copper = math.floor(tonumber(copper) or 0)
    if copper <= 0 then
        return P("|cff6666660金|r", "|cff6666660g|r")
    end
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local parts = {}
    if g > 0 then
        parts[#parts + 1] = "|cffffd100" .. g .. (P("金", "g")) .. "|r"
    end
    if s > 0 or (g > 0 and c > 0) then
        parts[#parts + 1] = "|cffc7c7cf" .. s .. (P("银", "s")) .. "|r"
    end
    if g == 0 and (c > 0 or #parts == 0) then
        parts[#parts + 1] = "|cffeda55f" .. c .. (P("铜", "c")) .. "|r"
    end
    return table.concat(parts, "")
end

function AH.GetSourceLabel(source)
    if source == "live" then return P("实时AH", "Live AH") end
    if source == "cache" then return P("本地缓存", "Cached") end
    if source == "auctionator" then return "Auctionator" end
    if source == "df" then return "DF" end
    if source == "tsm" then return "TSM" end
    return P("无价格", "No Data")
end

function AH:CaptureCommodityBook(itemID)
    if not (_G.C_AuctionHouse and type(_G.C_AuctionHouse.GetNumCommoditySearchResults) == "function") then
        return nil
    end
    local okN, num = pcall(_G.C_AuctionHouse.GetNumCommoditySearchResults, itemID)
    if not okN or type(num) ~= "number" or num <= 0 then
        self.liveBooks[itemID] = {
            levels = {},
            available = 0,
            buyableAvailable = 0,
            isCommodity = true,
            minUnit = nil,
            maxUnit = nil,
            updatedAt = Compat.EpochNow(),
        }
        return self.liveBooks[itemID]
    end

    local levels = {}
    local allLevels = {}
    local totalQty = 0
    local buyableQty = 0
    local minUnit, maxUnit
    for idx = 1, num do
        local okI, info = pcall(_G.C_AuctionHouse.GetCommoditySearchResultInfo, itemID, idx)
        if okI and info and info.unitPrice and info.quantity and info.quantity > 0 then
            local p = tonumber(info.unitPrice) or 0
            local q = tonumber(info.quantity) or 0
            local ownQty = tonumber(info.numOwnerItems) or 0
            if info.containsAccountItem and ownQty == 0 then ownQty = q end
            local buyableQ = math.max(0, q - ownQty)
            allLevels[#allLevels + 1] = { p, q }
            if buyableQ > 0 then
                levels[#levels + 1] = { p, buyableQ }
                buyableQty = buyableQty + buyableQ
            end
            totalQty = totalQty + q
            if not minUnit or p < minUnit then minUnit = p end
            if not maxUnit or p > maxUnit then maxUnit = p end
        end
    end

    local effectiveLevels = (buyableQty > 0) and levels or allLevels
    local book = {
        levels = effectiveLevels,
        available = totalQty,
        buyableAvailable = buyableQty,
        isCommodity = true,
        minUnit = minUnit,
        maxUnit = maxUnit,
        updatedAt = Compat.EpochNow(),
    }
    self.liveBooks[itemID] = book

    if minUnit and minUnit > 0 and FRT.DB and FRT.DB.global and FRT.DB.global.prep then
        local cache = FRT.DB.global.prep.priceCache
        if type(cache) ~= "table" then
            cache = {}
            FRT.DB.global.prep.priceCache = cache
        end
        cache[itemID] = {
            unitPrice = minUnit,
            updatedAt = book.updatedAt,
            available = totalQty,
        }
        self:RecordPriceSample(itemID, minUnit)
    end
    return book
end

function AH:CaptureItemBook(itemKey)
    local itemID = itemKey and tonumber(Compat.SafeValue(itemKey.itemID))
    if not itemID then return nil end
    if not (_G.C_AuctionHouse and type(_G.C_AuctionHouse.GetNumItemSearchResults) == "function") then
        return nil
    end
    local okN, num = pcall(_G.C_AuctionHouse.GetNumItemSearchResults, itemKey)
    if not okN or type(num) ~= "number" or num <= 0 then
        self.liveBooks[itemID] = {
            levels = {},
            auctions = {},
            available = 0,
            buyableAvailable = 0,
            isCommodity = false,
            minUnit = nil,
            maxUnit = nil,
            updatedAt = Compat.EpochNow(),
        }
        return self.liveBooks[itemID]
    end

    local auctions = {}
    local levels = {}
    local totalQty = 0
    local buyableQty = 0
    local minUnit, maxUnit
    for idx = 1, num do
        local okI, info = pcall(_G.C_AuctionHouse.GetItemSearchResultInfo, itemKey, idx)
        if okI and info then
            local buyout = tonumber(info.buyoutAmount) or 0
            local q = math.max(1, tonumber(info.quantity) or 1)
            if buyout > 0 then
                totalQty = totalQty + q
                if not minUnit or buyout < minUnit then minUnit = buyout end
                if not maxUnit or buyout > maxUnit then maxUnit = buyout end
                local isOwn = (info.containsOwnerItem == true) or (info.containsAccountItem == true)
                if not isOwn then
                    buyableQty = buyableQty + q
                    auctions[#auctions + 1] = {
                        auctionID = info.auctionID,
                        buyout = buyout,
                        qty = q,
                    }
                    levels[#levels + 1] = { buyout, q }
                end
            end
        end
    end

    table.sort(auctions, function(a, b)
        return (a.buyout or 0) < (b.buyout or 0)
    end)
    table.sort(levels, function(a, b)
        return (a[1] or 0) < (b[1] or 0)
    end)

    local book = {
        levels = levels,
        auctions = auctions,
        available = totalQty,
        buyableAvailable = buyableQty,
        isCommodity = false,
        minUnit = minUnit,
        maxUnit = maxUnit,
        updatedAt = Compat.EpochNow(),
    }
    self.liveBooks[itemID] = book

    if minUnit and minUnit > 0 and FRT.DB and FRT.DB.global and FRT.DB.global.prep then
        local cache = FRT.DB.global.prep.priceCache
        if type(cache) ~= "table" then
            cache = {}
            FRT.DB.global.prep.priceCache = cache
        end
        cache[itemID] = {
            unitPrice = minUnit,
            updatedAt = book.updatedAt,
            available = totalQty,
        }
        self:RecordPriceSample(itemID, minUnit)
    end
    return book
end

function AH:GetPriceHistoryTable()
    local prep = FRT.DB and FRT.DB.global and FRT.DB.global.prep
    if not prep then return nil end
    if type(prep.priceHistory) ~= "table" then
        prep.priceHistory = {}
    end
    return prep.priceHistory
end

-- Anti-poisoning EMA baseline: spiked prices (> baseline * (1 + spikeThresholdPct/100)) never overwrite baseline
function AH:RecordPriceSample(itemID, unitPrice)
    if not itemID or not unitPrice or unitPrice <= 0 then return nil end
    local hist = self:GetPriceHistoryTable()
    if not hist then return nil end

    local now = Compat.EpochNow()
    local prep = FRT.DB.global.prep
    local spikePct = tonumber(prep and prep.spikeThresholdPct) or 30
    local rec = hist[itemID]

    if not rec or not rec.baseline or rec.baseline <= 0 then
        hist[itemID] = {
            baseline = math.floor(unitPrice),
            minSeen = math.floor(unitPrice),
            samples = 1,
            updatedAt = now,
        }
        return hist[itemID]
    end

    if not rec.minSeen or unitPrice < rec.minSeen then
        rec.minSeen = math.floor(unitPrice)
    end

    local limit = rec.baseline * (1 + spikePct / 100)
    if unitPrice <= limit then
        rec.baseline = math.floor(rec.baseline * 0.8 + unitPrice * 0.2 + 0.5)
        rec.samples = (tonumber(rec.samples) or 0) + 1
        rec.updatedAt = now
    end
    return rec
end

function AH:GetBaselineInfo(itemID)
    if not itemID then return nil end
    local hist = self:GetPriceHistoryTable()
    local rec = hist and hist[itemID]
    if rec and rec.baseline and rec.baseline > 0 then
        return rec
    end

    -- Lazy seed from external addons if no baseline recorded yet
    local seedPrice = nil
    local at = _G.Auctionator
    if type(at) == "table" and at.EasyAuctionCompat == nil
        and type(at.API) == "table" and type(at.API.v1) == "table"
        and type(at.API.v1.GetAuctionPriceByItemID) == "function" then
        local ok, price = pcall(at.API.v1.GetAuctionPriceByItemID, "ForeverRaidTools", itemID)
        if ok and type(price) == "number" and price > 0 then
            seedPrice = price
        end
    end
    if not seedPrice then
        local df = _G.DF_NS
        if type(df) == "table" and type(df.ProfAuctionScanner) == "table"
            and type(df.ProfAuctionScanner.GetReferencePrice) == "function" then
            local ok, price = pcall(df.ProfAuctionScanner.GetReferencePrice, itemID)
            if ok and type(price) == "number" and price > 0 then
                seedPrice = price
            end
        end
    end
    if seedPrice and seedPrice > 0 then
        return self:RecordPriceSample(itemID, seedPrice)
    end
    return nil
end

function AH:ResetPriceHistory()
    local prep = FRT.DB and FRT.DB.global and FRT.DB.global.prep
    if prep then
        prep.priceHistory = {}
    end
end

function AH:GetPriceInfo(itemID, neededQty)
    if not itemID then return nil end
    local qty = (neededQty and neededQty > 0) and math.floor(neededQty) or 1

    -- 1. Live AH orderbook (tiered calculation for exact missing quantity)
    local book = self.liveBooks[itemID]
    if book and book.updatedAt then
        if #book.levels == 0 then
            return {
                unitPrice = nil,
                totalCost = nil,
                minUnit = nil,
                maxUnit = nil,
                available = 0,
                source = "live",
                updatedAt = book.updatedAt,
            }
        end
        local left = qty
        local total = 0
        local bought = 0
        local maxUsed = book.levels[1][1]
        for i = 1, #book.levels do
            if left <= 0 then break end
            local price = book.levels[i][1]
            local stack = book.levels[i][2]
            local take = math.min(left, stack)
            total = total + take * price
            bought = bought + take
            left = left - take
            maxUsed = price
        end
        local weightedUnit = (bought > 0) and math.ceil(total / bought) or book.minUnit
        return {
            unitPrice = weightedUnit,
            totalCost = (bought > 0) and total or nil,
            minUnit = book.minUnit,
            maxUnit = maxUsed,
            available = book.available,
            source = "live",
            updatedAt = book.updatedAt,
        }
    end

    -- 2. FRT local cache
    local cache = FRT.DB and FRT.DB.global and FRT.DB.global.prep and FRT.DB.global.prep.priceCache
    if cache and cache[itemID] and cache[itemID].unitPrice and cache[itemID].unitPrice > 0 then
        local c = cache[itemID]
        return {
            unitPrice = c.unitPrice,
            totalCost = c.unitPrice * qty,
            minUnit = c.unitPrice,
            maxUnit = c.unitPrice,
            available = c.available,
            source = "cache",
            updatedAt = c.updatedAt,
        }
    end

    -- 3. Auctionator API fallback
    local at = _G.Auctionator
    if type(at) == "table" and at.EasyAuctionCompat == nil
        and type(at.API) == "table" and type(at.API.v1) == "table"
        and type(at.API.v1.GetAuctionPriceByItemID) == "function" then
        local ok, price = pcall(at.API.v1.GetAuctionPriceByItemID, "ForeverRaidTools", itemID)
        if ok and type(price) == "number" and price > 0 then
            local hist = self:GetPriceHistoryTable()
            if hist and not hist[itemID] then self:RecordPriceSample(itemID, price) end
            return {
                unitPrice = price,
                totalCost = price * qty,
                minUnit = price,
                maxUnit = price,
                available = nil,
                source = "auctionator",
                updatedAt = nil,
            }
        end
    end

    -- 4. DungeonsForever scanner fallback
    local df = _G.DF_NS
    if type(df) == "table" and type(df.ProfAuctionScanner) == "table"
        and type(df.ProfAuctionScanner.GetReferencePrice) == "function" then
        local ok, price = pcall(df.ProfAuctionScanner.GetReferencePrice, itemID)
        if ok and type(price) == "number" and price > 0 then
            local hist = self:GetPriceHistoryTable()
            if hist and not hist[itemID] then self:RecordPriceSample(itemID, price) end
            return {
                unitPrice = price,
                totalCost = price * qty,
                minUnit = price,
                maxUnit = price,
                available = nil,
                source = "df",
                updatedAt = nil,
            }
        end
    end

    -- 5. TSM fallback
    if type(_G.TSM_API) == "table" and type(_G.TSM_API.GetCustomPriceValue) == "function" then
        local ok, price = pcall(_G.TSM_API.GetCustomPriceValue, "dbminbuyout", "i:" .. tostring(itemID))
        if ok and type(price) == "number" and price > 0 then
            local hist = self:GetPriceHistoryTable()
            if hist and not hist[itemID] then self:RecordPriceSample(itemID, price) end
            return {
                unitPrice = price,
                totalCost = price * qty,
                minUnit = price,
                maxUnit = price,
                available = nil,
                source = "tsm",
                updatedAt = nil,
            }
        end
    end

    return nil
end

function AH:CancelScan()
    local wasScanning = self.scanning
    self.scanning = false
    self.scanQueue = {}
    self.scanIndex = 0
    self.scanCurrentID = nil
    if self.scanWatchdog then
        self.scanWatchdog:Cancel()
        self.scanWatchdog = nil
    end
    self.scanOnProgress = nil
    self.scanOnDone = nil
    if wasScanning then
        self:ClearThrottleQueue()
        FRT:FireCallback("FRT_PREP_SCAN_STOPPED")
    end
end

function AH:ScanItems(itemIDs, onProgress, onDone)
    if not self:IsAHOpen() then
        if onDone then onDone(false, "NO_AH") end
        return false
    end
    if not (_G.C_AuctionHouse and type(_G.C_AuctionHouse.SendSearchQuery) == "function") then
        if onDone then onDone(false, "NO_API") end
        return false
    end

    self:CancelScan()
    local seen = {}
    local queue = {}
    for i = 1, #itemIDs do
        local id = tonumber(itemIDs[i])
        if id and id > 0 and not seen[id] then
            seen[id] = true
            queue[#queue + 1] = id
        end
    end
    if #queue == 0 then
        if onDone then onDone(true, 0) end
        return true
    end

    self.scanning = true
    self.scanQueue = queue
    self.scanIndex = 0
    self.scanOnProgress = onProgress
    self.scanOnDone = onDone
    self:SendNextScan()
    return true
end

function AH:SendNextScan()
    if not self.scanning then return end
    if not self:IsAHOpen() then
        local doneCb = self.scanOnDone
        self:CancelScan()
        if doneCb then doneCb(false, "NO_AH") end
        return
    end

    self.scanIndex = self.scanIndex + 1
    if self.scanIndex > #self.scanQueue then
        local total = #self.scanQueue
        local doneCb = self.scanOnDone
        self:CancelScan()
        if doneCb then doneCb(true, total) end
        return
    end

    local id = self.scanQueue[self.scanIndex]
    self.scanCurrentID = id
    if self.scanOnProgress then
        self.scanOnProgress(self.scanIndex, #self.scanQueue, id)
    end

    local expectedIdx = self.scanIndex
    self:RunWhenThrottleReady(function()
        if not (self.scanning and self.scanIndex == expectedIdx and self:IsAHOpen()) then return end
        local key = (_G.C_AuctionHouse.MakeItemKey and _G.C_AuctionHouse.MakeItemKey(id))
            or { itemID = id, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
        local ok = pcall(_G.C_AuctionHouse.SendSearchQuery, key, GetSortsForItem(self, id), false)
        if not ok then
            self:AdvanceScan()
            return
        end
    end)

    self.scanWatchdog = _G.C_Timer.NewTimer(3.5, function()
        if self.scanning and self.scanIndex == expectedIdx then
            self:AdvanceScan()
        end
    end)
end

function AH:AdvanceScan()
    if not self.scanning then return end
    if self.scanWatchdog then
        self.scanWatchdog:Cancel()
        self.scanWatchdog = nil
    end
    self.scanCurrentID = nil
    _G.C_Timer.After(0.05, function()
        if self.scanning then
            self:SendNextScan()
        end
    end)
end

-- Safe hardware-event-compliant commodity purchase
function AH:CancelPendingPurchase()
    self:ClearThrottleQueue()
    local wasCommodity = (self.pendingPurchase ~= nil and not self.pendingPurchase.isItemAuction)
    self.pendingPurchase = nil
    if self.purchaseWatchdog then
        self.purchaseWatchdog:Cancel()
        self.purchaseWatchdog = nil
    end
    if wasCommodity and _G.C_AuctionHouse and type(_G.C_AuctionHouse.CancelCommoditiesPurchase) == "function" then
        pcall(_G.C_AuctionHouse.CancelCommoditiesPurchase)
    end
end

function AH:StartQuote(itemID, qty, metaCtx, onResult)
    if not self:IsAHOpen() then
        if onResult then onResult(false, "NO_AH") end
        return false
    end
    if not (_G.C_AuctionHouse and type(_G.C_AuctionHouse.StartCommoditiesPurchase) == "function") then
        if onResult then onResult(false, "NO_API") end
        return false
    end
    itemID = tonumber(itemID)
    qty = math.floor(tonumber(qty) or 0)
    if not itemID or itemID <= 0 or qty <= 0 then
        if onResult then onResult(false, "BAD_ARGS") end
        return false
    end

    self:CancelScan()
    self:CancelPendingPurchase()
    local p = {
        state = "prequery",
        itemID = itemID,
        qty = qty,
        requestedQty = qty,
        metaCtx = metaCtx or {},
        onResult = onResult,
        isItemAuction = false,
    }
    self.pendingPurchase = p

    self.purchaseWatchdog = _G.C_Timer.NewTimer(8.0, function()
        if self.pendingPurchase == p and (p.state == "prequery" or p.state == "quoting") then
            local cb = p.onResult
            self:CancelPendingPurchase()
            if cb then cb(false, "TIMEOUT") end
        end
    end)

    local book = self.liveBooks[itemID]
    local canSkipPrequery = false
    if book then
        if book.isCommodity == true and (book.buyableAvailable or 0) > 0 and (Compat.EpochNow() - (book.updatedAt or 0)) < 180 then
            canSkipPrequery = true
        end
    elseif IsLikelyCommodity(self, itemID) then
        canSkipPrequery = true
    end

    if canSkipPrequery then
        p.skippedPrequery = true
        self:ContinueQuoteAfterSearch(p, true)
        return true
    end

    if type(_G.C_AuctionHouse.SendSearchQuery) == "function" then
        self:RunWhenThrottleReady(function()
            if self.pendingPurchase ~= p or p.state ~= "prequery" or not self:IsAHOpen() then return end
            local key = (_G.C_AuctionHouse.MakeItemKey and _G.C_AuctionHouse.MakeItemKey(itemID))
                or { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
            local ok = pcall(_G.C_AuctionHouse.SendSearchQuery, key, GetSortsForItem(self, itemID), false)
            if not ok then
                self:ContinueQuoteAfterSearch(p, true)
            end
        end)
        return true
    end

    self:ContinueQuoteAfterSearch(p, true)
    return true
end

function AH:ContinueQuoteAfterSearch(p, isCommodity)
    if self.pendingPurchase ~= p or p.state ~= "prequery" then return end
    local book = self.liveBooks[p.itemID]

    if not isCommodity then
        local best = book and book.auctions and book.auctions[1]
        if not best or not best.auctionID or not best.buyout then
            local cb = p.onResult
            local err = (book and (book.available or 0) > 0) and "ONLY_OWN_AUCTIONS" or "NO_STOCK"
            self:CancelPendingPurchase()
            if cb then cb(false, err) end
            return
        end
        if self.purchaseWatchdog then
            self.purchaseWatchdog:Cancel()
            self.purchaseWatchdog = nil
        end
        p.state = "quoted"
        p.isItemAuction = true
        p.auctionID = best.auctionID
        p.buyoutAmount = best.buyout
        p.qty = 1
        p.liveUnitPrice = best.buyout
        p.liveTotalPrice = best.buyout
        if p.onResult then
            local cb = p.onResult
            p.onResult = nil
            cb(true, p)
        end
        return
    end

    if book then
        local buyable = book.buyableAvailable or book.available or 0
        if buyable <= 0 then
            local cb = p.onResult
            local err = ((book.available or 0) > 0) and "ONLY_OWN_AUCTIONS" or "NO_STOCK"
            self:CancelPendingPurchase()
            if cb then cb(false, err) end
            return
        end
        if p.qty > buyable then
            p.qty = buyable
        end
    elseif not p.skippedPrequery then
        local cb = p.onResult
        self:CancelPendingPurchase()
        if cb then cb(false, "NO_STOCK") end
        return
    end

    p.state = "quoting"
    if self.purchaseWatchdog then
        self.purchaseWatchdog:Cancel()
        self.purchaseWatchdog = nil
    end
    self.purchaseWatchdog = _G.C_Timer.NewTimer(6.0, function()
        if self.pendingPurchase == p and p.state == "quoting" then
            local cb = p.onResult
            self:CancelPendingPurchase()
            if cb then cb(false, "TIMEOUT") end
        end
    end)
    self:RunWhenThrottleReady(function()
        if self.pendingPurchase ~= p or p.state ~= "quoting" or not self:IsAHOpen() then return end
        local ok = pcall(_G.C_AuctionHouse.StartCommoditiesPurchase, p.itemID, p.qty)
        if not ok then
            local cb = p.onResult
            self:CancelPendingPurchase()
            if cb then cb(false, "START_FAILED") end
        end
    end)
end

-- MUST only be invoked inside a real hardware click (OnClick)
function AH:ConfirmPendingPurchase()
    local p = self.pendingPurchase
    if not p or p.state ~= "quoted" then return false end
    if p.isItemAuction then
        if not (_G.C_AuctionHouse and type(_G.C_AuctionHouse.PlaceBid) == "function") then
            self:CancelPendingPurchase()
            return false
        end
        p.state = "buying"
        if self.purchaseWatchdog then
            self.purchaseWatchdog:Cancel()
            self.purchaseWatchdog = nil
        end
        self.purchaseWatchdog = _G.C_Timer.NewTimer(10.0, function()
            if self.pendingPurchase == p and p.state == "buying" then
                self.pendingPurchase = nil
                self.purchaseWatchdog = nil
                FRT:FireCallback("FRT_PREP_PURCHASE_DONE", false, p.itemID, p.qty, "BUY_TIMEOUT")
            end
        end)
        local ok = pcall(_G.C_AuctionHouse.PlaceBid, p.auctionID, p.buyoutAmount)
        if not ok then
            local itemID, qty, aid = p.itemID, p.qty, p.auctionID
            RemoveCachedAuction(self, itemID, aid)
            self:CancelPendingPurchase()
            FRT:FireCallback("FRT_PREP_PURCHASE_DONE", false, itemID, qty, "BID_FAILED", true)
            return false
        end
        return true
    end
    if not (_G.C_AuctionHouse and type(_G.C_AuctionHouse.ConfirmCommoditiesPurchase) == "function") then
        self:CancelPendingPurchase()
        return false
    end
    p.state = "buying"
    if self.purchaseWatchdog then
        self.purchaseWatchdog:Cancel()
        self.purchaseWatchdog = nil
    end
    self.purchaseWatchdog = _G.C_Timer.NewTimer(10.0, function()
        if self.pendingPurchase == p and p.state == "buying" then
            self.pendingPurchase = nil
            self.purchaseWatchdog = nil
            FRT:FireCallback("FRT_PREP_PURCHASE_DONE", false, p.itemID, p.qty, "BUY_TIMEOUT")
        end
    end)
    local ok = pcall(_G.C_AuctionHouse.ConfirmCommoditiesPurchase, p.itemID, p.qty)
    if not ok then
        self:CancelPendingPurchase()
        return false
    end
    return true
end

-- Export to Auctionator shopping list or scrollable text modal
local function BuildSearchString(name, need)
    local quoted = "\"" .. (name or "") .. "\""
    local at = _G.Auctionator
    if type(at) == "table" and type(at.API) == "table" and type(at.API.v1) == "table"
        and type(at.API.v1.ConvertToSearchString) == "function" then
        local term = { searchString = name, isExact = true }
        if need and need > 0 then term.quantity = need end
        local ok, s = pcall(at.API.v1.ConvertToSearchString, "ForeverRaidTools", term)
        if ok and type(s) == "string" and s ~= "" then return s end
    end
    if need and need > 0 then
        return table.concat({ quoted, "", "", "", "", "", "", "", "", "", "", "#", "", tostring(need) }, ";")
    end
    return quoted
end

function AH:RunDiagnostic(itemID)
    itemID = tonumber(itemID) or (self.pendingPurchase and self.pendingPurchase.itemID) or 20750
    local p = self.pendingPurchase
    local b = self.liveBooks and self.liveBooks[itemID]
    Compat.Print(string.format(
        "AHDIAG item=%d | ahOpen=%s | pend=%s(%s) isItem=%s aid=%s bo=%s qty=%s",
        itemID,
        tostring(self:IsAHOpen()),
        tostring(p and p.state),
        tostring(p and p.itemID),
        tostring(p and p.isItemAuction),
        tostring(p and p.auctionID),
        tostring(p and p.buyoutAmount),
        tostring(p and p.qty)
    ))
    local maxStack = (_G.C_Item and type(_G.C_Item.GetItemMaxStackSizeByID) == "function")
        and select(2, pcall(_G.C_Item.GetItemMaxStackSizeByID, itemID)) or nil
    local ilvl = (_G.C_Item and type(_G.C_Item.GetDetailedItemLevelInfo) == "function")
        and select(2, pcall(_G.C_Item.GetDetailedItemLevelInfo, itemID)) or nil
    local key = (_G.C_AuctionHouse and _G.C_AuctionHouse.MakeItemKey and _G.C_AuctionHouse.MakeItemKey(itemID))
        or { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
    local ki = (_G.C_AuctionHouse and _G.C_AuctionHouse.GetItemKeyInfo)
        and select(2, pcall(_G.C_AuctionHouse.GetItemKeyInfo, key)) or nil
    Compat.Print(string.format(
        "AHDIAG key: stack=%s ilvl=%s isComm=%s | book: isComm=%s avail=%s buyAvail=%s auctN=%s",
        tostring(maxStack),
        tostring(ilvl),
        tostring(ki and ki.isCommodity),
        tostring(b and b.isCommodity),
        tostring(b and b.available),
        tostring(b and b.buyableAvailable),
        tostring(b and b.auctions and #b.auctions or 0)
    ))
    if not self:IsAHOpen() then
        Compat.Print("AHDIAG: 请先打开拍卖行再运行 /frt ahdiag " .. tostring(itemID))
        return
    end
    if self._diagFrame then
        self._diagFrame:UnregisterAllEvents()
    else
        self._diagFrame = CreateFrame("Frame")
    end
    local f = self._diagFrame
    local evs = {
        "ITEM_SEARCH_RESULTS_UPDATED",
        "ITEM_SEARCH_RESULTS_ADDED",
        "COMMODITY_SEARCH_RESULTS_UPDATED",
        "AUCTION_HOUSE_PURCHASE_COMPLETED",
        "AUCTION_HOUSE_SHOW_ERROR",
        "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED",
        "AUCTION_HOUSE_SHOW_NOTIFICATION",
        "AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION",
        "COMMODITY_PRICE_UPDATED",
        "COMMODITY_PRICE_UNAVAILABLE",
    }
    for i = 1, #evs do f:RegisterEvent(evs[i]) end
    f:SetScript("OnEvent", function(_, e, a, arg2)
        local nid = (type(a) == "table") and a.itemID or a
        local n, bo1, own1
        if type(a) == "table" and _G.C_AuctionHouse and _G.C_AuctionHouse.GetNumItemSearchResults then
            n = select(2, pcall(_G.C_AuctionHouse.GetNumItemSearchResults, a))
            if type(n) == "number" and n > 0 then
                local r1 = select(2, pcall(_G.C_AuctionHouse.GetItemSearchResultInfo, a, 1))
                bo1 = r1 and r1.buyoutAmount
                own1 = r1 and r1.containsOwnerItem
            end
        elseif type(a) == "number" and _G.C_AuctionHouse and _G.C_AuctionHouse.GetNumCommoditySearchResults then
            n = select(2, pcall(_G.C_AuctionHouse.GetNumCommoditySearchResults, a))
        end
        Compat.Print(string.format(
            "AHDIAG EV=%s id=%s ilvl=%s n=%s bo1=%s own=%s arg2=%s",
            tostring(e),
            tostring(nid),
            tostring(type(a) == "table" and a.itemLevel or "-"),
            tostring(n),
            tostring(bo1),
            tostring(own1),
            tostring(arg2)
        ))
    end)
    if _G.C_Timer and _G.C_Timer.After then
        _G.C_Timer.After(8, function()
            if self._diagFrame == f then
                f:UnregisterAllEvents()
                Compat.Print("AHDIAG END (item=" .. tostring(itemID) .. ")")
            end
        end)
    end
    if _G.C_AuctionHouse and type(_G.C_AuctionHouse.SendSearchQuery) == "function" then
        Compat.Print("AHDIAG: 正在监听 8s 并发送查询（可在 8s 内点一次购买/确认）...")
        pcall(_G.C_AuctionHouse.SendSearchQuery, key, GetSortsForItem(self, itemID), false)
    end
end

function AH:ExportShoppingList(listName, entries)
    if type(entries) ~= "table" or #entries == 0 then
        Compat.Print(P("当前没有需要补齐的物品可导出。", "No missing items to export."))
        return false
    end
    listName = listName or P("[FRT] 消耗品采购清单", "[FRT] Consumables List")

    local at = _G.Auctionator
    if type(at) == "table" and at.EasyAuctionCompat == nil
        and type(at.API) == "table" and type(at.API.v1) == "table"
        and type(at.API.v1.CreateShoppingList) == "function" then
        local searchTerms = {}
        for i = 1, #entries do
            local e = entries[i]
            if e and e.name and e.need and e.need > 0 then
                searchTerms[#searchTerms + 1] = BuildSearchString(e.name, e.need)
            end
        end
        if #searchTerms > 0 then
            local ok = pcall(at.API.v1.CreateShoppingList, "ForeverRaidTools", listName, searchTerms)
            if ok then
                Compat.Print(P(
                    "已导入 Auctionator 购物清单: " .. listName .. " (共 " .. #searchTerms .. " 种)",
                    "Imported Auctionator shopping list: " .. listName .. " (" .. #searchTerms .. " items)"
                ))
                return true
            end
        end
    end

    -- Fallback: show both plain text and Auctionator import string in scrollable modal
    local plain = { listName }
    local imp = { listName }
    for i = 1, #entries do
        local e = entries[i]
        if e and e.name and e.need and e.need > 0 then
            plain[#plain + 1] = e.name .. " x" .. tostring(e.need)
            imp[#imp + 1] = BuildSearchString(e.name, e.need)
        end
    end
    local text = table.concat(plain, "\n") .. "\n\n--- Auctionator ---\n" .. table.concat(imp, "^")
    if FRT.Widgets and FRT.Widgets.ShowScrollableTextModal then
        FRT.Widgets.ShowScrollableTextModal(
            P("导出消耗品购物清单", "Export Consumables Shopping List"),
            text,
            P("可复制上方文本，或粘贴分隔符行至 Auctionator 导入", "Copy the text above or import the Auctionator line")
        )
    end
    return true
end
