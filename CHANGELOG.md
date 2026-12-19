# Changelog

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
