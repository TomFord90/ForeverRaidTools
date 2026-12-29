local _, FRT = ...

local DB = {}
FRT.DB = DB

local Compat = FRT.Compat

local GLOBAL_DEFAULTS = {
    schemaVersion = 2,
    locale = "AUTO", -- AUTO | zhCN | enUS
    setupCompleted = false,
    theme = {
        preset = "ellesmere_teal", -- ellesmere_teal | ellesmere_forever | class | horde | alliance
        syncEllesmereUI = true,
        uiScale = 1.0,
    },
    minimap = {
        enabled = true,
        locked = false,
        angle = 225,
    },
    quickBar = {
        enabled = true,
        locked = true,
        point = "TOP",
        relPoint = "TOP",
        x = 0,
        y = -80,
        scale = 1.0,
    },
    specRules = {
        bearNaturalReactionMinRank = 5,   -- 417051 自然反射 (熊T判定阈值)
        catShreddingMinRank = 3,          -- 16966 撕碎攻击 (猫德判定阈值)
        detectFuryProtWarrior = true,     -- 检测狂暴T
        furyProtMinProtPoints = 15,       -- 狂暴T最低防护点数
        detectHybridProtPaladin = true,   -- 检测惩戒防/震击防
        hybridProtMinPoints = 15,         -- 混合防骑最低防护点数
        detectShamanTank = true,          -- 检测增强萨满T
        useAuraHints = true,              -- 脱战形态/光环辅助提示
        useRoleFallback = true,           -- 天赋未读取时用团队职责兜底
        autoScanOnOpen = true,            -- 打开阵容页自动扫描
        autoScanOnRosterChange = true,    -- 进团/换人时自动补充扫描
        customRules = {},                 -- { { spellID = 12345, minRank = 1, specKey = "DRUID_BEAR", note = "" } }
    },
    customTemplates = {},                 -- Array of user template tables
    manualSpecs = {},                     -- [normalizedName] = specKey (temporary overrides)
    roster = {
        sortIntraGroup = true,            -- 原生组内排位(1-5)
    },
    ui = {
        windowW = 1080,
        windowH = 680,
        point = "CENTER",
        relPoint = "CENTER",
        x = 0,
        y = 0,
        lastRightTab = "pool", -- pool | buffs
    },
    note = {
        enabled = true,
        mainText = "{skull} 优先集火 | {time:00:30} 注意换坦\n{star} 左边站位  {diamond} 右边站位",
        personalText = "",
        showPersonal = true,
        point = "RIGHT",
        relPoint = "RIGHT",
        x = -24,
        y = 60,
        width = 250,
        height = 170,
        scale = 1.0,
        fontSize = 12,
        bgAlpha = 0.72,
        locked = true,
        presets = {},
    },
    raidCheck = {
        autoScanOnReadyCheck = true,
        autoAnnounceOnReadyCheck = false,
        popupOnReadyCheck = true,
        popupOnlyMissing = true,
        onlyShowMissing = false,
        announceChannel = "AUTO", -- AUTO | RAID | RAID_WARNING | PARTY | GUILD | OFFICER | SAY | SELF
        announceItems = {
            flask = true,
            elixir = true,
            food = true,
            fort = true,
            mark = true,
            ai = true,
            spirit = false,
            kings = true,
            might_wis = true,
        },
    },
    rcPopup = {
        point = "CENTER",
        relPoint = "CENTER",
        x = 0,
        y = 120,
        scale = 1.0,
    },
    buffAssign = {
        assignments = {}, -- [slotId] = normalizedName
        announceChannel = "AUTO",
    },
    marksBar = {
        enabled = true,
        onlyInGroup = false,
        showTargetMarks = true,
        showWorldMarks = true,
        showUtilities = true,
        orientation = "HORIZONTAL", -- HORIZONTAL | VERTICAL
        pullSeconds = 10,
        point = "TOP",
        relPoint = "TOP",
        x = 0,
        y = -130,
        scale = 1.0,
    },
    invite = {
        whisperEnabled = false,
        keywords = "123, 进组, inv",
        guildOnly = true,
        autoConvertRaid = true,
        autoPromoteAssist = false,
        assistWhitelist = "",
        autoPromoteByGuildRank = false,
        autoPromoteGuildRankIndex = 1,
        guildRankIndex = 2,
        inviteRanks = { [0] = true, [1] = true, [2] = true },
        assistRanks = { [0] = true, [1] = true },
    },
    logs = {
        autoLogRaid = true,
        autoLogDungeon = false,
        recordOnPull = true,
        history = {},
    },
    fightLog = {
        autoCapture = true,
        bossOnlyAuto = true,
        maxFights = 30,
        announceChannel = "AUTO",
        fights = {},
    },
    skillCheck = {
        loginAlert = true,
        alertIncludeUnlearned = false,
        onlyShowIssues = true,
    },
    prep = {
        priceCache = {},
        priceHistory = {},
        customTemplates = {},
        syncedSpecRev = 0,
        syncedSpecBundle = nil,
        spikeThresholdPct = 30,
        highSpendGold = 200,
        includeBombs = true,
    },
    lastSeenVersion = "",
    showChangelogOnUpdate = true,
}

