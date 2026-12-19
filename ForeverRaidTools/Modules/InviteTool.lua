local _, FRT = ...

local InviteTool = {}
FRT.InviteTool = InviteTool

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

local function SplitList(str)
    local out = {}
    str = tostring(str or "")
    for token in str:gmatch("[^,，;；%s]+") do
        local t = token:match("^%s*(.-)%s*$")
        if t and t ~= "" then out[#out + 1] = t:lower() end
    end
    return out
end

local function IsInGuildOrFriends(name)
    local short = Compat.ShortName(name)
    if _G.GetNumGuildMembers and _G.GetGuildRosterInfo then
        for i = 1, GetNumGuildMembers() do
            local gName = Compat.SafeValue(GetGuildRosterInfo(i))
            if gName and Compat.ShortName(gName) == short then return true end
        end
    end
    if _G.C_FriendList and _G.C_FriendList.IsFriend then
        local ok, isF = pcall(_G.C_FriendList.IsFriend, short)
        if ok and isF then return true end
    end
    return false
end

local function SafeInvite(name)
    if Compat.InCombat() or not name or name == "" then return false end
    if _G.C_PartyInfo and type(_G.C_PartyInfo.InviteUnit) == "function" then
        pcall(_G.C_PartyInfo.InviteUnit, name)
        return true
    end
    return false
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

    if #ranks == 0 and type(_G.GetNumGuildMembers) == "function" and type(_G.GetGuildRosterInfo) == "function" then
        local seen = {}
        local okM, numMembers = pcall(_G.GetNumGuildMembers)
        numMembers = (okM and tonumber(numMembers)) or 0
        for i = 1, numMembers do
            local _, rankName, rankIndex = GetGuildRosterInfo(i)
            rankName = Compat.SafeValue(rankName)
            rankIndex = tonumber(rankIndex)
            if rankIndex ~= nil and type(rankName) == "string" and rankName ~= "" and not seen[rankIndex] then
                seen[rankIndex] = true
                ranks[#ranks + 1] = { index = rankIndex, name = rankName }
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
    local map = {}
    if not IsInGuild() or type(_G.GetNumGuildMembers) ~= "function" or type(_G.GetGuildRosterInfo) ~= "function" then
        return map
    end
    local okM, numMembers = pcall(_G.GetNumGuildMembers)
    numMembers = (okM and tonumber(numMembers)) or 0
    for i = 1, numMembers do
        local gName, _, rankIndex = GetGuildRosterInfo(i)
        gName = Compat.SafeValue(gName)
        rankIndex = tonumber(rankIndex)
        if gName and rankIndex ~= nil then
            map[Compat.ShortName(gName):lower()] = rankIndex
        end
    end
    return map
end

function InviteTool:RunAutoPromote()
    local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
    if not cfg or Compat.InCombat() then return end
    if not IsInRaid() or not UnitIsGroupLeader("player") then return end
    if not cfg.autoPromoteAssist and not cfg.autoPromoteByGuildRank then return end

    local wl = cfg.autoPromoteAssist and SplitList(cfg.assistWhitelist) or {}
    local rankMap = cfg.autoPromoteByGuildRank and BuildGuildRankMap() or nil
    local assistRanks = cfg.assistRanks

    for i = 1, (GetNumGroupMembers() or 0) do
        local name, rank = GetRaidRosterInfo(i)
        name = Compat.SafeValue(name)
        if name and (rank or 0) == 0 then
            local low = Compat.ShortName(name):lower()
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

function InviteTool:Init()
    FRT.MainFrame:RegisterPage({
        key = "invite",
        title = FRT.L.PAGE_INVITE,
        section = "prep",
        build = function(parent) self:BuildUI(parent) end,
        onShow = function() self:RefreshRankDropdown(true) end,
    })

    FRT:RegisterEvent("GUILD_ROSTER_UPDATE", function()
        if FRT.MainFrame and FRT.MainFrame.frame and FRT.MainFrame.frame:IsShown() and FRT.MainFrame.activeKey == "invite" then
            self:RefreshRankDropdown(false)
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
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
        if not cfg or not cfg.whisperEnabled then return end
        if Compat.InCombat() then return end
        text = Compat.SafeValue(text)
        sender = Compat.NormalizeName(sender)
        if not text or not sender then return end
        if cfg.guildOnly and not IsInGuildOrFriends(sender) then return end

        local low = text:lower():match("^%s*(.-)%s*$")
        local keywords = SplitList(cfg.keywords)
        for _, kw in ipairs(keywords) do
            if low == kw then
                SafeInvite(sender)
                Compat.Print("已自动邀请密语成员: " .. sender)
                break
            end
        end
    end)

    FRT:RegisterEvent("GROUP_ROSTER_UPDATE", function()
        local cfg = FRT.DB and FRT.DB.global and FRT.DB.global.invite
        if not cfg or Compat.InCombat() then return end
        if cfg.autoConvertRaid and IsInGroup() and not IsInRaid() and UnitIsGroupLeader("player") then
            if (GetNumGroupMembers() or 0) >= 5 and _G.C_PartyInfo and _G.C_PartyInfo.ConvertToRaid then
                pcall(_G.C_PartyInfo.ConvertToRaid)
            end
        end
        if cfg.autoPromoteAssist or cfg.autoPromoteByGuildRank then
            self:RunAutoPromote()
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
    local me = Compat.ShortName(UnitName("player"))
    local queue = {}
    for i = 1, GetNumGuildMembers() do
        local name, _, rankIndex, _, _, _, _, _, online = GetGuildRosterInfo(i)
        name = Compat.SafeValue(name)
        rankIndex = tonumber(rankIndex)
        if online and name and rankIndex ~= nil and rankMap[rankIndex] then
            if Compat.ShortName(name) ~= me then
                queue[#queue + 1] = name
            end
        end
    end
    if #queue == 0 then
        Compat.Print(isZH and "没有符合已勾选会阶的在线公会成员。" or "No online guild members match the checked ranks.")
        return
    end
    Compat.Print(isZH and ("开始批量邀请 " .. #queue .. " 名在线公会成员...") or ("Inviting " .. #queue .. " online guild member(s)..."))
    for i, nm in ipairs(queue) do
        C_Timer.After((i - 1) * 0.15, function() SafeInvite(nm) end)
    end
end

function InviteTool:InviteForTemplateGaps()
    if Compat.InCombat() then
        Compat.Print("战斗中无法邀请。")
        return
    end
    if not IsInGuild() then
        Compat.Print("当前不在公会中。")
        return
    end
    local missing = FRT.RosterUI and FRT.RosterUI.missingSlots or {}
    if #missing == 0 then
        Compat.Print("当前阵容模板无空缺槽位。")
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
    local me = Compat.ShortName(UnitName("player"))
    local invited = 0
    for i = 1, GetNumGuildMembers() do
        local name, _, _, _, _, _, _, _, online, _, classToken = GetGuildRosterInfo(i)
        name = Compat.SafeValue(name)
        if online and name and classToken and (needClasses[classToken] or 0) > 0 and Compat.ShortName(name) ~= me then
            needClasses[classToken] = needClasses[classToken] - 1
            invited = invited + 1
            local delay = (invited - 1) * 0.15
            C_Timer.After(delay, function() SafeInvite(name) end)
        end
    end
    Compat.Print("已按当前模板缺口发出 " .. invited .. " 个公会邀请。")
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

    local kwBox = W.CreateEditBox(parent, 220, 26, "123, inv")
    kwBox:SetText(cfg.keywords or "")
    kwBox.onTextChanged = function(t) cfg.keywords = t end
    AddRow(isZH and "邀请关键词" or "Invite Keywords", isZH and "多个关键词用逗号分隔（不区分大小写）" or "Comma-separated keywords (case-insensitive)", kwBox, 3)

    AddRow(isZH and "满5人自动转团队" or "Auto Convert to Raid", isZH and "队长模式下自动转换为团队" or "Convert party to raid automatically at 5 members", W.CreateToggle(parent, cfg.autoConvertRaid ~= false, function(v)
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
