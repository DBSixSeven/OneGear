![OneGear Logo](Textures/Logo_CurseForge.png)

# OneGear

**Standalone Gear Advisor for World of Warcraft: Forever & Retail (Midnight)**  
*Supports Retail (Midnight) and WoW Forever in one lightweight package — zero external dependencies.*

---

### Why OneGear?

Linear stat-weight addons only count basic stats — leaving you guessing on **trinkets**, **weapon procs**, **on-use cooldowns**, and **set bonuses**.

**OneGear** scans item tooltips live in-game, pairs **WoWSims Forever** simulation weights and **Retail** baseline weights with a built-in proc, absorb, and on-use heuristic engine, and shows a single clean upgrade percentage everywhere you look for gear.

---

### Core Features

- **Clean Tooltip Verdicts:** Hover any item for your active spec scale, a green upgrade arrow, and the exact percentage gain (for example, **+6.4% upgrade**). Hold **Shift** anytime for full **Base / Effect / Set** math, equipped baseline score, and active level bracket.
- **Automatic Spec Tracking & Multi-Spec Compare:** Automatically follows your active specialization on **Retail**, or lets you compare multiple specs (e.g., Tank + DPS, or Retribution + Holy) simultaneously on **WoW Forever**.
- **Procs, Trinkets, Relics & Set Bonuses:** Evaluates `Use:` stat/damage/heal/absorb cooldowns, `Chance on hit:` & `Equip:` procs, extra-attack swings, reactive damage, Relic/spell-specific bonuses, and completing or breaking **Set Bonuses**.
- **Cap-Aware Hit & Expertise (WoW Forever):** Tracks equipped + talent Hit% and Expertise% so stats past cap score 0 EP (with customizable cap overrides in **Heuristics**).
- **Curated Forever Overrides + Patch Safety:** Includes Forever-verified tuning for iconic trinkets and proc weapons (*Hand of Justice*, *Briarwood Reed*, *Blackhand's Breadth*, *Diamond Flask*, *Mind Quickening Gem*, Naxxramas trinkets) — automatically detecting tooltip changes (`[Est*]`) so stale data never misleads you.
- **5 Smart Leveling Brackets per Flavor:** Automatically adjusts stat priorities from level 1 to max level across all classes and specs (including **Demon Hunter Devourer** & **Evoker** on Retail).

---

### Smart Leveling Brackets

OneGear automatically scales your stat priorities across **5 progressive brackets** tailored to each game version:

#### Retail (Midnight) — All 13 Classes / 40 Specs

| Bracket | Level Range | Focus & Progression |
| :--- | :--- | :--- |
| **Bracket 1** | **1–29** | Weapon/spell throughput, Primary Stat & Stamina |
| **Bracket 2** | **30–59** | Early secondary stat scaling & core rotation smoothing |
| **Bracket 3** | **60–69** | Mid-game transition & specialization stat ramp |
| **Bracket 4** | **70+** | Late-expansion leveling, Hero Talents & secondary tuning |
| **Bracket 5** | **Max Level** | Endgame **Midnight** baseline weights, trinkets & set bonuses |

#### WoW Forever — Level 1 to 60

| Bracket | Level Range | Focus & Progression |
| :--- | :--- | :--- |
| **Bracket 1** | **1–19** | Weapon/wand DPS, Stamina, Armor, Spirit & mana sustain |
| **Bracket 2** | **20–39** | Early stat scaling & core survivability/throughput |
| **Bracket 3** | **40–49** | Mid-game transition & secondary stat ramp |
| **Bracket 4** | **50–59** | Pre-raid tuning & hit/crit/haste build-up |
| **Bracket 5** | **60** | Level-60 **WoWSims Forever** raiding weights |

---

### Green Upgrade Arrows Everywhere

- **Bags:** Blizzard default bags, **BetterBags**, **EllesmereUIBags**, **DaylightUI Bags**, and **Baganator**
- **Quest Rewards & Vendors:** Blizzard frames and **DaylightUI** dialogs/journal
- **Loot & Group Rolls:** Loot slots plus Blizzard & **DaylightUI** Need/Greed roll cards
- **Smart Weapon & Armor Rules:** Enforces Retail armor specializations, Fury Titan's Grip 2H dual-wielding, and compares offhands against equipped 2H weapons when dual-wielding isn't available

---

### Customization, UI & Languages

- **In-Game Weight Builder & Pawn/Raidbots Strings:** Create/clone/edit scales live, import/export **Pawn v1** (including Raidbots strings) or **OneGear v1** strings, and add custom per-item EP overrides.
- **Native Blizzard UI & Quick Access:** Built with 100% native Blizzard frames & controls (`ButtonFrameTemplate`, native tabs, dropdowns, sliders, and checkboxes) so it automatically inherits skinning from **ElvUI**, **DaylightUI**, **EllesmereUI**, **Aurora**, and **Skinner** — accessible via the draggable **Minimap Icon**, **Character Window Button** (with **DaylightUI** footer docking), Addon Compartment, Blizzard Settings, and `/og` slash commands.
- **Peer Update Alerts & All 11 Client Languages:** Full translations and locale-independent scoring across English, German, French, Spanish (`esES`/`esMX`), Portuguese, Italian, Russian, Korean, Simplified Chinese, and Traditional Chinese.

---

## Developer & Contributor Info (Architecture, Syncing Forever Data, License)

### Architecture

```text
OneGear/
├── OneGear.toc               # Addon manifest & SavedVariables (Retail + Forever)
├── Init.lua                  # Addon bootstrap, events & slash commands
├── Compat/
│   └── Compat.lua            # Forever & Retail API wrappers and class/slot rules
├── Locales/
│   ├── Locales.lua           # Locale metatable fallback (enUS/enGB)
│   └── *.lua                 # deDE, frFR, esES/esMX, ptBR, itIT, ruRU, koKR, zhCN, zhTW
├── Data/
│   ├── Weights_Forever.lua   # WoWSims Forever & baseline weights
│   ├── Overrides_Forever.lua # Curated Forever item overrides + fingerprints
│   ├── ItemEffects_Forever.lua # Language-independent Forever Use/Proc effects by itemID
│   ├── Weights_Retail.lua    # Retail (Midnight) 13-class weights
│   └── Overrides_Retail.lua  # Retail overrides container
├── Core/
│   ├── Parser.lua            # Multi-flavor & multi-locale tooltip/stat scanner
│   ├── Heuristics.lua        # Proc, on-use, absorb, set bonus & override evaluator
│   ├── Engine.lua            # 5-bracket scoring, slot comparison & upgrade delta
│   ├── Tooltip.lua           # GameTooltip verdict & Shift-breakdown rendering
│   ├── UpgradeArrows.lua     # Blizzard, BetterBags, EllesmereUIBags, DaylightUI & Baganator overlays
│   └── VersionCheck.lua      # Guild/group peer-to-peer update notifier
├── UI/
│   ├── Options.lua           # Native Blizzard configuration window
│   ├── CharacterButton.lua   # Native Character window quick-access button
│   ├── MinimapButton.lua     # Draggable circular minimap button
│   └── BlizzardSettings.lua  # Native Blizzard Settings panel & Addon Compartment
└── tools/
    ├── curated_items.json       # Curated Forever items manifest
    ├── forever_db_snapshot.json # Baseline snapshot for Forever item diffing
    ├── sync_forever.js          # Zero-dependency Node.js Forever data sync script
    ├── check_item_changes.js    # Weekly buff/nerf, new-item & parser-coverage watcher
    ├── audit_parser.js          # Offline Forever item effect coverage auditor
    └── deploy_local.ps1         # Local sync helper to _forever_ and _retail_
```

### Syncing Forever Weights & Auditing Coverage

Refresh `Data/Weights_Forever.lua`, `Data/Overrides_Forever.lua`, and `Data/ItemEffects_Forever.lua` from `wowsims/forever` and `azeroth.wiki` (requires Node.js 18+):

```bash
node tools/sync_forever.js
```

Flags: `--weights-only`, `--overrides-only`, `--dry-run`

Audit Forever items against OneGear's parser rules or check for Forever item buffs, nerfs, and additions:

```bash
node tools/audit_parser.js --category relics --limit 60
node tools/check_item_changes.js --no-write
```

### License

Licensed under the [GNU General Public License v3.0](LICENSE).
