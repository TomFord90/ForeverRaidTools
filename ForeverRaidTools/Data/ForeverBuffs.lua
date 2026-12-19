local _, FRT = ...

local ForeverBuffs = {}
FRT.ForeverBuffs = ForeverBuffs

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

ForeverBuffs.RAID_BUFFS = {
    {
        id = "paladin_blessings",
        nameZH = "强效祝福 (王者/力量/智慧)",
        nameEN = "Greater Blessings (Kings/Might/Wis)",
        noteZH = "2~3名圣骑士可满覆盖全团",
        noteEN = "2-3 Paladins cover the entire raid",
        check = function(counts)
            local n = counts.classes.PALADIN or 0
            if n >= 3 then return "ok", P(n .. "名圣骑", n .. " Pal") end
            if n == 2 then return "ok", P("2名圣骑(精简)", "2 Pal (Core)") end
            if n == 1 then return "warn", P("仅1名圣骑(缺2种)", "1 Pal (Miss 2)") end
            return "miss", P("缺圣骑士", "No Paladin")
        end,
    },
    {
        id = "fortitude_spirit",
        nameZH = "真言术：韧 / 精神",
        nameEN = "Fortitude / Divine Spirit",
        noteZH = "全团生效",
        noteEN = "Raid-wide",
        check = function(counts)
            local n = counts.classes.PRIEST or 0
            if n >= 1 then return "ok", P(n .. "名牧师", n .. " Pri") end
            return "miss", P("缺牧师", "No Priest")
        end,
    },
    {
        id = "mark_of_wild",
        nameZH = "野性赐福 (爪子)",
        nameEN = "Gift of the Wild (Mark)",
        noteZH = "全团生效",
        noteEN = "Raid-wide",
        check = function(counts)
            local n = counts.classes.DRUID or 0
            if n >= 1 then return "ok", P(n .. "名德鲁伊", n .. " Dru") end
            return "miss", P("缺德鲁伊", "No Druid")
        end,
    },
    {
        id = "arcane_brilliance",
        nameZH = "奥术光辉 (智力)",
        nameEN = "Arcane Brilliance (Int)",
        noteZH = "全团生效",
        noteEN = "Raid-wide",
        check = function(counts)
            local n = counts.classes.MAGE or 0
            if n >= 1 then return "ok", P(n .. "名法师", n .. " Mage") end
            return "miss", P("缺法师", "No Mage")
        end,
    },
    {
        id = "shaman_totems",
        nameZH = "风怒 / 优雅 / 大地图腾",
        nameEN = "WF / Grace / Str Totems",
        noteZH = "无限服已改全团共享，2萨满最优",
        noteEN = "Raid-wide in Forever; 2 Shamans optimal",
        check = function(counts)
            local n = counts.classes.SHAMAN or 0
            if n >= 2 then return "ok", P(n .. "名萨满", n .. " Sha") end
            if n == 1 then return "warn", P("仅1名萨满", "1 Sha") end
            return "miss", P("缺萨满", "No Shaman")
        end,
    },
    {
        id = "battle_shout",
        nameZH = "战斗怒吼",
        nameEN = "Battle Shout",
        noteZH = "全团生效",
        noteEN = "Raid-wide",
        check = function(counts)
            local n = counts.classes.WARRIOR or 0
            if n >= 1 then return "ok", P(n .. "名战士", n .. " War") end
            return "miss", P("缺战士", "No Warrior")
        end,
    },
    {
        id = "trueshot_aura",
        nameZH = "强击光环",
        nameEN = "Trueshot Aura",
        noteZH = "射击猎天赋提供",
        noteEN = "Provided by MM Hunter",
        check = function(counts)
            local mm = counts.specs.HUNTER_MM or 0
            local h = counts.classes.HUNTER or 0
            if mm >= 1 then return "ok", P(mm .. "射击猎", mm .. " MM") end
            if h >= 1 then return "warn", P("有猎人(非射击)", "Hunter (not MM)") end
            return "miss", P("缺猎人", "No Hunter")
        end,
    },
    {
        id = "lotp_aura",
        nameZH = "兽群领袖 (3%物理暴击)",
        nameEN = "Leader of the Pack (3% Crit)",
        noteZH = "野德(熊/猫)提供",
        noteEN = "Provided by Bear/Cat Druid",
        check = function(counts)
            local n = (counts.specs.DRUID_BEAR or 0) + (counts.specs.DRUID_CAT or 0)
            if n >= 1 then return "ok", P(n .. "野德", n .. " Feral") end
            return "miss", P("缺熊/猫德", "No Feral")
        end,
    },
    {
        id = "moonkin_aura",
        nameZH = "枭兽光环 (3%法系暴击)",
        nameEN = "Moonkin Aura (3% Spell Crit)",
        noteZH = "鸟德提供",
        noteEN = "Provided by Balance Druid",
        check = function(counts)
            local n = counts.specs.DRUID_BALANCE or 0
            if n >= 1 then return "ok", P(n .. "鸟德", n .. " Bal") end
            return "miss", P("缺鸟德", "No Balance")
        end,
    },
}

