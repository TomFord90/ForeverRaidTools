# Changelog

## v0.5.0 (2026-12-29)

### Added
- **Spell Rank Check (`Data/SpellRanks.lua`, `Modules/SkillCheck.lua`, `/frt skills`)**: Added a learned max-rank spell checker covering all 9 classes, 462 spells, and 1,482 ranks for WoW Forever (`16001`). Features a combat-safe draggable center-screen login alert banner (with View Details, Dismiss, and Preview), talent/race/faction/superseded filtering, status/tree/search filters, and a per-character ignore list.

### Improved
- **MRT-Style Fight Log Analyzer Upgrade (`Modules/FightLog.lua`, `Core/DB.lua`, `/frt fight`)**: Major upgrade adding an **Overview** dashboard (exact wipe Boss HP%, clickable KPI cards, deaths timeline, one-click summary report), **Absorbs** and **Effective Healing** (Heal+Absorb) tabs, **By Player / By Spell** reverse aggregation, spell icons/tooltips/overkill/`[Avoidable]`/`[Deadly]` badges, death recap HP% bars with pre-death damage vs healing summary, **Sync All** sessions, **Overall** view, **Boss Only** auto-capture toggle (`bossOnlyAuto = true`, `maxFights = 30`), Pin/Delete controls, class filter, and search.
- **Equivalent-Stat Stock Deduplication (`Data/Consumables.lua`, `Modules/ConsumablesUI.lua`)**: Fill mode, queue buying, single-row buy, export, and hover tooltips now count bag and bank inventory of equivalent items in the same `statGroup` via `GetEffectiveStockInfo` / `GetEffectiveOwnedCount`, displaying a teal `*` indicator and breakdown tooltip.
- **Minimap Quick Menu & Safe Event Registration (`UI/MinimapButton.lua`, `Core/Init.lua`)**: Added Consumables, Skill Ranks, Fight Log, and Changelog shortcuts to the minimap right-click menu and wrapped `eventFrame:RegisterEvent` in `pcall` for client-safe optional event handling.

### Fixed
- **Prot Paladin Blessing Check (`Modules/RaidCheck.lua`)**: Moved `PALADIN_PROT` into the hybrid physical+mana expectation branch so Raid Check expects **Might** with 2 Paladins and **Both (Might + Wisdom)** with 3+ Paladins (previously grouped under Wisdom).
- **Per-Character Spec Template Persistence (`Core/DB.lua`)**: Restored missing `GetAllCharSpecTemplates`, `GetCharSpecTemplate`, `SaveCharSpecTemplate`, `DeleteCharSpecTemplate`, `SyncAllCharSpecTemplatesToAccount`, and `ApplyPendingSpecTemplateSync` methods called by Consumables template saving and cross-character sync.

## v0.4.1 (2026-12-28)

### Fixed
- **Skip Missing Provider-Class Buffs in Raid Check (`Modules/RaidCheck.lua`)**: Added `providerClass` metadata and live `classCounts` tallying across checked in-instance members so **Fortitude / Spirit** (Priest), **Mark of the Wild** (Druid), **Arcane Intellect** (Mage), and **Paladin blessings** are automatically skipped (`N/A`) and excluded from missing counts and chat announcements when no provider class is present.

## v0.4.0 (2026-12-27)