local CHAR_DEFAULTS = {
    lastTemplateId = "tpl_hyjal_general",
    lastTemplateSource = "builtin", -- builtin | custom
    lastRaidSize = 20,
    prep = {
        sourceKind = "auto", -- auto | spec | custom
        specKey = nil,
        customTemplateId = nil,
        tier = "farm",       -- farm | prog
        raid = "hyjal",      -- general | hyjal | deep | onyxia
        ammoOverride = "auto", -- auto | arrow | bullet
        flaskOverride = "auto", -- auto | none | <itemID>
        oilOverride = "auto",   -- auto | none | <itemID>
        missingBuffs = {
            spirit = false,
            intellect = false,
            stamina = false,
        },
        buyMode = "fill",    -- fill (补齐缺口) | direct (直接买满计划数)
        bankCache = {
            items = {},      -- [itemID] = totalBankCount
            updatedAt = 0,   -- epoch timestamp of last bank snapshot
        },
        specTemplates = {},
        appliedSyncRev = 0,
    },
    skillCheck = {
        ignored = {},
    },
}

function DB:Init()
    if type(_G.ForeverRaidToolsDB) ~= "table" then
        _G.ForeverRaidToolsDB = {}
    end
    if type(_G.ForeverRaidToolsCharDB) ~= "table" then
        _G.ForeverRaidToolsCharDB = {}
    end

    local isFresh = (_G.ForeverRaidToolsDB.note == nil)
    self.global = Compat.MergeDefaults(_G.ForeverRaidToolsDB, GLOBAL_DEFAULTS)
    self.char = Compat.MergeDefaults(_G.ForeverRaidToolsCharDB, CHAR_DEFAULTS)

    if isFresh and FRT.Locale and not FRT.Locale:IsChinese() then
        self.global.note.mainText = "{skull} Focus target | {time:00:30} Tank swap\n{star} Left side  {diamond} Right side"
    end
    self:ApplyPendingSpecTemplateSync()
end

function DB:ResetThemeAndPositions()
    self.global.theme = Compat.DeepCopy(GLOBAL_DEFAULTS.theme)
    self.global.quickBar = Compat.DeepCopy(GLOBAL_DEFAULTS.quickBar)
    self.global.ui = Compat.DeepCopy(GLOBAL_DEFAULTS.ui)
    self.global.rcPopup = Compat.DeepCopy(GLOBAL_DEFAULTS.rcPopup)
    FRT:FireCallback("FRT_THEME_CHANGED")
    FRT:FireCallback("FRT_POSITIONS_RESET")
end

-- Custom Template CRUD
function DB:GenerateTemplateId()
    local ts = Compat.EpochNow()
    local rand = math.random(1000, 9999)
    return "usr_" .. tostring(ts) .. "_" .. tostring(rand)
end

function DB:GetCustomTemplates()
    return self.global.customTemplates
end

function DB:FindCustomTemplate(id)
    local list = self.global.customTemplates
    for i = 1, #list do
        if list[i].id == id then
            return list[i], i
        end
    end
    return nil, nil
end

