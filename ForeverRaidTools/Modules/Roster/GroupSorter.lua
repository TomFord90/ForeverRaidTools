local _, FRT = ...

local GroupSorter = {}
FRT.GroupSorter = GroupSorter

local Compat = FRT.Compat

GroupSorter.active = false
GroupSorter.targetMap = nil
GroupSorter.totalMoves = 0
GroupSorter.doneSteps = 0
GroupSorter.maxSteps = 80

function GroupSorter:IsSorting()
    return self.active == true
end

function GroupSorter:Init()
    FRT:RegisterEvent("GROUP_ROSTER_UPDATE", function()
        if not self.active then return end
        if self._stepTimer then self._stepTimer:Cancel() end
        self._stepTimer = C_Timer.NewTimer(0.28, function()
            self._stepTimer = nil
            self:Step()
        end)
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

function GroupSorter:Start(targetMap)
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

    self.active = true
    self.targetMap = Compat.DeepCopy(targetMap)
    self.doneSteps = 0
    self.maxSteps = 80
    self.totalMoves = 0

    self.mockMode = (FRT.MockRaid and FRT.MockRaid:IsActive()) and true or false
    if self.mockMode then
        local raw = FRT.MockRaid:GetRawMembers()
        for i = 1, #raw do
            local m = raw[i]
            if self.targetMap[m.name] and self.targetMap[m.name] ~= m.subgroup then
                self.totalMoves = self.totalMoves + 1
            end
        end
    else
        local num = GetNumGroupMembers() or 0
        for i = 1, num do
            local name, _, subgroup = GetRaidRosterInfo(i)
            name = Compat.NormalizeName(name)
            if name and self.targetMap[name] and self.targetMap[name] ~= subgroup then
                self.totalMoves = self.totalMoves + 1
            end
        end
    end

    if self.totalMoves == 0 then
        self.active = false
        self.targetMap = nil
        return true, "所有已匹配成员已在目标小队中，无需移动。"
    end

    FRT:FireCallback("FRT_SORT_PROGRESS", 0, self.totalMoves)
    self:Step()
    return true, "开始执行分队（预计调整 " .. self.totalMoves .. " 人）..."
end

function GroupSorter:Abort(reason)
    self.active = false
    self.targetMap = nil
    if self._stepTimer then
        self._stepTimer:Cancel()
        self._stepTimer = nil
    end
    if reason then Compat.Print("|cffffaa44" .. reason .. "|r") end
    FRT:FireCallback("FRT_SORT_DONE", false, reason or "已取消")
end

function GroupSorter:Finish()
    self.active = false
    self.targetMap = nil
    if self._stepTimer then
        self._stepTimer:Cancel()
        self._stepTimer = nil
    end
    Compat.Print("|cff4ade80分队完成！|r")
    FRT:FireCallback("FRT_SORT_DONE", true, "分队完成")
end

function GroupSorter:Step()
    if not self.active or not self.targetMap then return end

    local ok, err = self:CanSort()
    if not ok then
        self:Abort(err)
        return
    end

    self.doneSteps = self.doneSteps + 1
    if self.doneSteps > self.maxSteps then
        self:Abort("已达到最大调组步数上限，请检查是否有异常锁定。")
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

    -- Phase 1: Move someone directly into a target group that has open capacity (< 5)
    for name, targetG in pairs(self.targetMap) do
        local curG = currentGroup[name]
        if curG and curG ~= targetG and groupSize[targetG] < 5 then
            if self.mockMode then
                FRT.MockRaid:SetMemberSubgroup(name, targetG)
                Compat.Print(string.format("[模拟调组] %s: %d队 -> %d队", name, curG, targetG))
                FRT:FireCallback("FRT_SORT_PROGRESS", self.doneSteps, self.totalMoves)
                FRT:FireCallback("FRT_ROSTER_CHANGED")
                self._stepTimer = C_Timer.NewTimer(0.18, function() self._stepTimer = nil; self:Step() end)
                return
            end
            local idx = nameToIndex[name]
            if idx then
                pcall(_G.SetRaidSubgroup, idx, targetG)
                FRT:FireCallback("FRT_SORT_PROGRESS", self.doneSteps, self.totalMoves)
                return
            end
        end
    end

    -- Phase 2: All needed groups are full -> find a pairwise swap via SwapRaidSubgroup
    for nameA, targetA in pairs(self.targetMap) do
        local curA = currentGroup[nameA]
        if curA and curA ~= targetA then
            -- Prefer swapping with someone in targetA who wants to be elsewhere (ideally curA)
            local bestB = nil
            for nameB, curB in pairs(currentGroup) do
                if curB == targetA and nameB ~= nameA then
                    local targetB = self.targetMap[nameB]
                    if targetB == curA then
                        bestB = nameB
                        break
                    elseif targetB ~= targetA and not bestB then
                        bestB = nameB
                    end
                end
            end
            if bestB then
                if self.mockMode then
                    FRT.MockRaid:SwapMembers(nameA, bestB)
                    Compat.Print(string.format("[模拟换位] %s(%d队) <-> %s(%d队)", nameA, curA, bestB, targetA))
                    FRT:FireCallback("FRT_SORT_PROGRESS", self.doneSteps, self.totalMoves)
                    FRT:FireCallback("FRT_ROSTER_CHANGED")
                    self._stepTimer = C_Timer.NewTimer(0.18, function() self._stepTimer = nil; self:Step() end)
                    return
                end
                if nameToIndex[nameA] and nameToIndex[bestB] then
                    pcall(_G.SwapRaidSubgroup, nameToIndex[nameA], nameToIndex[bestB])
                    FRT:FireCallback("FRT_SORT_PROGRESS", self.doneSteps, self.totalMoves)
                    return
                end
            end
        end
    end

    -- Nothing left to move or swap
    self:Finish()
end
