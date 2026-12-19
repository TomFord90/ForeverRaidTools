local _, FRT = ...

local Comm = {}
FRT.Comm = Comm

local Compat = FRT.Compat

Comm.PREFIX = "FRT1"
local CHUNK_SIZE = 210
local incomingChunks = {}

local function CanSendAddonComm()
    if Compat.InCombat() then return false end
    if Compat.IsChatRestricted() then return false end
    return true
end

function Comm:Init()
    if _G.C_ChatInfo and type(_G.C_ChatInfo.RegisterAddonMessagePrefix) == "function" then
        pcall(_G.C_ChatInfo.RegisterAddonMessagePrefix, self.PREFIX)
    end
    FRT:RegisterEvent("CHAT_MSG_ADDON", function(_, prefix, text, channel, sender)
        if prefix ~= self.PREFIX then return end
        self:OnMessage(text, channel, sender)
    end)

    -- Optional passive listener for LibSpecialization if already loaded (e.g., via EllesmereUI)
    if _G.LibStub then
        local ok, ls = pcall(_G.LibStub.GetLibrary, _G.LibStub, "LibSpecialization", true)
        if ok and ls and type(ls.RegisterGroup) == "function" then
            self.libSpec = ls
            pcall(ls.RegisterGroup, self, function(specId, role, position, sender)
                FRT:FireCallback("FRT_LIBSPEC_RECEIVED", sender, specId, role, position)
            end)
        end
    end
end

function Comm:SendRaw(payload, channel, target)
    if not CanSendAddonComm() then return false end
    if type(payload) ~= "string" or payload == "" then return false end
    if not channel then
        if IsInRaid() then
            channel = "RAID"
        elseif IsInGroup() then
            channel = "PARTY"
        else
            return false
        end
    end
    local ok = pcall(_G.C_ChatInfo.SendAddonMessage, self.PREFIX, payload, channel, target)
    return ok and true or false
end

