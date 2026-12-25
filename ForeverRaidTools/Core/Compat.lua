local addonName, FRT = ...

local Compat = {}
FRT.Compat = Compat

local type, tostring, tonumber, pairs, ipairs = type, tostring, tonumber, pairs, ipairs
local floor, byte, char, sub, gsub = math.floor, string.byte, string.char, string.sub, string.gsub
local concat = table.concat

-- Client flags
Compat.IS_FOREVER = (_G.WOW_PROJECT_ID == 18) or true
Compat.ADDON_NAME = addonName or "ForeverRaidTools"
Compat.ADDON_ICON = "Interface\\AddOns\\ForeverRaidTools\\Media\\FRT_Icon.tga"

-- Secret Value / Access safety guards for WoW Forever (12.x-derived engine)
function Compat.SafeValue(v)
    if v == nil then return nil end
    local isSecret = _G.issecretvalue
    if type(isSecret) == "function" then
        local ok, secret = pcall(isSecret, v)
        if ok and secret then return nil end
    end
    local canAccess = _G.canaccessvalue
    if type(canAccess) == "function" then
        local ok, accessible = pcall(canAccess, v)
        if ok and not accessible then return nil end
    end
    return v
end

function Compat.IsRestricted(restrictionType)
    if _G.C_RestrictedActions and type(_G.C_RestrictedActions.IsAddOnRestrictionActive) == "function" then
        local ok, active = pcall(_G.C_RestrictedActions.IsAddOnRestrictionActive, restrictionType)
        if ok and active then return true end
    end
    return false
end

function Compat.IsChatRestricted()
    if _G.Enum and _G.Enum.AddOnRestrictionType and _G.Enum.AddOnRestrictionType.Chat ~= nil then
        return Compat.IsRestricted(_G.Enum.AddOnRestrictionType.Chat)
    end
    return false
end

function Compat.InCombat()
    if type(_G.InCombatLockdown) == "function" and _G.InCombatLockdown() then
        return true
    end
    return false
end

function Compat.IsRaidInCombat()
    if Compat.InCombat() then return true end
    if not IsInGroup() then return false end
    local num = GetNumGroupMembers() or 0
    if IsInRaid() then
        for i = 1, num do
            local unit = "raid" .. i
            if UnitExists(unit) and UnitAffectingCombat(unit) then
                return true, Compat.SafeValue(UnitName(unit))
            end
        end
    else
        if UnitAffectingCombat("player") then
            return true, Compat.SafeValue(UnitName("player"))
        end
        for i = 1, num - 1 do
            local unit = "party" .. i
            if UnitExists(unit) and UnitAffectingCombat(unit) then
                return true, Compat.SafeValue(UnitName(unit))
            end
        end
    end
    return false
end

function Compat.IsLeaderOrAssist()
    if not IsInGroup() then return false end
    if UnitIsGroupLeader("player") then return true end
    if IsInRaid() and UnitIsGroupAssistant("player") then return true end
    return false
end

local cachedNormRealm
local cachedMyRealm
local normNameCache = {}
local normNameCacheCount = 0

local function GetCleanNormRealm()
    if cachedNormRealm == nil and type(_G.GetNormalizedRealmName) == "function" then
        local nr = Compat.SafeValue(_G.GetNormalizedRealmName())
        if type(nr) == "string" and nr ~= "" then
            cachedNormRealm = nr:gsub("[%s%-']+", ""):lower()
        end
    end
    return cachedNormRealm
end

local function GetCleanMyRealm()
    if cachedMyRealm == nil and type(_G.GetRealmName) == "function" then
        local mr = Compat.SafeValue(GetRealmName())
        if type(mr) == "string" and mr ~= "" then
            cachedMyRealm = mr:gsub("[%s%-']+", ""):lower()
        end
    end
    return cachedMyRealm
end