function DB:FindAnyTemplate(id)
    if FRT.DefaultTemplates then
        local built = FRT.DefaultTemplates:GetById(id)
        if built then return built, "builtin" end
    end
    local custom = self:FindCustomTemplate(id)
    if custom then return custom, "custom" end
    return nil, nil
end

function DB:SaveCustomTemplate(tpl)
    if type(tpl) ~= "table" then return nil end
    local copy = Compat.DeepCopy(tpl)
    copy.isBuiltin = false
    copy.updatedAt = Compat.EpochNow()
    if not copy.id or copy.id == "" or copy.id:find("^tpl_") then
        copy.id = self:GenerateTemplateId()
        copy.createdAt = copy.updatedAt
    end
    local existing, idx = self:FindCustomTemplate(copy.id)
    if existing and idx then
        copy.createdAt = existing.createdAt or copy.updatedAt
        self.global.customTemplates[idx] = copy
    else
        copy.createdAt = copy.createdAt or copy.updatedAt
        table.insert(self.global.customTemplates, 1, copy)
    end
    FRT:FireCallback("FRT_TEMPLATES_CHANGED", copy.id)
    return copy
end

function DB:DeleteCustomTemplate(id)
    local _, idx = self:FindCustomTemplate(id)
    if not idx then return false end
    table.remove(self.global.customTemplates, idx)
    FRT:FireCallback("FRT_TEMPLATES_CHANGED", nil)
    return true
end

function DB:DuplicateTemplate(tpl, newName)
    if type(tpl) ~= "table" then return nil end
    local copy = Compat.DeepCopy(tpl)
    copy.id = self:GenerateTemplateId()
    copy.isBuiltin = false
    local copySuffix = (FRT.Locale and FRT.Locale:Pick(" (副本)", " (Copy)")) or " (Copy)"
    local untitled = (FRT.Locale and FRT.Locale:Pick("未命名模板", "Untitled Template")) or "Untitled Template"
    copy.name = newName or ((tpl.name or untitled) .. copySuffix)
    copy.createdAt = Compat.EpochNow()
    copy.updatedAt = copy.createdAt
    table.insert(self.global.customTemplates, 1, copy)
    FRT:FireCallback("FRT_TEMPLATES_CHANGED", copy.id)
    return copy
end

function DB:CreateEmptyTemplate(name, size, tag)
    size = tonumber(size) or 10
    local numGroups = math.max(1, math.min(8, math.ceil(size / 5)))
    local groups = {}
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    for g = 1, numGroups do
        groups[g] = {
            title = isZH and (g .. "队") or ("Group " .. g),
            slots = { nil, nil, nil, nil, nil },
        }
    end
    return {
        id = self:GenerateTemplateId(),
        name = name or (isZH and (size .. "人自定义阵容") or (size .. "m Custom Roster")),
        size = size,
        tag = tag or (isZH and "自定义" or "Custom"),
        desc = "",
        isBuiltin = false,
        groups = groups,
        createdAt = Compat.EpochNow(),
        updatedAt = Compat.EpochNow(),
    }
end

-- Manual spec override helpers
function DB:GetManualSpec(name)
    local norm = Compat.NormalizeName(name)
    if not norm then return nil end
    return self.global.manualSpecs[norm]
end

function DB:SetManualSpec(name, specKey)
    local norm = Compat.NormalizeName(name)
    if not norm then return end
    if specKey and specKey ~= "" then
        self.global.manualSpecs[norm] = specKey
    else
        self.global.manualSpecs[norm] = nil
    end
    FRT:FireCallback("FRT_SPEC_UPDATED", norm)
end

function DB:ClearManualSpecs()
    wipe(self.global.manualSpecs)
    FRT:FireCallback("FRT_SPEC_UPDATED", nil)
end

-- Consumables / Prep Custom Template CRUD
function DB:GetPrepTemplates()
    if type(self.global.prep) ~= "table" then self.global.prep = { priceCache = {}, customTemplates = {} } end
    if type(self.global.prep.customTemplates) ~= "table" then self.global.prep.customTemplates = {} end
    return self.global.prep.customTemplates
end

