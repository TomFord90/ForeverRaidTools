local _, FRT = ...

local ChangelogPopup = {}
FRT.ChangelogPopup = ChangelogPopup

local Compat = FRT.Compat
local Theme = FRT.Theme
local W = FRT.Widgets

local function P(zh, en)
    if FRT.Locale and not FRT.Locale:IsChinese() then return en end
    return zh
end

local CHANGELOG_ENTRIES = {
    {
        version = "0.5.0",
        date = "2026-12-29",
        sections = {
            {
                kind = "added",
                titleZH = "新增功能",
                titleEN = "Added",
                itemsZH = {
                    "新增「技能等级检查」模块（/frt skills）：覆盖全 9 职业 462 个技能、1482 个等级数据（WoW Forever 16001）。登录脱战自动弹出可拖动中心提醒横幅（含立即查看、知道了、预览），支持天赋/种族/阵营/被替代技能自动过滤、未学满与未学分类筛选、天赋系与搜索过滤，以及角色独立忽略列表。",
                },
                itemsEN = {
                    "Added Spell Rank Check module (/frt skills): covers all 9 classes, 462 spells, and 1,482 ranks for WoW Forever (16001). Includes a combat-safe draggable center login alert banner (View Details, Dismiss, Preview), automatic talent/race/faction/superseded filtering, status/tree/search filters, and a per-character ignore list.",
                },
            },
            {
                kind = "improved",
                titleZH = "功能优化",
                titleEN = "Improved",
                itemsZH = {
                    "战斗分析器（/frt fight）全面升级为 MRT 风格：新增「总览」仪表盘（团灭 Boss 剩余血量百分比、可点击 KPI 卡片、死亡时间轴、一键通报摘要）、新增「吸收」与「治+吸（有效治疗）」页签、支持「按玩家 / 按技能」双向聚合查看、技能图标/鼠标提示/过量击杀/[可避免]/[致死]标签、死亡回放血量百分比条与死前承伤/受疗汇总、同步全部场次、总计视图、仅自动记录 Boss 开关、置顶/删除、职业筛选与搜索。",
                    "消耗品采购新增同效库存合并扣减：补齐模式、一键补货队列、单行购买、清单导出与提示框会自动合并统计背包及银行中同效组（statGroup）其他可用物品的库存，库存列以青绿色 * 标记并在悬停提示中列出明细。",
                },
                itemsEN = {
                    "Upgraded Fight Log Analyzer (/frt fight) to an MRT-style suite: added Overview dashboard (exact wipe Boss HP%, clickable KPI cards, deaths timeline, one-click summary report), Absorbs and Effective Healing (Heal+Absorb) tabs, By Player / By Spell reverse aggregation, spell icons/tooltips/overkill/[Avoidable]/[Deadly] tags, death recap HP% bars with pre-death damage vs healing summary, Sync All sessions, Overall view, Boss Only auto-capture toggle, Pin/Delete controls, class filter, and search.",
                    "Added equivalent-stat stock deduplication in Consumables: fill mode, queue buying, single-row buy, export, and tooltips now count bag/bank stock of equivalent items in the same statGroup, marked with a teal * and breakdown tooltip.",
                },
            },
            {
                kind = "fixed",
                titleZH = "问题修复",
                titleEN = "Fixed",
                itemsZH = {
                    "修复战前检查中防骑的圣骑士祝福校验预期：2 圣骑时期待力量祝福，3 及以上圣骑时期待力量+智慧双祝福（此前误归类为智慧）。",
                    "补齐 Core/DB.lua 中缺失的角色专精消耗品模板读写与跨角色同步方法，修复保存专精模板及「同步到所有角色」调用报错。",
                    "小地图右键菜单补充消耗品采购、技能等级检查、战斗分析与更新日志快捷入口。",
                },
                itemsEN = {
                    "Fixed Prot Paladin blessing check expectation in Raid Check: expects Might with 2 Paladins and Both (Might + Wisdom) with 3+ Paladins (previously grouped under Wisdom).",
                    "Restored missing per-character spec template and cross-character sync methods in Core/DB.lua used by Consumables Save and Sync All Chars.",
                    "Added Consumables, Skill Ranks, Fight Log, and Changelog shortcuts to the minimap right-click menu.",
                },
            },
        },
    },
    {
        version = "0.4.1",
        date = "2026-12-28",
        sections = {
            {
                kind = "fixed",
                titleZH = "问题修复",
                titleEN = "Fixed",
                itemsZH = {
                    "修复战前 Buff 检查在队伍/当前副本内没有对应职业时仍提示缺失该职业 Buff 的问题：耐力/精神（牧师）、爪子（德鲁伊）、智力（法师）与圣骑士祝福均按当前检查范围内实际存在的职业自动生效，无对应职业时自动跳过不计入缺失与通报。",
                },
                itemsEN = {
                    "Fixed Raid Check still flagging class buffs as missing when no provider class is present in the checked group/instance: Fortitude/Spirit (Priest), Mark of the Wild (Druid), Arcane Intellect (Mage), and Paladin blessings are now automatically skipped (N/A) when absent.",
                },
            },
        },
    },
    {
        version = "0.4.0",
        date = "2026-12-27",
        sections = {
            {
                kind = "added",
                titleZH = "新增功能",
                titleEN = "Added",
                itemsZH = {
                    "新增「原生组内排位(1-5)」开关（默认开启）：通过三步借位交换直接调整暴雪原生团队顺序（1-1 ~ 8-5），原生框体、EUI、ElvUI、Cell 以及未装插件队友看到的顺位完全一致。优先处理 raid1 锚点避免冲突，内置服务器不支持原生索引交换的自动回退保护与系统节流自动退避续跑；离线模拟团队（MockRaid）同步支持按索引交换模拟组内顺位变动。",
                    "扩充并精简战备物资消耗品库至 352 项、12 类纯消耗品（新增饮料、卷轴、绷带分类，移除护甲片与杂项分类）：升级「添加消耗品」弹窗支持分类/等级段/标签/仅可交易筛选、多关键词防抖搜索、分页浏览与连续加入。",
                    "战备物资页底部新增「同步到所有角色」按钮与二级危险确认框：可将当前角色已保存的所有专精模板覆盖同步至当前子账号下的所有角色（其他角色上线后自动生效，覆盖后无法恢复）。",
                },
                itemsEN = {
                    "Added Native 1-5 Order toggle (on by default): uses 3-swap pivots to reorder real Blizzard raid slots (1-1~8-5) across Blizzard, EUI, ElvUI, Cell, and teammates without FRT. Prioritizes raid1 anchor placement with runtime fallback, throttle backoff, and MockRaid index-based swaps.",
                    "Expanded and streamlined the consumables catalog to 352 verified Lv25+ items across 12 pure consumable categories (added Drink, Scroll, and Bandage; removed Armor Kit and Other), upgrading the Add Consumable modal with category/level/tag/tradable filters, debounced multi-keyword search, paging, and batch adding.",
                    "Added Sync All Chars button with a destructive confirmation modal to overwrite all characters on the current sub-account with this character's saved spec templates on login (irreversible).",
                },
            },
            {
                kind = "fixed",
                titleZH = "问题修复",
                titleEN = "Fixed",
                itemsZH = {
                    "修复战备物资模板保存与重载故障：顶栏新增直接「保存」按钮（支持专精模板与自定义模板，有未保存改动时自动高亮），切回已保存专精不再重置回默认模板，并修复重载界面后自定义模板显示为空列表的问题；「管理 -> 恢复预设默认」可清除当前专精覆盖回到内置默认。",
                    "修复「低价同效」误把高档消耗品替换成低档物品的问题（如 45 级法伤食物烤鲑鱼/炖龙虾被替换成 35 级夜鳞鱼汤、大鱼片被替换成水煮阳鳞鲑鱼），并在同效比价中增加禁止跨等级降档保护。",
                    "修复「缺Buff补剂」将密集阵药剂与牧师耐力绑定冲突的问题：密集阵药剂不与牧师真言术：韧冲突，保持全专精常驻推荐，缺Buff补剂仅保留缺精神（先知药剂）与缺智力（夜枭药剂）。",
                },
                itemsEN = {
                    "Fixed consumables template saving and reload bugs: added direct Save button (supports both per-spec and custom templates, highlighted when dirty), prevented resetting saved spec templates on switch, and fixed empty custom lists after /reload.",
                    "Fixed Cheaper Equivalent incorrectly downgrading high-tier consumables to lower-tier items (e.g. Lv45 spell power food to Lv35 Nightfin Soup, Mightfish Steak to Poached Sunscale Salmon), and added a strict required-level anti-downgrade guard.",
                    "Decoupled Elixir of Phalanx (250329) from Priest Fortitude in Missing Buff Elixirs: Phalanx stacks with Fortitude and remains a default elixir across all 29 specs; Missing Buff Elixirs now covers Spirit (Sages) and Intellect (Owl) only.",
                },
            },
            {
                kind = "improved",
                titleZH = "特别致谢",
                titleEN = "Acknowledgements",
                itemsZH = {
                    "原生组内 1-5 排位的 raid1 锚点与三步借位交换思路灵感来源于正式服插件 Yishier（作者：一十二 / Yishier12），在此特别致谢！",
                },
                itemsEN = {
                    "Special thanks to Yishier (Yishier12) for the raid1-anchor and 3-swap pivot intra-group slot ordering idea.",
                },
            },
        },
    },
    {
        version = "0.3.4",
        date = "2026-12-26",
        sections = {
            {
                kind = "improved",
                titleZH = "功能优化",
                titleEN = "Improved",
                itemsZH = {
                    "战前 Buff 检查将「合剂」与「药剂」拆分为两项独立检测与独立勾选：通报内容下拉菜单可分别勾选合剂、药剂、食物，主面板与就位确认弹窗同步拆分为独立「合剂」「药剂」列并分开统计缺失人数。",
                    "兼容旧版存档：原「合剂/药剂」勾选状态会自动迁移至「合剂」与「药剂」，快捷预设按钮更新为「仅消耗品」（合剂+药剂+食物）。",
                    "独立区分合剂与药剂 Aura ID 及名称识别规则（排除茶类食物，支持火酒、魔血、密集阵、猫鼬等药剂）。",
                },
                itemsEN = {
                    "Split Flask and Elixir into independent checks and toggles in Raid Check: both the main panel and Ready Check popup now display separate Flask and Elixir columns, missing counts, and announce options.",
                    "Migrated existing SavedVariables from the combined Flask/Elixir toggle and updated the quick preset button to Cons (Flask + Elixir + Food).",
                    "Separated Flask and Elixir aura ID sets and name fallbacks (excluding tea food buffs).",
                },
            },
        },
    },
    {
        version = "0.3.3",
        date = "2026-12-26",
        sections = {
            {
                kind = "improved",
                titleZH = "功能优化",
                titleEN = "Improved",
                itemsZH = {
                    "消耗品采购大幅提速并支持滚轮连买：普通堆叠消耗品跳过冗余搜索直接锁价（缺货或报错自动回退查询），节流就绪轮询压缩至 0.08s；「一键补货队列」新增鼠标悬停滚轮连买（遵守单次硬件事件确认与高价风控拦截）；新增 /frt ahdiag [itemID] 拍卖行诊断命令。",
                    "29 专精默认消耗品升级：全面移除「强效坚韧药剂」并改为全 29 专精默认标配「密集阵药剂」（+400生命+500护甲，不再误报耐力覆盖）；全专精补齐默认 2% 暴击药剂（法系/防骑/奶骑/奶萨配夜枭，牧师/奶德配先知并同效比价巨鲸，物理与坦克统一猫鼬+巨人，防战/萨满T补提纯火酒，元素萨补巫师之油）并支持行内切换，同时保护核心常驻药剂不被缺Buff勾选误删。",
                },
                itemsEN = {
                    "Greatly accelerated Consumables queue buying and added hover mouse-wheel rapid buying: likely commodities skip redundant pre-queries with automatic fallback on error/unavailable, paired with 0.08s throttle polling and the /frt ahdiag [itemID] diagnostic command.",
                    "Upgraded default consumables across all 29 specs: replaced Elixir of Greater Fortitude with Elixir of Phalanx (+400 HP +500 Armor) for all specs without overwrite warnings, added default 2% crit elixirs (Owl for casters/Prot/Holy Pal/Resto Sham, Sages price-compared with Whale for Priest/Resto Druid, Mongoose + Giants for physical/tanks, Distilled Firewater for Prot War/Tank Sham, Wizard Oil for Ele Sham), and protected core elixirs from being removed by Missing Buff toggles.",
                },
            },
            {
                kind = "fixed",
                titleZH = "问题修复",
                titleEN = "Fixed",
                itemsZH = {
                    "根治武器油等非堆叠拍卖品购买超时卡死与直接买计数错误：新增监听 CHAT_MSG_SYSTEM 中标提示与 AuctionWon 通知，固定单次 PlaceBid 记 1 件并移除已售 auctionID 强制重查；确认弹窗先发购买再关闭且非堆叠取消时不误调商品取消接口。",
                    "修复普通堆叠商品补货偶发查询/锁价超时：接入 IsThrottledMessageSystemReady 与 AUCTION_HOUSE_THROTTLED_SYSTEM_READY 节流就绪检测及最多 2 次自动重试；修复中断扫描后「刷新AH」按钮文字卡住与队列按钮状态同步；全面加入夜枭药剂与先知/巨鲸药剂互斥联动并移除夜枭/先知/巨鲸的误报覆盖提醒。",
                },
                itemsEN = {
                    "Fixed non-commodity weapon oil purchases timing out and Direct Buy miscounting: now listens to CHAT_MSG_SYSTEM and AuctionWon notifications, records qty = 1 per PlaceBid, removes sold auctionIDs to force fresh queries, submits PlaceBid before hiding the modal, and skips CancelCommoditiesPurchase for non-commodities.",
                    "Fixed commodity queue query/quote timeouts via IsThrottledMessageSystemReady and AUCTION_HOUSE_THROTTLED_SYSTEM_READY retries, restored Scan AH button label when interrupted, enforced mutual exclusivity between Owl and Sages/Whale elixirs, and removed false BUFF_ALREADY_COVERED warnings for Owl/Sages/Whale.",
                },
            },
            {
                kind = "perf",
                titleZH = "性能优化",
                titleEN = "Performance",
                itemsZH = {
                    "优化团本待机与调组帧率：Compat.NormalizeName 新增本服后缀与 512 条规范化缓存；RaidCheck 在面板关闭或防抖等待时直接短路 UNIT_AURA/UNIT_CONNECTION 且就位弹窗仅在倒计时期间挂载 OnUpdate；InviteTool 缓存公会会阶映射并防抖自动给 A；TalentScanner 在分队期间跳过重复扫描并合并名册回调。",
                },
                itemsEN = {
                    "Improved raid idle and sorting FPS: cached normalized realm names and 512 name entries in Compat.NormalizeName, short-circuited RaidCheck UNIT_AURA/UNIT_CONNECTION handlers and attached popup OnUpdate only while active, cached InviteTool guild rank maps with debounced auto-promote, and skipped redundant TalentScanner scans during sorting.",
                },
            },
        },
    },
    {
        version = "0.3.2",
        date = "2026-12-24",
        sections = {
            {
                kind = "fixed",
                titleZH = "问题修复",
                titleEN = "Fixed",
                itemsZH = {
                    "修复「满5人自动转团队」在普通 5 人小队时误触发转团的问题：改为「超过5人时自动转团队」，平时组满 5 人小队或在 5 人副本内不再自动转团。",
                    "仅在邀请第 6 人（密语自动邀请、战网密语邀请、队长手动右键/公会邀请、会阶群邀或模板缺口群邀）时按需自动转团，并在转团完成后自动补发第 6 人邀请，避免小队已满丢邀请。",
                },
                itemsEN = {
                    "Fixed auto-convert triggering for normal 5-player parties: renamed to Auto Convert to Raid (>5) and no longer converts normal 5-player parties or groups inside 5-man dungeons.",
                    "Converts on demand only when inviting a 6th member (whisper, Battle.net whisper, manual invite, guild-rank batch, or template-gap batch) and automatically retries the queued invite once raid conversion completes.",
                },
            },
        },
    },
    {
        version = "0.3.1",
        date = "2026-12-24",
        sections = {
            {
                kind = "fixed",
                titleZH = "问题修复",
                titleEN = "Fixed",
                itemsZH = {
                    "修复拍卖行有货却提示「当前拍卖行暂无该物品报价」的问题：购买锁价前自动对该物品重新拉取最新拍卖行实时挂单并中止后台扫描竞争；当在售库存少于计划数量时自动按最大可购数量锁价并弹出库存不足提示。",
                    "新增非堆叠拍卖品支持（如次级法力之油、巫师之油等带使用次数的武器油）：监听 ITEM_SEARCH_RESULTS_UPDATED 实时获取价格并通过一口价接口逐件购买，同时自动排除自身账号挂单。",
                    "修复消耗品采购错误提示重复显示 [FRT] 前缀的问题，并在失败提示中明确标出物品名称、数量与具体原因。",
                },
                itemsEN = {
                    "Fixed false 'Price unavailable' errors on the Auction House: pre-queries the target item before locking a quote (canceling any background scan), and automatically clamps requested quantity to available buyable stock so the partial-stock warning shows properly.",
                    "Added support for non-commodity item auctions (such as charged Weapon Oils): listens to ITEM_SEARCH_RESULTS_UPDATED, skips own-account listings, and buys via PlaceBid buyout.",
                    "Fixed duplicate [FRT] prefix in Consumables error messages and included item name, quantity, and exact failure reason.",
                },
            },
        },
    },
    {
        version = "0.3.0",
        date = "2026-12-23",
        sections = {
            {
                kind = "added",
                titleZH = "新增功能",
                titleEN = "Added",
                itemsZH = {
                    "团本筹备新增独立「消耗品采购」页面（/frt prep）：覆盖无限服 9 职业 29 专精的团本消耗品推荐清单，支持自动读取当前专精或自由切换任意专精预览成本。",
                    "内置速通/伐木与开荒两档数量预置（开荒预置合剂 3 瓶、常驻属性药剂 20 瓶、食物 40 个、主战药水 30 瓶），并按海加尔峰/深穴/奥妮克希亚自动切换自然合剂与抗性药水。",
                    "智能装备与专业检测：猎人自动识别当前装备武器为枪械或弓弩并匹配对应弹药（支持手动切换）；已学工程学自动推荐工兵/瑟银手榴弹，未学或技能不足自动切换免工程炸弹。",
                    "拍卖行查价与安全连点购买：支持实时 AH 扫货按档位精算缺口成本，离线自动回退本地缓存与 Auctionator/TSM 价格；一键补货队列严格在确认服务器返回购买成功后才记录待取信数量并自动跳至下一项（失败或超时停留在当前项），确认弹窗支持跳过此项。",
                    "背包与银行库存持久化：实时读取背包数量，打开过银行后自动保存银行库存快照；支持在「补齐（扣减背包+银行）」与「直接买（忽略库存全额买）」模式之间随时切换，确认弹窗可一键切换重锁价。",
                    "治疗食物修正与同效比价：治疗专精统一推荐 +44 治疗强度「先知茶」，法系输出与防骑统一推荐 +28 法术伤害「烤鲑鱼」（同组包含炖龙虾、夜鳞鱼汤）；若同属性物品存在更低价选项，列表提供单行「换低价」及顶部「一键换低价」直接替换。",
                    "行内下拉按专精过滤并隐藏未开放物品：合剂、武器油、磨刀石/平衡石与猎人弹药均支持在表格物品名称处点击下拉切换（仅修改本行）；武器油与磨刀石彻底拆组且治疗不再看到磨刀石，合剂按专精过滤适用项，未开放的卓越法力/巫师之油与奇美拉肉片已隐藏；炸药仅推荐坦克与输出专精且仅保留单个。",
                    "新增 10 人团缺 Buff 补剂选择与自动识别：支持在「缺Buff补剂」下拉中手动勾选或一键自动识别当前团队职业缺口（无牧师补先知药剂/强效坚韧，无法师补夜枭药剂），并在团队已覆盖对应 Buff 时弹出提醒。",
                    "复用团队天赋扫描自动识别当前专精：修复消耗品页读取自身天赋专精失效导致误判的问题，统一沿用 FRT TalentScanner 与 SpecRules 判定并随专精变化自动刷新。",
                    "历史参考价防坑提醒：自动记录正常成交区间基准价（异常高价不会污染基准），当当前售价高于历史参考价超过风控阈值时标记红字并在购买弹窗提示；风控设置支持一键重置历史参考价。",
                    "全面限制与风控确认弹窗：购买前自动检查工程技能、弹药武器匹配、职业限制、等级、自然合剂副本限制、库存已满、库存不足、价差过大、价格暴涨、历史高价、同效更低价与高额消费阈值，触发时弹窗提示确认。",
                    "支持用户自定义与空白模板：管理菜单新增「新建空白模板」，可自由增删物品与调整数量，支持另存模板、保存修改、重命名、复制、删除及字符串导入导出；修复弹窗下拉菜单关闭、右对齐裁切、添加列表鼠标提示及补货队列中文截断乱码。",
                    "优化圣骑士祝福分配与战前检查：按当前副本内圣骑士人数动态判定（1骑全团王者；2骑 1人王者+1人按物理/猎人力量与法系/治疗回蓝分工校验；3+骑王者+力量+回蓝且猎人/惩戒/增强/萨满T/猫德精确双检，缺失直接标示缺力量/缺回蓝）。",
                },
                itemsEN = {
                    "Added dedicated Consumables & AH Planner page (/frt prep) under Raid Prep covering all 9 classes and 29 specs with real WoW Forever (16001) consumables.",
                    "Includes Farm and Progression quantity presets (Progression defaults to 3 flasks, 20 elixirs, 40 food, 30 main combat potions) with raid-aware Natural Flasks and resist potions.",
                    "Smart character detection: Hunters auto-match Arrows vs Shells from equipped ranged weapon; Engineers get Sapper/Thorium Grenades while non-engineers get EZ-Thro/Safe-Model bombs.",
                    "AH costing and safe verified buying: live tiered orderbook scan with local cache and Auctionator/TSM fallback; Queue Buy strictly waits for server COMMODITY_PURCHASE_SUCCEEDED before tracking in-mail quantities (auto-reconciled when looted) and advancing to the next missing item, plus a Skip Item button in the confirmation modal.",
                    "Healer food & equivalent-stat comparison: all healers use +44 Healing Power (Sage's Tea) and casters/Prot Paladin use +28 Spell Damage (Baked Salmon, grouped with Lobster Stew & Nightfin Soup), with per-row Swap and bulk Swap Cheaper buttons.",
                    "Spec-filtered inline dropdowns & live-only catalog: split Weapon Oils from Sharpening/Weight Stones (healers never see stones), filter Flasks by spec, prioritize matching Hunter ammo, and hide unreleased items (Brilliant Mana/Wizard Oil, Chimaerok Chops).",
                    "Missing Raid Buff Elixirs (10-man helper): added multi-select dropdown for top-tier replacements (Elixir of Sages 250338, Elixir of the Owl 250337, Elixir of Greater Fortitude 250335) with one-click group auto-detection and overlap warnings.",
                    "Unified player spec auto-detection: reuses FRT TalentScanner + SpecRules.EvaluateSpec (fixing the fallback bug that misidentified healers as Bear) and refreshes automatically on FRT_SPEC_UPDATED.",
                    "Anti-scalp historical price baselines: tracks normal EMA price baselines (spiked prices do not poison the baseline), flags inflated listings on rows/tooltips and in the confirmation modal, and adds a Reset Baselines button in Safety Thresholds.",
                    "Comprehensive restriction and safety confirmation modal before purchase covering engineering skill, ammo mismatch, class/level limits, zone-bound flasks, partial stock, price spikes, historical baseline spikes, cheaper equivalents, and spend thresholds.",
                    "Custom & blank templates plus UI fixes: added New Blank Template to the menu, fixed dropdown closing inside modals, right-edge menu clamping, add-item catalog tooltips, and UTF-8 safe button truncation.",
                    "Dynamic Paladin blessing assignment & checks by raid Paladin count: 1 Pal assigns/checks Kings only; 2 Pal assigns Kings + dual Might (melee/Hunters) & Wisdom (casters/healers/Prot Pal) and validates per-spec; 3+ Pal assigns Kings/Might/Wisdom separately and checks both Might+Wisdom for Hunters, Ret, Enh, Shaman Tank, and Cat Druid.",
                },
            },
        },
    },
    {
        version = "0.2.7",
        date = "2026-12-23",
        sections = {
            {
                kind = "added",
                titleZH = "新增功能",
                titleEN = "Added",
                itemsZH = {
                    "新增插件更新日志弹窗：检测到新版本后，登录脱战将自动弹出一次更新说明（纯文本排版，支持切换查看历史版本）。",
                    "新增指令 /frt changelog，并在外观与配置页增加「自动弹出更新日志」开关与「查看日志」按钮。",
                },
                itemsEN = {
                    "Added in-game post-update Changelog Popup: automatically displays once out of combat after upgrading, with version switcher for past releases.",
                    "Added /frt changelog command plus auto-show toggle and View Changelog button in Settings.",
                },
            },
        },
    },
    {
        version = "0.2.6",
        date = "2026-12-23",
        sections = {
            {
                kind = "added",
                titleZH = "新增功能",
                titleEN = "Added",
                itemsZH = {
                    "新增独立「战斗分析」主页签（/frt fight）：基于脱战后解封的官方 C_DamageMeter 与 C_DeathRecap 接口自动存档最近 25 场战斗，支持手动抓取与演示预览。",
                    "支持 8 个分析维度：伤害、治疗、承伤、可避免承伤、敌方转火、打断、驱散、死亡回放。",
                    "支持技能占比与转火目标分布查看、死亡时间线与致死过量伤害展示、一键通报死因及可滚动导出。",
                },
                itemsEN = {
                    "Added dedicated Fight Log analyzer page (/frt fight) powered by post-combat C_DamageMeter and C_DeathRecap APIs (auto-archives up to 25 fights, with manual capture and demo preview).",
                    "Covers 8 metrics: Damage, Healing, Damage Taken, Avoidable Damage, Enemy Focus, Interrupts, Dispels, and Death Recap.",
                    "Includes spell & target focus breakdown, chronological death timeline with fatal/overkill highlights, chat announcements, and scrollable export.",
                },
            },
            {
                kind = "improved",
                titleZH = "优化改进",
                titleEN = "Improved",
                itemsZH = {
                    "重做「考勤与日志」页面：按日期与副本合并场次（例如 今天 · 海加尔峰），点击查看全部参与团员 ID 及出勤比，并支持按 Boss 筛选与导出纯净角色 ID。",
                },
                itemsEN = {
                    "Revamped Attendance & Logs to group snapshots by Date + Zone, display deduplicated participant IDs with attendance ratios, and add per-Boss filtering and clean ID export.",
                },
            },
            {
                kind = "fixed",
                titleZH = "问题修复",
                titleEN = "Fixed",
                itemsZH = {
                    "修复「导出文本」弹窗在记录较多时文字冲破边框铺满全屏的问题，改为可滚动裁剪弹窗并新增全选按钮。",
                    "修复「外观与配置」中「界面语言」下拉框未与下方下拉框右对齐的问题。",
                },
                itemsEN = {
                    "Fixed Export Text modal overflow by switching to a clipped scrollable modal with Select All.",
                    "Fixed Settings language dropdown alignment to sit flush right with the theme preset dropdown.",
                },
            },
        },
    },
    {
        version = "0.2.5",
        date = "2026-12-21",
        sections = {
            {
                kind = "improved",
                titleZH = "优化改进",
                titleEN = "Improved",
                itemsZH = {
                    "战前检查在副本内仅检查当前副本中的在线团员，自动过滤离线与副本外成员，同时保留真实小队顺位编号（如 1-3）。",
                    "切换进出副本区域（ZONE_CHANGED_NEW_AREA）时自动防抖刷新可见的战前检查面板。",
                },
                itemsEN = {
                    "Raid Check now filters out offline and out-of-instance players while inside a raid or dungeon, preserving true group-slot tags (e.g. 1-3).",
                    "Added debounced refresh on ZONE_CHANGED_NEW_AREA when zoning in or out.",
                },
            },
        },
    },
    {
        version = "0.2.4",
        date = "2026-12-21",
        sections = {
            {
                kind = "added",
                titleZH = "新增功能",
                titleEN = "Added",
                itemsZH = {
                    "战前检查新增「就位时自动通报缺项」开关（默认关闭），开启后就位确认时自动在指定频道通报缺失项。",
                    "战前检查列表、就位弹窗与通报统一按 1-1 / 2-2 小队顺序展示缺项。",
                },
                itemsEN = {
                    "Added optional Ready Check auto-announce toggle (off by default) for missing buffs.",
                    "Unified Raid Check table, popup, and announcements to 1-1 / 2-2 group-slot order.",
                },
            },
            {
                kind = "fixed",
                titleZH = "问题修复",
                titleEN = "Fixed",
                itemsZH = {
                    "修复 Buff 职责分配中同一萨满被重复分配同元素图腾的问题，回蓝组优先分配法力之泉图腾。",
                    "修正平衡德与奥法的专精键匹配，并补全多事件实时防抖刷新。",
                },
                itemsEN = {
                    "Enforced Shaman totem element exclusivity and prioritized mana groups for Mana Spring Totem.",
                    "Fixed Balance Druid and Arcane Mage spec keys and added debounced real-time refreshes.",
                },
            },
        },
    },
    {
        version = "0.2.2",
        date = "2026-12-19",
        sections = {
            {
                kind = "added",
                titleZH = "新增功能",
                titleEN = "Added",
                itemsZH = {
                    "战前检查新增「职责分配」子页签（/frt buffs），支持 7 大职业共 23 个祝福/图腾/光环/诅咒槽位自动分配与发送到战术笔记。",
                    "新增就位确认时团长与助理（A）自动弹窗确认功能（/frt rcpopup）。",
                },
                itemsEN = {
                    "Added Buff & Totem Duty Assignments sub-tab (/frt buffs) covering 7 classes and 23 slots.",
                    "Added Ready Check confirmation popup for Raid Leader and Assistants (/frt rcpopup).",
                },
            },
            {
                kind = "fixed",
                titleZH = "问题修复",
                titleEN = "Fixed",
                itemsZH = {
                    "修复多行聊天通报只发出第一行的问题，改为同步发送并清理非法分隔符。",
                },
                itemsEN = {
                    "Fixed multi-line chat announcements only sending the first line.",
                },
            },
        },
    },
    {
        version = "0.2.0",
        date = "2026-12-19",
        sections = {
            {
                kind = "added",
                titleZH = "新增功能",
                titleEN = "Added",
                itemsZH = {
                    "首次公开版本：专精自动分队、22 个无限服团本与 Boss 模板、实时诊断测试、离线模拟团队。",
                    "内置战术笔记、战前检查、标记条、会阶多选邀请与自动给 A、小地图按钮与原生设置页。",
                },
                itemsEN = {
                    "Initial public release: spec-based auto-sorting, 22 WoW Forever raid/boss templates, live diagnostic, and offline mock raid.",
                    "Includes Tactical Note, Raid Check, Marks Bar, guild-rank multi-select invite & auto-assist, minimap button, and Blizzard Options page.",
                },
            },
        },
    },
}

