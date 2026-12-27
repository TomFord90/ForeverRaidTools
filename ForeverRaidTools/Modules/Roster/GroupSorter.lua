local _, FRT = ...

local GroupSorter = {}
FRT.GroupSorter = GroupSorter

local Compat = FRT.Compat

GroupSorter.active = false
GroupSorter.targetMap = nil
GroupSorter.lockedMap = nil
GroupSorter.desiredGroups = nil
GroupSorter.sortIntraGroup = false
GroupSorter.swapQueue = {}
GroupSorter.lastSwapTime = 0
GroupSorter.throttleDelay = 0.12
GroupSorter.throttleHits = 0
GroupSorter._nativeSlotUnsupported = false
GroupSorter.totalMoves = 0
GroupSorter.doneSteps = 0
GroupSorter.maxSteps = 45
GroupSorter.stallCount = 0
GroupSorter.lastRemaining = nil

local MAX_BATCH = 3

local function CancelTimers(self)
    if self._stepTimer then
        self._stepTimer:Cancel()
        self._stepTimer = nil
    end
    if self._watchdogTimer then
        self._watchdogTimer:Cancel()
        self._watchdogTimer = nil
    end
end

function GroupSorter:IsSorting()
    return self.active == true
end

function GroupSorter:Init()
    FRT:RegisterEvent("GROUP_ROSTER_UPDATE", function()
        if not self.active then return end
        CancelTimers(self)
        local d = self.sortIntraGroup and (self.throttleDelay or 0.12) or 0.12
        self._stepTimer = C_Timer.NewTimer(d, function()
            self._stepTimer = nil
            self:Step()
        end)
    end)

    FRT:RegisterEvent("CHAT_MSG_SYSTEM", function(_, msg)
        if not self.active then return end
        msg = Compat.SafeValue(msg)
        if type(msg) ~= "string" then return end
        local isThrottled = (_G.ERR_GROUP_ACTION_THROTTLED and msg == _G.ERR_GROUP_ACTION_THROTTLED)
            or msg:find("操作过于频繁", 1, true)
            or msg:lower():find("too many group", 1, true)
        if isThrottled then
            self.throttleHits = (self.throttleHits or 0) + 1
            if self.throttleHits > 6 then
                self:Abort("团队调组触发系统节流次数过多，请稍后重试。")
                return
            end
            wipe(self.swapQueue)
            self.throttleDelay = math.min(1.2, (self.throttleDelay or 0.12) + 0.30)
            CancelTimers(self)
            self._stepTimer = C_Timer.NewTimer(self.throttleDelay + 0.4, function()
                self._stepTimer = nil
                self:Step()
            end)
        end
    end)

    FRT:RegisterEvent("UI_ERROR_MESSAGE", function(_, errorType, msg)
        if not self.active then return end
        if errorType == 709 or errorType == 720 then
            self:Abort(tostring(Compat.SafeValue(msg) or "团队调组被系统阻止。"))
        end
    end)

    FRT:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if self.active then
            self:Abort("进入战斗，已自动暂停分队队列。")
        end
    end)
end

function GroupSorter:CanSort()
    if FRT.MockRaid and FRT.MockRaid:IsActive() then
        return true, nil
    end
    if not IsInRaid() then
        return false, "当前不在团队中（5人小队无需调组）。"
    end
    if not Compat.IsLeaderOrAssist() then
        return false, "需要团长或助理权限才能调整小队。"
    end
    local inCombat, who = Compat.IsRaidInCombat()
    if inCombat then
        return false, "当前有人处于战斗中" .. (who and (": " .. who) or "") .. "，请脱战后再分队。"
    end
    return true, nil
end

