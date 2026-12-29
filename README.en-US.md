<img src="ForeverRaidTools/Media/FRT_Icon.png" width="76" align="right" alt="ForeverRaidTools">

# ForeverRaidTools

> **[简体中文主页 (README.md)](README.md)** · **[Changelog (CHANGELOG.md)](CHANGELOG.md)**

**Spec-aware raid roster templates, auto-sorting, and raid utility suite built for World of Warcraft: Forever.**

[![Version](https://img.shields.io/badge/version-0.5.0-0CD29F?style=for-the-badge)](CHANGELOG.md)
[![License](https://img.shields.io/badge/license-MIT-3DA639?style=for-the-badge)](LICENSE)
[![Lua](https://img.shields.io/badge/Lua-5.1-2C2D72?style=for-the-badge)](https://www.lua.org/)
[![Client](https://img.shields.io/badge/WoW-Forever%2016001-DCA77F?style=for-the-badge)](#-installation)
[![Checks](https://img.shields.io/badge/offline%20checks-35%2F35%20passing-3DA639?style=for-the-badge)](CHANGELOG.md)

**Version 0.5.0** | MIT | Lua 5.1 | WoW Forever (Camelot `16001`) | Bilingual (`zhCN` / `enUS`)

---

**ForeverRaidTools (`FRT`, `/frt`)** lets raid leaders build **reusable, spec-based roster templates** instead of hardcoding player names. It reads real WoW Forever talent trees (`C_Traits`) and signature talents to distinguish hybrid specs (like Bear Tank vs Cat DPS), checks raid-wide and party-only buffs, and sorts your raid cleanly in two safe phases.

---

## Highlights

- **Spec-based auto-sorting & Native 1-5 Order** — Template slots accept Spec, Class, Role, or Player. Reorders real Blizzard `1-1`~`8-5` raid slots via 3-swap pivots (`raid1` anchor priority, throttle backoff, automatic fallback).
- **4-tier hybrid spec detection** — `L0 Manual Lock` -> `L1 C_Traits + Signature Talents` (e.g. Druid Bear Tank *Natural Reaction* `417051`, Fury-Prot Warrior, Hybrid Prot Paladin, Enhancement Shaman Tank) -> `L2 Aura Hints` -> `L3 Role Fallback`.
- **Live async target diagnostic** — Inspect yourself or any nearby player (even outside your party/raid), showing tree points and localized talent names.
- **22 built-in WoW Forever templates** — Ready-to-use comps for **The Barrow Deeps (10m)**, **Hyjal Summit (20m, all 13 bosses)**, and **Onyxia's Lair (40m)** with raid filters & boss search.
- **Offline Mock Raid testing** — Test scanning, matching, and sorting with 10 / 20 / 40 scrambled mock members (`/frt mock 20`).
- **Raid Check, Buff Assignments & RL/A Popup** — Tracks **Flask**, **Elixir** (independent columns, counts, and toggles with legacy config migration), Food, and full-name raid buffs (`Fort`, `MotW`, `Int`, `Spirit`, `Kings`, `Might/Wis`) with selectable announce items & 8-channel picker; filters out offline and out-of-instance players while inside a raid/dungeon (preserving true `1-1`/`2-2` slot tags and refreshing on zone change); supports optional Ready Check auto-announce (off by default) with group-slot ordered (`1-1` / `2-2`) per-member missing-buff reporting and debounced real-time refresh; auto-opens a live confirmation popup for Raid Leader / Assistants on Ready Check; includes a **Buff & Totem Duty Assignments** sub-tab (7 classes, 23 slots) with spec-priority auto-assignment (enforcing Shaman totem element exclusivity and dynamic 1/2/3+ Paladin Kings/Might/Wisdom assignment & per-spec validation) and one-click send to Tactical Note.
- **Consumables & AH Planner (`/frt prep`)** — Covers all 9 classes & 29 specs with a 352-item, 12-category searchable catalog, direct template Save & Sync All Chars, equivalent-stat stock deduplication (teal `*` badge & breakdown tooltip), anti-downgrade cheaper equivalent swaps, persisted bag + bank inventory, anti-scalp historical price baselines, non-commodity Weapon Oil buyouts, hover mouse-wheel queue buying, and `/frt ahdiag`.
- **Spell Rank Check (`/frt skills`)** — Checks learned max ranks across all 9 classes, 462 spells, and 1,482 ranks for WoW Forever, with a combat-safe login alert banner, talent/race/faction/superseded filtering, and per-character ignore list.
- **MRT-Style Fight Log Analyzer (`/frt fight`)** — Overview dashboard (wipe Boss HP%, clickable KPI cards, deaths timeline, one-click report), Absorbs & Effective Healing tabs, By Player / By Spell aggregation, death recap HP% bars, Overall view, Boss Only auto-capture, Pin/Delete, class filter, and search.
- **In-Game Changelog Popup (`/frt changelog`)** — Auto-shows release notes once out of combat after upgrading, with version switcher.
- **Tactical Note HUD** — Synced raid note + personal note with raid icons, `{spell:ID}`, `{time:MM:SS}` live countdown highlights, and presets.
- **Marks Bar** — Taint-free `SecureActionButtonTemplate` bar for target marks (1-8), world markers (1-8 + clear), Ready Check, and Pull Countdown.
- **Invite & Guild Rank Tools** — Whisper / Battle.net whisper auto-invite (with CJK keyword support), template-gap guild invites, on-demand `>5` raid conversion (keeps normal 5-player parties and 5-man dungeons intact, auto-retries the 6th invite after converting), and **real guild rank multi-select checkboxes** for batch inviting and auto-promoting Assistants (`A`).
- **Attendance & Combat Logs** — Auto-logging in raids/dungeons, pull roster snapshots, and text export.
- **Custom Icon, Minimap Button & Blizzard Options** — Standalone minimap button (circular/square support, drag & lock, right-click quick menu), `ESC -> Options -> AddOns` canvas panel, 4-step Setup Wizard (`/frt setup`), automatic `zhCN` / `enUS` switching, and **EllesmereUI** theme sync.

---

## Built-in Raid & Boss Templates (22 Total)

| Raid | Size | Templates | Key Focus |
| :--- | :---: | :---: | :--- |
| **The Barrow Deeps** | 10m | 6 | General Prog (2T/3H), Speed Farm (2T/2H), Well of Sorrow (4m DPS), Khalith (Poison), Ravus & Darlissa (Spread), Sonya / Umbrinoth (3H + Blood Pact) |
| **Hyjal Summit** | 20m | 14 | General All-Buffs + **all 13 individual bosses** (`Bandalar` through `The Wild King`), tuned for 3T waves, 5H dispel/AoE checks, Tranq Hunters, Kick Squads, and dual Tremor Totems |
| **Onyxia's Lair** | 40m | 2 | Standard (`3T 9H 28DPS`) & Speed (`2T 8H 30DPS`), MT Tremor + Blood Pact + heavy ranged for P2 |

---

## Slash Commands

| Command | Action |
| :--- | :--- |
| `/frt` | Toggle main window |
| `/frt roster` | Open Roster Setup |
| `/frt note` | Open Tactical Note |
| `/frt rc` | Open Raid Check and scan |
| `/frt buffs` | Open Buff & Totem duty assignments |
| `/frt rcpopup` | Open/preview Ready Check audit popup |
| `/frt marks` | Open Marks Bar settings |
| `/frt pull [sec]` | Start pull countdown |
| `/frt invite` | Open Invite Tools |
| `/frt logs` | Open Attendance & Combat Logs |
| `/frt fight` | Open MRT-style Fight Log Analyzer |
| `/frt prep` | Open Consumables & AH Planner |
| `/frt skills` | Open Spell Rank Check |
| `/frt changelog` | View addon changelog |
| `/frt unlock` | Enter/exit HUD drag & 4px snap-align mode |
| `/frt scan` | Force rescan raid talent specs |
| `/frt mock [10\|20\|40\|shuffle\|off]` | Run offline mock raid simulation |
| `/frt apply <name>` | Auto-match and sort using a template name |
| `/frt setup` | Re-run First-Time Setup Wizard |

---

## Installation

1. Download the latest `ForeverRaidTools-v*.zip` from [**Releases**](../../releases).
2. Extract the **`ForeverRaidTools`** folder into `World of Warcraft\_forever_\Interface\AddOns\`.
3. Restart the game (or `/reload` on updates that do not add new `.toc` files) and type **`/frt`** or click the minimap button.

---

## License

MIT License — see [LICENSE](LICENSE).
