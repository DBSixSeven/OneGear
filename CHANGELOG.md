# OneGear Changelog

## 1.1.5
- **Cap-Aware Hit & Expertise Scoring (WoW Forever):** Stops counting extra Hit% and Expertise% past your cap (factoring in equipped gear plus talent/racial bonuses, with configurable cap overrides in `/og` → **Heuristics** and **Settings → AddOns → OneGear**), and credits dropping wasted overcap Hit/Expertise for other stats.
- **Forever Tooltip & Rating Fixes:** Fixed static `"chance to hit/crit/dodge/parry/block"` lines (such as `Equip: Improves your chance to hit by 0.9%.`) so they parse directly instead of falling back to unscaled `GetItemStats` ratings; added safe Forever fallback rating scaling (`FOREVER_RATING_DIVISOR`); fixed a color-escape typo (`|||r`) in the tooltip summary separator; and added support for `inflicting`/`causing` proc damage, `Increased <Stat> +N`, `against <Creature>` conditional bonuses, and utility effects.
- **In-Game Gear Scanner (`/og scan` & `/og unparsed`):** Added a background item-cache scanner to verify tooltip parsing across all client gear items.

## 1.1.4
- **Automated CurseForge & Wago Publishing:** Integrated direct CurseForge (`OneGear-vX.Y.Z.zip`) and Wago Addons (`L6Jb496v`) release publishing via `BigWigsMods/packager@v2`.

## 1.1.3
- **100% Native Blizzard UI:** Replaced OneGear's custom dark theme (`UI/Theme.lua`) with native Blizzard frames and controls (`ButtonFrameTemplate`, `PanelTabButtonTemplate`, `MinimalSliderWithSteppersTemplate`, `WowStyle1DropdownTemplate`, `UICheckButtonTemplate`, `InputBoxTemplate`, `InsetFrameTemplate`, and `UIPanelButtonTemplate`) across `/og` and the Character Window button so OneGear matches Blizzard's native UI and automatically inherits skinning from ElvUI, DaylightUI, EllesmereUI, Aurora, and Skinner.
- **Native Blizzard AddOn Settings:** Migrated **Settings → AddOns → OneGear** to `Settings.RegisterVerticalLayoutCategory` with native checkboxes, sliders, dropdowns, section headers, search indexing, and Defaults support.

## 1.1.2
- **Taint-Free Bag & Tooltip State:** Moved all internal upgrade-arrow and tooltip-render tracking off Blizzard, EllesmereUIBags, and DaylightUI frames into weak-keyed tables (`__mode = "k"`), preventing secure `ItemButton` taint.
- **Retail Midnight & Forever API Hardening:** Replaced deprecated Blizzard XML templates (`InterfaceOptionsCheckButtonTemplate`, `OptionsSliderTemplate`) in Blizzard AddOn Settings with `UICheckButtonTemplate` and custom-rendered sliders, added `Compat.SafeText` secret-value guards on `CHAT_MSG_ADDON` version broadcasts, fixed `PLAYER_LEVEL_UP` level-bracket detection, and skipped redundant `tooltip:Show()` calls under `TooltipDataProcessor`.
- **Bag & Tooltip Performance Optimization:** Added a fast-path `Compat.IsCombatGearLink` check to skip `C_TooltipInfo` C-API queries on consumables/reagents/junk, localized hot Lua stdlib and WoW `C_*` API upvalues across all modules, pre-allocated static slot tables, added bounded parse/evaluation caches (`600` entries), and cached scale lookups.
- **LuaLS / Ketho Type Annotations:** Added `.luarc.json` (`Lua 5.1` workspace config, excluded from releases and local deploys) and EmmyLua annotations across runtime modules.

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
