local _, FRT = ...

local Matcher = {}
FRT.Matcher = Matcher

local Compat = FRT.Compat

-- Check if a raid member matches a generic role bucket
local function MatchesRole(member, roleKey)
    if not member or not roleKey then return false end
    if roleKey == "TANK" then
        return member.role == "TANK"
    elseif roleKey == "HEALER" then
        return member.role == "HEALER"
    elseif roleKey == "MELEE" then
        return member.role == "DAMAGER" and member.position == "MELEE"
    elseif roleKey == "RANGED" then
        return member.role == "DAMAGER" and member.position == "RANGED"
    elseif roleKey == "DPS" then
        return member.role == "DAMAGER"
    end
    return false
end

-- Check if a raid member satisfies a slot definition
function Matcher.DoesMemberMatchSlot(member, slot)
    if not member or type(slot) ~= "table" or not slot.kind then return false end
    if slot.kind == "player" then
        local target = Compat.NormalizeName(slot.value)
        return target and (member.name == target or member.shortName == target)
    elseif slot.kind == "spec" then
        return member.specKey == slot.value
    elseif slot.kind == "class" then
        return member.class == slot.value
    elseif slot.kind == "role" then
        return MatchesRole(member, slot.value)
    end
    return false
end

-- 4-Pass Priority Matcher:
--   Pass 1: Exact player name slots
--   Pass 2: Exact spec slots (e.g., DRUID_BEAR / DRUID_REST / PALADIN_PROT)
--   Pass 3: Class wildcard slots (e.g., ROGUE / WARLOCK)
--   Pass 4: Generic role slots (TANK / HEALER / MELEE / RANGED / DPS)
-- Returns:
--   assignments[slotIdx] = { group, pos, slot, member, pass }
--   unassigned = { member, ... }
--   missingSlots = { { slotIdx, group, pos, slot }, ... }
function Matcher.MatchTemplate(template, members)
    local assignments = {}
    local used = {}
    local unassigned = {}
    local missingSlots = {}

    if not template or type(template.groups) ~= "table" then
        return assignments, unassigned, missingSlots
    end
    members = members or {}

    -- Flatten template slots
    local flatSlots = {}
    for g = 1, #template.groups do
        local grp = template.groups[g]
        local slots = grp.slots or {}
        for s = 1, 5 do
            local idx = (g - 1) * 5 + s
            flatSlots[#flatSlots + 1] = {
                slotIdx = idx,
                group = g,
                pos = s,
                slot = slots[s],
            }
        end
    end

    -- Score candidate so we prefer scanned talent data over role-fallback & online over offline
    local function CandidateScore(m)
        local score = 0
        if m.online then score = score + 100 end
        if m.source == "manual" then score = score + 50
        elseif m.source == "talent" then score = score + 40
        elseif m.source == "comm" then score = score + 38
        elseif m.source == "aura" then score = score + 20
        elseif m.source == "role" then score = score + 10
        end
        return score
    end

    local function FindBestCandidate(slot)
        local bestIdx, bestScore = nil, -1
        for i = 1, #members do
            local m = members[i]
            if not used[m.name] and Matcher.DoesMemberMatchSlot(m, slot) then
                local sc = CandidateScore(m)
                if sc > bestScore then
                    bestScore = sc
                    bestIdx = i
                end
            end
        end
        return bestIdx and members[bestIdx] or nil
    end

    local passOrder = { "player", "spec", "class", "role" }
    for passNum, kind in ipairs(passOrder) do
        for i = 1, #flatSlots do
            local item = flatSlots[i]
            if item.slot and item.slot.kind == kind and not assignments[item.slotIdx] then
                local m = FindBestCandidate(item.slot)
                if m then
                    used[m.name] = true
                    assignments[item.slotIdx] = {
                        group = item.group,
                        pos = item.pos,
                        slot = item.slot,
                        member = m,
                        pass = passNum,
                    }
                end
            end
        end
    end

    for i = 1, #flatSlots do
        local item = flatSlots[i]
        if item.slot and item.slot.kind and not assignments[item.slotIdx] then
            missingSlots[#missingSlots + 1] = item
        end
    end

    for i = 1, #members do
        local m = members[i]
        if not used[m.name] then
            unassigned[#unassigned + 1] = m
        end
    end

    return assignments, unassigned, missingSlots
end

-- Convert assignments into targetGroup map { [memberName] = subgroup },
-- lockedMap (explicitly matched template members), and desiredGroups (1-5 intra-group order).
function Matcher.BuildMovePlan(assignments, members)
    local currentGroup = {}
    for i = 1, #members do
        currentGroup[members[i].name] = members[i].subgroup
    end
    local targetMap = {}
    local lockedMap = {}
    local desiredGroups = { {}, {}, {}, {}, {}, {}, {}, {} }
    local movesNeeded = 0

    local ordered = {}
    for _, a in pairs(assignments) do
        if a and a.member and a.group and a.group >= 1 and a.group <= 8 then
            ordered[#ordered + 1] = a
        end
    end
    table.sort(ordered, function(x, y)
        if x.group ~= y.group then return x.group < y.group end
        return (x.pos or 99) < (y.pos or 99)
    end)

    for i = 1, #ordered do
        local a = ordered[i]
        local nm = a.member.name
        if not targetMap[nm] then
            targetMap[nm] = a.group
            lockedMap[nm] = a.group
            desiredGroups[a.group][#desiredGroups[a.group] + 1] = nm
            if currentGroup[nm] and currentGroup[nm] ~= a.group then
                movesNeeded = movesNeeded + 1
            end
        end
    end

    -- Pack any unmatched raid members into open slots so native 1-5 ordering has a complete plan
    for i = 1, #members do
        local nm = members[i].name
        if nm and not targetMap[nm] then
            for g = 1, 8 do
                if #desiredGroups[g] < 5 then
                    targetMap[nm] = g
                    desiredGroups[g][#desiredGroups[g] + 1] = nm
                    break
                end
            end
        end
    end

    return targetMap, movesNeeded, lockedMap, desiredGroups
end

-- Capture current raid into a template
-- mode = "spec" (default, reusable across any roster!) | "player" (fixed player names like MRT)
function Matcher.CaptureFromCurrentRaid(name, mode, size)
    mode = mode or "spec"
    local members = FRT.TalentScanner and FRT.TalentScanner:GetRaidMembers() or {}
    local maxGroup = 1
    local grouped = {}
    for g = 1, 8 do grouped[g] = {} end

    for i = 1, #members do
        local m = members[i]
        local g = math.max(1, math.min(8, m.subgroup or 1))
        if g > maxGroup then maxGroup = g end
        if #grouped[g] < 5 then
            grouped[g][#grouped[g] + 1] = m
        end
    end

    local targetGroups = maxGroup
    if size then
        targetGroups = math.max(targetGroups, math.ceil(size / 5))
    elseif targetGroups <= 2 then
        size = 10; targetGroups = 2
    elseif targetGroups <= 4 then
        size = 20; targetGroups = 4
    elseif targetGroups <= 5 then
        size = 25; targetGroups = 5
    else
        size = 40; targetGroups = 8
    end

    local groups = {}
    for g = 1, targetGroups do
        local slots = {}
        for s = 1, 5 do
            local m = grouped[g][s]
            if m then
                if mode == "player" then
                    slots[s] = { kind = "player", value = m.name }
                else
                    if m.specKey then
                        slots[s] = { kind = "spec", value = m.specKey }
                    elseif m.class then
                        slots[s] = { kind = "class", value = m.class }
                    end
                end
            else
                slots[s] = nil
            end
        end
        groups[g] = { title = g .. "队", slots = slots }
    end

    return {
        id = FRT.DB and FRT.DB:GenerateTemplateId() or ("usr_" .. tostring(Compat.EpochNow())),
        name = name or (size .. "人" .. (mode == "spec" and "专精模板" or "固定名单")),
        size = size,
        tag = size .. "人 · " .. (mode == "spec" and "专精" or "名单"),
        desc = (mode == "spec") and "从当前团队自动抽象为职业/专精占位，换人也可直接分队。" or "从当前团队捕获的固定名单。",
        isBuiltin = false,
        groups = groups,
        createdAt = Compat.EpochNow(),
        updatedAt = Compat.EpochNow(),
    }
end