local function FindEntry(versionStr)
    if versionStr then
        for i = 1, #CHANGELOG_ENTRIES do
            if CHANGELOG_ENTRIES[i].version == versionStr then
                return CHANGELOG_ENTRIES[i]
            end
        end
    end
    return CHANGELOG_ENTRIES[1]
end

local function SectionColor(kind)
    if kind == "added" then return 0.20, 0.83, 0.60 end
    if kind == "improved" then return 0.96, 0.72, 0.24 end
    if kind == "fixed" then return 0.45, 0.75, 1.00 end
    if kind == "perf" then return 0.65, 0.78, 1.00 end
    return 0.85, 0.88, 0.92
end

function ChangelogPopup:Init()
    FRT:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if self._pendingAutoShow then
            self._pendingAutoShow = nil
            C_Timer.After(0.5, function()
                if not Compat.InCombat() then
                    self:ScheduleAutoShow(0)
                end
            end)
        end
    end)
end

function ChangelogPopup:ScheduleAutoShow(delay)
    local d = (delay ~= nil) and delay or 2.0
    local function Run()
        local g = FRT.DB and FRT.DB.global
        if not g then return end
        if not g.setupCompleted then
            g.lastSeenVersion = FRT.version
            return
        end
        if g.showChangelogOnUpdate == false then return end
        if g.lastSeenVersion == FRT.version then return end
        if Compat.InCombat() then
            self._pendingAutoShow = true
            return
        end
        g.lastSeenVersion = FRT.version
        self:Show(FRT.version)
    end
    if d <= 0 then
        Run()
    else
        C_Timer.After(d, Run)
    end