### Added
- **Native 1-5 Intra-Group Raid Slot Ordering (`Modules/Roster/GroupSorter.lua`, `Modules/Roster/Matcher.lua`, `Modules/Roster/RosterUI.lua`, `Modules/Roster/TalentScanner.lua`)**: Added a **Native 1-5 Order** toggle (enabled by default) that reorders real Blizzard raid indices (`1-1` through `8-5`) via 3-swap pivots so Blizzard, EllesmereUI, ElvUI, Cell, and teammates without FRT all see the exact same order. Prioritizes `raid1` anchor placement, includes empty-group pivot fallback, runtime self-check fallback (`_nativeSlotUnsupported`) to batched subgroup sorting, automatic `ERR_GROUP_ACTION_THROTTLED` backoff, and index-based `MockRaid` swaps.
- **352-Item Pure Consumables Catalog (`Data/ConsumablesCatalog.lua`, `Modules/ConsumablesUI.lua`)**: Expanded and streamlined the consumables catalog to 352 verified Lv25+ Classic and WoW Forever items across 12 pure consumable categories (added Drink, Scroll, and Bandage; removed Armor Kit and Other). Upgraded the Add Consumable modal with category/level-tier/tag/tradable filters, debounced multi-keyword search, paging, and batch adding.
- **Cross-Character Template Sync (`Modules/ConsumablesUI.lua`, `Core/DB.lua`)**: Added a **Sync All Chars** button with a destructive confirmation modal to overwrite all characters on the current sub-account with this character's saved spec templates on login (irreversible).

### Fixed
- **Consumables Template Saving & Reload Persistence (`Modules/ConsumablesUI.lua`, `Core/DB.lua`)**: Added a direct **Save** button supporting both per-spec and custom templates (highlighted when dirty), stopped resetting saved spec templates when switching specs, fixed empty custom lists after `/reload`, and allowed **Menu -> Restore Default** to clear per-spec overrides.
- **Cheaper Equivalent Anti-Downgrade Guard (`Data/Consumables.lua`)**: Fixed Cheaper Equivalent incorrectly downgrading high-tier consumables to lower-tier items (e.g. Lv45 spell power food to Lv35 Nightfin Soup, Mightfish Steak to Poached Sunscale Salmon) by enforcing a required-level guard.
- **Elixir of Phalanx Decoupling (`Data/Consumables.lua`)**: Decoupled Elixir of Phalanx (`250329`) from Priest Fortitude in Missing Buff Elixirs; Phalanx stacks with Fortitude and remains a default elixir across all 29 specs, leaving Spirit (Sages) and Intellect (Owl) in Missing Buff Elixirs.

### Acknowledgements
- Special thanks to **Yishier (Yishier12)** for the `raid1`-anchor and 3-swap pivot intra-group slot ordering idea.

## v0.3.4 (2026-12-26)

### Improved
- **Independent Flask & Elixir Raid Checks (`Modules/RaidCheck.lua`, `Core/DB.lua`, `Core/Locale.lua`)**: Split the combined Flask/Elixir column into separate **Flask** and **Elixir** checks, toggles, missing counts, and announce options across both the Raid Check panel and Ready Check popup.
- **SavedVariables Migration & Quick Preset (`Modules/RaidCheck.lua`)**: Added `EnsureCfg()` to migrate existing `announceItems.flask` selections to `announceItems.elixir`, and updated the quick preset button to **Cons** (Flask + Elixir + Food).
- **Aura Detection Rules (`Modules/RaidCheck.lua`)**: Separated `FLASK_IDS` and `ELIXIR_IDS` along with name fallbacks covering Firewater, Mageblood, Phalanx, Mongoose, Shadow/Frost/Nature/Holy Power, Greater Arcane, and Gift of Arthas while excluding tea food buffs.

## v0.3.3 (2026-12-26)

