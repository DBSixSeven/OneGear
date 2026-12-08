<p align="center">
  <img src="Textures/Logo_CurseForge.png" alt="OneGear Logo" width="220" />
</p>

<h1 align="center">OneGear</h1>

<p align="center">
  <strong>Standalone Multi-Version Gear Advisor for World of Warcraft</strong><br/>
  <em>Supports <strong>Retail (Midnight)</strong>, <strong>WoW Forever</strong>, <strong>Classic Era</strong>, <strong>Classic Hardcore</strong>, <strong>Season of Discovery</strong>, <strong>Burning Crusade Anniversary</strong>, and <strong>Mists of Pandaria Classic</strong>.</em>
</p>

---

## Why OneGear?

Linear stat-weight addons only see raw Strength, Intellect, or Agility — leaving you guessing on **trinkets**, **weapon procs**, **on-use cooldowns**, and **set bonuses**.

**OneGear** reads item tooltips live in-game, pairs simulation-derived / expansion-tuned stat weights with a smart proc & on-use heuristic engine, and gives you a single clean upgrade percentage everywhere you look for gear — with zero external addon dependencies.

---

## Core Features

### Instant Tooltip Verdicts
- **Clean by Default:** Hover over any item to see only what matters — your active spec scale, a crisp green arrow, and the exact percentage upgrade (for example, `+6.4% upgrade`).
- **Full Math on Shift:** Hold **Shift** anytime to inspect the exact **Total Score**, **Base**, **Effect**, and **Set** breakdown, the equipped baseline comparison, the active level bracket, and every proc or cooldown calculation line by line.
- **Automatic Spec Tracking & Multi-Spec Compare:** Automatically follows your active specialization on **Retail** and **Mists of Pandaria Classic**, or lets you enable multiple specs (such as Tank + DPS, or Retribution + Holy) simultaneously.

### Beyond Raw Stat Weights: Procs, Trinkets, Relics & Set Bonuses
- **Live Effect Scoring:** Evaluates `Use:` stat buffs, direct damage/healing/mana cooldowns, absorb shields, `Chance on hit:` / `Equip:` procs, extra-attack swings, reactive damage, and **Relic / spell-specific bonuses** (Druid Idols, Paladin Librams, Shaman Totems, cost reductions, ability damage/healing/crit/AP, and duration) directly from tooltip text.
- **Set Bonus Awareness:** Automatically adds the value of activating a new set bonus and subtracts the penalty if equipping an item would break a set bonus you are already wearing.
- **Curated Overrides + Patch Safety:** Includes verified tuning for iconic **WoW Forever**, **Classic Era**, and **TBC Anniversary** trinkets and proc weapons (such as *Hand of Justice*, *Briarwood Reed*, *Neltharion's Tear*, *Dragonspine Trophy*, *The Skull of Gul'dan*, and *Zandalarian Hero Charm*). If a future patch changes an item's tooltip wording, OneGear detects the change automatically and falls back to live heuristic math (`[Est*]`) instead of trusting stale numbers.

### Multi-Flavor Smart Leveling
OneGear adapts automatically to your game client, ruleset, and character level across **5 automatic level brackets**:
- **WoW Forever & Classic Era (1–60):** `1–19` · `20–39` · `40–49` · `50–59` · `Level 60`
- **Classic Hardcore:** Automatically boosts survivability stat value (*Stamina*, *Armor*, *Health*, *HP5*, *Resistances*) while leveling.
- **Season of Discovery:** Automatically unlocks SoD rune roles (*Mage Arcane Healer*, *Rogue Tank*, *Warlock Metamorphosis Tank*, *Shaman Enhancement Tank*, *Hunter Melee Survival*).
- **Burning Crusade Anniversary (1–70):** `1–19` · `20–39` · `40–57` · `58–69` · `Level 70` — uses authentic Combat Rating & gem socket weights.
- **Mists of Pandaria Classic (1–90):** `1–39` · `40–59` · `60–79` · `80–89` · `Level 90` — supports Mastery, Hit/Expertise, PvP Power/Resilience, Monk & Death Knight, and Titan's Grip 2H dual-wielding.
- **Retail / Midnight (1–90):** `1–29` · `30–59` · `60–69` · `70+` · `Max Level` — supports Mastery, Versatility, Leech, Avoidance, Speed, gem sockets, Demon Hunter *(incl. Devourer)*, Evoker, and active armor-tier rules.

