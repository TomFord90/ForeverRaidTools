local _, FRT = ...

local InviteTool = {}
FRT.InviteTool = InviteTool

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

local function AsciiLower(s)
    return tostring(s or ""):gsub("[A-Z]", string.lower)
end

local function SplitList(str)
    local out = {}
    str = tostring(str or "")
    -- Normalize full-width / CJK separators before splitting with pure-ASCII character class (Lua 5.1 is byte-based!)
    str = str:gsub("，", ","):gsub("；", ";"):gsub("、", ","):gsub("\227\128\128", " ")
    for token in str:gmatch("[^,;%s]+") do
        local t = token:match("^%s*(.-)%s*$")
        if t and t ~= "" then out[#out + 1] = AsciiLower(t) end
    end
    return out
end

local function TrimWhisperText(text)
    local s = tostring(text or "")
    s = s:gsub("\227\128\128", " ")
    s = s:match("^%s*(.-)%s*$") or ""
    -- Strip common trailing punctuation (ASCII + full-width Chinese)
    local changed = true
    while changed and s ~= "" do
        changed = false
        for _, suf in ipairs({ "!", "?", ".", "！", "？", "。", "，", "," }) do
            if #s >= #suf and s:sub(-#suf) == suf then
                s = s:sub(1, -#suf - 1)
                changed = true
            end
        end
        s = s:match("^%s*(.-)%s*$") or ""
    end
    return AsciiLower(s)
end

local function GetGuildMemberCount()
    if type(_G.GetNumGuildMembers) ~= "function" then return 0 end
    local ok, total = pcall(_G.GetNumGuildMembers)
    if not ok then return 0 end
    return tonumber(total) or 0
end

local function GetGuildRosterEntries()
    local entries = {}
    if not IsInGuild() then return entries end

    local numMembers = GetGuildMemberCount()
    if numMembers > 0 and type(_G.GetGuildRosterInfo) == "function" then
        for i = 1, numMembers do
            local name, rankName, rankIndex, _, _, _, _, _, online, _, classToken = GetGuildRosterInfo(i)
            name = Compat.SafeValue(name)
            rankName = Compat.SafeValue(rankName)
            rankIndex = tonumber(rankIndex)
            classToken = Compat.SafeValue(classToken)
            if type(name) == "string" and name ~= "" then
                entries[#entries + 1] = {
                    name = name,
                    rankName = (type(rankName) == "string") and rankName or "",
                    rankIndex = rankIndex,
                    online = (online == true or online == 1),
                    classToken = (type(classToken) == "string") and classToken or nil,
                }
            end
        end
    end

    if #entries == 0 and _G.C_Club and type(_G.C_Club.GetGuildClubId) == "function"
        and type(_G.C_Club.GetClubMembers) == "function" and type(_G.C_Club.GetMemberInfo) == "function" then
        local okId, clubId = pcall(_G.C_Club.GetGuildClubId)
        if okId and clubId then
            local okM, memberIds = pcall(_G.C_Club.GetClubMembers, clubId)
            if okM and type(memberIds) == "table" then
                for i = 1, #memberIds do
                    local okInfo, info = pcall(_G.C_Club.GetMemberInfo, clubId, memberIds[i])
                    if okInfo and type(info) == "table" then
                        local name = Compat.SafeValue(info.name)
                        if type(name) == "string" and name ~= "" then
                            local p = tonumber(info.presence) or 0
                            local isOnline = (p == 1 or p == 4 or p == 5)
                            local rOrder = tonumber(info.guildRankOrder)
                            local classToken = nil
                            if info.classID and _G.C_CreatureInfo and type(_G.C_CreatureInfo.GetClassInfo) == "function" then
                                local okC, cInfo = pcall(_G.C_CreatureInfo.GetClassInfo, info.classID)
                                if okC and type(cInfo) == "table" then
                                    classToken = Compat.SafeValue(cInfo.classFile)
                                end
                            end
                            entries[#entries + 1] = {
                                name = name,
                                rankName = Compat.SafeValue(info.guildRank) or "",
                                rankIndex = rOrder and (rOrder - 1) or nil,
                                online = isOnline,
                                classToken = (type(classToken) == "string") and classToken or nil,
                            }
                        end
                    end
                end
            end
        end
    end

    return entries
end

local function BuildCurrentGroupSet()
    local set = {}
    if not IsInGroup() then return set end
    local num = GetNumGroupMembers() or 0
    if IsInRaid() then
        for i = 1, num do
            local n = Compat.SafeValue(UnitName("raid" .. i))
            if n and n ~= "" then set[AsciiLower(Compat.ShortName(n))] = true end
        end
    else
        for i = 1, math.max(0, num - 1) do
            local n = Compat.SafeValue(UnitName("party" .. i))
            if n and n ~= "" then set[AsciiLower(Compat.ShortName(n))] = true end
        end
    end
    return set
end

local function NameMatchesLow(candidate, targetShortLow, targetNormLow, targetFirstLow)
    if type(candidate) ~= "string" or candidate == "" then return false end
    local cShortLow = AsciiLower(Compat.ShortName(candidate))
    local cNormLow = AsciiLower(Compat.NormalizeName(candidate) or candidate)
    if cShortLow == targetShortLow or cNormLow == targetNormLow then return true end
    local cFirst = cShortLow:match("^(%S+)%s+")
    if cFirst and targetFirstLow and cFirst == targetFirstLow then return true end
    return false
end

local function IsInGuildOrFriends(name)
    local short = Compat.ShortName(name)
    local shortLow = AsciiLower(short)
    local normLow = AsciiLower(Compat.NormalizeName(name) or short)
    local firstLow = shortLow:match("^(%S+)%s+")

    if type(_G.UnitIsInMyGuild) == "function" then
        local ok1, inG1 = pcall(_G.UnitIsInMyGuild, name)
        if ok1 and inG1 then return true end
        local ok2, inG2 = pcall(_G.UnitIsInMyGuild, short)
        if ok2 and inG2 then return true end
    end
    if _G.C_GuildInfo and type(_G.C_GuildInfo.MemberExistsByName) == "function" then
        local ok1, ex1 = pcall(_G.C_GuildInfo.MemberExistsByName, name)
        if ok1 and ex1 then return true end
        local ok2, ex2 = pcall(_G.C_GuildInfo.MemberExistsByName, short)
        if ok2 and ex2 then return true end
    end
    local entries = GetGuildRosterEntries()
    for i = 1, #entries do
        if NameMatchesLow(entries[i].name, shortLow, normLow, firstLow) then
            return true
        end
    end
    if _G.C_FriendList and _G.C_FriendList.IsFriend then
        local ok1, isF1 = pcall(_G.C_FriendList.IsFriend, name)
        if ok1 and isF1 then return true end
        local ok2, isF2 = pcall(_G.C_FriendList.IsFriend, short)
        if ok2 and isF2 then return true end
    end
    if _G.C_BattleNet and type(_G.C_BattleNet.GetFriendAccountInfo) == "function" and type(_G.BNGetNumFriends) == "function" then
        local okBN, bnCount = pcall(_G.BNGetNumFriends)
        bnCount = (okBN and tonumber(bnCount)) or 0
        for i = 1, bnCount do
            local okA, info = pcall(_G.C_BattleNet.GetFriendAccountInfo, i)
            local charName = okA and info and info.gameAccountInfo and Compat.SafeValue(info.gameAccountInfo.characterName)
            if charName and NameMatchesLow(charName, shortLow, normLow, firstLow) then
                return true
            end
        end
    end
    return false
end

local function IsInFiveManInstance()
    if type(_G.GetInstanceInfo) ~= "function" then return false end
    local ok, _, instType = pcall(_G.GetInstanceInfo)
    if not ok then return false end
    return Compat.SafeValue(instType) == "party"
end

local function CanAutoConvertToRaid(cfg, ignoreToggle)
    if not ignoreToggle and (not cfg or cfg.autoConvertRaid == false) then return false end
    if Compat.InCombat() then return false end
    if not IsInGroup() or IsInRaid() or not UnitIsGroupLeader("player") then return false end
    if IsInFiveManInstance() then return false end
    return (_G.C_PartyInfo and type(_G.C_PartyInfo.ConvertToRaid) == "function") and true or false
end

local function SafeInvite(name)
    if Compat.InCombat() or not name or name == "" then return false end
    local target = Compat.NormalizeName(name) or name
    InviteTool._inInternalInvite = true
    local ok, err = false, "InviteUnit API unavailable"
    if _G.C_PartyInfo and type(_G.C_PartyInfo.InviteUnit) == "function" then
        ok, err = pcall(_G.C_PartyInfo.InviteUnit, target)
    elseif type(_G.InviteUnit) == "function" then
        ok, err = pcall(_G.InviteUnit, target)
    end
    InviteTool._inInternalInvite = false
    if not ok and err ~= "InviteUnit API unavailable" then
        Compat.Print("|cffff6b6b邀请失败(" .. tostring(target) .. "): " .. tostring(err) .. "|r")
    end
    return ok, err
end

function InviteTool:QueueConvertAndInvite(target, isBN, label)
    if not target then return false end
    self._pendingConvertInvites = self._pendingConvertInvites or {}
    local list = self._pendingConvertInvites
    local key = isBN and ("bn:" .. tostring(target)) or ("nm:" .. AsciiLower(Compat.ShortName(tostring(target))))
    local now = Compat.TimeNow()
    local exists = false
    for i = 1, #list do
        if list[i].key == key then
            list[i].ts = now
            exists = true
            break
        end
    end
    if not exists then
        list[#list + 1] = {
            key = key,
            target = target,
            isBN = (isBN == true),
            label = label or tostring(target),
            ts = now,
        }
    end
    self._convertForMassInvite = true
    self._convertMassTs = now
    if _G.C_PartyInfo and type(_G.C_PartyInfo.ConvertToRaid) == "function" then
        pcall(_G.C_PartyInfo.ConvertToRaid)
    end
    return true
end

function InviteTool:FlushPendingConvertInvites()
    if not IsInRaid() or Compat.InCombat() then return end
    local list = self._pendingConvertInvites
    if not list or #list == 0 then return end
    self._pendingConvertInvites = {}
    local now = Compat.TimeNow()
    local inGroupSet = BuildCurrentGroupSet()
    for i = 1, #list do
        local e = list[i]
        if e and (now - (e.ts or 0)) <= 12 then
            if e.isBN then
                if type(_G.BNInviteFriend) == "function" then
                    self._inInternalInvite = true
                    pcall(_G.BNInviteFriend, e.target)
                    self._inInternalInvite = false
                end
            else
                local low = AsciiLower(Compat.ShortName(tostring(e.target)))
                if not inGroupSet[low] then
                    SafeInvite(e.target)
                end
            end
        end
    end
end

function InviteTool:InstallInviteHooks()
    if self._inviteHooksInstalled then return end
    self._inviteHooksInstalled = true
    self._recentManualInvites = self._recentManualInvites or {}

    local function OnOutgoingInvite(target, isBN)
        if self._inInternalInvite or Compat.InCombat() then return end
        if not IsInGroup() or IsInRaid() or not UnitIsGroupLeader("player") then return end
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
        if not CanAutoConvertToRaid(cfg, false) then return end
        if not target then return end

        local now = Compat.TimeNow()
        local inGroupSet = BuildCurrentGroupSet()
        local key = isBN and ("bn:" .. tostring(target)) or ("nm:" .. AsciiLower(Compat.ShortName(tostring(target))))
        if not isBN and inGroupSet[AsciiLower(Compat.ShortName(tostring(target)))] then return end

        -- Prune expired or already-joined outgoing invites
        local rec = self._recentManualInvites
        local pendingCount = 0
        for k, ts in pairs(rec) do
            local nm = k:sub(1, 3) == "nm:" and k:sub(4) or nil
            if (now - ts) > 20 or (nm and inGroupSet[nm]) then
                rec[k] = nil
            else
                pendingCount = pendingCount + 1
            end
        end

        local cur = GetNumGroupMembers() or 0
        if cur >= 5 then
            self:QueueConvertAndInvite(target, isBN, isBN and nil or tostring(target))
            return
        end

        if not rec[key] then
            rec[key] = now
            pendingCount = pendingCount + 1
        end
        if cur + pendingCount > 5 then
            self._convertForMassInvite = true
            self._convertMassTs = now
            self._pendingConvertInvites = self._pendingConvertInvites or {}
            local found = false
            for i = 1, #self._pendingConvertInvites do
                if self._pendingConvertInvites[i].key == key then found = true; break end
            end
            if not found then
                self._pendingConvertInvites[#self._pendingConvertInvites + 1] = {
                    key = key,
                    target = target,
                    isBN = (isBN == true),
                    label = tostring(target),
                    ts = now,
                }
            end
        end
    end

    if _G.C_PartyInfo and type(_G.C_PartyInfo.InviteUnit) == "function" then
        hooksecurefunc(_G.C_PartyInfo, "InviteUnit", function(name)
            OnOutgoingInvite(name, false)
        end)
    end
    if type(_G.InviteUnit) == "function" then
        hooksecurefunc("InviteUnit", function(name)
            OnOutgoingInvite(name, false)
        end)
    end
    if type(_G.BNInviteFriend) == "function" then
        hooksecurefunc("BNInviteFriend", function(gameAccountID)
            OnOutgoingInvite(gameAccountID, true)
        end)
    end
end

function InviteTool:GetGuildRanks()
    local ranks = {}
    if not IsInGuild() then return ranks end

    if type(_G.GuildControlGetNumRanks) == "function" and type(_G.GuildControlGetRankName) == "function" then
        local okN, numRanks = pcall(_G.GuildControlGetNumRanks)
        numRanks = (okN and tonumber(numRanks)) or 0
        for i = 1, numRanks do
            local okR, rName = pcall(_G.GuildControlGetRankName, i)
            rName = okR and Compat.SafeValue(rName)
            if type(rName) == "string" and rName ~= "" then
                ranks[#ranks + 1] = { index = i - 1, name = rName }
            end
        end
    end

    if #ranks == 0 then
        local seen = {}
        local entries = GetGuildRosterEntries()
        for i = 1, #entries do
            local e = entries[i]
            if e.rankIndex ~= nil and e.rankName ~= "" and not seen[e.rankIndex] then
                seen[e.rankIndex] = true
                ranks[#ranks + 1] = { index = e.rankIndex, name = e.rankName }
            end
        end
        table.sort(ranks, function(a, b) return a.index < b.index end)
    end

    return ranks
end

function InviteTool:FormatSelectedRanks(rankMap)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    if not IsInGuild() then
        return isZH and "未加入公会" or "Not in Guild"
    end
    local ranks = self:GetGuildRanks()
    if #ranks == 0 then
        return isZH and "公会加载中..." or "Loading ranks..."
    end
    local picked = {}
    if type(rankMap) == "table" then
        for i = 1, #ranks do
            if rankMap[ranks[i].index] then
                picked[#picked + 1] = ranks[i].name
            end
        end
    end
    if #picked == 0 then
        return isZH and "勾选会阶..." or "Select ranks..."
    elseif #picked <= 2 then
        return table.concat(picked, ", ")
    end
    return picked[1] .. ", " .. picked[2] .. " +" .. (#picked - 2)
end

local function PromoteMember(name)
    if not name or name == "" then return false end
    if _G.C_PartyInfo and type(_G.C_PartyInfo.PromoteToAssistant) == "function" then
        pcall(_G.C_PartyInfo.PromoteToAssistant, name)
        return true
    elseif type(_G.PromoteToAssistant) == "function" then
        pcall(_G.PromoteToAssistant, name)
        return true
    end
    return false
end

local function BuildGuildRankMap()
    if InviteTool._guildRankMap then
        return InviteTool._guildRankMap
    end
    local map = {}
    if not IsInGuild() then return map end
    local entries = GetGuildRosterEntries()
    for i = 1, #entries do
        local e = entries[i]
        if e.name and e.rankIndex ~= nil then
            map[AsciiLower(Compat.ShortName(e.name))] = e.rankIndex
        end
    end
    InviteTool._guildRankMap = map
    return map
end

function InviteTool:ScheduleAutoPromote(delay)
    if self._autoPromoteTimer then
        self._autoPromoteTimer:Cancel()
    end
    self._autoPromoteTimer = C_Timer.NewTimer(delay or 0.4, function()
        self._autoPromoteTimer = nil
        if IsInRaid() and UnitIsGroupLeader("player") and not Compat.InCombat() then
            if FRT.GroupSorter and FRT.GroupSorter:IsSorting() then return end
            self:RunAutoPromote()
        end
    end)
end

function InviteTool:RunAutoPromote()
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
    if not cfg or Compat.InCombat() then return end
    if FRT.GroupSorter and FRT.GroupSorter:IsSorting() then return end
    if not IsInRaid() or not UnitIsGroupLeader("player") then return end
    if not cfg.autoPromoteAssist and not cfg.autoPromoteByGuildRank then return end

    local wl = cfg.autoPromoteAssist and SplitList(cfg.assistWhitelist) or {}
    local rankMap = cfg.autoPromoteByGuildRank and BuildGuildRankMap() or nil
    local assistRanks = cfg.assistRanks

    for i = 1, (GetNumGroupMembers() or 0) do
        local name, rank = GetRaidRosterInfo(i)
        name = Compat.SafeValue(name)
        if name and (rank or 0) == 0 then
            local low = AsciiLower(Compat.ShortName(name))
            local shouldPromote = false
            if #wl > 0 then
                for _, w in ipairs(wl) do
                    if low == w then
                        shouldPromote = true
                        break
                    end
                end
            end
            if not shouldPromote and rankMap and assistRanks and rankMap[low] ~= nil and assistRanks[rankMap[low]] then
                shouldPromote = true
            end
            if shouldPromote then
                PromoteMember(name)
            end
        end
    end
end

function InviteTool:RefreshRankDropdown(requestRoster)
    if requestRoster and IsInGuild() and _G.C_GuildInfo and type(_G.C_GuildInfo.GuildRoster) == "function" then
        pcall(_G.C_GuildInfo.GuildRoster)
    end
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
    if not cfg then return end
    cfg.inviteRanks = cfg.inviteRanks or {}
    cfg.assistRanks = cfg.assistRanks or {}
    if self.rankDrop then
        self.rankDrop:SetText(self:FormatSelectedRanks(cfg.inviteRanks))
    end
    if self.assistRankDrop then
        self.assistRankDrop:SetText(self:FormatSelectedRanks(cfg.assistRanks))
    end
end

function InviteTool:HandleWhisperInvite(text, rawSender, isRetried)
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
    if not cfg or not cfg.whisperEnabled or Compat.InCombat() then return end
    text = Compat.SafeValue(text)
    rawSender = Compat.NormalizeName(rawSender)
    if not text or not rawSender then return end

    local low = TrimWhisperText(text)
    local kws = SplitList(cfg.keywords)
    local matched = false
    for i = 1, #kws do
        if low == kws[i] then
            matched = true
            break
        end
    end

    if not matched then return end

    local inGroupSet = BuildCurrentGroupSet()
    if inGroupSet[AsciiLower(Compat.ShortName(rawSender))] then
        return
    end

    if cfg.guildOnly and not IsInGuildOrFriends(rawSender) then
        if IsInGuild() and GetGuildMemberCount() == 0 and not isRetried then
            if _G.C_GuildInfo and type(_G.C_GuildInfo.GuildRoster) == "function" then
                pcall(_G.C_GuildInfo.GuildRoster)
            end
            local tSaved, sSaved = text, rawSender
            C_Timer.After(1.5, function()
                self:HandleWhisperInvite(tSaved, sSaved, true)
            end)
            return
        end
        return
    end

    if not IsInRaid() and (GetNumGroupMembers() or 0) >= 5 then
        if CanAutoConvertToRaid(cfg, false) then
            self:QueueConvertAndInvite(rawSender, false, rawSender)
            Compat.Print("队伍已满5人，正在转团并邀请: " .. rawSender)
        end
        return
    end

    SafeInvite(rawSender)
    Compat.Print("已自动邀请密语成员: " .. rawSender)
end

function InviteTool:Init()
    self._pendingConvertInvites = self._pendingConvertInvites or {}
    self._recentManualInvites = self._recentManualInvites or {}
    self:InstallInviteHooks()

    FRT.MainFrame:RegisterPage({
        key = "invite",
        title = FRT.L.PAGE_INVITE,
        section = "prep",
        build = function(parent) self:BuildUI(parent) end,
        onShow = function() self:RefreshRankDropdown(true) end,
    })

    FRT:RegisterEvent("GUILD_ROSTER_UPDATE", function()
        self._guildRankMap = nil
        if FRT.MainFrame and FRT.MainFrame.frame and FRT.MainFrame.frame:IsShown() and FRT.MainFrame.activeKey == "invite" then
            self:RefreshRankDropdown(false)
        end
        if self._pendingRankInvite then
            local p = self._pendingRankInvite
            self._pendingRankInvite = nil
            if (Compat.TimeNow() - (p.ts or 0)) <= 10 and #GetGuildRosterEntries() > 0 then
                self:InviteByGuildRank(p.ranks)
            end
        end
        if IsInRaid() and UnitIsGroupLeader("player") then
            local now = Compat.TimeNow()
            if not self._lastGuildPromoteAt or (now - self._lastGuildPromoteAt >= 2.0) then
                self._lastGuildPromoteAt = now
                self:RunAutoPromote()
            end
        end
    end)

    FRT:RegisterEvent("CHAT_MSG_WHISPER", function(_, text, sender)
        self:HandleWhisperInvite(text, sender, false)
    end)

    FRT:RegisterEvent("CHAT_MSG_BN_WHISPER", function(_, text, ...)
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
        if not cfg or not cfg.whisperEnabled or Compat.InCombat() then return end
        text = Compat.SafeValue(text)
        local bnSenderID = select(12, ...)
        if not text or not bnSenderID then return end

        local low = TrimWhisperText(text)
        local kws = SplitList(cfg.keywords)
        local matched = false
        for i = 1, #kws do
            if low == kws[i] then
                matched = true
                break
            end
        end
        if not matched then return end

        if not (_G.C_BattleNet and type(_G.C_BattleNet.GetFriendAccountInfo) == "function" and type(_G.BNGetNumFriends) == "function") then
            return
        end
        local okBN, bnCount = pcall(_G.BNGetNumFriends)
        bnCount = (okBN and tonumber(bnCount)) or 0
        for i = 1, bnCount do
            local okA, acc = pcall(_G.C_BattleNet.GetFriendAccountInfo, i)
            if okA and acc and acc.bnetAccountID == bnSenderID then
                local numGA = (type(_G.C_BattleNet.GetFriendNumGameAccounts) == "function") and _G.C_BattleNet.GetFriendNumGameAccounts(i) or 0
                for j = 1, numGA do
                    local okG, gInfo = pcall(_G.C_BattleNet.GetFriendGameAccountInfo, i, j)
                    if okG and gInfo and gInfo.isOnline and gInfo.clientProgram == _G.BNET_CLIENT_WOW then
                        local charName = Compat.SafeValue(gInfo.characterName)
                        if not cfg.guildOnly or (charName and IsInGuildOrFriends(charName)) then
                            if not IsInRaid() and (GetNumGroupMembers() or 0) >= 5 then
                                if CanAutoConvertToRaid(cfg, false) and gInfo.gameAccountID then
                                    self:QueueConvertAndInvite(gInfo.gameAccountID, true, charName or acc.accountName)
                                    Compat.Print("队伍已满5人，正在转团并邀请战网好友: " .. tostring(charName or acc.accountName))
                                end
                            elseif type(_G.BNInviteFriend) == "function" and gInfo.gameAccountID then
                                self._inInternalInvite = true
                                pcall(_G.BNInviteFriend, gInfo.gameAccountID)
                                self._inInternalInvite = false
                                Compat.Print("已自动邀请战网好友: " .. tostring(charName or acc.accountName))
                            end
                        end
                    end
                end
                break
            end
        end
    end)

    FRT:RegisterEvent("GROUP_ROSTER_UPDATE", function()
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
        if not IsInGroup() then
            self._pendingConvertInvites = {}
            self._pendingMassQueue = nil
            self._convertForMassInvite = nil
            self._convertMassTs = 0
            if self._recentManualInvites then wipe(self._recentManualInvites) end
            return
        end
        if not cfg or Compat.InCombat() then return end

        if self._convertForMassInvite and (Compat.TimeNow() - (self._convertMassTs or 0)) > 30 then
            self._convertForMassInvite = nil
            self._convertMassTs = 0
            self._pendingMassQueue = nil
        end

        if self._convertForMassInvite and not IsInRaid() and (GetNumGroupMembers() or 0) >= 5 and CanAutoConvertToRaid(cfg, true) then
            pcall(_G.C_PartyInfo.ConvertToRaid)
        end

        if IsInRaid() then
            self._convertForMassInvite = nil
            self._convertMassTs = 0
            if self._recentManualInvites then wipe(self._recentManualInvites) end
            self:FlushPendingConvertInvites()
            if self._pendingMassQueue then
                local rem = self._pendingMassQueue
                self._pendingMassQueue = nil
                local inGroupSet = BuildCurrentGroupSet()
                for i = 1, #rem do
                    local nm = rem[i]
                    if not inGroupSet[AsciiLower(Compat.ShortName(nm))] then
                        SafeInvite(nm)
                    end
                end
            end
        end
        if cfg.autoPromoteAssist or cfg.autoPromoteByGuildRank then
            self:ScheduleAutoPromote(0.4)
        end
    end)
end

function InviteTool:InviteByGuildRank(rankMap)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    if Compat.InCombat() then
        Compat.Print(isZH and "战斗中无法批量邀请。" or "Cannot batch invite in combat.")
        return
    end
    if not IsInGuild() then
        Compat.Print(isZH and "当前不在公会中。" or "You are not in a guild.")
        return
    end
    if type(rankMap) ~= "table" then
        rankMap = FRT.DB and FRT.DB.global and FRT.DB.global.invite and FRT.DB.global.invite.inviteRanks or {}
    end
    local hasAny = false
    for _, v in pairs(rankMap) do
        if v then hasAny = true; break end
    end
    if not hasAny then
        Compat.Print(isZH and "请先勾选至少一个会阶。" or "Please check at least one guild rank.")
        return
    end

    local entries = GetGuildRosterEntries()
    if #entries == 0 then
        self._pendingRankInvite = { ranks = rankMap, ts = Compat.TimeNow() }
        if _G.C_GuildInfo and type(_G.C_GuildInfo.GuildRoster) == "function" then
            pcall(_G.C_GuildInfo.GuildRoster)
        end
        Compat.Print(isZH and "正在向服务器请求公会名单，加载完成后将自动执行邀请..." or "Requesting guild roster, will invite automatically when ready...")
        return
    end

    local selectedRankNames = {}
    for _, r in ipairs(self:GetGuildRanks()) do
        if rankMap[r.index] or rankMap[tostring(r.index)] then
            selectedRankNames[r.name] = true
        end
    end
    local inGroupSet = BuildCurrentGroupSet()
    local me = AsciiLower(Compat.ShortName(UnitName("player")))
    local queue = {}
    for i = 1, #entries do
        local e = entries[i]
        local rankMatch = (e.rankIndex ~= nil and (rankMap[e.rankIndex] or rankMap[tostring(e.rankIndex)]))
            or (e.rankName ~= "" and selectedRankNames[e.rankName])
        if e.online and e.name and rankMatch then
            local shortLow = AsciiLower(Compat.ShortName(e.name))
            if shortLow ~= me and not inGroupSet[shortLow] then
                queue[#queue + 1] = e.name
            end
        end
    end
    if #queue == 0 then
        Compat.Print(isZH and "没有符合已勾选会阶且不在队伍中的在线公会成员。" or "No eligible online guild members match checked ranks.")
        return
    end

    local cur = IsInGroup() and (GetNumGroupMembers() or 1) or 1
    if cur == 0 then cur = 1 end
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
    local firstLimit = #queue
    if not IsInRaid() and cur + #queue > 5 then
        if cur >= 5 then
            if CanAutoConvertToRaid(cfg, true) then
                self._pendingMassQueue = {}
                for i = 1, #queue do
                    self._pendingMassQueue[i] = queue[i]
                end
                self._convertForMassInvite = true
                self._convertMassTs = Compat.TimeNow()
                pcall(_G.C_PartyInfo.ConvertToRaid)
                Compat.Print(isZH and ("队伍已满5人，正在转团并批量邀请 " .. #queue .. " 名成员...") or ("Converting to raid to invite " .. #queue .. " member(s)..."))
                return
            end
        else
            firstLimit = math.max(1, 5 - cur)
            self._pendingMassQueue = {}
            for i = firstLimit + 1, #queue do
                self._pendingMassQueue[#self._pendingMassQueue + 1] = queue[i]
            end
            self._convertForMassInvite = true
            self._convertMassTs = Compat.TimeNow()
        end
    end

    local okCount = 0
    local sample = {}
    for i = 1, firstLimit do
        local nm = queue[i]
        if SafeInvite(nm) then
            okCount = okCount + 1
            if #sample < 5 then sample[#sample + 1] = Compat.ShortName(nm) end
        end
    end
    local preview = (#sample > 0) and (" (" .. table.concat(sample, ", ") .. (#queue > 5 and ", ..." or "") .. ")") or ""
    local tail = (firstLimit < #queue) and (isZH and "，剩余成员将在转团后自动补邀" or ", remaining will be invited after raid convert") or ""
    Compat.Print(isZH and ("已同步发送 " .. okCount .. "/" .. firstLimit .. " 个会阶邀请" .. preview .. tail) or ("Sent " .. okCount .. "/" .. firstLimit .. " guild rank invite(s)" .. preview .. tail))
end

function InviteTool:InviteForTemplateGaps()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    if Compat.InCombat() then
        Compat.Print(isZH and "战斗中无法邀请。" or "Cannot invite in combat.")
        return
    end
    if not IsInGuild() then
        Compat.Print(isZH and "当前不在公会中。" or "You are not in a guild.")
        return
    end
    local missing = FRT.RosterUI and FRT.RosterUI.missingSlots or {}
    if #missing == 0 then
        Compat.Print(isZH and "当前阵容模板无空缺槽位。" or "No missing slots in active template.")
        return
    end

    local entries = GetGuildRosterEntries()
    if #entries == 0 then
        if _G.C_GuildInfo and type(_G.C_GuildInfo.GuildRoster) == "function" then
            pcall(_G.C_GuildInfo.GuildRoster)
        end
        Compat.Print(isZH and "正在向服务器请求公会名单，请 1 秒后再试。" or "Requesting guild roster, please click again in 1 second.")
        return
    end

    local needClasses = {}
    for _, item in ipairs(missing) do
        local slot = item.slot
        if slot and slot.kind == "class" and slot.value then
            needClasses[slot.value] = (needClasses[slot.value] or 0) + 1
        elseif slot and slot.kind == "spec" and slot.value then
            local info = FRT.SpecRules.GetSpecInfo(slot.value)
            if info and info.class then
                needClasses[info.class] = (needClasses[info.class] or 0) + 1
            end
        end
    end

    local inGroupSet = BuildCurrentGroupSet()
    local me = AsciiLower(Compat.ShortName(UnitName("player")))
    local queue = {}
    for i = 1, #entries do
        local e = entries[i]
        if e.online and e.name and e.classToken and (needClasses[e.classToken] or 0) > 0 then
            local shortLow = AsciiLower(Compat.ShortName(e.name))
            if shortLow ~= me and not inGroupSet[shortLow] then
                needClasses[e.classToken] = needClasses[e.classToken] - 1
                queue[#queue + 1] = e.name
            end
        end
    end

    if #queue == 0 then
        Compat.Print(isZH and "未在公会在线列表中找到匹配模板缺口的成员。" or "No online guild members match current template gaps.")
        return
    end

    local cur = IsInGroup() and (GetNumGroupMembers() or 1) or 1
    if cur == 0 then cur = 1 end
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
    local firstLimit = #queue
    if not IsInRaid() and cur + #queue > 5 then
        if cur >= 5 then
            if CanAutoConvertToRaid(cfg, true) then
                self._pendingMassQueue = {}
                for i = 1, #queue do
                    self._pendingMassQueue[i] = queue[i]
                end
                self._convertForMassInvite = true
                self._convertMassTs = Compat.TimeNow()
                pcall(_G.C_PartyInfo.ConvertToRaid)
                Compat.Print(isZH and ("队伍已满5人，正在转团并按模板缺口邀请 " .. #queue .. " 名成员...") or ("Converting to raid to invite " .. #queue .. " member(s) for gaps..."))
                return
            end
        else
            firstLimit = math.max(1, 5 - cur)
            self._pendingMassQueue = {}
            for i = firstLimit + 1, #queue do
                self._pendingMassQueue[#self._pendingMassQueue + 1] = queue[i]
            end
            self._convertForMassInvite = true
            self._convertMassTs = Compat.TimeNow()
        end
    end

    local okCount = 0
    local sample = {}
    for i = 1, firstLimit do
        local nm = queue[i]
        if SafeInvite(nm) then
            okCount = okCount + 1
            if #sample < 5 then sample[#sample + 1] = Compat.ShortName(nm) end
        end
    end
    local preview = (#sample > 0) and (" (" .. table.concat(sample, ", ") .. (#queue > 5 and ", ..." or "") .. ")") or ""
    local tail = (firstLimit < #queue) and (isZH and "，剩余成员将在转团后自动补邀" or ", remaining will be invited after raid convert") or ""
    Compat.Print(isZH and ("已按当前模板缺口发送 " .. okCount .. "/" .. firstLimit .. " 个邀请" .. preview .. tail) or ("Sent " .. okCount .. "/" .. firstLimit .. " template-gap invite(s)" .. preview .. tail))
end

function InviteTool:BuildUI(parent)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local cfg = FRT.DB.global.invite
    local y = 12

    local function AddRow(title, subtitle, ctrl, idx)
        local r = W.CreateSettingRow(parent, title, subtitle, ctrl, idx, 48)
        r:SetPoint("TOPLEFT", 16, -y)
        r:SetPoint("TOPRIGHT", -16, -y)
        y = y + 50
    end

    AddRow(isZH and "密语关键词自动邀请" or "Whisper Auto-Invite", isZH and "队友密语关键词后自动发送组队邀请" or "Automatically invite players who whisper a keyword", W.CreateToggle(parent, cfg.whisperEnabled == true, function(v)
        cfg.whisperEnabled = v
    end), 1)
    AddRow(isZH and "仅限公会/好友" or "Guild / Friends Only", isZH and "防止陌生人通过密语混入团队" or "Restrict whisper auto-invites to guild and friends", W.CreateToggle(parent, cfg.guildOnly ~= false, function(v)
        cfg.guildOnly = v
    end), 2)

    local kwBox = W.CreateEditBox(parent, 220, 26, "123, 进组, 邀请, inv")
    kwBox:SetText(cfg.keywords or "")
    kwBox.onTextChanged = function(t) cfg.keywords = t end
    AddRow(isZH and "邀请关键词" or "Invite Keywords", isZH and "多个关键词用逗号分隔（不区分大小写）" or "Comma-separated keywords (case-insensitive)", kwBox, 3)

    AddRow(isZH and "超过5人时自动转团队" or "Auto Convert to Raid (>5)", isZH and "仅在邀请第6人（密语/手动/群邀）时转团，普通5人小队不转团" or "Only converts when inviting a 6th member; keeps 5-man parties intact", W.CreateToggle(parent, cfg.autoConvertRaid ~= false, function(v)
        cfg.autoConvertRaid = v
    end), 4)

    AddRow(isZH and "白名单自动升助理" or "Auto Promote Assist", isZH and "以下角色进团后自动给予助理权限" or "Promote listed players to Raid Assistant on join", W.CreateToggle(parent, cfg.autoPromoteAssist == true, function(v)
        cfg.autoPromoteAssist = v
    end), 5)

    local wlBox = W.CreateEditBox(parent, 220, 26, isZH and "输入角色名，逗号分隔" or "Player names, comma-separated")
    wlBox:SetText(cfg.assistWhitelist or "")
    wlBox.onTextChanged = function(t) cfg.assistWhitelist = t end
    AddRow(isZH and "助理白名单" or "Assist Whitelist", isZH and "填写需要自动给 A 的团长/副团角色名" or "Officers/co-leads to auto-promote", wlBox, 6)

    cfg.inviteRanks = cfg.inviteRanks or {}
    cfg.assistRanks = cfg.assistRanks or {}

    local function BuildRankCheckItems(selectedMap)
        local ranks = self:GetGuildRanks()
        if #ranks == 0 then
            return {
                { text = isZH and "当前不在公会中（或加载中）" or "Not in a guild (or loading)", isHeader = true },
            }
        end
        local items = {}
        for i = 1, #ranks do
            local r = ranks[i]
            items[#items + 1] = {
                text = r.name,
                value = r.index,
                checked = selectedMap[r.index] == true,
            }
        end
        return items
    end

    AddRow(isZH and "按公会会阶自动给 A (助理)" or "Auto-Promote by Guild Rank", isZH and "进团的公会成员属于下方已勾选会阶时自动给予助理" or "Automatically promotes guild members in checked ranks", W.CreateToggle(parent, cfg.autoPromoteByGuildRank == true, function(v)
        cfg.autoPromoteByGuildRank = v
        if v then self:RunAutoPromote() end
    end), 7)

    local assistRankDrop
    assistRankDrop = W.CreateMultiDropdown(parent, 200, 26, function()
        return BuildRankCheckItems(cfg.assistRanks)
    end, function(rankIdx, isChecked)
        cfg.assistRanks[rankIdx] = isChecked and true or nil
        if cfg.autoPromoteByGuildRank and isChecked then self:RunAutoPromote() end
    end, function()
        return self:FormatSelectedRanks(cfg.assistRanks)
    end, self:FormatSelectedRanks(cfg.assistRanks))
    self.assistRankDrop = assistRankDrop
    AddRow(isZH and "自动给 A 的会阶" or "Auto-Promote Ranks", isZH and "读取当前公会真实会阶，勾选哪些会阶就给哪些会阶自动升 A" or "Check the exact guild ranks to auto-promote to Assist", assistRankDrop, 8)

    y = y + 10
    local actCard = W.CreateCard(parent, nil, 76, Theme.COLORS.BG_CARD, Theme.COLORS.BORDER_LIGHT)
    actCard:SetPoint("TOPLEFT", 16, -y)
    actCard:SetPoint("TOPRIGHT", -16, -y)

    local rankDrop
    rankDrop = W.CreateMultiDropdown(actCard, 200, 26, function()
        return BuildRankCheckItems(cfg.inviteRanks)
    end, function(rankIdx, isChecked)
        cfg.inviteRanks[rankIdx] = isChecked and true or nil
    end, function()
        return self:FormatSelectedRanks(cfg.inviteRanks)
    end, self:FormatSelectedRanks(cfg.inviteRanks))
    rankDrop:SetPoint("LEFT", 12, 0)
    self.rankDrop = rankDrop
    self:RefreshRankDropdown(true)

    local batchBtn = W.CreateButton(actCard, isZH and "按会阶群邀" or "Invite Rank", 96, 26, function()
        self:InviteByGuildRank(cfg.inviteRanks)
    end, "default")
    batchBtn:SetPoint("LEFT", rankDrop, "RIGHT", 8, 0)

    local gapBtn = W.CreateButton(actCard, isZH and "按模板缺口邀人" or "Invite Gaps", 112, 26, function()
        self:InviteForTemplateGaps()
    end, "accent")
    gapBtn:SetPoint("LEFT", batchBtn, "RIGHT", 8, 0)

    local raidBtn = W.CreateButton(actCard, isZH and "一键转团" or "Convert Raid", 90, 26, function()
        if _G.C_PartyInfo and _G.C_PartyInfo.ConvertToRaid then
            pcall(_G.C_PartyInfo.ConvertToRaid)
        end
    end, "default")
    raidBtn:SetPoint("LEFT", gapBtn, "RIGHT", 8, 0)
end