local function ReadLiveRaidState(self)
    local idxToName = {}
    local idxToGroup = {}
    local nameToIdx = {}
    local groupSlots = { {}, {}, {}, {}, {}, {}, {}, {} }
    local groupSize = { 0, 0, 0, 0, 0, 0, 0, 0 }
    local num = 0
    if self.mockMode and FRT.MockRaid and FRT.MockRaid:IsActive() then
        local raw = FRT.MockRaid:GetRawMembers()
        num = #raw
        for i = 1, num do
            local m = raw[i]
            local g = m and m.subgroup
            if m and m.name and g and g >= 1 and g <= 8 then
                idxToName[i] = m.name
                idxToGroup[i] = g
                nameToIdx[m.name] = i
                local gs = groupSlots[g]
                gs[#gs + 1] = i
                groupSize[g] = groupSize[g] + 1
            end
        end
    else
        num = GetNumGroupMembers() or 0
        for i = 1, num do
            local name, _, subgroup = GetRaidRosterInfo(i)
            name = Compat.NormalizeName(name)
            if name and subgroup and subgroup >= 1 and subgroup <= 8 then
                idxToName[i] = name
                idxToGroup[i] = subgroup
                nameToIdx[name] = i
                local gs = groupSlots[subgroup]
                gs[#gs + 1] = i
                groupSize[subgroup] = groupSize[subgroup] + 1
            end
        end
    end
    return num, idxToName, idxToGroup, nameToIdx, groupSlots, groupSize
end

local function CountSlotMismatches(self, idxToName, idxToGroup, nameToIdx, groupSlots)
    local count = 0
    if type(self.desiredGroups) ~= "table" then return 0 end
    local r1Name = idxToName[1]
    for g = 1, 8 do
        local dList = self.desiredGroups[g]
        if dList then
            for j = 1, #dList do
                local nm = dList[j]
                local k = nameToIdx[nm]
                if k then
                    if k == 1 then
                        if idxToGroup[1] ~= g then
                            count = count + 1
                        end
                    elseif groupSlots[g][j] ~= k then
                        count = count + 1
                    end
                end
            end
        end
    end
    return count
end

function GroupSorter:Start(targetMap, lockedMap, desiredGroups, opts)
    if self.active then
        return false, "正在执行分队，请稍候..."
    end
    local ok, err = self:CanSort()
    if not ok then
        return false, err
    end
    if type(targetMap) ~= "table" or next(targetMap) == nil then
        return false, "没有需要移动的成员。"
    end

    CancelTimers(self)
    self.active = true
    self.targetMap = Compat.DeepCopy(targetMap)
    self.lockedMap = lockedMap and Compat.DeepCopy(lockedMap) or {}
    self.sortIntraGroup = (type(desiredGroups) == "table") and (not opts or opts.sortIntraGroup ~= false)
    self.desiredGroups = desiredGroups and Compat.DeepCopy(desiredGroups) or nil
    self.swapQueue = {}
    self.lastSwapTime = 0
    self.throttleDelay = 0.12
    self.throttleHits = 0
    self._nativeSlotUnsupported = false
    self.doneSteps = 0
    self.maxSteps = self.sortIntraGroup and 140 or 45
    self.stallCount = 0
    self.lastRemaining = nil
    self.totalMoves = 0

    self.mockMode = (FRT.MockRaid and FRT.MockRaid:IsActive()) and true or false
    local _, idxToName, idxToGroup, nameToIdx, groupSlots = ReadLiveRaidState(self)

    -- Anchor raid1 to slot 1 of its target group in desiredGroups
    local r1Name = idxToName[1]
    local r1TargetG = r1Name and self.targetMap[r1Name]
    if self.desiredGroups and r1TargetG and self.desiredGroups[r1TargetG] then
        local list = self.desiredGroups[r1TargetG]
        local foundAt
        for j = 1, #list do
            if list[j] == r1Name then foundAt = j; break end
        end
        if foundAt and foundAt ~= 1 then
            table.remove(list, foundAt)
            table.insert(list, 1, r1Name)
        end
    end

    if self.sortIntraGroup and self.desiredGroups then
        self.totalMoves = CountSlotMismatches(self, idxToName, idxToGroup, nameToIdx, groupSlots)
    else
        for nm, tg in pairs(self.targetMap) do
            local idx = nameToIdx[nm]
            if idx and idxToGroup[idx] ~= tg then
                self.totalMoves = self.totalMoves + 1
            end
        end
    end

    if self.totalMoves == 0 then
        self.active = false
        self.targetMap = nil
        self.lockedMap = nil
        self.desiredGroups = nil
        self.swapQueue = {}
        return true, self.sortIntraGroup
            and "所有成员已在目标小队及顺位中，无需移动。"
            or "所有成员已在目标小队中，无需移动。"
    end

    FRT:FireCallback("FRT_SORT_PROGRESS", 0, self.totalMoves)
    self:Step()
    return true, self.sortIntraGroup
        and ("开始执行原生排位分队（预计调整 " .. self.totalMoves .. " 项）...")
        or ("开始执行分队（预计调整 " .. self.totalMoves .. " 人）...")
end

function GroupSorter:Abort(reason)
    self.active = false
    self.targetMap = nil
    self.lockedMap = nil
    self.desiredGroups = nil
    self.swapQueue = {}
    CancelTimers(self)
    if reason then Compat.Print("|cffffaa44" .. reason .. "|r") end
    FRT:FireCallback("FRT_SORT_DONE", false, reason or "已取消")
    FRT:FireCallback("FRT_ROSTER_CHANGED")
end

function GroupSorter:Finish()
    self.active = false
    self.targetMap = nil
    self.lockedMap = nil
    self.desiredGroups = nil
    self.swapQueue = {}
    CancelTimers(self)
    Compat.Print("|cff4ade80分队完成！|r")
    FRT:FireCallback("FRT_SORT_DONE", true, "分队完成")
    FRT:FireCallback("FRT_ROSTER_CHANGED")
end

-- Credit: raid1-anchor and 3-swap pivot intra-group slot ordering idea inspired by Yishier (一十二 / Yishier12).
-- Independently implemented for FRT with empty-group pivot fallback, runtime self-check, and throttle backoff.
function GroupSorter:StepNativeSlot()
    local num, idxToName, idxToGroup, nameToIdx, groupSlots, groupSize = ReadLiveRaidState(self)

    local function ScheduleNext(delay)
        CancelTimers(self)
        if self.mockMode then
            self._stepTimer = C_Timer.NewTimer(delay or 0.05, function()
                self._stepTimer = nil
                self:Step()
            end)
        else
            self._watchdogTimer = C_Timer.NewTimer(delay or (0.55 + (self.throttleDelay or 0.12)), function()
                self._watchdogTimer = nil
                if self.active then
                    self:Step()
                end
            end)
        end
    end

    local function ExecuteOp(op)
        if not op then return false end
        if not self.mockMode then
            local elapsed = Compat.TimeNow() - (self.lastSwapTime or 0)
            local minGap = self.throttleDelay or 0.12
            if elapsed < minGap then
                table.insert(self.swapQueue, 1, op)
                ScheduleNext(minGap - elapsed + 0.02)
                return true
            end
        end

        if op.pivotCheck then
            local pc = op.pivotCheck
            local okPivot = (idxToName[pc.expectedIdx] == pc.expectedName)
            if okPivot and op.kind == "swap" then
                okPivot = (idxToGroup[op.a] ~= nil and idxToGroup[op.b] ~= nil and idxToGroup[op.a] ~= idxToGroup[op.b])
            end
            if not okPivot then
                wipe(self.swapQueue)
                self._nativeSlotUnsupported = true
                if pc.undoA and pc.undoB and idxToGroup[pc.undoA] and idxToGroup[pc.undoB] and idxToGroup[pc.undoA] ~= idxToGroup[pc.undoB] then
                    if self.mockMode then
                        FRT.MockRaid:SwapByIndex(pc.undoA, pc.undoB)
                    else
                        pcall(_G.SwapRaidSubgroup, pc.undoA, pc.undoB)
                    end
                    self.lastSwapTime = Compat.TimeNow()
                end
                Compat.Print("|cffffaa44当前服务器不支持原生组内顺位交换，已自动切换为按小队分组模式。|r")
                ScheduleNext(self.throttleDelay or 0.15)
                return true
            end
        end

        if op.kind == "swap" then
            if not op.a or not op.b or op.a < 1 or op.b < 1 or op.a > num or op.b > num then
                return false
            end
            if not idxToGroup[op.a] or not idxToGroup[op.b] or idxToGroup[op.a] == idxToGroup[op.b] then
                return false
            end
            if self.mockMode then
                FRT.MockRaid:SwapByIndex(op.a, op.b)
            else
                pcall(_G.SwapRaidSubgroup, op.a, op.b)
            end
        elseif op.kind == "move" then
            if not op.a or op.a < 1 or op.a > num or not op.group or op.group < 1 or op.group > 8 then
                return false
            end
            if not idxToGroup[op.a] or idxToGroup[op.a] == op.group or groupSize[op.group] >= 5 then
                return false
            end
            if self.mockMode then
                FRT.MockRaid:SetSubgroupByIndex(op.a, op.group)
            else
                pcall(_G.SetRaidSubgroup, op.a, op.group)
            end
        else
            return false
        end

        self.lastSwapTime = Compat.TimeNow()
        ScheduleNext()
        return true
    end

    if #self.swapQueue > 0 then
        local op = table.remove(self.swapQueue, 1)
        if ExecuteOp(op) then
            return
        end
        wipe(self.swapQueue)
    end

    local remaining = CountSlotMismatches(self, idxToName, idxToGroup, nameToIdx, groupSlots)
    if remaining == 0 then
        self:Finish()
        return
    end

    if self.lastRemaining ~= nil and remaining >= self.lastRemaining then
        self.stallCount = (self.stallCount or 0) + 1
        if self.stallCount >= 4 then
            self:Abort("部分成员无法完成排位（可能战斗中、节流或权限不足），已停止分队。")
            return
        end
    else
        self.stallCount = 0
        self.lastRemaining = remaining
    end

    local doneEst = math.min(self.totalMoves, math.max(0, self.totalMoves - remaining))
    FRT:FireCallback("FRT_SORT_PROGRESS", doneEst, self.totalMoves)

    -- Priority 0: Move raid1 to its target subgroup first (always stays index 1)
    local r1Name = idxToName[1]
    local r1TargetG = r1Name and self.targetMap and self.targetMap[r1Name]
    if r1TargetG and idxToGroup[1] and idxToGroup[1] ~= r1TargetG then
        if groupSize[r1TargetG] < 5 then
            ExecuteOp({ kind = "move", a = 1, group = r1TargetG })
            return
        else
            local bestK = nil
            local gs = groupSlots[r1TargetG]
            for j = 1, #gs do
                local k = gs[j]
                if k >= 2 then
                    local occName = idxToName[k]
                    local occTargetG = occName and self.targetMap and self.targetMap[occName]
                    if occTargetG ~= r1TargetG then
                        bestK = k
                        break
                    end
                    if not bestK then bestK = k end
                end
            end
            if bestK then
                ExecuteOp({ kind = "swap", a = 1, b = bestK })
                return
            end
        end
    end

    -- Priority 1: Place every desired slot in order 1-1 .. 8-5
    for g = 1, 8 do
        local dList = self.desiredGroups[g]
        if dList then
            for j = 1, #dList do
                local targetName = dList[j]
                local k = nameToIdx[targetName]
                if k and k ~= 1 and groupSlots[g][j] ~= k then
                    local curG = idxToGroup[k]
                    local targetIdx = groupSlots[g][j]
                    if curG ~= g then
                        -- Case A: Cross-group move/swap
                        if targetIdx and targetIdx ~= 1 then
                            ExecuteOp({ kind = "swap", a = k, b = targetIdx })
                            return
                        elseif groupSize[g] < 5 then
                            ExecuteOp({ kind = "move", a = k, group = g })
                            return
                        else
                            local altIdx = nil
                            local gs = groupSlots[g]
                            for p = #gs, 1, -1 do
                                local cIdx = gs[p]
                                if cIdx >= 2 and dList[p] ~= idxToName[cIdx] then
                                    altIdx = cIdx
                                    break
                                end
                            end
                            if altIdx then
                                ExecuteOp({ kind = "swap", a = k, b = altIdx })
                                return
                            end
                        end
                    elseif targetIdx and targetIdx ~= 1 then
                        -- Case B: Same-group intra-group reorder via 3-swap pivot
                        local pivot = nil
                        for m = num, 2, -1 do
                            if idxToGroup[m] and idxToGroup[m] ~= g then
                                pivot = m
                                break
                            end
                        end
                        if pivot then
                            self.swapQueue = {
                                { kind = "swap", a = pivot, b = targetIdx, pivotCheck = { expectedIdx = pivot, expectedName = targetName, undoA = pivot, undoB = k } },
                                { kind = "swap", a = pivot, b = k },
                            }
                            ExecuteOp({ kind = "swap", a = pivot, b = k })
                            return
                        else
                            local emptyG = nil
                            for eg = 1, 8 do
                                if eg ~= g and groupSize[eg] < 5 then
                                    emptyG = eg
                                    break
                                end
                            end
                            if emptyG then
                                self.swapQueue = {
                                    { kind = "swap", a = k, b = targetIdx },
                                    { kind = "move", a = k, group = g },
                                }
                                ExecuteOp({ kind = "move", a = k, group = emptyG })
                                return
                            end
                        end
                    end
                end
            end
        end
    end

    self:Finish()
end

function GroupSorter:Step()
    if not self.active or not self.targetMap then return end

    if not self.mockMode then
        if not IsInRaid() then
            self:Abort("已离开团队，停止分队。")
            return
        end
        if not Compat.IsLeaderOrAssist() then
            self:Abort("失去团长或助理权限，停止分队。")
            return
        end
        if Compat.InCombat() then
            self:Abort("进入战斗，已自动暂停分队队列。")
            return
        end
    end

    self.doneSteps = self.doneSteps + 1
    if self.doneSteps > self.maxSteps then
        self:Abort("已达到最大调组步数上限，请检查是否有异常锁定。")
        return
    end

    if self.sortIntraGroup and self.desiredGroups and not self._nativeSlotUnsupported then
        self:StepNativeSlot()
        return
    end

    local currentGroup = {}
    local nameToIndex = {}
    local groupSize = { 0, 0, 0, 0, 0, 0, 0, 0 }
    if self.mockMode and FRT.MockRaid and FRT.MockRaid:IsActive() then
        local raw = FRT.MockRaid:GetRawMembers()
        for i = 1, #raw do
            local m = raw[i]
            if m.subgroup and m.subgroup >= 1 and m.subgroup <= 8 then
                currentGroup[m.name] = m.subgroup
                nameToIndex[m.name] = i
                groupSize[m.subgroup] = groupSize[m.subgroup] + 1
            end
        end
    else
        local num = GetNumGroupMembers() or 0
        for i = 1, num do
            local name, _, subgroup = GetRaidRosterInfo(i)
            name = Compat.NormalizeName(name)
            if name and subgroup and subgroup >= 1 and subgroup <= 8 then
                currentGroup[name] = subgroup
                nameToIndex[name] = i
                groupSize[subgroup] = groupSize[subgroup] + 1
            end
        end
    end

    local misplaced = {}
    for name, targetG in pairs(self.targetMap) do
        local curG = currentGroup[name]
        if curG and curG ~= targetG then
            misplaced[#misplaced + 1] = {
                name = name,
                isLocked = (self.lockedMap and self.lockedMap[name] ~= nil) and true or false,
                idx = nameToIndex[name] or 999,
            }
        end
    end

    local remaining = #misplaced
    if remaining == 0 then
        self:Finish()
        return
    end

    if self.lastRemaining ~= nil and remaining >= self.lastRemaining then
        self.stallCount = (self.stallCount or 0) + 1
        if self.stallCount >= 3 then
            self:Abort("部分成员无法移动（可能战斗中或权限不足），已停止分队。")
            return
        end
    else
        self.stallCount = 0
        self.lastRemaining = remaining
    end

    table.sort(misplaced, function(a, b)
        if a.isLocked ~= b.isLocked then return a.isLocked end
        return a.idx < b.idx
    end)

    local touched = {}
    local movesThisBatch = 0
    local lockedMap = self.lockedMap or {}

    local function DoSwap(nameA, nameB)
        local idxA, idxB = nameToIndex[nameA], nameToIndex[nameB]
        if not idxA or not idxB then return false end
        local curA, curB = currentGroup[nameA], currentGroup[nameB]
        if not curA or not curB or curA == curB then return false end
        if self.mockMode then
            FRT.MockRaid:SwapMembers(nameA, nameB)
        else
            pcall(_G.SwapRaidSubgroup, idxA, idxB)
        end
        touched[idxA] = true
        touched[idxB] = true
        currentGroup[nameA] = curB
        currentGroup[nameB] = curA
        movesThisBatch = movesThisBatch + 1
        return true
    end

    local function DoMove(nameA, targetG)
        local idxA = nameToIndex[nameA]
        local curA = currentGroup[nameA]
        if not idxA or not curA or curA == targetG or groupSize[targetG] >= 5 then return false end
        if self.mockMode then
            FRT.MockRaid:SetMemberSubgroup(nameA, targetG)
        else
            pcall(_G.SetRaidSubgroup, idxA, targetG)
        end
        touched[idxA] = true
        groupSize[curA] = groupSize[curA] - 1
        groupSize[targetG] = groupSize[targetG] + 1
        currentGroup[nameA] = targetG
        movesThisBatch = movesThisBatch + 1
        return true
    end

    -- Priority 1: Direct mutual swaps (1 swap fixes 2 players)
    for i = 1, #misplaced do
        if movesThisBatch >= MAX_BATCH then break end
        local nameA = misplaced[i].name
        local idxA = nameToIndex[nameA]
        local curA = currentGroup[nameA]
        local targetA = self.targetMap[nameA]
        if idxA and not touched[idxA] and curA and targetA and curA ~= targetA then
            for j = i + 1, #misplaced do
                local nameB = misplaced[j].name
                local idxB = nameToIndex[nameB]
                local curB = currentGroup[nameB]
                local targetB = self.targetMap[nameB]
                if idxB and not touched[idxB] and curB == targetA and targetB == curA then
                    DoSwap(nameA, nameB)
                    break
                end
            end
        end
    end

    -- Priority 2: Direct moves into open target groups (< 5)
    for i = 1, #misplaced do
        if movesThisBatch >= MAX_BATCH then break end
        local nameA = misplaced[i].name
        local idxA = nameToIndex[nameA]
        local curA = currentGroup[nameA]
        local targetA = self.targetMap[nameA]
        if idxA and not touched[idxA] and curA and targetA and curA ~= targetA and groupSize[targetA] < 5 then
            DoMove(nameA, targetA)
        end
    end

    -- Priority 3: Productive 1-way swaps into full target groups
    for i = 1, #misplaced do
        if movesThisBatch >= MAX_BATCH then break end
        local nameA = misplaced[i].name
        local idxA = nameToIndex[nameA]
        local curA = currentGroup[nameA]
        local targetA = self.targetMap[nameA]
        if idxA and not touched[idxA] and curA and targetA and curA ~= targetA then
            local bestB = nil
            local bestScore = -1
            for nameB, curB in pairs(currentGroup) do
                local idxB = nameToIndex[nameB]
                if curB == targetA and nameB ~= nameA and idxB and not touched[idxB] then
                    local targetB = self.targetMap[nameB]
                    if targetB ~= targetA then
                        local score = 1
                        if targetB == curA then
                            score = 100
                        else
                            if lockedMap[nameB] == nil then score = score + 20 end
                            if targetB and groupSize[targetB] < 5 then score = score + 10 end
                        end
                        if score > bestScore then
                            bestScore = score
                            bestB = nameB
                        end
                    end
                end
            end
            if bestB then
                DoSwap(nameA, bestB)
            end
        end
    end

    if movesThisBatch == 0 then
        self:Finish()
        return
    end

    local doneEst = math.min(self.totalMoves, math.max(0, self.totalMoves - remaining + movesThisBatch))
    FRT:FireCallback("FRT_SORT_PROGRESS", doneEst, self.totalMoves)

    CancelTimers(self)
    if self.mockMode then
        self._stepTimer = C_Timer.NewTimer(0.06, function()
            self._stepTimer = nil
            self:Step()
        end)
    else
        self._watchdogTimer = C_Timer.NewTimer(0.45, function()
            self._watchdogTimer = nil
            if self.active then
                self:Step()
            end
        end)
    end
end