end

function ChangelogPopup:Build()
    if self.frame then return self.frame end

    local f = CreateFrame("Frame", "FRT_ChangelogPopupFrame", UIParent)
    f:SetSize(580, 430)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 24)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(270)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    Theme:SetBackdrop(f, { Theme:GetPanelColor(0.98) }, Theme.COLORS.BORDER_LIGHT, 1)
    f:Hide()

    tinsert(_G.UISpecialFrames, "FRT_ChangelogPopupFrame")

    -- Header
    local header = CreateFrame("Frame", nil, f)
    header:SetHeight(52)
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetPoint("TOPRIGHT", 0, 0)
    Theme:SetBackdrop(header, { Theme:GetHeaderColor(0.99) }, Theme.COLORS.BORDER, 1)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() f:StartMoving() end)
    header:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)

    local brandBar = header:CreateTexture(nil, "OVERLAY")
    brandBar:SetSize(3, 26)
    brandBar:SetPoint("LEFT", 10, 0)
    brandBar:SetColorTexture(Theme:GetAccent())

    local brandIcon = header:CreateTexture(nil, "ARTWORK")
    brandIcon:SetSize(26, 26)
    brandIcon:SetPoint("LEFT", 18, 0)
    brandIcon:SetTexture(Compat.ADDON_ICON)
    brandIcon:SetTexCoord(0.04, 0.96, 0.04, 0.96)

    local title = W.CreateLabel(header, FRT.L.CL_TITLE, 14, Theme.COLORS.TEXT)
    title:SetPoint("LEFT", 52, 0)
    self.titleLabel = title

    local closeBtn = W.CreateButton(header, "X", 26, 26, function()
        if FRT.DB and FRT.DB.global then
            FRT.DB.global.lastSeenVersion = FRT.version
        end
        f:Hide()
    end, "ghost")
    closeBtn:SetPoint("RIGHT", -12, 0)

    local verDrop
    verDrop = W.CreateDropdown(header, 120, 24, function()
        local items = {}
        for i = 1, #CHANGELOG_ENTRIES do
            local e = CHANGELOG_ENTRIES[i]
            items[#items + 1] = {
                text = "v" .. e.version,
                value = e.version,
                selected = (self.selectedVersion == e.version),
            }
        end
        return items
    end, function(val)
        self:RenderEntry(val)
    end, "v" .. (FRT.version or "0.4.1"))
    verDrop:SetPoint("RIGHT", closeBtn, "LEFT", -10, 0)
    self.verDrop = verDrop

    -- Scrollable body
    local bodyCard = W.CreateCard(f, nil, nil, { 0.04, 0.036, 0.032, 0.94 }, Theme.COLORS.BORDER)
    bodyCard:SetPoint("TOPLEFT", 16, -64)
    bodyCard:SetPoint("BOTTOMRIGHT", -16, 54)

    local sf = W.CreateScrollFrame(bodyCard)
    sf:SetPoint("TOPLEFT", 8, -8)
    sf:SetPoint("BOTTOMRIGHT", -8, 8)
    self.sf = sf
    self.fontPool = {}

    -- Footer
    local footer = CreateFrame("Frame", nil, f)
    footer:SetHeight(46)
    footer:SetPoint("BOTTOMLEFT", 0, 0)
    footer:SetPoint("BOTTOMRIGHT", 0, 0)

    local autoToggle = W.CreateToggle(footer, true, function(v)
        if FRT.DB and FRT.DB.global then
            FRT.DB.global.showChangelogOnUpdate = v
        end
    end)
    autoToggle:SetPoint("LEFT", 16, 0)
    self.autoToggle = autoToggle

    local autoLbl = W.CreateLabel(footer, FRT.L.CL_AUTO_SHOW, 11, Theme.COLORS.TEXT_DIM)
    autoLbl:SetPoint("LEFT", autoToggle, "RIGHT", 8, 0)

    local okBtn = W.CreateButton(footer, FRT.L.CL_GOT_IT, 82, 26, function()
        if FRT.DB and FRT.DB.global then
            FRT.DB.global.lastSeenVersion = FRT.version
        end
        f:Hide()
    end, "accent")
    okBtn:SetPoint("RIGHT", -16, 0)

    local mainBtn = W.CreateButton(footer, FRT.L.CL_OPEN_MAIN, 96, 26, function()
        if FRT.DB and FRT.DB.global then
            FRT.DB.global.lastSeenVersion = FRT.version
        end
        f:Hide()
        if FRT.MainFrame then FRT.MainFrame:Show() end
    end, "default")
    mainBtn:SetPoint("RIGHT", okBtn, "LEFT", -8, 0)

    self.frame = f
    return f