ForeverBuffs.BOSS_DEBUFFS = {
    {
        id = "curse_elements",
        nameZH = "元素诅咒 (全法术易伤)",
        nameEN = "Curse of Elements",
        noteZH = "无限服已合并法术易伤",
        noteEN = "Merged spell vulnerability in Forever",
        check = function(counts)
            local n = counts.classes.WARLOCK or 0
            if n >= 1 then return "ok", P(n .. "术士", n .. " Lock") end
            return "miss", P("缺术士", "No Warlock")
        end,
    },
    {
        id = "sunder_armor",
        nameZH = "破甲 (战士/盗贼)",
        nameEN = "Armor Shread (Sunder/Expose)",
        noteZH = "同类护甲削减不叠加",
        noteEN = "Does not stack with same category",
        check = function(counts)
            local w = counts.classes.WARRIOR or 0
            local r = counts.classes.ROGUE or 0
            if w >= 1 then return "ok", P("战士破甲", "Warrior") end
            if r >= 1 then return "ok", P("盗贼破甲", "Rogue") end
            return "miss", P("缺战/贼", "No War/Rog")
        end,
    },
    {
        id = "faerie_fire_cor",
        nameZH = "精灵之火 / 鲁莽诅咒",
        nameEN = "Faerie Fire / CoR",
        noteZH = "无限服两者不叠加，有德时术士可腾诅咒",
        noteEN = "Exclusive in Forever; Druid frees Warlock curse",
        check = function(counts)
            local d = counts.classes.DRUID or 0
            local wl = counts.classes.WARLOCK or 0
            if d >= 1 and wl >= 1 then return "ok", P("德鲁伊(优)", "Druid (Best)") end
            if d >= 1 then return "ok", P("德鲁伊", "Druid") end
            if wl >= 1 then return "warn", P("术士鲁莽", "Warlock CoR") end
            return "miss", P("缺德/术", "No Dru/Lock")
        end,
    },
    {
        id = "ap_reduction",
        nameZH = "减攻强 (挫志/辩护)",
        nameEN = "AP Reduction (Demo/Vind)",
        noteZH = "同类减攻强共享格子",
        noteEN = "Shared slot category",
        check = function(counts)
            local w = counts.classes.WARRIOR or 0
            local b = counts.specs.DRUID_BEAR or 0
            local p = counts.specs.PALADIN_PROT or 0
            if w + b + p >= 1 then return "ok", P("已覆盖", "Covered") end
            return "miss", P("缺战/熊/防骑", "Missing")
        end,
    },
}

function ForeverBuffs.RefreshLocale()
    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    for _, b in ipairs(ForeverBuffs.RAID_BUFFS) do
        b.name = isZH and b.nameZH or b.nameEN
        b.note = isZH and b.noteZH or b.noteEN
    end
    for _, d in ipairs(ForeverBuffs.BOSS_DEBUFFS) do
        d.name = isZH and d.nameZH or d.nameEN
        d.note = isZH and d.noteZH or d.noteEN
    end
end
ForeverBuffs.RefreshLocale()