function Compat.NormalizeName(name)
    name = Compat.SafeValue(name)
    if type(name) ~= "string" or name == "" then return nil end
    local cached = normNameCache[name]
    if cached ~= nil then
        return cached
    end
    -- Fast path: no leading/trailing space and no realm separator
    if not name:find("-", 1, true) and not name:find("^%s") and not name:find("%s$") then
        if normNameCacheCount >= 512 then
            wipe(normNameCache)
            normNameCacheCount = 0
        end
        normNameCache[name] = name
        normNameCacheCount = normNameCacheCount + 1
        return name
    end
    -- Trim whitespace
    local trimmed = name:match("^%s*(.-)%s*$")
    if trimmed == "" then return nil end
    local result = trimmed
    -- Strip same-realm suffix if present
    local short, realm = trimmed:match("^([^%-]+)%-(.+)$")
    if short and realm then
        local cleanR = realm:gsub("[%s%-']+", ""):lower()
        local cleanNorm = GetCleanNormRealm()
        if cleanNorm and cleanR == cleanNorm then
            result = short
        else
            local cleanMy = GetCleanMyRealm()
            if cleanMy and cleanR == cleanMy then
                result = short
            else
                result = short .. "-" .. realm
            end
        end
    end
    if normNameCacheCount >= 512 then
        wipe(normNameCache)
        normNameCacheCount = 0
    end
    normNameCache[name] = result
    normNameCacheCount = normNameCacheCount + 1
    return result
end

function Compat.ShortName(name)
    name = Compat.SafeValue(name)
    if type(name) ~= "string" or name == "" then return "" end
    local short = name:match("^([^%-]+)%-")
    return short or name
end

-- WoW Forever 9 Classic Classes metadata
Compat.CLASS_ORDER = {
    "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID",
}

Compat.CLASS_NAMES_ZH = {
    WARRIOR = "战士",
    PALADIN = "圣骑士",
    HUNTER  = "猎人",
    ROGUE   = "盗贼",
    PRIEST  = "牧师",
    SHAMAN  = "萨满",
    MAGE    = "法师",
    WARLOCK = "术士",
    DRUID   = "德鲁伊",
}

Compat.CLASS_NAMES_EN = {
    WARRIOR = "Warrior",
    PALADIN = "Paladin",
    HUNTER  = "Hunter",
    ROGUE   = "Rogue",
    PRIEST  = "Priest",
    SHAMAN  = "Shaman",
    MAGE    = "Mage",
    WARLOCK = "Warlock",
    DRUID   = "Druid",
}

Compat.CLASS_SHORT_ZH = {
    WARRIOR = "ZS",
    PALADIN = "QS",
    HUNTER  = "LR",
    ROGUE   = "DZ",
    PRIEST  = "MS",
    SHAMAN  = "SM",
    MAGE    = "FS",
    WARLOCK = "SS",
    DRUID   = "XD",
}

Compat.CLASS_SHORT_EN = {
    WARRIOR = "WAR",
    PALADIN = "PAL",
    HUNTER  = "HUN",
    ROGUE   = "ROG",
    PRIEST  = "PRI",
    SHAMAN  = "SHA",
    MAGE    = "MAG",
    WARLOCK = "WLK",
    DRUID   = "DRU",
}

Compat.CLASS_NAMES = Compat.CLASS_NAMES_ZH
Compat.CLASS_SHORT = Compat.CLASS_SHORT_ZH

function Compat.RefreshLocale()
    local isZH = (FRT.Locale and FRT.Locale:IsChinese()) or (not FRT.Locale)
    Compat.CLASS_NAMES = isZH and Compat.CLASS_NAMES_ZH or Compat.CLASS_NAMES_EN
    Compat.CLASS_SHORT = isZH and Compat.CLASS_SHORT_ZH or Compat.CLASS_SHORT_EN
end

Compat.CLASS_COLORS = {
    WARRIOR = { r = 0.78, g = 0.61, b = 0.43, hex = "ffc79c6e" },
    PALADIN = { r = 0.96, g = 0.55, b = 0.73, hex = "fff58cba" },
    HUNTER  = { r = 0.67, g = 0.83, b = 0.45, hex = "ffabd473" },
    ROGUE   = { r = 1.00, g = 0.96, b = 0.41, hex = "fffff569" },
    PRIEST  = { r = 1.00, g = 1.00, b = 1.00, hex = "ffffffff" },
    SHAMAN  = { r = 0.00, g = 0.44, b = 0.87, hex = "ff0070de" },
    MAGE    = { r = 0.25, g = 0.78, b = 0.92, hex = "ff40c7eb" },
    WARLOCK = { r = 0.53, g = 0.53, b = 0.93, hex = "ff8788ee" },
    DRUID   = { r = 1.00, g = 0.49, b = 0.04, hex = "ffff7d0a" },
}

