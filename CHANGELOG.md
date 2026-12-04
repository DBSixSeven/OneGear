# OneGear Changelog

## 0.3.1
- Switched addon license to GNU General Public License v3.0 (`GPLv3`).
- Added CurseForge project ID metadata (`## X-Curse-Project-ID: 1850675`).
- Updated UI color scheme label and removed leftover theme branding references.
- Fixed `Use:` / proc mana and health restore parsing (Lua pattern bug, periodic `every X sec for Y sec` tick scaling, and WoW `|4singular:plural;` cooldown tags) and ignored non-combat profession bonuses (Fishing, Herbalism, Mining, Skinning, etc.) in `/og diag`.
- Replaced the single `< 60` leveling weight band with **5 granular level brackets** (`1–19`, `20–39`, `40–49`, `50–59`, `60`) scaling Hit/Expertise/Crit/Haste/Penetration, weapon/wand DPS, Stamina/Hp5, and Intellect/Spirit/MP5 across your leveling journey (`Core\Engine.lua`, `Core\Heuristics.lua`).
- Added **Need / Greed group loot roll frame upgrade arrows** (`GroupLootFrame1..4` via `START_LOOT_ROLL` / `CANCEL_LOOT_ROLL` / `GroupLootFrame_OpenNewFrame` hooks and `C_TooltipInfo.GetLootRollItem`), with toggle options in `/og` and Blizzard Settings.

## 0.3.0
- Added automated Forever data sync pipeline (`tools\sync_forever.js` + `tools\curated_items.json`) pulling spec EP presets & Mechanics constants from `wowsims/forever` and live Forever item effects/fingerprints from Azeroth DB (`azeroth.wiki`).
- Regenerated `Data\Weights_Forever.lua` (19 specs synced directly from `wowsims/forever` + 14 Forever baseline specs across all 9 classes) and `Data\Overrides_Forever.lua` (Forever-accurate values verified from `azeroth.wiki`, e.g., Briarwood Reed `+15`, Blackhand's Breadth on-use `+5%` Crit, Eye of the Beast on-use `+7%` Spell Hit, Diamond Flask Forever heal, Mark of Tyranny `+620` HP CD).
- Added runtime tooltip-fingerprint staleness detection (`Core\Parser.lua` + `Core\Heuristics.lua`): if a Forever patch changes an item's tooltip text away from its override fingerprint, OneGear automatically ignores the stale override and falls back to live heuristics (`[Est*]`).

## 0.2.0
- Created custom **OneGear** logo (`Textures\Logo.tga`) wired into the AddOns list (`## IconTexture`), options sidebar, Character Window button, and Blizzard Settings.
- Restyled the entire interface in a clean dark-navy & gold aesthetic (`UI\Theme.lua`): Dusk / Night / Graphite schemes, 1px crisp hairlines, left sidebar navigation, sky-gradient header band, flat section cards, pill switches, custom sliders, and segmented selectors.
- Added **Character Window button** (`UI\CharacterButton.lua`) parented cleanly to `PaperDollItemsFrame` with smart auto-positioning alongside Pawn (`Auto` / `Left` / `Right` / `Hidden`).

## 0.1.2
- Simplified default item tooltips to show only the scale name, green up-arrow, and upgrade percentage on upgrades.
- Holding **Shift** (or enabling **Show score & Base/Effect summary** / **Show downgrades** in settings) reveals full numeric scores, Base/Effect/Set breakdowns, and downgrades.

## 0.1.1
- Shipped dedicated 32x32 green arrow texture (`Textures\UpgradeArrow.tga`) for bag/quest/merchant/loot overlays and inline tooltip arrows.
- Passed live `C_TooltipInfo.GetBagItem(bag, slot)` tooltip data into bag arrow evaluation and prevented empty/uncached item reads from poisoning the parse cache.
- Added `/og arrows` diagnostic command to inspect arrow hook status and per-bag-item upgrade verdicts.

## 0.1.0
- Added green upgrade arrows on bags (Blizzard default bags and DaylightUI_Bags / Baganator), quest reward buttons, merchant items, loot slots, and inline on item tooltips.
- Added full custom scale & stat-weight builder (**Weights** tab in `/og`): create, clone, rename, delete scales, change role, and edit individual stat weights live.
- Upgraded Pawn v1 & OneGear v1 string import/export with live validation preview, metadata/usability flag handling, expanded stat aliases, and scale selection for export.
- Added Blizzard **Settings -> AddOns -> OneGear** integration (`Settings.RegisterCanvasLayoutCategory`) and Addon Compartment quick toggle.
- Added settings for arrow visibility, minimum upgrade %, arrow corner & scale, inline tooltip arrow, equipped baseline score, hiding unusable items, and toggling set bonuses / curated overrides.

## 0.0.1
- Initial standalone WoW Forever (`Interface: 16001`) build.
- Layered architecture (`Compat/`, `Data/`, `Core/`, `UI/`) ready for future Retail and Classic support.
- Base stat scoring across all 9 Forever classes with automatic `< 60` leveling vs `60` endgame weight bands.
- Unified tooltip parser handling Forever-specific lines (plain MP5, Block Value, Ranged AP, Armor Penetration, split Melee/Ranged vs Spell crit, Forever zone/creature bonuses, armor weapon-damage, elemental melee damage, and party auras) with secret-value protection.
- Heuristic evaluator for `Use:` stat buffs, direct damage, mana/health restores, absorbs, `Chance on hit:` / `Equip:` procs, extra-attack procs, and reactive thorns.
- Set bonus delta calculation (gains from completing a threshold, losses from breaking an equipped set).
- Curated override database for iconic Classic/Forever trinkets and proc weapons, plus user custom overrides via UI or `/og override`.
- Pawn v1 and OneGear v1 string import/export support.
- Movable `/og` control window (Scales, Heuristics, Import/Export, Overrides) and `/og diag` unparsed-line scanner.