function DB:FindPrepTemplate(id)
    local list = self:GetPrepTemplates()
    for i = 1, #list do
        if list[i].id == id then
            return list[i], i
        end
    end
    return nil, nil
end

function DB:SavePrepTemplate(tpl)
    if type(tpl) ~= "table" then return nil end
    local copy = Compat.DeepCopy(tpl)
    copy.updatedAt = Compat.EpochNow()
    if not copy.id or copy.id == "" then
        copy.id = "prep_" .. tostring(copy.updatedAt) .. "_" .. tostring(math.random(1000, 9999))
        copy.createdAt = copy.updatedAt
    end
    local list = self:GetPrepTemplates()
    local existing, idx = self:FindPrepTemplate(copy.id)
    if existing and idx then
        copy.createdAt = existing.createdAt or copy.updatedAt
        list[idx] = copy
    else
        copy.createdAt = copy.createdAt or copy.updatedAt
        table.insert(list, 1, copy)
    end
    return copy
end

function DB:DeletePrepTemplate(id)
    local _, idx = self:FindPrepTemplate(id)
    if not idx then return false end
    table.remove(self:GetPrepTemplates(), idx)
    return true
end

-- Per-character saved spec templates & explicit account-wide sync snapshot
function DB:GetAllCharSpecTemplates()
    if type(self.char.prep) ~= "table" then self.char.prep = {} end
    if type(self.char.prep.specTemplates) ~= "table" then self.char.prep.specTemplates = {} end
    return self.char.prep.specTemplates
end

function DB:GetCharSpecTemplate(specKey)
    if not specKey or specKey == "" then return nil end
    local map = self:GetAllCharSpecTemplates()
    local tpl = map[specKey]
    if type(tpl) == "table" and type(tpl.items) == "table" then
        return tpl
    end
    return nil
end

function DB:SaveCharSpecTemplate(specKey, data)
    if not specKey or specKey == "" or type(data) ~= "table" then return nil end
    local copy = Compat.DeepCopy(data)
    copy.updatedAt = Compat.EpochNow()
    self:GetAllCharSpecTemplates()[specKey] = copy
    return copy
end

function DB:DeleteCharSpecTemplate(specKey)
    if not specKey or specKey == "" then return false end
    local map = self:GetAllCharSpecTemplates()
    if map[specKey] == nil then return false end
    map[specKey] = nil
    return true
end

function DB:SyncAllCharSpecTemplatesToAccount()
    if type(self.global.prep) ~= "table" then self.global.prep = {} end
    if type(self.char.prep) ~= "table" then self.char.prep = {} end
    local src = self:GetAllCharSpecTemplates()
    local count = 0
    for _, v in pairs(src) do
        if type(v) == "table" and type(v.items) == "table" then
            count = count + 1
        end
    end
    local rev = (tonumber(self.global.prep.syncedSpecRev) or 0) + 1
    local fromChar = Compat.NormalizeName(Compat.SafeValue(_G.UnitName("player"))) or "Unknown"
    self.global.prep.syncedSpecRev = rev
    self.global.prep.syncedSpecBundle = {
        rev = rev,
        fromChar = fromChar,
        syncedAt = Compat.EpochNow(),
        specTemplates = Compat.DeepCopy(src),
    }
    self.char.prep.appliedSyncRev = rev
    return count, rev
end

function DB:ApplyPendingSpecTemplateSync()
    local g = self.global and self.global.prep
    local c = self.char and self.char.prep
    if not g or not c then return false, 0 end
    local bundle = g.syncedSpecBundle
    if type(bundle) ~= "table" or type(bundle.specTemplates) ~= "table" then
        return false, 0
    end
    local rev = tonumber(bundle.rev) or 0
    local applied = tonumber(c.appliedSyncRev) or 0
    if rev <= applied then
        return false, 0
    end
    c.specTemplates = Compat.DeepCopy(bundle.specTemplates)
    c.appliedSyncRev = rev
    local count = 0
    for _, v in pairs(c.specTemplates) do
        if type(v) == "table" and type(v.items) == "table" then
            count = count + 1
        end
    end
    self._appliedSpecSyncNotice = {
        fromChar = bundle.fromChar or "?",
        count = count,
        rev = rev,
    }
    return true, count
end
