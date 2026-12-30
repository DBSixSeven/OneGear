# OneGear Changelog

## 1.1.13
- **Updated WoW Forever Item Data:** Synced the latest Forever stat weights, curated item data, and item effect updates, and added effect recognition for *Stalvan's Reaper* (`Lowers the Attack Power of the target by 40 for 1 minute.`).

## 1.1.12
- **Best Enchant Recommendations (Forever & Retail):** Tooltips now recommend the highest-scoring enchant for each enchantable slot based on your active spec's stat weights (covering 94 WoW Forever enchants and Retail Midnight enchants), toggleable via **"Show best enchant recommendation"** in `/og` and **Settings → AddOns → OneGear** across all 11 languages.

## 1.1.11
- **Complete Multi-Language UI Translations:** Localized all newer settings, Forever Hit/Expertise cap controls, and the **Compare** tab across all 11 supported client languages (`deDE`, `frFR`, `esES`/`esMX`, `ptBR`, `itIT`, `ruRU`, `koKR`, `zhCN`, `zhTW`, and `enUS`/`enGB`).

## 1.1.10
- **Side-by-Side Item Compare Tab (`/og compare`):** Drag and drop any two items, Shift-click links, or enter Item IDs to compare stats, proc/effect math, total scores, and `%` difference under any scale (with **Swap A ↔ B** and **Load Equipped -> A** shortcuts).
- **Normalized Scale Scores:** Added an optional **"Normalize scale scores (sum weights to 1.0)"** setting under `/og` and **Settings → AddOns → OneGear** so scores across different specs and imported Pawn/Raidbots strings share a comparable scale.
- **Ignore Enchants & Gems Option:** Added **"Ignore enchants & gems when comparing"** so unenchanted drops compare fairly against your enchanted/gemmed equipped gear.

## 1.1.9
- **Tier 1 Raid Token Evaluation (WoW Forever):** Added spec-aware scoring, redeemed item names, and green upgrade arrows for **Harbinger**, **Sentinel**, and **Warden** Corrupted Tier 1 tokens across all 9 Forever classes.
- **Expanded Dungeon & Raid Effect Recognition:** Added support for 60+ additional Forever item effects — including Expertise (`Reduces chance to be Dodged or Parried by X%`), weapon skill (`Increased Swords/Daggers/Maces/Bows/... +N`), capitalized tank stats (`Block Value`, `Block`, `Dodge`, `Parry`), creature-specific spell damage, lifesteal (*Spire of Hakkar*), and utility/CC procs — eliminating `Unparsed effect` warnings across Forever dungeons and raids.
- **Updated Forever Stat Weights & Curated Items:** Synced the latest Forever stat weights, curated overrides, and item effect database.

## 1.1.8
- **Slider Layout Fix (Retail & Forever):** Fixed slider min/max labels overflowing the left edge of the `/og` options window on **Heuristics** and **Arrows & UI**.

