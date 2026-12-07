<p align="center">
  <img src="Textures/Logo_CurseForge.png" alt="OneGear Logo" width="220" />
</p>

<h1 align="center">OneGear</h1>

<p align="center">
  <strong>Standalone Gear Advisor for World of Warcraft: Forever</strong><br/>
  <em>Know every upgrade at a glance — base stats, trinket procs, on-use cooldowns, and set bonuses scored automatically from level 1 to 60.</em>
</p>

---

## Why OneGear?

Linear stat-weight addons only see raw Strength, Intellect, or Crit — leaving you guessing on **trinkets**, **weapon procs**, **on-use cooldowns**, and **set bonuses**.

**OneGear** reads item tooltips live in-game, combines **WoWSims Forever** simulation-derived stat weights with a smart proc & on-use heuristic engine, and gives you a single clean upgrade percentage everywhere you look for gear — with zero external addon dependencies.

---

## Core Features

### Instant Tooltip Verdicts
- **Clean by Default:** Hover over any item to see only what matters — your active spec scale, a crisp green arrow, and the exact percentage upgrade (for example, `+6.4% upgrade`).
- **Full Math on Shift:** Hold **Shift** anytime to inspect the exact **Total Score**, **Base**, **Effect**, and **Set** breakdown, the equipped baseline comparison, the active level bracket, and every proc or cooldown calculation line by line.
- **Compare Multiple Specs:** Track one primary spec or enable multiple specs (such as Tank + DPS, or Retribution + Holy) simultaneously.