-- Broadcast compact talent summary:
-- S|<classToken>|<g1>:<p1>,<g2>:<p2>,<g3>:<p3>|<sp1>:<r1>,<sp2>:<r2>|<assignedRole>
function Comm:BroadcastPlayerSpec(specData)
    if not CanSendAddonComm() then return false end
    if not IsInGroup() or type(specData) ~= "table" then return false end

    local gpParts = {}
    if type(specData.groupPoints) == "table" then
        for gid, pts in pairs(specData.groupPoints) do
            if tonumber(gid) and tonumber(pts) and pts > 0 then
                gpParts[#gpParts + 1] = tostring(gid) .. ":" .. tostring(pts)
            end
        end
    end

    local spParts = {}
    if type(specData.spellRanks) == "table" then
        for sid, rank in pairs(specData.spellRanks) do
            if tonumber(sid) and tonumber(rank) and rank > 0 then
                spParts[#spParts + 1] = tostring(sid) .. ":" .. tostring(rank)
            end
        end
    end

    local msg = table.concat({
        "S",
        tostring(specData.class or ""),
        table.concat(gpParts, ","),
        table.concat(spParts, ","),
        tostring(specData.assignedRole or "NONE"),
    }, "|")

    if #msg > 250 then
        -- Trim non-essential extra spells if ever oversized
        msg = table.concat({
            "S",
            tostring(specData.class or ""),
            table.concat(gpParts, ","),
            "",
            tostring(specData.assignedRole or "NONE"),
        }, "|")
    end

    return self:SendRaw(msg)
end

function Comm:RequestGroupSpecs()
    if not IsInGroup() then return false end
    return self:SendRaw("REQ|SPEC")
end

-- Share serialized template string using chunked messages
function Comm:ShareTemplateString(encoded, tplName, channel, target)
    local Loc = FRT.Locale
    if not CanSendAddonComm() then
        return false, Loc and Loc:Pick("当前处于战斗或通信受限状态，请脱战后再分享。", "In combat or chat restricted. Share out of combat.") or "Restricted"
    end
    if type(encoded) ~= "string" or encoded == "" then
        return false, Loc and Loc:Pick("模板内容为空。", "Template data is empty.") or "Empty"
    end
    local msgId = tostring(math.floor(Compat.TimeNow() * 100) % 99999)
    local total = math.max(1, math.ceil(#encoded / CHUNK_SIZE))
    for i = 1, total do
        local startIdx = (i - 1) * CHUNK_SIZE + 1
        local chunk = encoded:sub(startIdx, startIdx + CHUNK_SIZE - 1)
        local packet = "T|" .. msgId .. "|" .. i .. "|" .. total .. "|" .. chunk
        local delay = (i - 1) * 0.12
        if delay == 0 then
            self:SendRaw(packet, channel, target)
        else
            C_Timer.After(delay, function()
                self:SendRaw(packet, channel, target)
            end)
        end
    end
    local nm = tostring(tplName or (Loc and Loc:Pick("未命名", "Untitled") or "Untitled"))
    local msg = Loc and Loc:Pick("已发送模板「" .. nm .. "」(" .. total .. "片)", "Sent template \"" .. nm .. "\" (" .. total .. " parts)") or ("Sent " .. nm)
    return true, msg
end

-- Share tactical note text using chunked messages
function Comm:ShareNote(text, channel, target)
    local Loc = FRT.Locale
    if not CanSendAddonComm() then
        return false, Loc and Loc:Pick("当前处于战斗或通信受限状态，请脱战后再同步。", "In combat or chat restricted. Sync out of combat.") or "Restricted"
    end
    text = tostring(text or "")
    local msgId = tostring(math.floor(Compat.TimeNow() * 100) % 99999)
    local total = math.max(1, math.ceil(math.max(1, #text) / CHUNK_SIZE))
    for i = 1, total do
        local startIdx = (i - 1) * CHUNK_SIZE + 1
        local chunk = text:sub(startIdx, startIdx + CHUNK_SIZE - 1)
        local packet = "N|" .. msgId .. "|" .. i .. "|" .. total .. "|" .. chunk
        local delay = (i - 1) * 0.12
        if delay == 0 then
            self:SendRaw(packet, channel, target)
        else
            C_Timer.After(delay, function()
                self:SendRaw(packet, channel, target)
            end)
        end
    end
    local msg = Loc and Loc:Pick("已向团队同步战术笔记 (" .. total .. "片)", "Synced tactical note to raid (" .. total .. " parts)") or "Synced note"
    return true, msg
end

function Comm:OnMessage(text, channel, sender)
    text = Compat.SafeValue(text)
    sender = Compat.NormalizeName(sender)
    if type(text) ~= "string" or not sender then return end

    local me = Compat.NormalizeName(UnitName("player"))
    if sender == me then return end

    if text == "REQ|SPEC" then
        if FRT.TalentScanner and FRT.TalentScanner.BroadcastSelf then
            FRT.TalentScanner:BroadcastSelf()
        end
        return
    end

    local msgType = text:sub(1, 2)
    if msgType == "S|" then
        local _, classToken, gpStr, spStr, assignedRole = strsplit("|", text)
        local groupPoints = {}
        if gpStr and gpStr ~= "" then
            for pair in gpStr:gmatch("[^,]+") do
                local gid, pts = pair:match("^(%d+):(%d+)$")
                if gid and pts then
                    groupPoints[tonumber(gid)] = tonumber(pts)
                end
            end
        end
        local spellRanks = {}
        if spStr and spStr ~= "" then
            for pair in spStr:gmatch("[^,]+") do
                local sid, r = pair:match("^(%d+):(%d+)$")
                if sid and r then
                    spellRanks[tonumber(sid)] = tonumber(r)
                end
            end
        end
        FRT:FireCallback("FRT_COMM_SPEC_RECEIVED", sender, {
            class = classToken,
            groupPoints = groupPoints,
            spellRanks = spellRanks,
            assignedRole = assignedRole,
        })
    elseif msgType == "T|" then
        local _, msgId, idxStr, totalStr, chunk = strsplit("|", text, 5)
        local idx = tonumber(idxStr)
        local total = tonumber(totalStr)
        if not msgId or not idx or not total or not chunk then return end
        local key = sender .. ":" .. msgId
        local entry = incomingChunks[key]
        if not entry then
            entry = { parts = {}, total = total, received = 0, ts = Compat.TimeNow() }
            incomingChunks[key] = entry
        end
        if not entry.parts[idx] then
            entry.parts[idx] = chunk
            entry.received = entry.received + 1
        end
        if entry.received >= entry.total then
            local full = table.concat(entry.parts, "")
            incomingChunks[key] = nil
            FRT:FireCallback("FRT_COMM_TEMPLATE_RECEIVED", sender, full)
        end
    elseif msgType == "N|" then
        local _, msgId, idxStr, totalStr, chunk = strsplit("|", text, 5)
        local idx = tonumber(idxStr)
        local total = tonumber(totalStr)
        if not msgId or not idx or not total or not chunk then return end
        local key = "NOTE:" .. sender .. ":" .. msgId
        local entry = incomingChunks[key]
        if not entry then
            entry = { parts = {}, total = total, received = 0, ts = Compat.TimeNow() }
            incomingChunks[key] = entry
        end
        if not entry.parts[idx] then
            entry.parts[idx] = chunk
            entry.received = entry.received + 1
        end
        if entry.received >= entry.total then
            local full = table.concat(entry.parts, "")
            incomingChunks[key] = nil
            FRT:FireCallback("FRT_COMM_NOTE_RECEIVED", sender, full)
        end
    end
end