### Improved
- **Fast Commodity Queue Buying & Hover Scroll (`Modules/ConsumablesAH.lua`, `Modules/ConsumablesUI.lua`)**: Likely commodities skip redundant pre-queries and quote directly with automatic fallback to search on error/unavailable, paired with `0.08s` throttle polling, shorter scan/advance delays, hover mouse-wheel rapid buying on the Queue Buy button (respecting Blizzard's 1-hardware-event rule and high-price risk modal), and `/frt ahdiag [itemID]`.
- **29-Spec Default Consumables Upgrade (`Data/Consumables.lua`)**: Replaced Elixir of Greater Fortitude with **Elixir of Phalanx (`250329`)** across all 29 specs (no false overwrite warnings). Added default 2% crit elixirs across all specs (Owl for casters/Prot/Holy Pal/Resto Sham, Sages price-compared with Whale for Priest/Resto Druid, Mongoose + Giants for physical/tanks, Distilled Firewater for Prot War/Tank Sham, Wizard Oil for Ele Sham) with inline switching, and protected core elixirs from being removed by Missing Buff toggles.

### Fixed
- **Non-Commodity Weapon Oil Buyouts (`Modules/ConsumablesAH.lua`, `Modules/ConsumablesUI.lua`)**: Added `CHAT_MSG_SYSTEM` (`ERR_AUCTION_WON_S`) and `AUCTION_HOUSE_SHOW_NOTIFICATION` / `FORMATTED_NOTIFICATION` confirmation signals, fixed `PlaceBid` recording `qty = 1`, removed sold `auctionID`s to force fresh buyout-ascending queries, submitted `PlaceBid` before hiding the modal, and skipped `CancelCommoditiesPurchase` for non-commodities.
- **Commodity Throttle Handling & Elixir Mutual Exclusivity (`Modules/ConsumablesAH.lua`, `Modules/ConsumablesUI.lua`, `Data/Consumables.lua`)**: Gated requests on `IsThrottledMessageSystemReady` / `AUCTION_HOUSE_THROTTLED_SYSTEM_READY` with up to 2 automatic retries, restored the `Scan AH` label when interrupted by Queue Buy, enforced Owl vs Sages/Whale mutual exclusivity, and removed false `BUFF_ALREADY_COVERED` warnings for Owl/Sages/Whale.

### Performance
- **Idle & Raid Sorting FPS (`Core/Compat.lua`, `Modules/Roster/GroupSorter.lua`, `Modules/Roster/TalentScanner.lua`, `Modules/InviteTool.lua`, `Modules/RaidCheck.lua`)**: Cached realm normalization and up to 512 name lookups in `Compat.NormalizeName`; added `GroupSorter:IsSorting()`; skipped duplicate `TalentScanner` scans during sorting and coalesced roster callbacks (`_rosterCbTimer`); cached `InviteTool._guildRankMap` and added `ScheduleAutoPromote(0.4)`; short-circuited `RaidCheck` `UNIT_AURA`/`UNIT_CONNECTION` when hidden or pending refresh and attached the popup `OnUpdate` ticker only during active ready checks.

## v0.3.2 (2026-12-24)

### Fixed
- **On-Demand Raid Conversion (`Modules/InviteTool.lua`)**: Renamed **Auto Convert to Raid** to **Auto Convert to Raid (>5)** and stopped blindly converting normal 5-player parties or groups inside 5-man dungeons (`GetInstanceInfo()` `"party"`).
- **Queued 6th-Member Invites & Battle.net Whisper (`Modules/InviteTool.lua`)**: Added outgoing invite hooks (`C_PartyInfo.InviteUnit`, `InviteUnit`, `BNInviteFriend`) and `CHAT_MSG_BN_WHISPER` auto-invite. When inviting a 6th member via whisper, Battle.net whisper, manual invite, guild-rank batch, or template-gap batch, FRT converts on demand and automatically retries the queued invite once raid conversion completes.
- **Chinese Keyword Splitting & Guild Roster Fallback (`Modules/InviteTool.lua`)**: Normalized CJK separators/punctuation for pure-ASCII Lua 5.1 splitting (`邀请`, `进组`), added `C_Club` guild roster fallback with `classToken` lookup, and auto-retried pending rank invites on `GUILD_ROSTER_UPDATE`.

## v0.3.1 (2026-12-24)

### Fixed
- **False 'Price Unavailable' & Partial-Stock Clamping (`Modules/ConsumablesAH.lua`)**: Cancels any active background AH scan and pre-queries the target item before locking a quote (`prequery` -> `quoting` -> `quoted`), and clamps requested quantity to available buyable stock (excluding own-account listings) so partial-stock warnings show properly.
- **Non-Commodity Item Auctions (`Modules/ConsumablesAH.lua`, `Modules/ConsumablesUI.lua`)**: Added `ITEM_SEARCH_RESULTS_UPDATED` / `CaptureItemBook` support for charged Weapon Oils (e.g. Lesser Mana Oil, Wizard Oil), skipping own-account listings and buying via `PlaceBid` buyout with a proper `NON_COMMODITY_SINGLE` warning table.
- **Error Formatting (`Modules/ConsumablesUI.lua`)**: Removed duplicate `[FRT]` prefix and included item name, quantity, and exact failure reason (`ONLY_OWN_AUCTIONS`, `NO_STOCK`, `PRICE_UNAVAILABLE`, `TIMEOUT`).

## v0.3.0 (2026-12-24)

### Added
- **Consumables & AH Planner (`Data/Consumables.lua`, `Modules/ConsumablesAH.lua`, `Modules/ConsumablesUI.lua`, `/frt prep`)**: Covers all 9 classes and 29 specs with WoW Forever (`16001`) items, Farm/Progression tiers (Progression: 3 flasks, 20 elixirs, 40 food, 30 main combat potions), raid-aware Natural Flasks and resist potions, Hunter gun/bow auto-detection, Tank/DPS-only single bomb recommendation (shared explosive CD), persisted bank inventory snapshots, Fill vs Direct Buy modes, and Auctionator shopping list export.
- **Equivalent-Stat Comparison & Anti-Scalp Baselines**: Healers use `+44 Healing Power` (`Sage's Tea 249870`), casters/Prot Pal use `+28 Spell Damage` (`Baked Salmon 13935` grouped with Lobster Stew & Nightfin Soup), with per-row `Swap` and bulk `Swap Cheaper` buttons plus EMA historical price baselines (spiked listings do not poison baselines) and a Reset Baselines button.
- **Spec-Filtered Inline Row Dropdowns & 10-Man Missing Buff Elixirs**: Flask, Weapon Oil (separated from Sharpening/Weight Stones; live Phase 1 oils only), and Hunter Ammo switch inline per row without resetting templates; unreleased items (`20748`, `20749`, `21023`) are hidden. Added multi-select `Missing Buffs` dropdown (`Elixir of Sages 250338`, `Elixir of the Owl 250337`, `Elixir of Greater Fortitude 250335`) with one-click group auto-detection and overlap warnings.
- **Verified-Success Queue Auto-Advance**: Queue Buy tracks in-mail purchases (`sessionBought`) with bag-delta reconciliation, strictly waits for server `COMMODITY_PURCHASE_SUCCEEDED` before advancing (10s `BUY_TIMEOUT` guard), and adds a `Skip` button in the confirmation modal.
- **Custom & Blank Templates**: Added `New Blank Template` in the Menu alongside save/rename/duplicate/delete and string import/export.
- **Dynamic 0/1/2/3+ Paladin Blessing Assignment & Checks (`Modules/BuffAssign.lua`, `Modules/RaidCheck.lua`)**: 1 Pal assigns/checks Kings only; 2 Pal assigns Kings + dual Might (melee/Hunters) & Wisdom (casters/healers/Prot Pal) and validates per-spec; 3+ Pal assigns Kings/Might/Wisdom separately and checks both Might & Wisdom for Hunters, Ret, Enh, Shaman Tank, and Cat Druid (showing exact `缺力量` / `缺回蓝` on miss).

### Fixed
- **Player Spec Auto-Detection (`Modules/Roster/TalentScanner.lua`, `Data/Consumables.lua`)**: Added `TalentScanner:GetPlayerSpecKey()` reusing FRT's native `C_Traits` scanner and `SpecRules.EvaluateSpec` so healers are no longer misidentified as Bear Druid.
- **UI & Dropdown Polish (`UI/Widgets.lua`, `Core/Compat.lua`, `Modules/ConsumablesUI.lua`)**: Added `Compat.TruncateUTF8` to eliminate mid-character truncation artifacts; fixed dropdown closer strata (`TOOLTIP`), toggle-close, right-edge clamping, disabled row dimming, and added hover tooltips inside the Add Item catalog modal.

## v0.2.7 (2026-12-23)

### Added
- **In-Game Post-Update Changelog Popup (`UI/ChangelogPopup.lua`, `/frt changelog`)**: Automatically displays release notes once out of combat after upgrading, with version switcher, auto-show toggle, and View Changelog button in Settings.

## v0.2.6 (2026-12-23)

### Added
- **In-Game Fight Log Analyzer (`Modules/FightLog.lua`, `/frt fight`)**: Added a dedicated sidebar page powered by post-combat `C_DamageMeter` and `C_DeathRecap` APIs. Automatically archives fights out of combat (default max 25 fights) with manual capture and demo preview support. Covers 8 metrics (Damage Done, Healing Done, Damage Taken, Avoidable Damage, Enemy Focus, Interrupts, Dispels, Deaths), per-player spell & target focus breakdown, chronological death recap timeline with fatal/overkill highlights, one-click chat announcements, and scrollable text export.

### Improved
- **Grouped Attendance Browser (`Modules/Logs.lua`)**: Revamped Attendance & Logs to group snapshots by Date + Zone (e.g. `今天 · 海加尔峰`). Clicking a session shows all deduplicated participating member IDs with attendance ratios (`5/5`), plus a per-Boss filter dropdown and clean one-ID-per-line export.

### Fixed
- **Export Text Modal Overflow (`UI/Widgets.lua`, `Modules/Logs.lua`)**: Replaced the bare multiline `EditBox` with a reusable clipped `W.ShowScrollableTextModal` featuring mouse-wheel scrolling, auto-height sync, and one-click Select All.
- **Settings Language Dropdown Alignment (`Modules/Settings.lua`)**: Right-aligned `langDrop` flush with `presetDrop` and anchored `reloadBtn` to its left.

## v0.2.5 (2026-12-21)

### Added & Improved
- **Current-Instance-Only Buff Check (`Modules/RaidCheck.lua`)**: Added `GetCurrentInstanceContext()` and `IsMemberInCurrentInstance()` so that when inside a raid or dungeon (`IsInInstance()`), the Raid Check table, Ready Check popup, and manual/auto buff announcements filter out offline players and members outside the current instance (matching `UnitIsVisible`, raid roster `zone`, `C_Map.GetBestMapForUnit`, and `UnitPosition`). Open-world and Mock Raid modes remain unfiltered.
- **Preserved True Group-Slot Tags**: Computes `(subgroup, slotInGroup)` across the full raid before filtering so `1-3` stays `1-3` even when `1-2` is outside the instance; displays the skipped outside/offline count in the toolbar.
- **Auto-Refresh on Zone Change**: Registered `ZONE_CHANGED_NEW_AREA` to debounce-refresh visible Raid Check status when zoning into or out of an instance.

## v0.2.4 (2026-12-21)

### Added
- **Ready Check Auto-Announce (`Modules/RaidCheck.lua`, `Core/DB.lua`)**: Added an `autoAnnounceOnReadyCheck` toggle (default off to prevent accidental spam). When enabled, triggering `READY_CHECK` out of combat automatically scans and announces missing selected buffs/consumables to the chosen channel.
- **Group-Slot (`1-1` / `2-2`) Ordered Display & Announce (`Modules/RaidCheck.lua`)**: Raid Check table, Ready Check popup, and chat announcements now sort strictly by `(subgroup, slotInGroup)` (e.g., `1-1`, `1-2`, `2-2`) and report missing items per member (e.g., `1-1 Name(Flask/Fort); 2-2 Name(Food/Int)`) packed into <= 225-byte lines.

### Improved
- **Real-Time Debounced Refresh (`Modules/RaidCheck.lua`, `Modules/BuffAssign.lua`)**: Automatically refreshes visible Raid Check & Ready Check popup status on `UNIT_AURA`, `GROUP_ROSTER_UPDATE`, `UNIT_CONNECTION`, and `PLAYER_REGEN_ENABLED`, and refreshes Buff Assign on roster/combat changes.

### Fixed
- **Shaman Totem Exclusivity & Spec Keys (`Modules/BuffAssign.lua`)**: Enforced element mutual exclusivity (`sha_air` / `sha_earth` / `sha_water`) so a single Shaman is no longer assigned multiple conflicting totems of the same element; prioritized mana/healer-heavy parties for Mana Spring Totem; fixed Balance Druid and Arcane Mage spec-key matching.

## v0.2.2 (2026-12-19)

### Added
- **Buff & Totem Duty Assignments (`Modules/BuffAssign.lua`)**: Added as Sub-tab 2 (`职责分配` / `Buff Assign`) inside **Raid Check** (with `/frt buffs`, `/frt assign`, and Minimap right-click menu shortcuts). Covers 7 class groups and 23 WoW Forever slots (Paladin Blessings & Auras, Shaman Totems, Priest/Druid/Mage/Warlock/Warrior/Rogue duties) with spec-priority auto-assignment, manual member dropdowns, multi-channel chat announcements, and one-click export to Tactical Note.
- **Ready Check Confirmation Popup for RL & Assistants (`Modules/RaidCheck.lua`)**: Automatically pops up out of combat for Raid Leader / Raid Assistants (`A`) on `READY_CHECK` (toggleable in Raid Check toolbar; previewable anytime via button or `/frt rcpopup`). Displays live ready status, countdown, missing Flasks/Food/core buffs, debounced `UNIT_AURA` updates while visible, channel-synced announce button, and auto-hide on combat start.

### Fixed
- **Multi-Line Chat Announcements (`Core/Compat.lua`, `Modules/BuffAssign.lua`)**: Switched `Compat.SendChatLines` to synchronous hardware-event sending with `SanitizeChatLine` (replacing `|` with `/`, local print fallback on failure) and changed `BuffAssign` separators from `" | "` to `" / "` so all lines send reliably in WoW Forever.

## v0.2.1 (2026-12-19)

### Improved
- **Raid Check Announce (`Modules/RaidCheck.lua`)**: Added multi-select checkbox dropdown to choose exactly which buffs/consumables to announce (`Flask/Elixir`, `Food`, `Fort`, `MotW`, `Int`, `Spirit`, `Kings`, `Might/Wis`) with one-click **`All`** and **`Flask+Food`** presets.
- **Target Channel Picker (`Core/Compat.lua`, `RaidCheck.lua`, `RosterUI.lua`)**: Added shared 8-channel selector (`Auto`, `Raid`, `Raid Warning`, `Party`, `Guild`, `Officer`, `Say`, `Self Only`) for both Raid Check and Roster Gap Announce.
- **Mana-Only Buff Filtering**: `Intellect` and `Spirit` are now only checked on mana-using classes (Warriors and Rogues show `-` and are never falsely reported as missing).
- **Safe Multi-Line Chunking**: Long player name lists automatically split into <= 225-byte lines paced `0.15s` apart to avoid WoW's 255-byte chat limit.

## v0.2.0 (2026-12-19)

### Added
- **Custom Addon Icon (`Media/FRT_Icon.tga` & `FRT_Icon.png`)**: Cropped and converted to `256x256` 32-bit BGRA TGA for WoW Forever; wired into `## IconTexture`, main panel header, Setup Wizard header, minimap button, Blizzard Options panel, and GitHub README.
- **Standalone Minimap Button (`UI/MinimapButton.lua`)**: Supports circular & square minimaps, drag-to-reposition with angle persistence, lock toggle, hover tooltip with current template name, `Shift + Left-Click` to toggle HUD Unlock Mode, and right-click quick menu.
- **Blizzard Options Panel (`UI/BlizzardOptions.lua`)**: Registered under `ESC -> Options -> AddOns` (`Settings.RegisterCanvasLayoutCategory` with `InterfaceOptions_AddCategory` fallback) with quick launch buttons, live-synced toggles, language selector, and slash command cheat sheet.

### Changed
- GitHub homepage (`README.md`) is now Simplified Chinese; English documentation moved to `README.en-US.md`.

## v0.1.0 (2026-12-19)

Initial public release of **ForeverRaidTools** for *World of Warcraft: Forever* (`Camelot`, Interface `16001`).

### Added
- **Roster Setup & Talent-Based Auto-Sorting**:
  - 4-tier spec detection pipeline: Manual Override (`L0`) -> `C_Traits` talent points + signature SpellIDs (`L1`, e.g., Bear Tank `Natural Reaction` / `417051`, Fury-Prot Warrior, Hybrid Prot Paladin, Enhancement Shaman Tank) -> Out-of-combat Aura Hints (`L2`) -> `UnitGroupRolesAssigned` fallback (`L3`).
  - Live async target diagnostic (`InspectUnitNow`) supporting non-party passersby, displaying localized talent/spell names instead of raw SpellIDs.
  - 2-phase safe raid sorter (`SetRaidSubgroup` -> `SwapRaidSubgroup`) with full offline **Mock Raid** testing (`10 / 20 / 40 / shuffle / off`).
  - Shareable template strings (`!FRT:TPL:v1:`) with Base64 + Adler-32 checksum (no `loadstring`).
- **22 Built-in WoW Forever Raid & Boss Templates**:
  - **The Barrow Deeps (10m)**: 6 templates (General Prog, Speed Farm, Well of Sorrow, Khalith, Ravus & Darlissa, Sonya / Umbrinoth).
  - **Hyjal Summit (20m)**: General All-Buffs template + all 13 individual boss templates (`Bandalar` through `The Wild King`).
  - **Onyxia's Lair (40m)**: Standard (`3T 9H 28DPS`) & Speed (`2T 8H 30DPS`).
  - Raid filter buttons + live boss/mechanic search + scrollable dropdown menu.
- **Raid Check**: Flask/Elixir, Food, and full-name buff columns (`Fort / MotW / Int / Spirit / Kings / Might/Wis` | `耐力 / 爪子 / 智力 / 精神 / 王者 / 力量/回蓝`).
- **Tactical Note HUD**: Synced raid note + personal note, raid markers, `{spell:ID}`, `{time:MM:SS}` encounter countdown highlighting, presets, and test timer.
- **Marks Bar**: Taint-free `SecureActionButtonTemplate` bar for target marks (1-8), world markers (1-8 + clear), Ready Check, and Pull Countdown.
- **Invite & Group Tools**: Whisper auto-invite, template-gap guild invites, **real guild rank multi-select checkboxes** for batch inviting and auto-promoting Raid Assistants (`A`).
- **Attendance & Combat Logs**: Auto-log raids/dungeons, encounter pull snapshots, and text export.
- **Localization & Setup Wizard**: Full `zhCN` / `enUS` bilingual support (auto-follows client `GetLocale()`, manual override in Settings), 4-step First-Time Setup Wizard (`/frt setup`), and automatic theme sync with **EllesmereUI** when installed.

### Changed & Optimized
- Removed `MVP` badge from the Roster Setup sidebar item.
- Pooled sidebar buttons & section labels in `UI/MainFrame.lua` to eliminate frame/FontString churn on search.
- Added `entrySpellCache` and `watchedSpellsCache` in `TalentScanner.lua` to avoid redundant `C_Traits` metadata lookups during 40-man scans.
- Added `0.12s` refresh coalescing and visibility gating in `RosterUI.lua`.
- Eliminated redundant regex & `SetText` updates in `Note.lua` encounter ticker ticks.
- Throttled background `GUILD_ROSTER_UPDATE` and `READY_CHECK` work when respective pages are hidden.