### Beyond Raw Stat Weights: Procs, Trinkets, Relics & Set Bonuses
- **Live Effect Scoring:** Evaluates `Use:` stat buffs, direct damage/healing/mana cooldowns, absorb shields, `Chance on hit:` / `Equip:` procs, extra-attack swings, reactive damage, and **Relic / spell-specific bonuses** (Druid Idols, Paladin Librams, Shaman Totems, cost reductions, ability damage/healing/crit/AP, and duration) directly from tooltip text.
- **Set Bonus Awareness:** Automatically adds the value of activating a new set bonus and subtracts the penalty if equipping an item would break a set bonus you are already wearing.
- **Curated Forever Overrides + Patch Safety:** Includes Forever-verified tuning for iconic Classic & Forever trinkets and proc weapons (such as *Hand of Justice*, *Briarwood Reed*, *Blackhand's Breadth*, *Diamond Flask*, *Mind Quickening Gem*, and Naxxramas trinkets). If a future patch changes an item's tooltip wording, OneGear detects the change automatically and falls back to live heuristic math (`[Est*]`) instead of trusting stale numbers.

### Smart Leveling From 1 to 60
OneGear adjusts your stat priorities across **5 automatic level brackets**:
- **Lvl 1–19** · **Lvl 20–39** · **Lvl 40–49** · **Lvl 50–59** · **Level 60**
- Early brackets prioritize weapon/wand DPS, Stamina, Armor, and Spirit/mana sustain; mid-to-late brackets progressively ramp Hit, Expertise, Crit, and Haste toward level-60 WoWSims Forever raiding weights.

### Green Upgrade Arrows Everywhere
Never miss an upgrade while questing, looting, or clearing bags:
- **Bags:** Blizzard default bags, **DaylightUI Bags**, and **Baganator**
- **Quest Rewards:** Instant upgrade arrows on Blizzard quest dialogs/logs and **DaylightUI** quest windows & journal
- **Vendors:** Spot merchant upgrades before buying (Blizzard & **DaylightUI** vendor UI)
- **Loot Windows:** Highlight drops the moment a boss or chest opens
- **Need / Greed Rolls:** Upgrade arrows right on Blizzard and **DaylightUI** group loot roll frames
- Customize minimum upgrade % threshold, arrow size, corner position (`TL` / `TR` / `BL` / `BR`), and level-requirement filtering (offhands also compare against equipped two-handed weapons so 2H users never see false offhand arrows).

### Full Weight Builder & Pawn Compatibility
- **In-Game Weight Editor:** Create, clone, rename, and delete custom scales, or adjust any individual stat weight live.
- **Import & Export:** Paste **Pawn v1** or **OneGear v1** stat strings directly with live validation preview, or export your custom OneGear scales to share.
- **Custom Item Overrides:** Override or fine-tune any specific item ID with your own bonus EP value and note.

### Modern Dark UI & Quick Access
- Minimalist control window with **Dusk**, **Night**, and **Graphite** color schemes.
- **Character Window Button** positioned cleanly on Blizzard's Character frame and docked neatly in **DaylightUI's** Character footer (`Auto`, `Left`, `Right`, or `Off`).
- Also accessible from **Game Menu → Settings → AddOns → OneGear** and the Minimap Addon Compartment.
- **Automatic Update Alerts:** Silently exchanges version checks with guild, party, and raid peers and notifies you once per session when a newer OneGear version is available.
- **Full Multi-Language Support:** Works natively across all 11 WoW Forever client languages (**English**, **German**, **French**, **Spanish**, **Portuguese**, **Italian**, **Russian**, **Korean**, **Simplified Chinese**, and **Traditional Chinese**) with translated UI, tooltips, and language-independent gear & effect scoring.

---

## Supported Classes & Specs (All 9 Classes · 33 Specs)

- **Warrior:** Arms · Fury · Protection
- **Paladin:** Retribution · Protection · Holy · Shockadin
- **Hunter:** Beast Mastery · Marksmanship · Survival
- **Rogue:** Combat · Assassination · Subtlety
- **Priest:** Shadow · Holy · Discipline
- **Shaman:** Enhancement · Elemental · Restoration · Tank
- **Mage:** Frost · Fire · Arcane · Battle Mage (Arcane / Fire / Frost)
- **Warlock:** Affliction · Demonology · Destruction
- **Druid:** Feral Cat · Bear Tank · Balance · Restoration

---

## Quick Start & Slash Commands

Type **`/og`** in chat (or click the **OneGear** button on your Character Window) to get started.

| Command | Action |
| :--- | :--- |
| `/og` | Open the OneGear options window |
| `/og weights` | Open the custom scale & stat-weight editor |
| `/og import` | Open the Pawn / OneGear string importer & exporter |
| `/og settings` | Open arrows, character button & UI theme settings |
| `/og scale <name>` | Quickly toggle or activate a spec scale |
| `/og detail` | Toggle detailed math breakdown on tooltips |
| `/og arrows` | Check arrow hook diagnostics across bags & roll frames |
| `/og override` | Manage custom item ID score overrides |
| `/og diag` | Scan equipped & bag gear for any unrecognized tooltip lines |
| `/og test` | Run built-in evaluation diagnostics |

---

<details>
<summary><strong>Developer & Contributor Info</strong> (Architecture, Syncing Forever Data, License)</summary>

### Architecture

```text
OneGear/
├── OneGear.toc               # Addon manifest & SavedVariables
├── Init.lua                  # Addon bootstrap, events & slash commands
├── Compat/
│   └── Compat.lua            # Client API & compatibility shims
├── Locales/
│   ├── Locales.lua           # Locale metatable fallback (enUS/enGB)
│   └── *.lua                 # deDE, frFR, esES/esMX, ptBR, itIT, ruRU, koKR, zhCN, zhTW
├── Data/
│   ├── Weights_Forever.lua   # WoWSims Forever & baseline class/spec weights
│   ├── Overrides_Forever.lua # Curated Forever item overrides + fingerprints
│   └── ItemEffects_Forever.lua # Language-independent Use/Proc stat effects by itemID
├── Core/
│   ├── Parser.lua            # Tooltip & stat/effect scanner
│   ├── Heuristics.lua        # Proc, on-use, set bonus & override evaluator
│   ├── Engine.lua            # 5-bracket scoring, slot comparison & upgrade delta
│   ├── Tooltip.lua           # GameTooltip verdict & Shift-breakdown rendering
│   ├── UpgradeArrows.lua     # Bag, Quest, Vendor, Loot & Group Roll overlays
│   └── VersionCheck.lua      # Guild/group peer-to-peer update notifier
├── UI/
│   ├── Theme.lua             # Dusk / Night / Graphite color tokens & widgets
│   ├── Options.lua           # Main configuration frame
│   ├── CharacterButton.lua   # Character window quick-access button
│   └── BlizzardSettings.lua  # Blizzard Settings panel & Addon Compartment
└── tools/
    ├── curated_items.json      # Curated Forever items manifest
    ├── forever_db_snapshot.json # Baseline snapshot for Forever item buff/nerf & new-item diffing
    ├── sync_forever.js         # Zero-dependency Node.js Forever data sync script
    ├── check_item_changes.js   # Weekly buff/nerf, new-item & parser-coverage watcher
    ├── audit_parser.js         # Offline Forever item effect coverage auditor
    └── deploy_local.ps1        # Local sync helper to WoW _forever_\Interface\AddOns
```

### Syncing Forever Weights & Auditing Coverage

Refresh `Data/Weights_Forever.lua` and `Data/Overrides_Forever.lua` from `wowsims/forever` and `azeroth.wiki` (requires Node.js 18+):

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

</details>
