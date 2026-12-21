<img src="ForeverRaidTools/Media/FRT_Icon.png" width="76" align="right" alt="ForeverRaidTools">

# ForeverRaidTools

> **[English Documentation (README.en-US.md)](README.en-US.md)** · **[更新日志 (CHANGELOG.md)](CHANGELOG.md)**

面向 **《魔兽世界：无限》(WoW Forever / Camelot `16001`)** 的团本阵容模板、天赋专精自动分队与团本实用工具套件。

[![Version](https://img.shields.io/badge/version-0.2.4-0CD29F?style=for-the-badge)](CHANGELOG.md)
[![License](https://img.shields.io/badge/license-MIT-3DA639?style=for-the-badge)](LICENSE)
[![Lua](https://img.shields.io/badge/Lua-5.1-2C2D72?style=for-the-badge)](https://www.lua.org/)
[![Client](https://img.shields.io/badge/WoW-Forever%2016001-DCA77F?style=for-the-badge)](#-安装方式)
[![Checks](https://img.shields.io/badge/offline%20checks-27%2F27%20passing-3DA639?style=for-the-badge)](CHANGELOG.md)

**v0.2.4** | MIT | Lua 5.1 | 简中 / English 自动切换 | 定制图标 · 小地图按钮 · 原生插件设置页

---

**ForeverRaidTools (`FRT`, `/frt`)** 让你像搭积木一样用 **专精 / 职业 / 职责** 定义团本阵容模板，无需像传统插件那样每换一个人都手改名单。插件通过读取无限服原生天赋树（`C_Traits`）与关键标志天赋自动识别混合职业职责（如熊T/猫德、狂暴T、混合防骑、萨满T），并一键安全调组。

---

## 核心特性

1. **按专精自动分队（免填人名）**
   - 槽位支持 **精准专精 / 职业通配 / 泛化职责 / 指定玩家** 四级优先级匹配。
   - **四级识别链**：`L0 手动锁定` -> `L1 原生天赋点数 + 标志天赋`（如熊T《自然反射》`417051` 5 点） -> `L2 脱战光环推测` -> `L3 团队职责兜底`。
   - **实时诊断测试**：支持「测自己」和「测目标」（含不在小队的路人），直接显示三系点数与**天赋名称**（不显示原始 SpellID）。
   - **离线模拟团队**：支持 10 / 20 / 40 人模拟团一键打乱与分队预览（`/frt mock 20`）。
2. **内置 22 个无限服真实团本与 Boss 模板**
   - **深穴（10人，6 个）**：通用开荒、通用速推、悲伤之井（4分钟DPS压榨）、恐网者卡利斯（双Boss清毒）、双子恋人拉乌斯与达丽莎、尾王索尼娅/暗影之王（三奶血契）。
   - **海加尔峰（20人，14 个）**：通用全 Buff 标准团 + **全部 13 个 Boss 独立模板**（班达拉尔至荒野之王，针对 3T 波次、5 奶驱病/团刷、双猎人宁神、打断组与双战栗图腾优化）。
   - **奥妮克希亚的巢穴（40人，2 个）**：标准 40 人团（`3T 9N 28DPS`）与速通压奶团（`2T 8N 30DPS`）。
   - 支持按团本筛选、Boss/机制关键词实时搜索、可滚动下拉菜单及 `!FRT:TPL:v1:` 字符串分享导出。
3. **战前检查与 Buff 职责分配**
   - 检查合剂/药剂、食物及全团增益，列名使用完整清晰中文：**`耐力 / 爪子 / 智力 / 精神 / 王者 / 力量/回蓝`**，支持勾选通报内容与 8 频道选择。
   - **就位确认团长/A 弹窗与自动通报**：发起就位确认时自动为团长与助理弹出缺项确认框体；支持开启「就位时自动通报缺项」（默认关闭），按团队小队顺位（如 `1-1` / `2-2`）逐人列出缺项并自动分条发送；支持 Buff 变动、人员进出与脱战自动防抖实时刷新。
   - **Buff / 图腾职责分配**：覆盖 7 大职业 23 个槽位（圣骑士祝福与光环、萨满图腾、牧/德/法/术/战/贼职责），支持按专精自动分配（严格遵循萨满同系图腾互斥规则，法力之泉优先法系/治疗队）、多频道通报及一键写入战术笔记。
4. **战术笔记浮窗**
   - 主笔记同步全团 + 个人备忘，支持 `{skull}` 等标记图标、`{spell:ID}`、`{time:00:30}` 开战时间轴高亮与模拟计时。
5. **团本标记条**
   - 基于 `SecureActionButtonTemplate` 实现，支持 1-8 目标标记、1-8 世界光柱、清光柱、就位确认与开怪倒数。
6. **邀请与组队（真实会阶多选）**
   - 支持密语关键词自动邀请、按模板缺口邀人。
   - 读取当前公会**真实会阶名称**，使用**多选勾选框**进行**按会阶群邀**与**按会阶自动给 A（助理）**。
7. **考勤与日志**
   - 进团本/5人本自动开启战斗日志、开怪自动保存出勤快照、文本导出。
8. **快捷入口与个性化**
   - **定制插件图标**：集成于插件列表、主界面、设置导引与小地图按钮。
   - **独立小地图按钮**：适配圆形/方形小地图，支持拖拽定位、锁定开关、左键开面板、`Shift+左键` 解锁浮窗、右键快捷菜单。
   - **`ESC -> 选项 -> 插件` 设置页**：提供快捷打开主界面、解锁浮窗、设置导引、常用开关、语言切换及指令速查。
   - **双语与首次导引**：自动读取 `GetLocale()` 切换简中 / English（支持手动切换并重载）；首次登录自动弹出 4 步设置导引（`/frt setup` 可重开）；检测到 **EllesmereUI** 时自动同步主题色。

---

## 常用指令

| 指令 | 说明 |
| :--- | :--- |
| `/frt` | 打开 / 关闭主界面 |
| `/frt roster` | 打开阵容设置 |
| `/frt note` | 打开战术笔记 |
| `/frt rc` | 打开战前检查并立即扫描 |
| `/frt buffs` | 打开 Buff 与图腾职责分配 |
| `/frt rcpopup` | 预览 / 打开就位确认检查弹窗 |
| `/frt marks` | 打开标记条设置 |
| `/frt pull [秒]` | 发起开怪倒计时 |
| `/frt invite` | 打开邀请与组队 |
| `/frt logs` | 打开考勤与日志 |
| `/frt unlock` | 进入 / 退出浮窗拖拽解锁模式 |
| `/frt scan` | 强制重新扫描全团天赋专精 |
| `/frt mock [10\|20\|40\|shuffle\|off]` | 开启 / 打乱 / 退出离线模拟团队 |
| `/frt apply <模板名>` | 按模板自动匹配并分队 |
| `/frt setup` | 重新打开首次设置导引 |

---

## 安装方式

1. 前往右侧 [**Releases**](../../releases) 下载最新的 `ForeverRaidTools-v*.zip`。
2. 解压后将 **`ForeverRaidTools`** 文件夹放入：`World of Warcraft\_forever_\Interface\AddOns\`。
3. 首次安装或新增文件时需重启游戏客户端（仅代码更新可 `/reload`），进游戏输入 **`/frt`** 或点击小地图按钮打开主界面。

---

## 开源协议

MIT License — 详见 [LICENSE](LICENSE)。
