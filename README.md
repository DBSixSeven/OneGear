<p align="center">
  <img src="Textures/Logo_CurseForge.png" alt="OneGear Logo" width="220" />
</p>

<h1 align="center">OneGear</h1>

<p align="center">
  Standalone World of Warcraft (Project Azeroth / Forever) gear advisor scoring base stats, equipped/inventory upgrades, proc &amp; on-use heuristics, set bonuses, and customizable stat weights.
</p>

---

## Features

- **Standalone Evaluation Engine**: Scores items directly from tooltip text and item stats without requiring external addons.
- **Proc, On-Use & Set Bonus Heuristics**: Evaluates equip procs, active trinket/weapon effects, and partial/completed set bonuses alongside primary and secondary stats.
- **Curated Overrides & Built-in Forever Presets**: Ships with class/spec stat weights and curated item overrides generated from `wowsims/forever` and `azeroth.wiki`.
- **Bag & Character Upgrade Arrows**: Displays crisp upgrade indicator arrows on bag slots, merchant/bank/loot items, and character gear comparisons.
- **Modern Minimalist UI**: Clean minimalist options frame with **Dusk**, **Night**, and **Graphite** theme presets, an integrated Character Frame toggle button, and Blizzard Settings panel integration.
- **Custom Scales & Pawn String Support**: Import/export Pawn-compatible stat weight strings or customize scales in-game per specialization.

## Slash Commands

| Command | Description |
| :--- | :--- |
| `/og` | Open the OneGear options window |
| `/og weights` | Open the stat weights & scale editor |
| `/og import` | Open the stat weight import/export dialog |
| `/og settings` | Open the general & theme settings tab |
| `/og scale <name>` | Switch active stat scale |
| `/og detail` | Toggle detailed tooltip score breakdown |
| `/og diag` | Print diagnostic information for debugging |
| `/og arrows` | Toggle upgrade arrow overlays on items |
| `/og override` | Inspect or manage curated item overrides |
| `/og test` | Run built-in evaluation diagnostics on sample items |

## Architecture

```text
OneGear/
├── OneGear.toc              # Addon manifest & SavedVariables declarations
├── Init.lua                 # Addon bootstrap, slash commands & event wiring
├── Compat/
│   └── Compat.lua           # Client API & compatibility shims
├── Data/
│   ├── Weights_Forever.lua  # Generated default class/spec weights
│   └── Overrides_Forever.lua# Generated curated item score overrides
├── Core/
│   ├── Parser.lua           # Tooltip & item stat scanner
│   ├── Heuristics.lua       # Proc, on-use & set bonus valuation
│   ├── Engine.lua           # Item scoring, slot comparison & upgrade delta
│   ├── Tooltip.lua          # GameTooltip score & breakdown injection
│   └── UpgradeArrows.lua    # Bag/container/UI upgrade arrow overlays
├── UI/
│   ├── Theme.lua            # Dusk / Night / Graphite color tokens & helpers
│   ├── Options.lua          # Main configuration frame
│   ├── CharacterButton.lua  # Character window quick-access button
│   └── BlizzardSettings.lua # Interface Options / Addon Compartment entry
└── tools/
    ├── curated_items.json   # Curated Forever items input list
    └── sync_forever.js      # Zero-dependency Node.js sync script
```

## Syncing Forever Data

To refresh `Data/Weights_Forever.lua` and `Data/Overrides_Forever.lua` from `wowsims/forever` and `azeroth.wiki` (requires Node.js 18+):

```bash
node tools/sync_forever.js
```

Optional flags:
- `--weights-only` — Only update `Data/Weights_Forever.lua`
- `--overrides-only` — Only update `Data/Overrides_Forever.lua`
- `--dry-run` — Preview changes without modifying Lua data files

## License

Licensed under the [GNU General Public License v3.0](LICENSE).
