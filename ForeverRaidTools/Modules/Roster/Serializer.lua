local _, FRT = ...

local Serializer = {}
FRT.Serializer = Serializer

local Compat = FRT.Compat

local MAGIC = "!FRT:TPL:v1:"

local function EscapeField(s)
    s = tostring(s or "")
    s = s:gsub("\\", "\\\\")
    s = s:gsub("|", "\\p")
    s = s:gsub(";", "\\s")
    s = s:gsub(",", "\\c")
    s = s:gsub("\n", "\\n")
    s = s:gsub("\r", "")
    return s
end

local function UnescapeField(s)
    s = tostring(s or "")
    s = s:gsub("\\n", "\n")
    s = s:gsub("\\c", ",")
    s = s:gsub("\\s", ";")
    s = s:gsub("\\p", "|")
    s = s:gsub("\\\\", "\\")
    return s
end

local function SplitEscaped(str, sep)
    local out = {}
    local cur = {}
    local i = 1
    local len = #str
    while i <= len do
        local ch = str:sub(i, i)
        if ch == "\\" and i < len then
            cur[#cur + 1] = ch .. str:sub(i + 1, i + 1)
            i = i + 2
        elseif ch == sep then
            out[#out + 1] = table.concat(cur)
            cur = {}
            i = i + 1
        else
            cur[#cur + 1] = ch
            i = i + 1
        end
    end
    out[#out + 1] = table.concat(cur)
    return out
end

local function EncodeSlot(slot)
    if type(slot) ~= "table" or not slot.kind or not slot.value then
        return ""
    end
    local k = slot.kind
    local code = (k == "spec" and "S") or (k == "class" and "C") or (k == "role" and "R") or (k == "player" and "P") or ""
    if code == "" then return "" end
    return code .. ":" .. EscapeField(slot.value)
end

local function DecodeSlot(token)
    if not token or token == "" then return nil end
    local code, val = token:match("^([SCRP]):(.*)$")
    if not code or not val or val == "" then return nil end
    local kind = (code == "S" and "spec") or (code == "C" and "class") or (code == "R" and "role") or (code == "P" and "player")
    return { kind = kind, value = UnescapeField(val) }
end

function Serializer.Encode(tpl)
    if type(tpl) ~= "table" then return nil, "模板数据无效" end
    local groupParts = {}
    local groups = tpl.groups or {}
    for g = 1, #groups do
        local grp = groups[g]
        local slotParts = {}
        local slots = grp.slots or {}
        for s = 1, 5 do
            slotParts[s] = EncodeSlot(slots[s])
        end
        groupParts[g] = EscapeField(grp.title or (g .. "队")) .. "," .. table.concat(slotParts, ",")
    end

    local raw = table.concat({
        EscapeField(tpl.name or "导入模板"),
        tostring(tonumber(tpl.size) or (#groups * 5)),
        EscapeField(tpl.tag or "自定义"),
        EscapeField(tpl.desc or ""),
        table.concat(groupParts, ";"),
    }, "|")

    local sum = Compat.Checksum(raw)
    local payload = sum .. "|" .. raw

    local ld = Compat.GetLibDeflate()
    if ld and ld.CompressDeflate and ld.EncodeForPrint then
        local comp = ld:CompressDeflate(payload, { level = 5 })
        if comp then
            return MAGIC .. "Z" .. ld:EncodeForPrint(comp)
        end
    end

    return MAGIC .. "B" .. Compat.Base64Encode(payload)
end

function Serializer.Decode(encoded)
    if type(encoded) ~= "string" then
        return nil, "输入内容不是字符串"
    end
    encoded = encoded:match("^%s*(.-)%s*$")
    if encoded:sub(1, #MAGIC) ~= MAGIC then
        return nil, "格式不匹配（需以 " .. MAGIC .. " 开头）"
    end

    local mode = encoded:sub(#MAGIC + 1, #MAGIC + 1)
    local body = encoded:sub(#MAGIC + 2)
    local payload

    if mode == "Z" then
        local ld = Compat.GetLibDeflate()
        if not ld or not ld.DecodeForPrint or not ld.DecompressDeflate then
            return nil, "当前环境缺少 LibDeflate，无法解压 Z 格式字符串"
        end
        local dec = ld:DecodeForPrint(body)
        payload = dec and ld:DecompressDeflate(dec)
    elseif mode == "B" then
        payload = Compat.Base64Decode(body)
    else
        return nil, "未知编码版本标记"
    end

    if not payload or payload == "" then
        return nil, "解码失败，字符串可能已损坏或被截断"
    end

    local sum, raw = payload:match("^([0-9A-Fa-f]+)|(.*)$")
    if not sum or not raw or Compat.Checksum(raw) ~= sum:upper() then
        return nil, "校验和失败，字符串可能不完整"
    end

    local fields = SplitEscaped(raw, "|")
    if #fields < 5 then
        return nil, "模板字段不完整"
    end

    local name = UnescapeField(fields[1])
    local size = tonumber(fields[2]) or 10
    local tag = UnescapeField(fields[3])
    local desc = UnescapeField(fields[4])
    local grpRawList = SplitEscaped(fields[5], ";")

    local groups = {}
    for g = 1, #grpRawList do
        if grpRawList[g] ~= "" then
            local parts = SplitEscaped(grpRawList[g], ",")
            local title = UnescapeField(parts[1] or (g .. "队"))
            local slots = {}
            for s = 1, 5 do
                slots[s] = DecodeSlot(parts[s + 1])
            end
            groups[#groups + 1] = { title = title, slots = slots }
        end
    end

    if #groups == 0 then
        return nil, "模板不包含任何小队"
    end

    return {
        id = FRT.DB and FRT.DB:GenerateTemplateId() or ("imp_" .. tostring(Compat.EpochNow())),
        name = name ~= "" and name or "导入模板",
        size = size,
        tag = tag ~= "" and tag or "导入",
        desc = desc,
        isBuiltin = false,
        groups = groups,
        createdAt = Compat.EpochNow(),
        updatedAt = Compat.EpochNow(),
    }
end