### Green Upgrade Arrows Everywhere
Never miss an upgrade while questing, looting, or clearing bags:
- **Bags:** Blizzard default bags, **BetterBags**, **EllesmereUIBags**, **DaylightUI Bags**, and **Baganator**
- **Quest Rewards:** Instant upgrade arrows on Blizzard quest dialogs/logs and **DaylightUI** quest windows & journal
- **Vendors:** Spot merchant upgrades before buying (Blizzard & **DaylightUI** vendor UI)
- **Loot Windows:** Highlight drops the moment a boss or chest opens
- **Need / Greed Rolls:** Upgrade arrows right on Blizzard and **DaylightUI** group loot roll frames
- Customize minimum upgrade % threshold, arrow size, corner position (`TL` / `TR` / `BL` / `BR`), and level-requirement filtering (offhands also compare against equipped two-handed weapons when you cannot dual-wield 2Hs).

### Full Weight Builder & Pawn / Raidbots Compatibility
- **In-Game Weight Editor:** Create, clone, rename, and delete custom scales, or adjust any individual stat weight live.
- **Import & Export:** Paste **Pawn v1**, **Raidbots**-formatted Pawn strings, or **OneGear v1** stat strings directly with live validation preview, or export your custom OneGear scales to share.
- **Custom Item Overrides:** Override or fine-tune any specific item ID with your own bonus EP value and note.