function Compat.GetClassColor(classToken)
    local c = classToken and Compat.CLASS_COLORS[classToken]
    if c then return c.r, c.g, c.b, c.hex end
    if _G.RAID_CLASS_COLORS and classToken and _G.RAID_CLASS_COLORS[classToken] then
        local rc = _G.RAID_CLASS_COLORS[classToken]
        return rc.r, rc.g, rc.b, rc.colorStr or "ffffffff"
    end
    return 0.75, 0.75, 0.75, "ffbfbfbf"
end

function Compat.ColorText(text, classToken)
    local _, _, _, hex = Compat.GetClassColor(classToken)
    return "|c" .. hex .. tostring(text or "") .. "|r"
end

function Compat.GetClassName(classToken)
    local fallback = (FRT.Locale and FRT.Locale:Pick("未知", "Unknown")) or "Unknown"
    return (classToken and Compat.CLASS_NAMES[classToken]) or tostring(classToken or fallback)
end

-- Deep copy helper
function Compat.DeepCopy(src, seen)
    if type(src) ~= "table" then return src end
    seen = seen or {}
    if seen[src] then return seen[src] end
    local copy = {}
    seen[src] = copy
    for k, v in pairs(src) do
        copy[Compat.DeepCopy(k, seen)] = Compat.DeepCopy(v, seen)
    end
    return copy
end

-- Deep merge defaults into target (does not overwrite existing values)
function Compat.MergeDefaults(target, defaults)
    if type(target) ~= "table" then target = {} end
    if type(defaults) ~= "table" then return target end
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = Compat.DeepCopy(v)
            else
                Compat.MergeDefaults(target[k], v)
            end
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end

-- Lightweight checksum (Adler-32-like mod 65521, pure Lua 5.1 compatible)
function Compat.Checksum(str)
    local a, b = 1, 0
    for i = 1, #str do
        a = (a + byte(str, i)) % 65521
        b = (b + a) % 65521
    end
    return string.format("%04X%04X", b, a)
end

-- Pure-Lua URL-safe Base64 encode/decode (zero external deps, Lua 5.1 safe)
local B64_ALPHA = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local B64_DEC = {}
for i = 1, #B64_ALPHA do
    B64_DEC[byte(B64_ALPHA, i)] = i - 1
end