end

function ChangelogPopup:RenderEntry(versionStr)
    if not self.sf then return end
    local entry = FindEntry(versionStr)
    self.selectedVersion = entry.version
    if self.verDrop and self.verDrop.SetText then
        self.verDrop:SetText("v" .. entry.version)
    end

    local pool = self.fontPool
    for i = 1, #pool do
        pool[i]:Hide()
    end

    local isZH = (not FRT.Locale) or FRT.Locale:IsChinese()
    local contentW = math.max(300, (self.sf:GetWidth() or 520) - 24)
    local used = 0
    local y = 4

    local function PushText(text, size, r, g, b, indentX, padAfter)
        used = used + 1
        local fs = pool[used]
        if not fs then
            fs = self.sf.content:CreateFontString(nil, "OVERLAY")
            pool[used] = fs
        end
        Theme:SetFont(fs, size or 11)
        fs:SetTextColor(r, g, b, 1)
        fs:SetJustifyH("LEFT")
        fs:SetJustifyV("TOP")
        fs:SetWordWrap(true)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", indentX or 4, -y)
        fs:SetWidth(contentW - (indentX or 4))
        fs:SetText(text or "")
        fs:Show()
        local h = fs:GetStringHeight() or (size + 4)
        y = y + math.ceil(h) + (padAfter or 6)
    end

    local ar, ag, ab = Theme:GetAccent()
    local curTag = (entry.version == FRT.version) and (isZH and "  (当前版本)" or "  (Current)") or ""
    PushText("v" .. entry.version .. "  ·  " .. (entry.date or "") .. curTag, 14, ar, ag, ab, 4, 12)

    for sIdx = 1, #(entry.sections or {}) do
        local sec = entry.sections[sIdx]
        local sr, sg, sb = SectionColor(sec.kind)
        PushText(isZH and sec.titleZH or sec.titleEN, 12, sr, sg, sb, 4, 6)
        local items = isZH and sec.itemsZH or sec.itemsEN
        for iIdx = 1, #(items or {}) do
            PushText(tostring(iIdx) .. ". " .. tostring(items[iIdx]), 11, 0.90, 0.92, 0.94, 14, 7)
        end
        y = y + 6
    end

    self.sf.content:SetHeight(math.max(100, y + 8))
    self.sf:SetVerticalScroll(0)
    self.sf:UpdateThumb()
end

function ChangelogPopup:Show(versionKey)
    local f = self:Build()
    local g = FRT.DB and FRT.DB.global
    if self.autoToggle and g and self.autoToggle.SetChecked then
        self.autoToggle:SetChecked(g.showChangelogOnUpdate ~= false)
    elseif self.autoToggle and g then
        self.autoToggle.checked = (g.showChangelogOnUpdate ~= false)
    end
    self:RenderEntry(versionKey or FRT.version)
    f:Show()
    f:Raise()
    C_Timer.After(0, function()
        if f:IsShown() then
            self:RenderEntry(self.selectedVersion)
        end
    end)
end
