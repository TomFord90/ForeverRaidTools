local addonName, FRT = ...

_G.ForeverRaidTools = FRT
FRT.name = addonName or "ForeverRaidTools"
FRT.version = "0.5.0"
FRT.modules = FRT.modules or {}

local Compat = FRT.Compat

-- Event bus
local eventFrame = CreateFrame("Frame", "FRT_EventFrame")
local eventHandlers = {}

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local handlers = eventHandlers[event]
    if not handlers then return end
    for i = 1, #handlers do
        local fn = handlers[i]
        local ok, err = pcall(fn, event, ...)
        if not ok then
            Compat.Print("|cffff5555事件错误(" .. tostring(event) .. "):|r " .. tostring(err))
        end
    end
end)

function FRT:RegisterEvent(event, handler)
    if type(handler) ~= "function" then return false end
    local list = eventHandlers[event]
    if not list then
        local ok = pcall(eventFrame.RegisterEvent, eventFrame, event)
        if not ok then
            return false
        end
        list = {}
        eventHandlers[event] = list
    end
    for i = 1, #list do
        if list[i] == handler then return true end
    end
    list[#list + 1] = handler
    return true
end

function FRT:UnregisterEvent(event, handler)
    local list = eventHandlers[event]
    if not list then return end
    for i = #list, 1, -1 do
        if list[i] == handler then
            table.remove(list, i)
        end
    end
    if #list == 0 then
        eventHandlers[event] = nil
        eventFrame:UnregisterEvent(event)
    end
end

-- Internal callbacks
local callbacks = {}

function FRT:RegisterCallback(name, fn)
    if type(fn) ~= "function" then return end
    local list = callbacks[name]
    if not list then
        list = {}
        callbacks[name] = list
    end
    for i = 1, #list do
        if list[i] == fn then return end
    end
    list[#list + 1] = fn
end

function FRT:FireCallback(name, ...)
    local list = callbacks[name]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok then
            Compat.Print("|cffff5555回调错误(" .. tostring(name) .. "):|r " .. tostring(err))
        end
    end
end

-- Slash command handling
local function HandleSlash(msg)
    msg = (msg or ""):match("^%s*(.-)%s*$")
    local cmd, rest = msg:match("^(%S+)%s*(.*)$")
    cmd = cmd and cmd:lower() or ""

    if cmd == "" or cmd == "open" or cmd == "show" then
        if FRT.MainFrame then FRT.MainFrame:Toggle() end
    elseif cmd == "roster" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("roster", "current") end
    elseif cmd == "templates" or cmd == "tpl" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("roster", "custom") end
    elseif cmd == "unlock" then
        if FRT.UnlockMode then FRT.UnlockMode:Toggle() end
    elseif cmd == "scan" then
        if FRT.TalentScanner then
            local count = FRT.TalentScanner:ScanRaid(true)
            Compat.Print(FRT.Locale:Format("MSG_SCAN_STARTED", tostring(count)))
        end
    elseif cmd == "apply" and rest ~= "" then
        if FRT.RosterUI and FRT.RosterUI.ApplyTemplateByName then
            FRT.RosterUI:ApplyTemplateByName(rest)
        else
            Compat.Print(FRT.L.MSG_ROSTER_NOT_READY)
        end
    elseif cmd == "mock" then
        if FRT.MockRaid then
            local arg = (rest or ""):lower()
            if arg == "off" or arg == "stop" then
                FRT.MockRaid:Stop()
            elseif arg == "shuffle" or arg == "mix" then
                FRT.MockRaid:Shuffle()
            else
                local sz = tonumber(arg) or 10
                FRT.MockRaid:Start(sz)
                if FRT.MainFrame then FRT.MainFrame:ShowPage("roster", "current") end
            end
        end
    elseif cmd == "note" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("note") end
    elseif cmd == "rc" or cmd == "check" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("check", "status") end
        if FRT.RaidCheck then FRT.RaidCheck:RunCheck(false) end
    elseif cmd == "rcpopup" or cmd == "popup" then
        if FRT.RaidCheck and FRT.RaidCheck.ShowReadyCheckPopup then
            FRT.RaidCheck:ShowReadyCheckPopup(true)
        end
    elseif cmd == "buffs" or cmd == "assign" or cmd == "buffassign" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("check", "assign") end
    elseif cmd == "marks" or cmd == "mark" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("marks") end
    elseif cmd == "invite" or cmd == "inv" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("invite") end
    elseif cmd == "log" or cmd == "logs" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("logs") end
    elseif cmd == "fight" or cmd == "fl" or cmd == "fightlog" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("fightlog") end
    elseif cmd == "prep" or cmd == "consumables" or cmd == "ah" or cmd == "buy" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("prep") end
    elseif cmd == "skills" or cmd == "skill" or cmd == "rank" then
        if FRT.MainFrame then FRT.MainFrame:ShowPage("skills") end
    elseif cmd == "ahdiag" then
        if FRT.ConsumablesAH and FRT.ConsumablesAH.RunDiagnostic then
            FRT.ConsumablesAH:RunDiagnostic(tonumber(rest))
        end
    elseif cmd == "pull" then
        local sec = tonumber(rest) or (FRT.DB and FRT.DB.global and FRT.DB.global.marksBar and FRT.DB.global.marksBar.pullSeconds) or 10
        if _G.C_PartyInfo and type(_G.C_PartyInfo.DoCountdown) == "function" then
            pcall(_G.C_PartyInfo.DoCountdown, sec)
        end
    elseif cmd == "setup" or cmd == "wizard" then
        if FRT.SetupWizard then FRT.SetupWizard:Show(true) end
    elseif cmd == "changelog" or cmd == "whatsnew" or cmd == "cl" then
        if FRT.ChangelogPopup then FRT.ChangelogPopup:Show() end
    elseif cmd == "help" then
        local L = FRT.L
        Compat.Print(L.HELP_HEADER)
        Compat.Print(L.HELP_MAIN)
        Compat.Print(L.HELP_ROSTER)
        Compat.Print(L.HELP_NOTE)
        Compat.Print(L.HELP_RC)
        Compat.Print(L.HELP_BUFFS)
        Compat.Print(L.HELP_RCPOPUP)
        Compat.Print(L.HELP_MARKS)
        Compat.Print(L.HELP_PULL)
        Compat.Print(L.HELP_INVITE)
        Compat.Print(L.HELP_LOGS)
        if L.HELP_FIGHTLOG then Compat.Print(L.HELP_FIGHTLOG) end
        if L.HELP_PREP then Compat.Print(L.HELP_PREP) end
        if L.HELP_SKILLS then Compat.Print(L.HELP_SKILLS) end
        Compat.Print(L.HELP_UNLOCK)
        Compat.Print(L.HELP_SCAN)
        Compat.Print(L.HELP_MOCK)
        Compat.Print(L.HELP_APPLY)
        Compat.Print(L.HELP_SETUP)
        if L.HELP_CHANGELOG then Compat.Print(L.HELP_CHANGELOG) end
    else
        if FRT.MainFrame then FRT.MainFrame:Toggle() end
    end
end

_G.SLASH_FOREVERRAIDTOOLS1 = "/frt"
_G.SLASH_FOREVERRAIDTOOLS2 = "/fr"
_G.SlashCmdList["FOREVERRAIDTOOLS"] = HandleSlash

-- Addon Compartment click handler
function _G.ForeverRaidTools_OnAddonCompartmentClick(_, buttonName)
    if buttonName == "RightButton" then
        if FRT.UnlockMode then FRT.UnlockMode:Toggle() end
    else
        if FRT.MainFrame then FRT.MainFrame:Toggle() end
    end
end

-- Lifecycle bootstrap
FRT:RegisterEvent("ADDON_LOADED", function(_, loadedName)
    if loadedName ~= FRT.name then return end
    if FRT.DB and FRT.DB.Init then FRT.DB:Init() end
    if FRT.Locale and FRT.Locale.Refresh then FRT.Locale:Refresh() end
    if FRT.Theme and FRT.Theme.Init then FRT.Theme:Init() end
    if FRT.Comm and FRT.Comm.Init then FRT.Comm:Init() end
    if FRT.TalentScanner and FRT.TalentScanner.Init then FRT.TalentScanner:Init() end
    if FRT.GroupSorter and FRT.GroupSorter.Init then FRT.GroupSorter:Init() end
    if FRT.UnlockMode and FRT.UnlockMode.Init then FRT.UnlockMode:Init() end
    if FRT.MainFrame and FRT.MainFrame.Init then FRT.MainFrame:Init() end
    if FRT.RosterUI and FRT.RosterUI.Init then FRT.RosterUI:Init() end
    if FRT.Note and FRT.Note.Init then FRT.Note:Init() end
    if FRT.BuffAssign and FRT.BuffAssign.Init then FRT.BuffAssign:Init() end
    if FRT.RaidCheck and FRT.RaidCheck.Init then FRT.RaidCheck:Init() end
    if FRT.Consumables and FRT.Consumables.Init then FRT.Consumables:Init() end
    if FRT.ConsumablesAH and FRT.ConsumablesAH.Init then FRT.ConsumablesAH:Init() end
    if FRT.ConsumablesUI and FRT.ConsumablesUI.Init then FRT.ConsumablesUI:Init() end
    if FRT.SkillCheck and FRT.SkillCheck.Init then FRT.SkillCheck:Init() end
    if FRT.MarksBar and FRT.MarksBar.Init then FRT.MarksBar:Init() end
    if FRT.InviteTool and FRT.InviteTool.Init then FRT.InviteTool:Init() end
    if FRT.FightLog and FRT.FightLog.Init then FRT.FightLog:Init() end
    if FRT.Logs and FRT.Logs.Init then FRT.Logs:Init() end
    if FRT.SettingsUI and FRT.SettingsUI.Init then FRT.SettingsUI:Init() end
    if FRT.SetupWizard and FRT.SetupWizard.Init then FRT.SetupWizard:Init() end
    if FRT.ChangelogPopup and FRT.ChangelogPopup.Init then FRT.ChangelogPopup:Init() end
    if FRT.MinimapButton and FRT.MinimapButton.Init then FRT.MinimapButton:Init() end
    if FRT.BlizzardOptions and FRT.BlizzardOptions.Init then FRT.BlizzardOptions:Init() end
    FRT:FireCallback("FRT_READY")
end)

FRT:RegisterEvent("PLAYER_LOGIN", function()
    if FRT.Theme and FRT.Theme.TrySyncEllesmereUI then
        FRT.Theme:TrySyncEllesmereUI()
    end
    if FRT.TalentScanner and FRT.TalentScanner.ScanPlayer then
        FRT.TalentScanner:ScanPlayer()
    end
    Compat.Print(FRT.Locale:Format("MSG_LOADED", FRT.version))

    if FRT.DB and FRT.DB.global and not FRT.DB.global.setupCompleted and FRT.SetupWizard then
        FRT.DB.global.lastSeenVersion = FRT.version
        C_Timer.After(1.5, function()
            if FRT.DB and FRT.DB.global and not FRT.DB.global.setupCompleted and not Compat.InCombat() then
                FRT.SetupWizard:Show(false)
            end
        end)
    elseif FRT.ChangelogPopup and FRT.ChangelogPopup.ScheduleAutoShow then
        FRT.ChangelogPopup:ScheduleAutoShow()
    end
    if FRT.SkillCheck and FRT.SkillCheck.ScheduleLoginCheck then
        FRT.SkillCheck:ScheduleLoginCheck()
    end
end)