function Compat.Base64Encode(input)
    local out = {}
    local n = #input
    local i = 1
    while i <= n do
        local b1 = byte(input, i) or 0
        local b2 = byte(input, i + 1)
        local b3 = byte(input, i + 2)
        local c1 = floor(b1 / 4)
        local c2 = (b1 % 4) * 16 + floor((b2 or 0) / 16)
        local c3 = b2 and (((b2 % 16) * 4) + floor((b3 or 0) / 64)) or nil
        local c4 = b3 and (b3 % 64) or nil
        out[#out + 1] = sub(B64_ALPHA, c1 + 1, c1 + 1)
        out[#out + 1] = sub(B64_ALPHA, c2 + 1, c2 + 1)
        out[#out + 1] = c3 and sub(B64_ALPHA, c3 + 1, c3 + 1) or "="
        out[#out + 1] = c4 and sub(B64_ALPHA, c4 + 1, c4 + 1) or "="
        i = i + 3
    end
    return concat(out)
end

function Compat.Base64Decode(input)
    if type(input) ~= "string" then return nil end
    input = gsub(input, "%s+", "")
    -- Restore standard padding if stripped
    local rem = #input % 4
    if rem == 2 then
        input = input .. "=="
    elseif rem == 3 then
        input = input .. "="
    elseif rem == 1 then
        return nil
    end
    local out = {}
    local n = #input
    local i = 1
    while i <= n do
        local b1 = B64_DEC[byte(input, i)]
        local b2 = B64_DEC[byte(input, i + 1)]
        local s3 = sub(input, i + 2, i + 2)
        local s4 = sub(input, i + 3, i + 3)
        local b3 = (s3 ~= "=") and B64_DEC[byte(input, i + 2)] or nil
        local b4 = (s4 ~= "=") and B64_DEC[byte(input, i + 3)] or nil
        if not b1 or not b2 or (s3 ~= "=" and not b3) or (s4 ~= "=" and not b4) then
            return nil
        end
        local o1 = b1 * 4 + floor(b2 / 16)
        out[#out + 1] = char(o1)
        if b3 then
            local o2 = (b2 % 16) * 16 + floor(b3 / 4)
            out[#out + 1] = char(o2)
            if b4 then
                local o3 = (b3 % 4) * 64 + b4
                out[#out + 1] = char(o3)
            end
        end
        i = i + 4
    end
    return concat(out)
end

-- Safe optional LibDeflate lookup
function Compat.GetLibDeflate()
    if _G.LibStub then
        local ok, lib = pcall(_G.LibStub.GetLibrary, _G.LibStub, "LibDeflate", true)
        if ok and lib then return lib end
    end
    return nil
end

-- Safe spell icon helper
function Compat.GetSpellIcon(spellID, fallback)
    if not spellID then return fallback end
    if _G.C_Spell and type(_G.C_Spell.GetSpellTexture) == "function" then
        local ok, tex = pcall(_G.C_Spell.GetSpellTexture, spellID)
        if ok and tex then return tex end
    end
    if type(_G.GetSpellTexture) == "function" then
        local ok, tex = pcall(_G.GetSpellTexture, spellID)
        if ok and tex then return tex end
    end
    return fallback
end

-- Verified built-in WoW texture icons (never rely on Unicode glyphs that turn into tofu boxes)
Compat.ICON_OK   = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12:0:0|t"
Compat.ICON_WARN = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:12:12:0:0|t"
Compat.ICON_MISS = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:12:12:0:0|t"

function Compat.RAID_TARGET_TEX(index, size)
    size = size or 14
    index = tonumber(index)
    if not index or index < 1 or index > 8 then return "" end
    return "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. index .. ":" .. size .. ":" .. size .. ":0:0|t"
end

function Compat.FormatIcon(texturePath, size)
    if not texturePath or texturePath == "" then return "" end
    size = size or 14
    return "|T" .. tostring(texturePath) .. ":" .. size .. ":" .. size .. ":0:0:64:64:4:60:4:60|t"
end

-- Print helper
function Compat.Print(msg)
    local prefix = "|cff0cd29f[FRT]|r "
    if _G.DEFAULT_CHAT_FRAME and _G.DEFAULT_CHAT_FRAME.AddMessage then
        _G.DEFAULT_CHAT_FRAME:AddMessage(prefix .. tostring(msg or ""))
    else
        print(prefix .. tostring(msg or ""))
    end
end

-- Announce channel definitions (shared by RaidCheck & RosterUI)
Compat.ANNOUNCE_CHANNELS = {
    { key = "AUTO",         labelZH = "自动 (团队/小队)", labelEN = "Auto (Raid/Party)" },
    { key = "RAID",         labelZH = "团队频道",         labelEN = "Raid" },
    { key = "RAID_WARNING", labelZH = "团队警报 (RW)",    labelEN = "Raid Warning" },
    { key = "PARTY",        labelZH = "小队频道",         labelEN = "Party" },
    { key = "GUILD",        labelZH = "公会频道",         labelEN = "Guild" },
    { key = "OFFICER",      labelZH = "官员频道",         labelEN = "Officer" },
    { key = "SAY",          labelZH = "说 (Say)",         labelEN = "Say" },
    { key = "SELF",         labelZH = "仅自己可见",       labelEN = "Self Only" },
}

function Compat.GetChannelLabel(channelKey)
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    for i = 1, #Compat.ANNOUNCE_CHANNELS do
        local ch = Compat.ANNOUNCE_CHANNELS[i]
        if ch.key == channelKey then
            return isZH and ch.labelZH or ch.labelEN
        end
    end
    return isZH and "自动 (团队/小队)" or "Auto (Raid/Party)"
end

-- Split long player name lists into <= maxBytes chat lines (safe for WoW's 255-byte limit)
function Compat.ChunkNames(prefix, names, maxBytes)
    maxBytes = maxBytes or 225
    local lines = {}
    if not names or #names == 0 then return lines end
    local cur = prefix
    for i = 1, #names do
        local nm = tostring(names[i])
        local sep = (cur == prefix) and "" or ", "
        if #cur + #sep + #nm > maxBytes and cur ~= prefix then
            lines[#lines + 1] = cur
            cur = prefix .. nm
        else
            cur = cur .. sep .. nm
        end
    end
    if cur ~= prefix then
        lines[#lines + 1] = cur
    end
    return lines
end

local function SanitizeChatLine(msg)
    local s = tostring(msg or "")
    s = s:gsub("[\r\n]+", " ")
    s = s:gsub("|", "/")
    s = s:match("^%s*(.-)%s*$") or ""
    return s
end

local function RawSendChat(msg, chatType)
    if _G.C_ChatInfo and type(_G.C_ChatInfo.SendChatMessage) == "function" then
        local ok = pcall(_G.C_ChatInfo.SendChatMessage, msg, chatType)
        return ok
    elseif type(_G.SendChatMessage) == "function" then
        local ok = pcall(_G.SendChatMessage, msg, chatType)
        return ok
    end
    return false
end

function Compat.SendChatLines(channelKey, lines)
    if type(lines) ~= "table" or #lines == 0 then return false end
    local key = (type(channelKey) == "string" and channelKey:upper()) or "AUTO"
    local resolved = nil

    if key == "SELF" or key == "PRINT" then
        resolved = nil
    elseif key == "AUTO" then
        if IsInRaid() then resolved = "RAID"
        elseif IsInGroup() then resolved = "PARTY" end
    elseif key == "RAID" then
        if IsInRaid() then resolved = "RAID"
        elseif IsInGroup() then resolved = "PARTY" end
    elseif key == "RAID_WARNING" then
        if IsInRaid() and Compat.IsLeaderOrAssist() then resolved = "RAID_WARNING"
        elseif IsInRaid() then resolved = "RAID"
        elseif IsInGroup() then resolved = "PARTY" end
    elseif key == "PARTY" then
        if IsInGroup() then resolved = "PARTY" end
    elseif key == "GUILD" then
        if IsInGuild() then resolved = "GUILD" end
    elseif key == "OFFICER" then
        if IsInGuild() then resolved = "OFFICER" end
    elseif key == "SAY" then
        if not Compat.IsChatRestricted() and not Compat.InCombat() then
            resolved = "SAY"
        end
    end

    if not resolved then
        for i = 1, #lines do
            local cleanLine = SanitizeChatLine(lines[i])
            if cleanLine ~= "" then
                Compat.Print(cleanLine)
            end
        end
        return true
    end

    for i = 1, #lines do
        local cleanLine = SanitizeChatLine(lines[i])
        if cleanLine ~= "" then
            if not RawSendChat(cleanLine, resolved) then
                Compat.Print(cleanLine)
            end
        end
    end
    return true
end

-- Copy text to chat / popup helper
function Compat.TimeNow()
    return (_G.GetTime and _G.GetTime()) or 0
end

function Compat.EpochNow()
    return (_G.time and _G.time()) or 0
end

-- UTF-8 safe truncation by visual display width (ASCII=1, CJK/3-4 byte=2)
function Compat.TruncateUTF8(str, maxWidth)
    if type(str) ~= "string" then return "" end
    maxWidth = tonumber(maxWidth) or 10
    if maxWidth <= 0 then return "" end
    local len = #str
    local i = 1
    local width = 0
    while i <= len do
        local b = byte(str, i)
        local charLen = 1
        local charW = 1
        if b >= 240 then
            charLen = 4
            charW = 2
        elseif b >= 224 then
            charLen = 3
            charW = 2
        elseif b >= 192 then
            charLen = 2
            charW = 1
        end
        if width + charW > maxWidth then
            return sub(str, 1, i - 1) .. ".."
        end
        width = width + charW
        i = i + charLen
    end
    return str
end
