local _, FRT = ...

local Locale = {}
FRT.Locale = Locale

local function GetClientLocale()
    if type(_G.GetLocale) == "function" then
        local ok, loc = pcall(_G.GetLocale)
        if ok and type(loc) == "string" and loc ~= "" then
            return loc
        end
    end
    return "enUS"
end

function Locale:ResolveLocale(override)
    if override == "zhCN" or override == "enUS" then
        return override
    end
    local loc = GetClientLocale()
    if loc == "zhCN" or loc == "zhTW" then
        return "zhCN"
    end
    return "enUS"
end

function Locale:GetClientLocale()
    return GetClientLocale()
end

Locale.current = Locale:ResolveLocale(nil)

function Locale:IsChinese()
    return self.current == "zhCN"
end

function Locale:Pick(zh, en)
    if self.current == "zhCN" then
        return zh
    end
    return en
end

local STRINGS = {
    zhCN = {
        -- General / Common
        OK = "确定",
        CANCEL = "取消",
        CLOSE = "关闭",
        SAVE = "保存",
        DELETE = "删除",
        DUPLICATE = "复制",
        EXPORT = "导出",
        IMPORT = "导入",
        SHARE = "分享",
        CLEAR = "清空",
        RESET = "重置",
        SEARCH = "搜索",
        ALL = "全部",
        UNKNOWN = "未知",
        NONE = "无",
        EMPTY = "空",
        ENABLE = "启用",
        RELOAD_UI = "重载界面",
        UNLOCK_FLOAT = "解锁浮窗",
        SCAN_SPEC = "扫专精",
        GROUP_PREFIX = "队",

        -- Sections
        SEC_CORE = "核心工具",
        SEC_PREP = "团本筹备",
        SEC_RECORDS = "记录与辅助",
        SEC_SYSTEM = "系统",

        -- Page titles
        PAGE_ROSTER = "阵容设置",
        PAGE_NOTE = "战术笔记",
        PAGE_CHECK = "战前检查",
        PAGE_MARKS = "标记条",
        PAGE_INVITE = "邀请与组队",
        PAGE_LOGS = "考勤与日志",
        PAGE_FIGHTLOG = "战斗分析",
        PAGE_PREP = "消耗品采购",
        PAGE_SKILLS = "技能等级检查",
        PAGE_SETTINGS = "外观与配置",

        -- MainFrame
        BRAND_SUB = "无限服团本管理 · v",
        SEARCH_MODULE = "搜索模块...",
        TIP_SCAN_SPEC = "脱战刷新当前团队成员的专精与职责信息",
        TIP_UNLOCK = "开启浮窗拖拽与吸附对齐模式",
        MSG_SCAN_STARTED = "已发起全团专精扫描，共 %s 人。",

        -- Init / Slash
        MSG_LOADED = "v%s 已加载（无限服专用）。输入 |cff0cd29f/frt|r 打开设置界面，|cff0cd29f/frt unlock|r 解锁浮窗，|cff0cd29f/frt setup|r 打开设置导引。",
        MSG_ROSTER_NOT_READY = "阵容模块尚未就绪。",
        HELP_HEADER = "指令列表：",
        HELP_MAIN = "  /frt - 打开/关闭主界面",
        HELP_ROSTER = "  /frt roster - 阵容设置",
        HELP_NOTE = "  /frt note - 战术笔记",
        HELP_RC = "  /frt rc - 战前检查",
        HELP_BUFFS = "  /frt buffs - Buff 职责分配（祝福/图腾/光环/诅咒）",
        HELP_RCPOPUP = "  /frt rcpopup - 预览/打开就位确认检查弹窗",
        HELP_MARKS = "  /frt marks - 标记条设置",
        HELP_PULL = "  /frt pull [秒] - 发起开怪倒计时",
        HELP_INVITE = "  /frt invite - 邀请与组队",
        HELP_LOGS = "  /frt logs - 考勤与日志",
        HELP_FIGHTLOG = "  /frt fight - 打开游戏内战斗分析器",
        HELP_PREP = "  /frt prep - 打开消耗品采购与拍卖行成本页",
        HELP_SKILLS = "  /frt skills - 技能等级检查（排查未学满/未学技能与登录提醒）",
        HELP_UNLOCK = "  /frt unlock - 进入/退出浮窗解锁模式",
        HELP_SCAN = "  /frt scan - 强制重新扫描全团天赋专精",
        HELP_MOCK = "  /frt mock [10|20|40|shuffle|off] - 开启/打乱/退出模拟团队测试",
        HELP_APPLY = "  /frt apply <模板名> - 按模板自动匹配并分队",
        HELP_SETUP = "  /frt setup - 重新打开首次设置导引",
        HELP_CHANGELOG = "  /frt changelog - 查看插件更新日志",

        -- UnlockMode
        UNLOCK_BANNER = "解锁模式已开启 · 拖动浮窗调整位置",
        UNLOCK_DONE = "完成锁定",
        UNLOCK_HINT = "拖动移动 · 点击打开设置",
        QUICKBAR_TITLE = "FRT 阵容快捷条",
        QUICKBAR_APPLY = "分队",
        QUICKBAR_PANEL = "面板",
        MSG_UNLOCK_COMBAT = "战斗中无法开启浮窗解锁模式。",

        -- Raids
        RAID_BARROW_DEEPS = "深穴",
        RAID_BARROW_DEEPS_FULL = "深穴 (10人)",
        RAID_HYJAL = "海加尔峰",
        RAID_HYJAL_FULL = "海加尔峰 (20人)",
        RAID_ONYXIA = "奥妮克希亚",
        RAID_ONYXIA_FULL = "奥妮克希亚 (40人)",

        -- RosterUI
        TAB_CURRENT = "当前阵容与分队",
        TAB_BUILTINS = "通用模板",
        TAB_CUSTOM = "我的模板",
        TAB_RULES = "专精识别规则",
        ROSTER_CUR_TPL = "当前模板:",
        ROSTER_PICK_TPL = "选择模板...",
        ROSTER_PREFIX_BUILTIN = "[通用] ",
        ROSTER_PREFIX_CUSTOM = "[我的] ",
        ROSTER_SCAN_HINT = "点击「刷新专精」读取全团天赋点数与职责",
        ROSTER_BTN_SCAN = "刷新专精",
        ROSTER_BTN_PREVIEW = "重新匹配预览",
        ROSTER_BTN_APPLY = "一键应用分队",
        ROSTER_BTN_CAPTURE = "捕获当前团队",
        ROSTER_BTN_SAVE = "保存修改",
        ROSTER_BTN_MOCK = "模拟测试",
        ROSTER_BTN_ANNOUNCE = "缺口通报",
        ROSTER_SORT_NATIVE_SLOT = "原生组内排位(1-5)",
        ROSTER_MOCK_HEADER = "— 离线模拟测试 —",
        ROSTER_MOCK_10 = "开启 10人模拟团",
        ROSTER_MOCK_20 = "开启 20人模拟团",
        ROSTER_MOCK_40 = "开启 40人模拟团",
        ROSTER_MOCK_SHUFFLE = "随机打乱模拟小队",
        ROSTER_MOCK_OFF = "退出模拟模式",
        ROSTER_TAB_POOL = "成员池",
        ROSTER_TAB_BUFFS = "Buff 审计",
        ROSTER_SEARCH_BOSS = "搜索 Boss / 机制...",
        ROSTER_BTN_LOAD = "直接加载",
        ROSTER_BTN_COPY_MINE = "复制为我的",
        ROSTER_BTN_NEW = "+ 新建空白模板",
        ROSTER_BTN_IMPORT = "导入字符串",
        ROSTER_BTN_EDIT_APPLY = "编辑/应用",
        ROSTER_CUSTOM_EMPTY = "还没有自定义模板。点击上方「新建空白模板」、「捕获当前团队」或从「通用模板」复制一份。",

        -- RaidCheck
        RC_TAB_STATUS = "状态检查",
        RC_TAB_ASSIGN = "职责分配",
        RC_BTN_SCAN = "立即检查",
        RC_BTN_READY = "发起就位确认",
        RC_BTN_ANNOUNCE = "通报缺项",
        RC_ONLY_MISSING = "仅看缺项",
        RC_COL_MEMBER = "成员 (小队)",
        RC_COL_FLASK = "合剂",
        RC_COL_ELIXIR = "药剂",
        RC_COL_FOOD = "食物",
        RC_ANN_PREFIX = "[FRT 战前检查] ",
        RC_ANN_ALL_OK = "全员合剂与食物已齐！",
        RC_ANN_MISS_FLASK = "缺合剂",
        RC_ANN_MISS_ELIXIR = "缺药剂",
        RC_ANN_MISS_FOOD = "缺食物",
        RC_POPUP_TITLE = "战前就位确认",
        RC_POPUP_TOGGLE = "就位弹窗(团长/A)",
        RC_AUTO_ANNOUNCE = "就位时自动通报缺项",
        RC_POPUP_PREVIEW = "就位弹窗",
        RC_POPUP_ONLY_ISSUE = "仅看缺项/未就位",
        RC_POPUP_OPEN_FULL = "完整面板",
        RC_POPUP_LIVE = "就位确认中",
        RC_POPUP_DONE = "就位确认已结束",
        RC_POPUP_PREVIEW_TAG = "预览模式",
        RC_POPUP_ALL_GOOD = "全员就位且已勾选项目齐全！",

        -- BuffAssign
        BA_BTN_AUTO = "自动按职责分配",
        BA_BTN_ANNOUNCE = "通报分配",
        BA_BTN_TO_NOTE = "写入战术笔记",
        BA_UNASSIGNED = "未分配",
        BA_NO_MEMBER = "团队中无可用职业",
        BA_CLEAR_SLOT = "清除分配",

        -- Settings
        SET_SEC_LANG = "语言设置",
        SET_LANG_TITLE = "界面语言",
        SET_LANG_SUB = "默认自动跟随客户端语言（当前：%s）",
        SET_LANG_AUTO = "自动跟随客户端",
        SET_LANG_ZH = "简体中文",
        SET_LANG_EN = "English",
        SET_LANG_CHANGED = "语言设置已保存，请点击「重载界面」生效。",
        SET_SEC_THEME = "界面主题与 EllesmereUI 联动",
        SET_THEME_PRESET = "主题强调色",
        SET_THEME_PRESET_SUB = "切换主界面激活指示条、开关与按钮的高亮色",
        SET_THEME_SYNC = "自动同步 EllesmereUI 主题色",
        SET_SEC_HUD = "浮窗与快捷条",
        SET_QB_ENABLE = "显示 FRT 阵容快捷条",
        SET_QB_SUB = "屏幕上常驻的轻量小条，可一键扫专精/应用当前模板/打开主界面",
        SET_UNLOCK_TITLE = "进入解锁模式",
        SET_UNLOCK_SUB = "拖动屏幕上的浮窗并按 4px 网格对齐",
        SET_SEC_AUTO = "自动化扫描偏好",
        SET_AUTO_OPEN = "打开阵容页时自动扫描全团专精",
        SET_AUTO_OPEN_SUB = "脱战状态下打开主界面阵容页时自动发起未缓存成员扫描",
        SET_AUTO_ROSTER = "进团/换人时自动补充扫描",
        SET_AUTO_ROSTER_SUB = "监听 GROUP_ROSTER_UPDATE 防抖 2 秒后自动扫描新进团成员",
        SET_SEC_MAINT = "维护与导引",
        SET_WIZARD_TITLE = "重新运行首次设置导引",
        SET_WIZARD_SUB = "重新选择语言、主题、默认团本模板与常用浮窗开关",
        SET_WIZARD_BTN = "打开导引",
        SET_CLEAR_MANUAL = "清除手动专精锁定",
        SET_CLEAR_MANUAL_SUB = "清除所有右键临时指定的专精锁定，全部恢复为自动识别",
        SET_CLEAR_MANUAL_BTN = "全部清除",
        SET_RESET_UI = "重置外观与浮窗位置",
        SET_RESET_UI_SUB = "不会删除你的自定义阵容模板与识别规则",
        SET_RESET_UI_BTN = "重置界面",

        -- Setup Wizard
        WIZ_TITLE = "ForeverRaidTools 首次设置导引",
        WIZ_SKIP = "跳过导引",
        WIZ_PREV = "上一步",
        WIZ_NEXT = "下一步",
        WIZ_FINISH = "完成并打开主界面",
        WIZ_FINISH_RELOAD = "保存并重载界面",
        WIZ_TRY_MOCK = "进入 20人模拟体验",
        WIZ_STEP1_TITLE = "1. 选择语言与主题外观",
        WIZ_STEP1_DESC = "插件默认自动读取游戏客户端语言，并可自动同步 EllesmereUI 配色。",
        WIZ_STEP2_TITLE = "2. 选择主力团本与默认模板",
        WIZ_STEP2_DESC = "选择你最常打的团队副本，插件将设为默认加载模板（随时可切换）。",
        WIZ_STEP3_TITLE = "3. 启用常用浮窗与自动化",
        WIZ_STEP3_DESC = "开关会实时生效，之后可在主界面或 /frt unlock 中随时调整位置。",
        WIZ_STEP4_TITLE = "4. 一切就绪，祝开荒顺利！",
        WIZ_STEP4_DESC = "以下是你的初始配置摘要与常用指令：",

        -- Minimap & Blizzard Options
        MM_TIP_LEFT = "左键：打开 / 关闭主界面",
        MM_TIP_RIGHT = "右键：快捷菜单",
        MM_TIP_SHIFT = "Shift + 左键：解锁 / 锁定浮窗",
        MM_TIP_DRAG = "拖拽：调整小地图按钮位置",
        MM_HIDE = "隐藏小地图按钮",
        SET_MM_ENABLE = "显示小地图按钮",
        SET_MM_SUB = "在小地图边缘显示 ForeverRaidTools 快捷图标",
        SET_MM_LOCK = "锁定小地图按钮位置",
        SET_MM_LOCK_SUB = "锁定后防止误拖小地图按钮",
        BLIZZ_OPEN_MAIN = "打开主界面",
        BLIZZ_DESC = "面向《魔兽世界：无限》的团本阵容模板、天赋专精自动分队与团本实用工具。",
        BLIZZ_QUICK_SETTINGS = "常用开关",
        BLIZZ_COMMANDS = "常用指令",
        CL_TITLE = "ForeverRaidTools 更新日志",
        CL_AUTO_SHOW = "版本更新后自动弹出",
        CL_OPEN_MAIN = "打开主界面",
        CL_GOT_IT = "知道了",
        SET_CL_AUTO = "版本更新时自动弹出更新日志",
        SET_CL_AUTO_SUB = "检测到新版本号时，登录脱战后自动弹出一次更新说明",
        SET_CL_VIEW = "查看更新日志",
        SET_CL_VIEW_SUB = "查看当前与历史版本的更新内容",
        SET_CL_VIEW_BTN = "查看日志",
    },
    enUS = {
        -- General / Common
        OK = "OK",
        CANCEL = "Cancel",
        CLOSE = "Close",
        SAVE = "Save",
        DELETE = "Delete",
        DUPLICATE = "Copy",
        EXPORT = "Export",
        IMPORT = "Import",
        SHARE = "Share",
        CLEAR = "Clear",
        RESET = "Reset",
        SEARCH = "Search",
        ALL = "All",
        UNKNOWN = "Unknown",
        NONE = "None",
        EMPTY = "Empty",
        ENABLE = "Enable",
        RELOAD_UI = "Reload UI",
        UNLOCK_FLOAT = "Unlock HUD",
        SCAN_SPEC = "Scan",
        GROUP_PREFIX = "G",

        -- Sections
        SEC_CORE = "CORE TOOLS",
        SEC_PREP = "RAID PREP",
        SEC_RECORDS = "LOGS & UTILITY",
        SEC_SYSTEM = "SYSTEM",

        -- Page titles
        PAGE_ROSTER = "Roster Setup",
        PAGE_NOTE = "Tactical Note",
        PAGE_CHECK = "Raid Check",
        PAGE_MARKS = "Marks Bar",
        PAGE_INVITE = "Invite Tools",
        PAGE_LOGS = "Logs & Roster",
        PAGE_FIGHTLOG = "Fight Log",
        PAGE_PREP = "Consumables",
        PAGE_SKILLS = "Skill Ranks",
        PAGE_SETTINGS = "Appearance",

        -- MainFrame
        BRAND_SUB = "WoW Forever Raid Suite | v",
        SEARCH_MODULE = "Search module...",
        TIP_SCAN_SPEC = "Refresh talent specs and roles for the current raid (out of combat)",
        TIP_UNLOCK = "Enter HUD drag & 4px snap-align mode",
        MSG_SCAN_STARTED = "Started raid spec scan for %s member(s).",

        -- Init / Slash
        MSG_LOADED = "v%s loaded (WoW Forever). Type |cff0cd29f/frt|r to open, |cff0cd29f/frt unlock|r to move HUD, |cff0cd29f/frt setup|r for wizard.",
        MSG_ROSTER_NOT_READY = "Roster module is not ready yet.",
        HELP_HEADER = "Commands:",
        HELP_MAIN = "  /frt - Toggle main window",
        HELP_ROSTER = "  /frt roster - Roster setup",
        HELP_NOTE = "  /frt note - Tactical note",
        HELP_RC = "  /frt rc - Raid check",
        HELP_BUFFS = "  /frt buffs - Buff & totem assignments",
        HELP_RCPOPUP = "  /frt rcpopup - Open/preview Ready Check audit popup",
        HELP_MARKS = "  /frt marks - Marks bar settings",
        HELP_PULL = "  /frt pull [sec] - Start pull countdown",
        HELP_INVITE = "  /frt invite - Invite tools",
        HELP_LOGS = "  /frt logs - Attendance & combat logs",
        HELP_FIGHTLOG = "  /frt fight - Open in-game fight analyzer",
        HELP_PREP = "  /frt prep - Open Consumables & AH Planner",
        HELP_SKILLS = "  /frt skills - Check unlearned max-rank spells & login alert",
        HELP_UNLOCK = "  /frt unlock - Toggle HUD unlock mode",
        HELP_SCAN = "  /frt scan - Force rescan raid talent specs",
        HELP_MOCK = "  /frt mock [10|20|40|shuffle|off] - Offline mock raid test",
        HELP_APPLY = "  /frt apply <name> - Auto-match and sort by template",
        HELP_SETUP = "  /frt setup - Re-run first-time setup wizard",
        HELP_CHANGELOG = "  /frt changelog - View addon changelog",

        -- UnlockMode
        UNLOCK_BANNER = "Unlock Mode Active - Drag HUD frames to move",
        UNLOCK_DONE = "Lock HUD",
        UNLOCK_HINT = "Drag to move - Click for settings",
        QUICKBAR_TITLE = "FRT Quick Bar",
        QUICKBAR_APPLY = "Sort",
        QUICKBAR_PANEL = "Open",
        MSG_UNLOCK_COMBAT = "Cannot enter unlock mode in combat.",

        -- Raids
        RAID_BARROW_DEEPS = "Barrow Deeps",
        RAID_BARROW_DEEPS_FULL = "Barrow Deeps (10m)",
        RAID_HYJAL = "Hyjal Summit",
        RAID_HYJAL_FULL = "Hyjal Summit (20m)",
        RAID_ONYXIA = "Onyxia's Lair",
        RAID_ONYXIA_FULL = "Onyxia's Lair (40m)",

        -- RosterUI
        TAB_CURRENT = "Current Roster",
        TAB_BUILTINS = "Built-in Templates",
        TAB_CUSTOM = "My Templates",
        TAB_RULES = "Spec Rules",
        ROSTER_CUR_TPL = "Template:",
        ROSTER_PICK_TPL = "Select template...",
        ROSTER_PREFIX_BUILTIN = "[Preset] ",
        ROSTER_PREFIX_CUSTOM = "[Mine] ",
        ROSTER_SCAN_HINT = "Click Scan Specs to read raid talents & roles",
        ROSTER_BTN_SCAN = "Scan Specs",
        ROSTER_BTN_PREVIEW = "Re-match",
        ROSTER_BTN_APPLY = "Apply Sort",
        ROSTER_BTN_CAPTURE = "Capture Raid",
        ROSTER_BTN_SAVE = "Save",
        ROSTER_BTN_MOCK = "Mock Raid",
        ROSTER_BTN_ANNOUNCE = "Announce",
        ROSTER_SORT_NATIVE_SLOT = "Native 1-5 Order",
        ROSTER_MOCK_HEADER = "-- Offline Mock Test --",
        ROSTER_MOCK_10 = "Start 10m Mock Raid",
        ROSTER_MOCK_20 = "Start 20m Mock Raid",
        ROSTER_MOCK_40 = "Start 40m Mock Raid",
        ROSTER_MOCK_SHUFFLE = "Shuffle Mock Groups",
        ROSTER_MOCK_OFF = "Stop Mock Mode",
        ROSTER_TAB_POOL = "Pool",
        ROSTER_TAB_BUFFS = "Buff Audit",
        ROSTER_SEARCH_BOSS = "Search boss / mechanic...",
        ROSTER_BTN_LOAD = "Load",
        ROSTER_BTN_COPY_MINE = "Copy to Mine",
        ROSTER_BTN_NEW = "+ New Blank",
        ROSTER_BTN_IMPORT = "Import String",
        ROSTER_BTN_EDIT_APPLY = "Edit / Use",
        ROSTER_CUSTOM_EMPTY = "No custom templates yet. Click New Blank, Capture Raid, or copy from Built-in Templates.",

        -- RaidCheck
        RC_TAB_STATUS = "Buff Status",
        RC_TAB_ASSIGN = "Buff Assign",
        RC_BTN_SCAN = "Check Now",
        RC_BTN_READY = "Ready Check",
        RC_BTN_ANNOUNCE = "Announce Gaps",
        RC_ONLY_MISSING = "Missing Only",
        RC_COL_MEMBER = "Member (Group)",
        RC_COL_FLASK = "Flask",
        RC_COL_ELIXIR = "Elixir",
        RC_COL_FOOD = "Food",
        RC_ANN_PREFIX = "[FRT Raid Check] ",
        RC_ANN_ALL_OK = "All flasks and food buffs are covered!",
        RC_ANN_MISS_FLASK = "Missing Flask",
        RC_ANN_MISS_ELIXIR = "Missing Elixir",
        RC_ANN_MISS_FOOD = "Missing Food",
        RC_POPUP_TITLE = "Ready Check Audit",
        RC_POPUP_TOGGLE = "RL/A Popup",
        RC_AUTO_ANNOUNCE = "Auto-Announce on RC",
        RC_POPUP_PREVIEW = "RC Popup",
        RC_POPUP_ONLY_ISSUE = "Issues / Not Ready",
        RC_POPUP_OPEN_FULL = "Full Panel",
        RC_POPUP_LIVE = "Ready Check Active",
        RC_POPUP_DONE = "Ready Check Ended",
        RC_POPUP_PREVIEW_TAG = "Preview",
        RC_POPUP_ALL_GOOD = "All ready & checked buffs covered!",

        -- BuffAssign
        BA_BTN_AUTO = "Auto Assign",
        BA_BTN_ANNOUNCE = "Announce",
        BA_BTN_TO_NOTE = "Send to Note",
        BA_UNASSIGNED = "Unassigned",
        BA_NO_MEMBER = "No eligible class",
        BA_CLEAR_SLOT = "Clear slot",

        -- Settings
        SET_SEC_LANG = "Language",
        SET_LANG_TITLE = "UI Language",
        SET_LANG_SUB = "Follows game client language by default (Client: %s)",
        SET_LANG_AUTO = "Auto (Client Locale)",
        SET_LANG_ZH = "简体中文",
        SET_LANG_EN = "English",
        SET_LANG_CHANGED = "Language saved. Click Reload UI to apply everywhere.",
        SET_SEC_THEME = "Theme & EllesmereUI Sync",
        SET_THEME_PRESET = "Accent Color",
        SET_THEME_PRESET_SUB = "Highlight color for active indicators, toggles, and accent buttons",
        SET_THEME_SYNC = "Auto-sync EllesmereUI theme",
        SET_SEC_HUD = "HUD & Quick Bar",
        SET_QB_ENABLE = "Show FRT Quick Bar",
        SET_QB_SUB = "Compact on-screen bar for quick scan, sort, and opening the panel",
        SET_UNLOCK_TITLE = "HUD Unlock Mode",
        SET_UNLOCK_SUB = "Drag on-screen frames and snap to a 4px grid",
        SET_SEC_AUTO = "Auto-Scan Preferences",
        SET_AUTO_OPEN = "Auto-scan raid specs when opening Roster",
        SET_AUTO_OPEN_SUB = "Queues uncached members automatically out of combat",
        SET_AUTO_ROSTER = "Auto-scan on roster updates",
        SET_AUTO_ROSTER_SUB = "Debounces GROUP_ROSTER_UPDATE by 2s to scan new arrivals",
        SET_SEC_MAINT = "Maintenance & Wizard",
        SET_WIZARD_TITLE = "Re-run Setup Wizard",
        SET_WIZARD_SUB = "Choose language, theme, default raid template, and HUD toggles again",
        SET_WIZARD_BTN = "Open Wizard",
        SET_CLEAR_MANUAL = "Clear Manual Spec Locks",
        SET_CLEAR_MANUAL_SUB = "Removes all right-click spec overrides and returns to auto-detection",
        SET_CLEAR_MANUAL_BTN = "Clear All",
        SET_RESET_UI = "Reset Theme & Frame Positions",
        SET_RESET_UI_SUB = "Keeps your custom templates and spec recognition rules intact",
        SET_RESET_UI_BTN = "Reset UI",

        -- Setup Wizard
        WIZ_TITLE = "ForeverRaidTools Setup Wizard",
        WIZ_SKIP = "Skip",
        WIZ_PREV = "Back",
        WIZ_NEXT = "Next",
        WIZ_FINISH = "Finish & Open Panel",
        WIZ_FINISH_RELOAD = "Save & Reload UI",
        WIZ_TRY_MOCK = "Try 20m Mock Raid",
        WIZ_STEP1_TITLE = "1. Language & Theme",
        WIZ_STEP1_DESC = "FRT auto-detects your WoW client language and syncs with EllesmereUI when installed.",
        WIZ_STEP2_TITLE = "2. Primary Raid & Default Template",
        WIZ_STEP2_DESC = "Pick the raid you run most often as your default template (you can switch anytime).",
        WIZ_STEP3_TITLE = "3. HUD Modules & Automation",
        WIZ_STEP3_DESC = "Changes apply live. Use /frt unlock anytime to drag and align frames.",
        WIZ_STEP4_TITLE = "4. Ready to Raid!",
        WIZ_STEP4_DESC = "Summary of your initial setup and quick commands:",

        -- Minimap & Blizzard Options
        MM_TIP_LEFT = "Left-click: Toggle main window",
        MM_TIP_RIGHT = "Right-click: Quick menu",
        MM_TIP_SHIFT = "Shift + Left-click: Unlock / Lock HUD",
        MM_TIP_DRAG = "Drag: Move minimap button",
        MM_HIDE = "Hide Minimap Button",
        SET_MM_ENABLE = "Show Minimap Button",
        SET_MM_SUB = "Displays the ForeverRaidTools icon around the minimap",
        SET_MM_LOCK = "Lock Minimap Button",
        SET_MM_LOCK_SUB = "Prevents accidentally dragging the minimap button",
        BLIZZ_OPEN_MAIN = "Open Main Panel",
        BLIZZ_DESC = "Raid roster templates, talent-based auto-sorting, and raid utilities for World of Warcraft: Forever.",
        BLIZZ_QUICK_SETTINGS = "Quick Toggles",
        BLIZZ_COMMANDS = "Slash Commands",
        CL_TITLE = "ForeverRaidTools Changelog",
        CL_AUTO_SHOW = "Show automatically after updates",
        CL_OPEN_MAIN = "Open Main Panel",
        CL_GOT_IT = "Got it",
        SET_CL_AUTO = "Show changelog after addon update",
        SET_CL_AUTO_SUB = "Automatically displays What's New once out of combat after upgrading",
        SET_CL_VIEW = "View Changelog",
        SET_CL_VIEW_SUB = "Browse release notes for current and past versions",
        SET_CL_VIEW_BTN = "Changelog",
    },
}