local function ExtractCounts(groups, assignments)
    local counts = {
        total = 0,
        tanks = 0,
        healers = 0,
        dps = 0,
        melee = 0,
        ranged = 0,
        classes = {},
        specs = {},
        partyManaSpring = {},
        partyNeedsMana = {},
    }
    local SpecRules = FRT.SpecRules

    for g = 1, #groups do
        local hasShaman = false
        local manaUsers = 0
        local groupSlots = groups[g].slots or {}
        for s = 1, 5 do
            local slotIdx = (g - 1) * 5 + s
            local assigned = assignments and assignments[slotIdx]
            local slot = groupSlots[s]

            local classToken, specKey, role, position
            if assigned and assigned.member then
                local m = assigned.member
                classToken = m.class
                specKey = m.specKey
                role = m.role
                position = m.position
            elseif type(slot) == "table" and slot.kind then
                if slot.kind == "spec" then
                    local info = SpecRules.GetSpecInfo(slot.value)
                    if info then
                        classToken = info.class
                        specKey = info.key
                        role = info.role
                        position = info.position
                    end
                elseif slot.kind == "class" then
                    classToken = slot.value
                    role = (classToken == "PRIEST" or classToken == "PALADIN" or classToken == "SHAMAN" or classToken == "DRUID") and nil or "DAMAGER"
                    if classToken == "MAGE" or classToken == "WARLOCK" or classToken == "HUNTER" then
                        position = "RANGED"
                    elseif classToken == "ROGUE" or classToken == "WARRIOR" then
                        position = "MELEE"
                    end
                elseif slot.kind == "role" then
                    if slot.value == "TANK" then
                        role = "TANK"; position = "MELEE"
                    elseif slot.value == "HEALER" then
                        role = "HEALER"; position = "RANGED"
                    elseif slot.value == "MELEE" then
                        role = "DAMAGER"; position = "MELEE"
                    elseif slot.value == "RANGED" then
                        role = "DAMAGER"; position = "RANGED"
                    else
                        role = "DAMAGER"
                    end
                end
            end

            if classToken or role then
                counts.total = counts.total + 1
                if role == "TANK" then counts.tanks = counts.tanks + 1
                elseif role == "HEALER" then counts.healers = counts.healers + 1
                elseif role == "DAMAGER" then counts.dps = counts.dps + 1 end
                if position == "MELEE" then counts.melee = counts.melee + 1
                elseif position == "RANGED" then counts.ranged = counts.ranged + 1 end
                if classToken then
                    counts.classes[classToken] = (counts.classes[classToken] or 0) + 1
                    if classToken == "SHAMAN" then hasShaman = true end
                    if classToken == "PRIEST" or classToken == "MAGE" or classToken == "WARLOCK"
                        or classToken == "PALADIN" or classToken == "SHAMAN" or classToken == "HUNTER"
                        or (classToken == "DRUID" and (specKey == "DRUID_REST" or specKey == "DRUID_BALANCE")) then
                        manaUsers = manaUsers + 1
                    end
                end
                if specKey then
                    counts.specs[specKey] = (counts.specs[specKey] or 0) + 1
                end
            end
        end
        counts.partyManaSpring[g] = hasShaman
        counts.partyNeedsMana[g] = manaUsers >= 2
    end

    return counts
end

function ForeverBuffs.EvaluateComposition(groups, assignments)
    groups = groups or {}
    local counts = ExtractCounts(groups, assignments)
    local buffs, debuffs, missing = {}, {}, {}

    for i = 1, #ForeverBuffs.RAID_BUFFS do
        local b = ForeverBuffs.RAID_BUFFS[i]
        local status, detail = b.check(counts)
        buffs[#buffs + 1] = { id = b.id, name = b.name, note = b.note, status = status, detail = detail }
        if status == "miss" then missing[#missing + 1] = b.name end
    end

    for i = 1, #ForeverBuffs.BOSS_DEBUFFS do
        local d = ForeverBuffs.BOSS_DEBUFFS[i]
        local status, detail = d.check(counts)
        debuffs[#debuffs + 1] = { id = d.id, name = d.name, note = d.note, status = status, detail = detail }
        if status == "miss" then missing[#missing + 1] = d.name end
    end

    local manaWarnings = {}
    for g = 1, #groups do
        if counts.partyNeedsMana[g] and not counts.partyManaSpring[g] then
            local gt = groups[g].title or P(g .. "队", "Group " .. g)
            manaWarnings[#manaWarnings + 1] = gt .. P("缺法力之泉(萨满)", " missing Mana Spring (Shaman)")
        end
    end

    return {
        counts = counts,
        buffs = buffs,
        debuffs = debuffs,
        missing = missing,
        manaWarnings = manaWarnings,
    }
end

function ForeverBuffs.BuildGapAnnouncement(report, templateName)
    if not report then return "" end
    local parts = {}
    local prefix = "[FRT " .. (templateName or P("阵容", "Roster")) .. "] "
    local c = report.counts
    parts[#parts + 1] = P(
        "当前配置 " .. c.total .. "人 (" .. c.tanks .. "T/" .. c.healers .. "N/" .. c.dps .. "DPS)",
        "Comp " .. c.total .. " (" .. c.tanks .. "T/" .. c.healers .. "H/" .. c.dps .. "DPS)"
    )
    if #report.missing > 0 then
        parts[#parts + 1] = P("缺少增益: ", "Missing Buffs: ") .. table.concat(report.missing, P("、", ", "))
    else
        parts[#parts + 1] = P("核心全团增益已齐", "All core raid buffs covered")
    end
    if #report.manaWarnings > 0 then
        parts[#parts + 1] = P("小队提示: ", "Party Note: ") .. table.concat(report.manaWarnings, P("；", "; "))
    end
    return prefix .. table.concat(parts, " | ")
end