### Modern Dark UI & Quick Access
- Minimalist control window with **Dusk**, **Night**, and **Graphite** color schemes.
- **Minimap Button** (draggable, toggleable, and compatible with both Blizzard's minimap and minimap collectors like **EllesmereUIMinimap**).
- **Character Window Button** positioned cleanly on Blizzard's Character frame and docked neatly in **DaylightUI's** Character footer (`Auto`, `Left`, `Right`, or `Off`).
- Also accessible from **Game Menu → Settings → AddOns → OneGear** and the Minimap Addon Compartment.
- **Automatic Update Alerts:** Silently exchanges version checks with guild, party, and raid peers and notifies you once per session when a newer OneGear version is available.
- **Full Multi-Language Support:** Works natively across all 11 WoW client languages (**English**, **German**, **French**, **Spanish**, **Portuguese**, **Italian**, **Russian**, **Korean**, **Simplified Chinese**, and **Traditional Chinese**) with translated UI, tooltips, and language-independent gear & effect scoring.

---

## Supported Classes & Specs (All 13 Classes)

- **Warrior:** Arms · Fury · Protection
- **Paladin:** Retribution · Protection · Holy *(+ Forever Shockadin)*
- **Hunter:** Beast Mastery · Marksmanship · Survival *(+ SoD Melee Survival)*
- **Rogue:** Assassination · Combat / Outlaw · Subtlety *(+ SoD Tank)*
- **Priest:** Discipline · Holy · Shadow
- **Death Knight** *(MoP & Retail)*: Blood · Frost · Unholy
- **Shaman:** Elemental · Enhancement · Restoration *(+ Forever / SoD Enhancement Tank)*
- **Mage:** Arcane · Fire · Frost *(+ Forever Battle Mage & SoD Arcane Healer)*
- **Warlock:** Affliction · Demonology · Destruction *(+ SoD Metamorphosis Tank)*
- **Monk** *(MoP & Retail)*: Brewmaster · Mistweaver · Windwalker
- **Druid:** Balance · Feral / Feral Cat · Bear / Guardian Tank · Restoration
- **Demon Hunter** *(Retail)*: Havoc · Vengeance · Devourer
- **Evoker** *(Retail)*: Devastation · Preservation · Augmentation

---

## Quick Start & Slash Commands

Type **`/og`** in chat (or click the **Minimap Icon** or **OneGear** button on your Character Window) to get started.

| Command | Action |
| :--- | :--- |
| `/og` | Open the OneGear options window |
| `/og weights` | Open the custom scale & stat-weight editor |
| `/og import` | Open the Pawn / OneGear string importer & exporter |
| `/og ui` | Open arrows, minimap icon, character button & theme settings |
| `/og settings` | Open the Blizzard AddOn Settings panel |
| `/og scale <name>` | Quickly toggle or activate a spec scale |
| `/og detail` | Toggle detailed math breakdown on tooltips |
| `/og arrows` | Check arrow hook diagnostics across bags & roll frames |
| `/og override` | Manage custom item ID score overrides |
| `/og diag` | Scan equipped & bag gear for any unrecognized tooltip lines |
| `/og test` | Print active flavor, spec, level band & override summary |

---

<details>
<summary><strong>Developer & Contributor Info</strong> (Architecture, Syncing Forever Data, License)</summary>

### Architecture

```text
OneGear/
├── OneGear.toc               # Multi-flavor addon manifest & SavedVariables
├── Init.lua                  # Addon bootstrap, events & slash commands
├── Compat/
│   └── Compat.lua            # Multi-flavor detection, API wrappers & class/slot rules
├── Locales/
│   ├── Locales.lua           # Locale metatable fallback (enUS/enGB)
│   └── *.lua                 # deDE, frFR, esES/esMX, ptBR, itIT, ruRU, koKR, zhCN, zhTW
├── Data/
│   ├── Weights_Retail.lua    # Retail (Midnight) 13-class weights
│   ├── Overrides_Retail.lua  # Retail overrides container
│   ├── Weights_Forever.lua   # WoWSims Forever & baseline weights
│   ├── Overrides_Forever.lua # Curated Forever item overrides + fingerprints
│   ├── ItemEffects_Forever.lua # Language-independent Forever Use/Proc effects by itemID
│   ├── Weights_Classic.lua   # Classic Era & Season of Discovery weights
│   ├── Overrides_Classic.lua # Curated Classic Era item overrides
│   ├── Weights_TBC.lua       # Burning Crusade Anniversary Level 70 rating weights
│   ├── Overrides_TBC.lua     # Curated TBC trinket overrides
│   ├── Weights_MoP.lua       # Mists of Pandaria Classic 11-class weights
│   └── Overrides_MoP.lua     # MoP overrides container
├── Core/
│   ├── Parser.lua            # Multi-flavor & multi-locale tooltip/stat scanner
│   ├── Heuristics.lua        # Proc, on-use, absorb, set bonus & override evaluator
│   ├── Engine.lua            # 5-bracket scoring, slot comparison & upgrade delta
│   ├── Tooltip.lua           # GameTooltip verdict & Shift-breakdown rendering
│   ├── UpgradeArrows.lua     # Blizzard, BetterBags, EllesmereUIBags, DaylightUI & Baganator overlays
│   └── VersionCheck.lua      # Guild/group peer-to-peer update notifier
├── UI/
│   ├── Theme.lua             # Dusk / Night / Graphite color tokens & widgets
│   ├── Options.lua           # Main configuration frame
│   ├── CharacterButton.lua   # Character window quick-access button
│   ├── MinimapButton.lua     # Draggable circular minimap button
│   └── BlizzardSettings.lua  # Blizzard Settings panel & Addon Compartment
└── tools/
    ├── curated_items.json       # Curated Forever items manifest
    ├── forever_db_snapshot.json # Baseline snapshot for Forever item diffing
    ├── sync_forever.js          # Zero-dependency Node.js Forever data sync script
    ├── check_item_changes.js    # Weekly buff/nerf, new-item & parser-coverage watcher
    ├── audit_parser.js          # Offline Forever item effect coverage auditor
    └── deploy_local.ps1         # Local sync helper across installed WoW flavors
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

</details>