local L = setmetatable({}, {
    __index = function(_, key)
        local lang = Locale.current or "enUS"
        local dict = STRINGS[lang]
        if dict and dict[key] ~= nil then return dict[key] end
        local fallback = STRINGS.enUS
        if fallback and fallback[key] ~= nil then return fallback[key] end
        return tostring(key)
    end,
})
FRT.L = L

function Locale:Format(key, ...)
    local fmt = L[key]
    if select("#", ...) == 0 then return fmt end
    local ok, res = pcall(string.format, fmt, ...)
    return ok and res or fmt
end

function Locale:Refresh()
    local override = FRT.DB and FRT.DB.global and FRT.DB.global.locale or "AUTO"
    self.current = self:ResolveLocale(override)
    if FRT.Compat and FRT.Compat.RefreshLocale then FRT.Compat.RefreshLocale() end
    if FRT.SpecRules and FRT.SpecRules.RefreshLocale then FRT.SpecRules.RefreshLocale() end
    if FRT.ForeverBuffs and FRT.ForeverBuffs.RefreshLocale then FRT.ForeverBuffs.RefreshLocale() end
    if FRT.DefaultTemplates and FRT.DefaultTemplates.RefreshLocale then FRT.DefaultTemplates.RefreshLocale() end
    if FRT.Theme and FRT.Theme.RefreshLocale then FRT.Theme.RefreshLocale() end
end