## 1.1.7
- **Per-Spec Scale Memory & Auto-Switching:** OneGear now remembers which **Class & Custom Scales** you have checked separately for each Retail specialization and WoW Forever dual-spec slot, automatically switching your active scores whenever you swap specs (toggleable in `/og` and **Settings → AddOns → OneGear**).
- **Retail 12.1.7 Compatibility & Smoother Bag Hover FPS:** Fixed live Retail (`12.1.7`) flagging OneGear as incompatible/out of date, and fixed repeated item re-parsing while hovering items in your bags for noticeably smoother frame rates.
- **Forever Loot-Roll Error Fix & New Effect Support:** Fixed a Lua error during group loot rolls and Hit/Expertise cap checks when the game protects combat numbers, and added recognition for 10 additional Forever weapon and trinket effects (including *Searing Blade*, *Blade of the Basilisk*, and *Eskhandar's Right Claw*).

## 1.1.6
- **More Accurate Weapon & Set Bonus Scoring:** Fixed tooltip parsing for weapon damage ranges and localized set-bonus lines so DPS and set-bonus gains/breaks are evaluated reliably.
- **Retail & Forever Reliability Fixes:** Improved item-stat fallback accuracy across Retail and WoW Forever, and cleaned up internal stat-cap and UI handling.

## 1.1.5
- **Hit & Expertise Cap Awareness (WoW Forever):** Stops valuing extra Hit% and Expertise% once your equipped gear and talents reach cap, and properly rewards swapping out wasted over-cap Hit/Expertise for other stats. You can customize or disable your target caps anytime under `/og` → **Heuristics** or **Settings → AddOns → OneGear**.
- **Accurate % Hit & Effect Tooltip Scoring:** Fixed an issue where decimal Hit% items (such as `0.9% Hit`) could be scored 10× too high or flagged as unparsed, fixed a stray `|r` formatting glitch on tooltips, and expanded support for proc damage, creature-specific bonuses (e.g. *+AP against Beasts*), and utility item effects.

## 1.1.4
- **Wago & CurseForge Auto-Updates:** Releases are now published directly to **CurseForge** and **Wago Addons** alongside GitHub.

## 1.1.3
- **Native Blizzard Interface:** Rebuilt the `/og` window, Character Window button, and **Settings → AddOns → OneGear** panel using standard Blizzard UI controls so OneGear matches your game client and automatically works with UI skins like **ElvUI**, **DaylightUI**, **EllesmereUI**, **Aurora**, and **Skinner**.

## 1.1.2
- **Performance & Stability Improvements:** Faster bag and loot scanning (consumables, reagents, and non-gear items are skipped immediately), lower memory usage during long sessions, taint-safe bag arrow overlays, and smoother level-up bracket transitions.

## 1.1.1
- **Streamlined Focus (WoW Forever & Retail Midnight Only):** Removed Classic Era, Classic Hardcore, Season of Discovery, Burning Crusade Anniversary, and Mists of Pandaria Classic weight tables and flavor branches (`## Interface: 120107, 120105, 16001`) to keep OneGear lean and focused on **WoW Forever** and **Retail (Midnight)**.

## 1.1.0
- **Multi-Flavor Support:** OneGear now runs natively across **Retail (Midnight)**, **WoW Forever**, **Classic Era**, **Classic Hardcore**, **Classic Season of Discovery**, **Burning Crusade Anniversary**, and **Mists of Pandaria Classic** from one unified package.
- **Retail (Midnight) & MoP Classic Support:** Added weights across all 13 Retail classes (40 specs incl. Demon Hunter Devourer & Evoker) and 11 MoP classes (34 specs incl. Death Knight & Monk), Mastery/Versatility/Leech/Avoidance/Speed/Socket parsing, Raidbots/Pawn import aliases, automatic active-spec tracking, Retail armor-tier checks, and Fury Titan's Grip 2H dual-wielding.
- **Classic Era, Hardcore, SoD & TBC Anniversary:** Added flavor-specific weight & curated trinket tables (per-1% Classic Era vs. Level 70 Combat Ratings + gem sockets in TBC), SoD rune roles (*Mage Arcane Healer*, *Rogue Tank*, *Warlock Metamorphosis Tank*, *Shaman Enhancement Tank*, *Hunter Melee Survival*), and automatic **Hardcore** leveling survivability weighting.
- **BetterBags & EllesmereUIBags Integration:** Added native upgrade arrows in **BetterBags** and **EllesmereUIBags** (grid, reagent bag, and bank), automatically anchoring cleanly opposite item-level text.
- **Standalone Minimap Icon:** Added a draggable circular minimap button (compatible with Blizzard's minimap and minimap collectors like **EllesmereUIMinimap**), toggleable in **Arrows & UI** and Blizzard AddOn Settings across all 11 locales.
- **Retail Proc & Tooltip Fixes:** Expanded proc heuristics for multi-paragraph stat procs, movement speed, absorb/damage procs, and variable combat-buff trinkets, while skipping non-combat items like Tabards and Shirts in `/og diag`.

## 1.0.5
- **Full Multi-Language Support (All 11 WoW Forever Locales):** OneGear's tooltips, options window, Blizzard Settings panel, Character Window button, and chat alerts are now translated into **English**, **German (`deDE`)**, **French (`frFR`)**, **Spanish (`esES`/`esMX`)**, **Portuguese (`ptBR`)**, **Italian (`itIT`)**, **Russian (`ruRU`)**, **Korean (`koKR`)**, **Simplified Chinese (`zhCN`)**, and **Traditional Chinese (`zhTW`)**.
- **Language-Independent Gear & Effect Scoring:** Added localized stat/tooltip recognition, European decimal-comma handling (e.g. `53,9` DPS), locale-safe curated item overrides, and an item-ID effect database so trinkets, procs, on-use items, and set bonuses score accurately in every WoW client language.

## 1.0.4
- **DaylightUI Need / Greed Loot Roll Arrows:** Green upgrade arrows now appear directly on **DaylightUI** group loot roll cards as well as Blizzard's default roll frames.
- **No Upgrade Tooltips on Consumables & Non-Gear Items:** Food, drinks, potions, scrolls, reagents, and other non-equippable items are no longer scored or shown as `+100% upgrade` in tooltips.

## 1.0.3
- **DaylightUI Character Window Button:** Fixed the Character Window button overlapping bottom gear slots when set to **Right** or **Auto** in DaylightUI — it now docks cleanly in DaylightUI's bottom footer beside **Equipment sets** (while keeping original Blizzard Character Window positioning unchanged).

## 1.0.2
- **Quest Reward & Vendor Arrows (Blizzard & DaylightUI):** Fixed green upgrade arrows on quest reward windows — now working reliably across Blizzard's quest/log frames as well as **DaylightUI** quest dialogs, quest journal, and vendor windows.
- **Relic & Spell-Specific Effect Scoring:** Added scoring for Druid Idols, Paladin Librams, Shaman Totems, and spell-specific `Equip:` bonuses (mana/energy/rage cost reduction, ability damage, healing, crit, AP, and duration), plus `+100% (Empty slot)` upgrade detection for empty slots.
- **Automatic Update Notifications:** OneGear now checks versions silently with guild, party, and raid peers and notifies you once per session when a newer version is available on CurseForge or GitHub.

## 1.0.1
- **Smarter Offhand Comparisons with Two-Handed Weapons:** Offhand items now compare against your equipped two-handed weapon instead of showing false `+100%` upgrades and green bag arrows while wearing a 2H weapon.
- **5 Granular Leveling Weight Brackets (`1–19`, `20–39`, `40–49`, `50–59`, `60`):** Stat priorities now scale smoothly across five level ranges as you level, with the active bracket shown in `/og` and when holding **Shift** on tooltips.
- **Need / Greed Loot Roll Upgrade Arrows:** Group loot roll windows now display green upgrade arrows on upgrades (toggleable in `/og` and Blizzard Settings).
- **Improved Restore & Cooldown Parsing:** Fixed instant and periodic mana/health `Use:` and proc restore effects (including plural cooldown tags), and stopped flagging non-combat profession bonuses like Fishing in `/og diag`.

## 1.0.0 — Initial Full Release
OneGear is ready for World of Warcraft: Forever — a standalone, lightweight gear advisor that scores base stats, procs, on-use trinkets, and set bonuses from level 1 to 60.

### Highlights
- **Clean Upgrade Tooltips**: Hover any item to see a green upgrade arrow and percentage gain at a glance. Hold **Shift** anytime for the full Base, Effect, and Set Bonus breakdown plus the active level bracket.
- **Green Upgrade Arrows Everywhere**: Automatically highlights upgrades in your **Bags** (Blizzard default bags, DaylightUI Bags, and Baganator), **Quest Rewards**, **Vendors**, **Loot Windows**, and **Need / Greed Group Roll Frames**.
- **Smarter Scoring for Procs, Trinkets & Set Bonuses**: Evaluates `Use:` stat buffs, damage/healing/mana cooldowns, absorb shields, `Chance on hit:` / `Equip:` procs, extra-attack procs, and completing or breaking item set bonuses.
- **Curated Forever Tuning with Patch Protection**: Ships with WoWSims Forever stat weights across all 9 classes (33 specs) and Forever-verified iconic trinket/weapon tuning — automatically falling back to live estimates if a future patch changes an item's effect.
- **5 Leveling Weight Brackets (1–19, 20–39, 40–49, 50–59, 60)**: Stat priorities adapt smoothly as you level — valuing Stamina, Spirit, mana sustain, and weapon/wand DPS early on, then ramping Hit, Expertise, Crit, and Haste toward level 60 raiding.
- **Full Customization & Pawn String Support**: Build, clone, or fine-tune stat weights in-game, import/export **Pawn** or **OneGear** weight strings, add custom per-item overrides, and switch between **Dusk**, **Night**, and **Graphite** UI themes.
- **Quick Access**: Open OneGear from the **Character Window** button, Blizzard **Settings → AddOns → OneGear**, the Addon Compartment, or `/og`.
