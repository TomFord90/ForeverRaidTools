# Changelog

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
