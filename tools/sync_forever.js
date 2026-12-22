#!/usr/bin/env node
/**
 * OneGear Forever Data Sync Tool
 * Fetches live Forever stat weights from github.com/wowsims/forever
 * and live Forever item effects/fingerprints from azeroth.wiki.
 *
 * Usage:
 *   node tools/sync_forever.js [--weights-only] [--overrides-only] [--dry-run]
 */

const fs = require('fs');
const path = require('path');
const { fetchWowheadForeverItem } = require('./wowhead_forever');

const ROOT = path.resolve(__dirname, '..');
const WEIGHTS_OUT = path.join(ROOT, 'Data', 'Weights_Forever.lua');
const OVERRIDES_OUT = path.join(ROOT, 'Data', 'Overrides_Forever.lua');
const MANIFEST_PATH = path.join(__dirname, 'curated_items.json');

const WOWSIMS_RAW = 'https://raw.githubusercontent.com/wowsims/forever/master';
const WOWSIMS_DB_URL = `${WOWSIMS_RAW}/assets/database/db.json`;
const AZEROTH_API = 'https://azeroth.wiki/api/forever/items';
const EFFECTS_OUT = path.join(ROOT, 'Data', 'ItemEffects_Forever.lua');
const TOKENS_PATH = path.join(ROOT, 'Data', 'Tokens_Forever.lua');
const METAFORGE_API = 'https://metaforge.app/api/wow-forever';
const UA = { 'User-Agent': 'OneGear-DataSync/1.1 (github.com/DBSixSeven/OneGear)' };

function getMetaForgeHeaders() {
  const headers = { ...UA };
  if (process.env.METAFORGE_API_KEY) {
    headers['X-API-Key'] = process.env.METAFORGE_API_KEY;
  }
  return headers;
}

const args = new Set(process.argv.slice(2));
const WEIGHTS_ONLY = args.has('--weights-only');
const OVERRIDES_ONLY = args.has('--overrides-only');
const EFFECTS_ONLY = args.has('--effects-only');
const DRY_RUN = args.has('--dry-run');

const sleep = ms => new Promise(r => setTimeout(r, ms));

// Baseline specs (covers all 9 Forever classes + custom Forever specs without WoWSims EP presets)
const SPEC_SPECS = [
  {
    class: 'PALADIN', classID: 2, key: 'retribution', specID: 3, role: 'MELEE', label: 'Retribution',
    wowsims: { path: 'ui/specs/paladin/retribution/presets.ts', preset: 'Unsealed Wrath', norm: 'Strength' },
    baseline: { Strength: 1, Agility: 0.796, Stamina: 0.25, Intellect: 0.35, Spirit: 0.05, Ap: 0.417, CritRating: 15.98, HitRating: 16.17, HasteRating: 14.71, ExpertiseRating: 22.71, MeleeDps: 4.31, SpellDamage: 0.45, HolySpellDamage: 0.45, Healing: 0.02, Mp5: 0.35, Hp5: 0.04, Armor: 0.015, DefenseRating: 0.03, DodgeRating: 0.48, ParryRating: 0.6, BlockRating: 0.01, BlockValue: 0.01, Health: 0.02, Mana: 0.02, AllResist: 0.1, FireResist: 0.02, FrostResist: 0.02, NatureResist: 0.02, ShadowResist: 0.02, ArcaneResist: 0.02, ArmorPenetration: 0.4, SpellPenetration: 0.1, ProcDps: 3.0, ProcHps: 0.15 }
  },
  {
    class: 'PALADIN', classID: 2, key: 'protection', specID: 2, role: 'TANK', label: 'Protection',
    baseline: { Stamina: 1.0, Strength: 0.3, Agility: 0.4, Intellect: 0.2, Spirit: 0.05, Ap: 0.15, CritRating: 4.9, HitRating: 3.25, HasteRating: 2.5, ExpertiseRating: 4.88, MeleeDps: 0.5, SpellDamage: 0.85, HolySpellDamage: 0.85, Healing: 0.02, Mp5: 0.2, Hp5: 0.1, Armor: 0.2, DefenseRating: 0.85, DodgeRating: 7.8, ParryRating: 9.0, BlockRating: 0.8, BlockValue: 0.45, Health: 0.06, Mana: 0.02, AllResist: 0.25, FireResist: 0.05, FrostResist: 0.05, NatureResist: 0.05, ShadowResist: 0.05, ArcaneResist: 0.05, ProcDps: 1.8, ProcHps: 1.2 }
  },
  {
    class: 'PALADIN', classID: 2, key: 'holy', specID: 1, role: 'HEALER', label: 'Holy',
    baseline: { Healing: 1.3, SpellDamage: 1.0, HolySpellDamage: 1.0, Intellect: 0.85, Spirit: 0.3, Stamina: 0.3, CritRating: 11.2, HasteRating: 5.0, HitRating: 0.25, Mp5: 1.1, Hp5: 0.05, Mana: 0.04, Health: 0.02, Armor: 0.004, DefenseRating: 0.02, DodgeRating: 0.36, ParryRating: 0.3, BlockRating: 0.01, BlockValue: 0.01, Agility: 0.02, MeleeDps: 0.086, AllResist: 0.1, FireResist: 0.02, FrostResist: 0.02, NatureResist: 0.02, ShadowResist: 0.02, ArcaneResist: 0.02, ProcDps: 0.25, ProcHps: 2.5 }
  },
  {
    class: 'PALADIN', classID: 2, key: 'shockadin', specID: null, role: 'CASTER', label: 'Shockadin',
    wowsims: { path: 'ui/specs/paladin/retribution/presets.ts', preset: 'Holy Shock', norm: 'SpellDamage' },
    baseline: { SpellDamage: 1.0, HolySpellDamage: 0.85, Intellect: 0.4, CritRating: 7.7, HasteRating: 3.0, HitRating: 2.0, Mp5: 0.2, Stamina: 0.15, Strength: 0.2, Ap: 0.1, MeleeDps: 0.4, Spirit: 0.1, Mana: 0.03, Armor: 0.004, Health: 0.02, AllResist: 0.15, SpellPenetration: 0.4, ProcDps: 2.2, ProcHps: 0.5 }
  },
  {
    class: 'MAGE', classID: 8, key: 'frost', specID: 3, role: 'CASTER', label: 'Frost',
    baseline: { SpellDamage: 1.0, FrostSpellDamage: 0.92, FireSpellDamage: 0.03, ArcaneSpellDamage: 0.03, Intellect: 0.45, CritRating: 9.1, HitRating: 11.77, HasteRating: 5.5, Mp5: 0.3, Spirit: 0.1, Stamina: 0.1, Mana: 0.025, Health: 0.01, Armor: 0.004, RangedDps: 7.0, AllResist: 0.15, SpellPenetration: 0.6, ProcDps: 2.2, ProcHps: 0.1 }
  },
  {
    class: 'MAGE', classID: 8, key: 'fire', specID: 2, role: 'CASTER', label: 'Fire',
    baseline: { SpellDamage: 1.0, FireSpellDamage: 0.92, FrostSpellDamage: 0.03, ArcaneSpellDamage: 0.03, Intellect: 0.45, CritRating: 11.9, HitRating: 11.77, HasteRating: 5.5, Mp5: 0.3, Spirit: 0.1, Stamina: 0.1, Mana: 0.025, Health: 0.01, Armor: 0.004, RangedDps: 7.0, AllResist: 0.15, SpellPenetration: 0.6, ProcDps: 2.2, ProcHps: 0.1 }
  },
  {
    class: 'MAGE', classID: 8, key: 'arcane', specID: 1, role: 'CASTER', label: 'Arcane',
    baseline: { SpellDamage: 1.0, ArcaneSpellDamage: 0.5, FrostSpellDamage: 0.35, FireSpellDamage: 0.05, Intellect: 0.5, CritRating: 9.8, HitRating: 11.77, HasteRating: 5.5, Mp5: 0.3, Spirit: 0.1, Stamina: 0.1, Mana: 0.025, Health: 0.01, Armor: 0.004, RangedDps: 7.0, AllResist: 0.15, SpellPenetration: 0.6, ProcDps: 2.2, ProcHps: 0.1 }
  },
  {
    class: 'MAGE', classID: 8, key: 'battlemage_arcane', specID: null, role: 'CASTER', label: 'Battle Mage Arcane',
    baseline: { SpellDamage: 1.0, ArcaneSpellDamage: 0.5, FrostSpellDamage: 0.35, FireSpellDamage: 0.15, Intellect: 0.5, CritRating: 9.8, HitRating: 11.77, HasteRating: 5.5, Mp5: 0.3, Spirit: 0.1, Stamina: 0.15, Mana: 0.025, Health: 0.01, MeleeDps: 0.35, RangedDps: 7.0, Armor: 0.004, AllResist: 0.15, ProcDps: 2.2, ProcHps: 0.15 }
  },
  {
    class: 'MAGE', classID: 8, key: 'battlemage_fire', specID: null, role: 'CASTER', label: 'Battle Mage Fire',
    baseline: { SpellDamage: 1.0, FireSpellDamage: 0.92, FrostSpellDamage: 0.35, ArcaneSpellDamage: 0.05, Intellect: 0.45, CritRating: 11.9, HitRating: 11.77, HasteRating: 5.5, Mp5: 0.3, Spirit: 0.1, Stamina: 0.15, Mana: 0.025, Health: 0.01, MeleeDps: 0.35, RangedDps: 7.0, Armor: 0.004, AllResist: 0.15, ProcDps: 2.2, ProcHps: 0.15 }
  },
  {
    class: 'MAGE', classID: 8, key: 'battlemage_frost', specID: null, role: 'CASTER', label: 'Battle Mage Frost',
    baseline: { SpellDamage: 1.0, FrostSpellDamage: 0.92, ArcaneSpellDamage: 0.05, FireSpellDamage: 0.15, Intellect: 0.45, CritRating: 9.1, HitRating: 11.77, HasteRating: 5.5, Mp5: 0.3, Spirit: 0.1, Stamina: 0.15, Mana: 0.025, Health: 0.01, MeleeDps: 0.35, RangedDps: 7.0, Armor: 0.004, AllResist: 0.15, ProcDps: 2.2, ProcHps: 0.15 }
  },
  {
    class: 'DRUID', classID: 11, key: 'feral', specID: 2, role: 'MELEE', label: 'Feral Cat',
    wowsims: { path: 'ui/specs/druid/feral_ep.ts', varName: 'CatEp', norm: 'Agility' },
    baseline: { Agility: 1.0, Strength: 0.882, Stamina: 0.12, Intellect: 0.03, Spirit: 0.01, Ap: 0.361, FeralAp: 0.35, CritRating: 10.96, HitRating: 8.49, HasteRating: 3.06, ExpertiseRating: 8.12, MeleeDps: 4.9, Armor: 0.006, DodgeRating: 1.2, Hp5: 0.05, Mp5: 0.02, Health: 0.01, AllResist: 0.15, ArmorPenetration: 0.4, ProcDps: 3.0, ProcHps: 0.15 }
  },
  {
    class: 'DRUID', classID: 11, key: 'bear', specID: null, role: 'TANK', label: 'Bear Tank',
    wowsims: { path: 'ui/specs/druid/feral_ep.ts', varName: 'BearEp', norm: 'Stamina' },
    baseline: { Stamina: 1.0, Agility: 0.242, Strength: 0.298, Armor: 0.1, DefenseRating: 0.85, DodgeRating: 8.4, Ap: 0.135, FeralAp: 0.18, CritRating: 3.23, HitRating: 5.41, HasteRating: 2.0, ExpertiseRating: 10.53, MeleeDps: 4.9, Health: 0.05, Hp5: 0.05, AllResist: 0.15, ProcDps: 1.8, ProcHps: 1.2 }
  },
  {
    class: 'DRUID', classID: 11, key: 'balance', specID: 1, role: 'CASTER', label: 'Balance',
    wowsims: { path: 'ui/specs/druid/balance/presets.ts', preset: 'Pre-BiS', norm: 'SpellDamage' },
    baseline: { SpellDamage: 1.0, NatureSpellDamage: 0.5, ArcaneSpellDamage: 0.45, Intellect: 0.4, Spirit: 0.1, CritRating: 10.08, HitRating: 11.5, HasteRating: 10.0, Mp5: 0.3, Stamina: 0.1, Mana: 0.02, Armor: 0.004, AllResist: 0.15, SpellPenetration: 0.6, ProcDps: 2.2, ProcHps: 0.2 }
  },
  {
    class: 'DRUID', classID: 11, key: 'restoration', specID: 3, role: 'HEALER', label: 'Restoration',
    baseline: { Healing: 1.0, SpellDamage: 0.3, Intellect: 0.55, Spirit: 0.4, Mp5: 2.2, CritRating: 4.9, HasteRating: 4.0, Stamina: 0.08, Mana: 0.02, Armor: 0.004, AllResist: 0.15, ProcDps: 0.2, ProcHps: 2.5 }
  },
  {
    class: 'HUNTER', classID: 3, key: 'beast_mastery', specID: 1, role: 'RANGED', label: 'Beast Mastery',
    wowsims: { path: 'ui/specs/hunter/dps/presets.ts', preset: 'Weave', norm: 'Agility' },
    baseline: { Agility: 1.0, Ap: 0.4, Rap: 0.34, RangedDps: 14.0, CritRating: 12.18, HitRating: 11.0, HasteRating: 7.5, ExpertiseRating: 0.55, Intellect: 0.15, Stamina: 0.1, Mp5: 0.05, Spirit: 0.02, Armor: 0.005, AllResist: 0.1, ArmorPenetration: 0.35, ProcDps: 2.6, ProcHps: 0.1 }
  },
  {
    class: 'HUNTER', classID: 3, key: 'marksmanship', specID: 2, role: 'RANGED', label: 'Marksmanship',
    wowsims: { path: 'ui/specs/hunter/dps/presets.ts', preset: 'Turret', norm: 'Agility' },
    baseline: { Agility: 1.0, Ap: 0.38, Rap: 0.34, RangedDps: 14.0, CritRating: 12.18, HitRating: 11.75, HasteRating: 7.5, Intellect: 0.4, Stamina: 0.1, Mp5: 0.05, Armor: 0.005, AllResist: 0.1, ArmorPenetration: 0.35, ProcDps: 2.6, ProcHps: 0.1 }
  },
  {
    class: 'HUNTER', classID: 3, key: 'survival', specID: 3, role: 'MELEE', label: 'Survival',
    wowsims: { path: 'ui/specs/hunter/dps/presets.ts', preset: 'Melee', norm: 'Agility' },
    baseline: { Agility: 1.0, Strength: 0.41, Ap: 0.37, Rap: 0.15, MeleeDps: 10.0, RangedDps: 6.0, CritRating: 14.0, HitRating: 12.4, HasteRating: 9.1, ExpertiseRating: 0.62, Intellect: 0.15, Stamina: 0.1, Armor: 0.005, AllResist: 0.1, ProcDps: 2.8, ProcHps: 0.1 }
  },
  {
    class: 'ROGUE', classID: 4, key: 'combat', specID: 2, role: 'MELEE', label: 'Combat',
    wowsims: { path: 'ui/specs/rogue/dps/presets.ts', preset: 'Combat Sinister', norm: 'Agility' },
    baseline: { Agility: 1.0, Strength: 0.561, Ap: 0.51, MeleeDps: 15.0, CritRating: 12.14, HitRating: 12.35, HasteRating: 8.78, ExpertiseRating: 13.01, Stamina: 0.1, Armor: 0.005, DodgeRating: 1.2, ParryRating: 0.45, AllResist: 0.1, ArmorPenetration: 0.5, ProcDps: 3.0, ProcHps: 0.1 }
  },
  {
    class: 'ROGUE', classID: 4, key: 'assassination', specID: 1, role: 'MELEE', label: 'Assassination',
    wowsims: { path: 'ui/specs/rogue/dps/presets.ts', preset: 'Assassination', norm: 'Agility' },
    baseline: { Agility: 1.0, Strength: 0.534, Ap: 0.485, MeleeDps: 15.0, CritRating: 13.73, HitRating: 13.59, HasteRating: 9.37, ExpertiseRating: 13.45, Stamina: 0.1, Armor: 0.005, DodgeRating: 1.2, AllResist: 0.1, ArmorPenetration: 0.45, ProcDps: 3.0, ProcHps: 0.1 }
  },
  {
    class: 'ROGUE', classID: 4, key: 'subtlety', specID: 3, role: 'MELEE', label: 'Subtlety',
    wowsims: { path: 'ui/specs/rogue/dps/presets.ts', preset: 'Subtlety', norm: 'Agility' },
    baseline: { Agility: 1.0, Strength: 0.57, Ap: 0.518, MeleeDps: 15.0, CritRating: 11.82, HitRating: 10.98, HasteRating: 7.41, ExpertiseRating: 12.54, Stamina: 0.1, Armor: 0.005, DodgeRating: 1.2, AllResist: 0.1, ProcDps: 3.0, ProcHps: 0.1 }
  },
  {
    class: 'WARRIOR', classID: 1, key: 'arms', specID: 1, role: 'MELEE', label: 'Arms',
    wowsims: { path: 'ui/specs/warrior/dps/presets.ts', preset: 'Pre-BiS - Arms', norm: 'Strength' },
    baseline: { Strength: 1.0, Agility: 0.8, Stamina: 0.25, Ap: 0.455, MeleeDps: 7.0, CritRating: 14.76, HitRating: 11.43, HasteRating: 5.86, ExpertiseRating: 7.14, Armor: 0.02, AllResist: 0.15, ProcDps: 3.0, ProcHps: 0.15 }
  },
  {
    class: 'WARRIOR', classID: 1, key: 'fury', specID: 2, role: 'MELEE', label: 'Fury',
    wowsims: { path: 'ui/specs/warrior/dps/presets.ts', preset: 'Pre-BiS - Fury', norm: 'Strength' },
    baseline: { Strength: 1.0, Agility: 0.773, Stamina: 0.25, Ap: 0.455, MeleeDps: 3.41, CritRating: 14.38, HitRating: 7.68, HasteRating: 8.0, ExpertiseRating: 10.68, Armor: 0.02, AllResist: 0.15, ProcDps: 3.0, ProcHps: 0.15 }
  },
  {
    class: 'WARRIOR', classID: 1, key: 'protection', specID: 3, role: 'TANK', label: 'Protection',
    wowsims: { path: 'ui/specs/warrior/protection/presets.ts', preset: 'Pre-BiS - Balanced', norm: 'Stamina' },
    baseline: { Stamina: 1.0, Strength: 0.485, Agility: 0.517, Armor: 0.06, DefenseRating: 0.85, DodgeRating: 7.8, ParryRating: 9.0, BlockRating: 0.6, BlockValue: 0.7, ExpertiseRating: 18.39, HitRating: 4.71, CritRating: 4.71, Ap: 0.211, MeleeDps: 1.75, Health: 0.05, Hp5: 0.05, AllResist: 0.15, ProcDps: 1.8, ProcHps: 1.2 }
  },
  {
    class: 'PRIEST', classID: 5, key: 'shadow', specID: 3, role: 'CASTER', label: 'Shadow',
    wowsims: { path: 'ui/specs/priest/dps/presets.ts', preset: 'Shadow', norm: 'SpellDamage' },
    baseline: { SpellDamage: 1.0, ShadowSpellDamage: 0.95, Intellect: 0.4, Spirit: 0.2, CritRating: 13.86, HitRating: 12.0, Mp5: 0.3, Stamina: 0.1, Mana: 0.02, RangedDps: 7.0, Armor: 0.004, AllResist: 0.15, ProcDps: 2.2, ProcHps: 0.2 }
  },
  {
    class: 'PRIEST', classID: 5, key: 'holy', specID: 2, role: 'HEALER', label: 'Holy',
    wowsims: { path: 'ui/specs/priest/healer/presets.ts', preset: 'Holy Single-Target', norm: 'Healing' },
    baseline: { Healing: 1.0, SpellDamage: 0.3, Intellect: 0.55, Spirit: 0.65, Mp5: 2.2, CritRating: 5.6, HasteRating: 4.0, Stamina: 0.08, Mana: 0.02, RangedDps: 7.0, Armor: 0.004, AllResist: 0.15, ProcDps: 0.2, ProcHps: 2.5 }
  },
  {
    class: 'PRIEST', classID: 5, key: 'discipline', specID: 1, role: 'HEALER', label: 'Discipline',
    wowsims: { path: 'ui/specs/priest/healer/presets.ts', preset: 'Disc Single-Target', norm: 'Healing' },
    baseline: { Healing: 1.0, SpellDamage: 0.3, Intellect: 0.58, Spirit: 0.55, Mp5: 2.35, CritRating: 4.9, HasteRating: 4.0, Stamina: 0.08, Mana: 0.02, RangedDps: 7.0, Armor: 0.004, AllResist: 0.15, ProcDps: 0.2, ProcHps: 2.5 }
  },
  {
    class: 'SHAMAN', classID: 7, key: 'enhancement', specID: 2, role: 'MELEE', label: 'Enhancement',
    wowsims: { path: 'ui/specs/shaman/enhancement/presets.ts', preset: 'Pre-BiS', norm: 'Strength' },
    baseline: { Strength: 1.0, Agility: 0.66, Intellect: 0.75, Ap: 0.5, MeleeDps: 18.0, CritRating: 16.94, HitRating: 13.0, HasteRating: 14.05, ExpertiseRating: 17.5, SpellDamage: 0.2, Stamina: 0.15, Armor: 0.005, AllResist: 0.1, ProcDps: 3.0, ProcHps: 0.2 }
  },
  {
    class: 'SHAMAN', classID: 7, key: 'elemental', specID: 1, role: 'CASTER', label: 'Elemental',
    wowsims: { path: 'ui/specs/shaman/elemental/presets.ts', preset: 'Default', norm: 'SpellDamage' },
    baseline: { SpellDamage: 1.0, NatureSpellDamage: 0.8, FireSpellDamage: 0.08, Intellect: 0.45, CritRating: 8.54, HitRating: 11.8, HasteRating: 12.3, Mp5: 0.35, Spirit: 0.1, Stamina: 0.1, Mana: 0.02, AllResist: 0.1, ProcDps: 2.2, ProcHps: 0.2 }
  },
  {
    class: 'SHAMAN', classID: 7, key: 'restoration', specID: 3, role: 'HEALER', label: 'Restoration',
    baseline: { Healing: 1.0, SpellDamage: 0.3, Intellect: 0.55, Spirit: 0.35, Mp5: 2.1, CritRating: 4.9, HasteRating: 4.0, Stamina: 0.1, Mana: 0.02, AllResist: 0.1, ProcDps: 0.2, ProcHps: 2.5 }
  },
  {
    class: 'SHAMAN', classID: 7, key: 'enhancement_tank', specID: null, role: 'TANK', label: 'Enhancement Tank',
    baseline: { Stamina: 1.0, Agility: 0.5, Strength: 0.45, Intellect: 0.4, Spirit: 0.12, Armor: 0.2, DefenseRating: 0.85, DodgeRating: 7.8, ParryRating: 8.25, BlockRating: 0.75, BlockValue: 0.5, Ap: 0.22, MeleeDps: 4.0, CritRating: 4.9, HitRating: 3.75, HasteRating: 2.0, ExpertiseRating: 5.63, SpellDamage: 0.45, NatureSpellDamage: 0.25, Mp5: 0.35, Hp5: 0.1, Health: 0.06, AllResist: 0.2, ProcDps: 1.8, ProcHps: 1.0 }
  },
  {
    class: 'WARLOCK', classID: 9, key: 'affliction', specID: 1, role: 'CASTER', label: 'Affliction',
    baseline: { SpellDamage: 1.0, ShadowSpellDamage: 0.95, Intellect: 0.4, Spirit: 0.28, CritRating: 9.8, HitRating: 11.77, HasteRating: 5.0, Mp5: 0.3, Stamina: 0.18, Mana: 0.02, RangedDps: 7.0, AllResist: 0.15, ProcDps: 2.2, ProcHps: 0.2 }
  },
  {
    class: 'WARLOCK', classID: 9, key: 'demonology', specID: 2, role: 'CASTER', label: 'Demonology',
    baseline: { SpellDamage: 1.0, ShadowSpellDamage: 0.7, FireSpellDamage: 0.5, Intellect: 0.4, Spirit: 0.15, CritRating: 9.1, HitRating: 11.77, HasteRating: 5.0, Mp5: 0.3, Stamina: 0.2, RangedDps: 7.0, AllResist: 0.15, ProcDps: 2.2, ProcHps: 0.2 }
  },
  {
    class: 'WARLOCK', classID: 9, key: 'destruction', specID: 3, role: 'CASTER', label: 'Destruction',
    baseline: { SpellDamage: 1.0, FireSpellDamage: 0.95, ShadowSpellDamage: 0.2, Intellect: 0.4, Spirit: 0.15, CritRating: 13.3, HitRating: 11.77, HasteRating: 5.0, Mp5: 0.3, Stamina: 0.18, RangedDps: 7.0, AllResist: 0.15, ProcDps: 2.2, ProcHps: 0.1 }
  },
];

const WOWSIMS_STAT_MAP = {
  StatStrength: 'Strength',
  StatAgility: 'Agility',
  StatStamina: 'Stamina',
  StatIntellect: 'Intellect',
  StatSpirit: 'Spirit',
  StatArmor: 'Armor',
  StatBonusArmor: 'Armor',
  StatHealth: 'Health',
  StatMana: 'Mana',
  StatAttackPower: 'Ap',
  StatRangedAttackPower: 'Rap',
  StatFeralAttackPower: 'FeralAp',
  StatSpellDamage: 'SpellDamage',
  StatSpellPower: 'SpellDamage',
  StatHealingPower: 'Healing',
  StatHolyDamage: 'HolySpellDamage',
  StatFireDamage: 'FireSpellDamage',
  StatFrostDamage: 'FrostSpellDamage',
  StatArcaneDamage: 'ArcaneSpellDamage',
  StatNatureDamage: 'NatureSpellDamage',
  StatShadowDamage: 'ShadowSpellDamage',
  StatSpellPiercing: 'SpellPenetration',
  StatArmorPenetration: 'ArmorPenetration',
  StatMP5: 'Mp5',
  StatHP5: 'Hp5',
  StatHitRating: 'HitRating',
  StatCritRating: 'CritRating',
  StatHasteRating: 'HasteRating',
  StatExpertiseRating: 'ExpertiseRating',
  StatDefenseRating: 'DefenseRating',
  StatDodgeRating: 'DodgeRating',
  StatParryRating: 'ParryRating',
  StatBlockRating: 'BlockRating',
  StatBlockValue: 'BlockValue',
  StatAllResistances: 'AllResist',
  StatFireResistance: 'FireResist',
  StatFrostResistance: 'FrostResist',
  StatNatureResistance: 'NatureResist',
  StatShadowResistance: 'ShadowResist',
  StatArcaneResistance: 'ArcaneResist',
  PseudoStatMainHandDps: 'MeleeDps',
  PseudoStatRangedDps: 'RangedDps',
  PseudoStatFeralCombatSkill: null,
  PseudoStatOffHandDps: null,
};

function parseMechanicsConstants(tsText) {
  const mech = {};
  for (const m of tsText.matchAll(/export const (\w+)\s*=\s*([0-9.]+)\s*;/g)) {
    mech[m[1]] = Number(m[2]);
  }
  return mech;
}

function evalNumExpr(expr, mech) {
  const clean = expr.trim()
    .replace(/Mechanics\.([A-Z0-9_]+)/g, (_, k) => String(mech[k] ?? 1))
    .replace(/[^0-9eE+\-*/.() ]/g, '');
  if (!clean) return null;
  try {
    const val = Function(`"use strict"; return (${clean});`)();
    return (typeof val === 'number' && Number.isFinite(val)) ? val : null;
  } catch {
    return null;
  }
}

function extractStatsFromBlock(blockText, mech) {
  const out = {};
  for (const m of blockText.matchAll(/\[\s*(?:Stat|PseudoStat)\.([A-Za-z0-9_]+)\s*\]\s*:\s*([^,\n\}]+)/g)) {
    const rawKey = m[1];
    const mapped = WOWSIMS_STAT_MAP[rawKey];
    if (!mapped) continue;
    const val = evalNumExpr(m[2], mech);
    if (val !== null) {
      out[mapped] = (out[mapped] || 0) + val;
    }
  }
  return out;
}

function extractBalancedCall(text, startIdx) {
  let depth = 0;
  let inStr = null;
  let start = -1;
  for (let i = startIdx; i < text.length; i++) {
    const ch = text[i];
    if (inStr) {
      if (ch === '\\') { i++; continue; }
      if (ch === inStr) inStr = null;
      continue;
    }
    if (ch === "'" || ch === '"' || ch === '`') { inStr = ch; continue; }
    if (ch === '(') {
      if (depth === 0) start = i + 1;
      depth++;
    } else if (ch === ')') {
      depth--;
      if (depth === 0 && start !== -1) {
        return text.slice(start, i);
      }
    }
  }
  return null;
}

function parseWoWSimsEp(text, cfg, mech) {
  let block = null;
  if (cfg.preset) {
    const rx = new RegExp(`makePresetEpWeights\\s*\\(\\s*['"]${cfg.preset.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}['"]`);
    const m = rx.exec(text);
    if (m) {
      block = extractBalancedCall(text, m.index);
    }
  } else if (cfg.varName) {
    const rx = new RegExp(`export\\s+const\\s+${cfg.varName}\\s*=\\s*Stats\\.fromMap\\s*\\(`);
    const m = rx.exec(text);
    if (m) {
      block = extractBalancedCall(text, m.index);
    }
  }
  if (!block) return null;

  const raw = extractStatsFromBlock(block, mech);
  if (Object.keys(raw).length === 0) return null;

  // Convert per-rating weights to Forever per-1% units
  const perPct = {
    CritRating:      mech.CRIT_RATING_PER_CRIT_PERCENT || 14,
    HitRating:       mech.HIT_RATING_PER_HIT_PERCENT || 10,
    HasteRating:     mech.HASTE_RATING_PER_HASTE_PERCENT || 10,
    ExpertiseRating: mech.EXPERTISE_RATING_PER_EXPERTISE_PERCENT || 10,
    DodgeRating:     mech.DODGE_RATING_PER_DODGE_PERCENT || 12,
    ParryRating:     mech.PARRY_RATING_PER_PARRY_PERCENT || 15,
    BlockRating:     mech.BLOCK_RATING_PER_BLOCK_PERCENT || 5,
    DefenseRating:   mech.DEFENSE_RATING_PER_DEFENSE_LEVEL || 1,
  };
  for (const [k, mult] of Object.entries(perPct)) {
    if (raw[k] !== undefined) raw[k] *= mult;
  }

  const divisor = raw[cfg.norm] || 1;
  if (divisor <= 0) return null;

  const normalized = {};
  for (const [k, v] of Object.entries(raw)) {
    normalized[k] = Number((v / divisor).toFixed(4));
  }
  return normalized;
}

function buildBands(simMax, baseline, role) {
  const max = { ...baseline };
  if (simMax) {
    for (const [k, v] of Object.entries(simMax)) {
      max[k] = v;
    }
    // Keep sensible survival/proc floor for stats omitted by pure-DPS sims
    if (!simMax.Stamina && baseline.Stamina) max.Stamina = baseline.Stamina;
    if (!simMax.Armor && baseline.Armor) max.Armor = baseline.Armor;
    if (!simMax.Health && baseline.Health) max.Health = baseline.Health;
  }

  const leveling = { ...max };
  leveling.Stamina = Number(Math.max(max.Stamina || 0, (max.Stamina || 0.1) * 3.0, role === 'TANK' ? 2.5 : 0.3).toFixed(4));
  leveling.Armor   = Number(Math.max(max.Armor || 0, (max.Armor || 0.004) * 2.0).toFixed(4));
  leveling.Health  = Number(Math.max(max.Health || 0, (max.Health || 0.02) * 3.0).toFixed(4));
  leveling.Hp5     = Number(Math.max(max.Hp5 || 0, (max.Hp5 || 0.04) * 3.0).toFixed(4));
  if (max.Intellect) leveling.Intellect = Number((max.Intellect * 2.0).toFixed(4));
  if (max.Spirit)    leveling.Spirit    = Number((max.Spirit * 2.0).toFixed(4));
  if (max.Mp5)       leveling.Mp5       = Number((max.Mp5 * 2.0).toFixed(4));
  if (max.Mana)      leveling.Mana      = Number((max.Mana * 2.0).toFixed(4));

  return { leveling, max };
}

function formatLuaTable(obj, indent = '') {
  const keys = Object.keys(obj).sort();
  const pairs = keys.map(k => {
    const keyStr = /^[A-Za-z_][A-Za-z0-9_]*$/.test(k) ? k : `["${k}"]`;
    const v = obj[k];
    if (typeof v === 'number') return `${keyStr} = ${Number(v.toFixed(4))}`;
    if (typeof v === 'boolean') return `${keyStr} = ${v}`;
    if (typeof v === 'string') return `${keyStr} = "${v.replace(/\\/g, '\\\\').replace(/"/g, '\\"')}"`;
    if (v && typeof v === 'object') return `${keyStr} = ${formatLuaTable(v, indent)}`;
    return null;
  }).filter(Boolean);
  return `{ ${pairs.join(', ')} }`;
}

async function syncWeights() {
  console.log('Fetching WoWSims Forever mechanics & EP presets...');
  const mechText = await fetch(`${WOWSIMS_RAW}/ui/sim/constants/mechanics.ts`, { headers: UA }).then(r => r.text());
  const mech = parseMechanicsConstants(mechText);

  const fileCache = new Map();
  let syncedCount = 0;
  let baselineCount = 0;

  const entries = [];
  for (const spec of SPEC_SPECS) {
    let simMax = null;
    if (spec.wowsims) {
      if (!fileCache.has(spec.wowsims.path)) {
        const res = await fetch(`${WOWSIMS_RAW}/${spec.wowsims.path}`, { headers: UA });
        fileCache.set(spec.wowsims.path, res.ok ? await res.text() : '');
      }
      const txt = fileCache.get(spec.wowsims.path);
      if (txt) {
        simMax = parseWoWSimsEp(txt, spec.wowsims, mech);
      }
    }
    if (simMax) syncedCount++; else baselineCount++;
    const bands = buildBands(simMax, spec.baseline, spec.role);
    entries.push({ ...spec, ...bands, source: simMax ? 'WoWSims Forever' : 'Baseline' });
  }

  const lines = [
    '-- GENERATED by tools/sync_forever.js (WoWSims Forever + Baseline fallbacks)',
    `-- Updated: ${new Date().toISOString()}`,
    '-- Rating stats (CritRating, HitRating, HasteRating, ExpertiseRating, DodgeRating, ParryRating, BlockRating)',
    '-- are converted to Forever per-1% units using WoWSims Mechanics constants.',
    'local _, OG = ...',
    'if not (OG.Compat and OG.Compat.IS_FOREVER) then return end',
    '',
    'OG.Data = OG.Data or {}',
    'OG.Data.Weights = {',
  ];

  for (const e of entries) {
    lines.push('    {');
    const specIdStr = e.specID === null ? 'nil' : String(e.specID);
    lines.push(`        class = "${e.class}", classID = ${e.classID}, key = "${e.key}", specID = ${specIdStr}, role = "${e.role}", label = "${e.label}", source = "${e.source}",`);
    lines.push(`        leveling = ${formatLuaTable(e.leveling)},`);
    lines.push(`        max = ${formatLuaTable(e.max)},`);
    lines.push('    },');
  }
  lines.push('}');

  if (!DRY_RUN) {
    fs.writeFileSync(WEIGHTS_OUT, lines.join('\n') + '\n', 'utf8');
  }
  console.log(`[Weights] Synced ${syncedCount} specs from WoWSims Forever, ${baselineCount} baseline specs -> ${DRY_RUN ? '(dry-run)' : WEIGHTS_OUT}`);
}

function parseEffectsFromAzeroth(azData, itemCfg) {
  const effects = Array.isArray(azData && azData.effects) ? azData.effects : [];
  const primary = effects.find(e => e.description && !e.description.includes('Unable to be tracked')) || effects[0];
  const desc = primary && primary.description ? primary.description.trim() : '';

  // Choose concise, patch-sensitive fingerprint
  let fingerprint = itemCfg.fingerprintHint || null;
  if (!fingerprint && desc) {
    const numMatch = desc.match(/(by up to \d+|by \d+%?|\+\d+[^.,]*)/i);
    if (numMatch) {
      fingerprint = numMatch[1].toLowerCase();
    } else {
      fingerprint = desc.slice(0, 32).toLowerCase();
    }
  }

  if (!itemCfg.autoFromEffects || !desc) {
    return { fingerprint, desc, parsedRoles: null };
  }

  const stats = {};
  const spHeal = desc.match(/damage and healing done by magical spells and effects by up to (\d+)/i);
  if (spHeal) {
    const v = Number(spHeal[1]);
    stats.SpellDamage = v;
    stats.Healing = v;
  }
  const healOnly = desc.match(/healing done by magical spells and effects by up to (\d+)/i);
  if (healOnly && !spHeal) stats.Healing = Number(healOnly[1]);

  const critSpell = desc.match(/spell critical[^.]*by (\d+(?:\.\d+)?)%/i) || desc.match(/critical strike with spells by (\d+(?:\.\d+)?)%/i);
  if (critSpell) stats.CritRating = Number(critSpell[1]);
  const critMelee = desc.match(/critical strike[^.]*by (\d+(?:\.\d+)?)%/i);
  if (critMelee && !critSpell) stats.CritRating = Number(critMelee[1]);

  const hitSpell = desc.match(/spell hit[^.]*by (\d+(?:\.\d+)?)%/i) || desc.match(/hit with spells by (\d+(?:\.\d+)?)%/i);
  if (hitSpell) stats.HitRating = Number(hitSpell[1]);
  const hitAll = desc.match(/(?:chance to )?hit[^.]*by (\d+(?:\.\d+)?)%/i);
  if (hitAll && !hitSpell) stats.HitRating = Number(hitAll[1]);

  const maxHp = desc.match(/maximum health by (\d+)/i);
  if (maxHp) stats.Health = Number(maxHp[1]);

  const restoreMana = desc.match(/restores (\d+) mana(?! per 5)/i);
  const restoreHealth = desc.match(/restores (\d+) health(?! (?:per|every) 5)/i);
  const dmgReduce = desc.match(/reduce all damage taken by (\d+)/i);

  const ap = desc.match(/attack power by (\d+)/i) || desc.match(/\+(\d+) Attack Power/i);
  if (ap) stats.Ap = Number(ap[1]);

  const str = desc.match(/strength by (\d+)/i);
  if (str) stats.Strength = Number(str[1]);

  const hastePct = desc.match(/(?:attack|casting|spell)[^.]*speed by (\d+(?:\.\d+)?)%/i) || desc.match(/haste[^.]*by (\d+(?:\.\d+)?)%/i);
  if (hastePct) stats.HasteRating = Number(hastePct[1]);

  const mp5 = desc.match(/restores (\d+) mana per 5/i);
  if (mp5) stats.Mp5 = Number(mp5[1]);
  const hp5 = desc.match(/(\d+) health every 5/i) || desc.match(/restores (\d+) health per 5/i);
  if (hp5) stats.Hp5 = Number(hp5[1]);

  const def = desc.match(/defense(?: rating)? by (\d+)/i);
  if (def) stats.DefenseRating = Number(def[1]);
  const dodge = desc.match(/dodge[^.]*by (\d+(?:\.\d+)?)%/i);
  if (dodge) stats.DodgeRating = Number(dodge[1]);
  const blockPct = desc.match(/block[^.]*by (\d+(?:\.\d+)?)%/i);
  if (blockPct) stats.BlockRating = Number(blockPct[1]);
  const blockVal = desc.match(/block value[^.]*by (\d+)/i);
  if (blockVal) stats.BlockValue = Number(blockVal[1]);
  const armor = desc.match(/armor by (\d+)/i);
  if (armor) stats.Armor = Number(armor[1]);

  // Apply On-Use uptime + burst multiplier when triggerType === 0
  const isUse = primary && primary.triggerType === 0 && primary.cooldownMs > 0;
  let mult = 1.0;
  let noteSuffix = '';
  if (restoreMana && primary && primary.cooldownMs > 0) {
    const cdS = primary.cooldownMs / 1000;
    stats.Mp5 = Number(((Number(restoreMana[1]) / cdS) * 5).toFixed(2));
    noteSuffix = ` (${restoreMana[1]} mana/${cdS}s)`;
  } else if (restoreHealth && primary && primary.cooldownMs > 0) {
    const cdS = primary.cooldownMs / 1000;
    stats.Hp5 = Number(((Number(restoreHealth[1]) / cdS) * 5).toFixed(2));
    noteSuffix = ` (${restoreHealth[1]} heal/${cdS}s)`;
  } else if (isUse && primary.durationMs > 0) {
    const durS = primary.durationMs / 1000;
    const cdS = primary.cooldownMs / 1000;
    const burst = itemCfg.burstMultiplier || 1.25;
    mult = (durS / cdS) * burst;
    noteSuffix = ` (${durS}s/${cdS}s x${burst})`;
  } else if (dmgReduce) {
    // Tank DR proc (~25% uptime estimate)
    stats.Armor = Number((Number(dmgReduce[1]) * 3.5).toFixed(1));
    noteSuffix = ` (~${dmgReduce[1]} DR proc)`;
  }

  const scaledStats = {};
  for (const [k, v] of Object.entries(stats)) {
    if (k === 'Mp5' && restoreMana && primary && primary.cooldownMs > 0) scaledStats[k] = v;
    else if (k === 'Hp5' && restoreHealth && primary && primary.cooldownMs > 0) scaledStats[k] = v;
    else if (k === 'Armor' && dmgReduce) scaledStats[k] = v;
    else scaledStats[k] = Number((v * mult).toFixed(2));
  }

  if (Object.keys(scaledStats).length === 0) {
    return { fingerprint, desc, parsedRoles: null };
  }

  const perRole = {};
  if (itemCfg.allowedRoles) {
    for (const r of itemCfg.allowedRoles) {
      perRole[r] = { bonusStats: { ...scaledStats }, note: `${itemCfg.source}: ${desc.slice(0, 72)}${noteSuffix}` };
    }
    perRole.DEFAULT = { bonusEP: 0, note: `${itemCfg.source}: Role-restricted` };
  } else {
    if (itemCfg.extraTankStats) {
      perRole.TANK = { bonusStats: { ...scaledStats, ...itemCfg.extraTankStats }, note: `${itemCfg.source}: Tank stats ${itemCfg.noteSuffix || ''}` };
    }
    perRole.DEFAULT = { bonusStats: scaledStats, note: `${itemCfg.source}: ${desc.slice(0, 72)}${noteSuffix}` };
  }

  return { fingerprint, desc, parsedRoles: perRole };
}

async function syncOverrides() {
  const manifest = JSON.parse(fs.readFileSync(MANIFEST_PATH, 'utf8'));
  console.log(`Fetching ${manifest.length} Forever items from azeroth.wiki...`);

  const outItems = [];
  let fetched = 0;
  let wowheadFallbackCount = 0;

  for (const item of manifest) {
    const url = `${AZEROTH_API}/${item.itemID}`;
    const res = await fetch(url, { headers: UA });
    let azData = null;
    if (res.status === 429) {
      console.warn(`  [warn] HTTP 429 Rate Limited by azeroth.wiki at item ${item.itemID}; trying Wowhead Forever fallback...`);
    } else if (res.ok) {
      const json = await res.json();
      azData = json && json.data ? json.data : null;
      if (azData) fetched++;
    } else {
      console.warn(`  [warn] azeroth.wiki returned ${res.status} for ${item.itemID} (${item.name}); trying Wowhead Forever fallback...`);
    }

    if (!azData || !Array.isArray(azData.effects) || azData.effects.length === 0) {
      const wh = await fetchWowheadForeverItem(item.itemID, UA);
      if (wh.ok && wh.data && (wh.data.effects.length > 0 || !azData)) {
        azData = {
          ...(azData || {}),
          name: (azData && azData.name) || wh.data.name,
          itemLevel: (azData && azData.itemLevel) || wh.data.itemLevel,
          effects: (wh.data.effects && wh.data.effects.length > 0) ? wh.data.effects : ((azData && azData.effects) || []),
        };
        wowheadFallbackCount++;
      }
    }

    const parsed = parseEffectsFromAzeroth(azData, item);
    if (!parsed.parsedRoles && !item.perRole) {
      // No special override needed (item uses plain stats / tooltip heuristics directly)
      await sleep(150);
      continue;
    }
    const finalName = (azData && azData.name) || item.name;
    const finalRoles = parsed.parsedRoles || item.perRole;

    // If Hand of Justice has static AP in Azeroth DB, include it in MELEE/TANK/DEFAULT
    if (item.itemID === 11815 && azData && Array.isArray(azData.effects)) {
      const apEff = azData.effects.find(e => e.description && /attack power/i.test(e.description));
      const apVal = apEff && apEff.description.match(/(\d+)/);
      if (apVal) {
        const ap = Number(apVal[1]);
        for (const r of Object.keys(finalRoles)) {
          finalRoles[r].bonusStats = { ...(finalRoles[r].bonusStats || {}), Ap: ap };
        }
      }
    }

    outItems.push({
      itemID: item.itemID,
      name: finalName,
      itemLevel: (azData && azData.itemLevel) || null,
      source: item.source || 'AzerothDB',
      replaceHeuristics: item.replaceHeuristics !== false,
      fingerprint: parsed.fingerprint || null,
      note: parsed.desc ? parsed.desc.slice(0, 96) : (item.name || 'Curated'),
      perRole: finalRoles,
    });

    await sleep(150);
  }

  const lines = [
    '-- GENERATED by tools/sync_forever.js (Azeroth DB + Curated Mechanic Hints)',
    `-- Updated: ${new Date().toISOString()}`,
    '-- Each entry includes an optional tooltip `fingerprint` so OneGear automatically',
    '-- detects Forever patch changes and falls back to live heuristics if outdated.',
    'local _, OG = ...',
    'if not (OG.Compat and OG.Compat.IS_FOREVER) then return end',
    '',
    'OG.Data = OG.Data or {}',
    'OG.Data.Overrides = {',
  ];

  for (const it of outItems) {
    lines.push(`    [${it.itemID}] = {`);
    lines.push(`        name = "${it.name.replace(/"/g, '\\"')}",`);
    if (it.itemLevel) lines.push(`        itemLevel = ${it.itemLevel},`);
    lines.push(`        source = "${it.source}",`);
    lines.push(`        replaceHeuristics = ${it.replaceHeuristics},`);
    if (it.fingerprint) {
      lines.push(`        fingerprint = "${it.fingerprint.replace(/\\/g, '\\\\').replace(/"/g, '\\"')}",`);
    }
    lines.push(`        note = "${it.note.replace(/\\/g, '\\\\').replace(/"/g, '\\"')}",`);
    lines.push('        perRole = {');
    for (const [role, entry] of Object.entries(it.perRole)) {
      lines.push(`            ${role} = ${formatLuaTable(entry)},`);
    }
    lines.push('        },');
    lines.push('    },');
  }
  lines.push('}');

  if (!DRY_RUN) {
    fs.writeFileSync(OVERRIDES_OUT, lines.join('\n') + '\n', 'utf8');
  }
  console.log(`[Overrides] Verified ${fetched}/${manifest.length} items from azeroth.wiki (${wowheadFallbackCount} via Wowhead Forever fallback) -> ${DRY_RUN ? '(dry-run)' : OVERRIDES_OUT}`);
}

const DB_STAT_ID_MAP = {
  0: 'Strength',
  1: 'Agility',
  2: 'Stamina',
  3: 'Intellect',
  4: 'Healing',
  5: 'SpellDamage',
  6: 'ArcaneSpellDamage',
  7: 'FireSpellDamage',
  8: 'FrostSpellDamage',
  9: 'HolySpellDamage',
  10: 'NatureSpellDamage',
  11: 'ShadowSpellDamage',
  12: 'SpellPenetration',
  13: 'Spirit',
  14: 'Ap',
  15: 'Rap',
  16: 'FeralAp',
  17: 'HitRating',
  18: 'CritRating',
  19: 'HasteRating',
  20: 'ArmorPenetration',
  21: 'ExpertiseRating',
  22: 'DefenseRating',
  23: 'BlockRating',
  24: 'BlockValue',
  25: 'DodgeRating',
  26: 'ParryRating',
  27: 'Armor',
  28: 'Armor',
  29: 'Health',
  30: 'Mana',
  31: 'Mp5',
  32: 'ArcaneResist',
  33: 'FireResist',
  34: 'FrostResist',
  35: 'NatureResist',
  36: 'ShadowResist',
  37: 'Ap',
  38: 'Armor',
  39: 'Hp5',
};

const DB_RATING_DIVISORS = {
  CritRating: 'CRIT_RATING_PER_CRIT_PERCENT',
  HitRating: 'HIT_RATING_PER_HIT_PERCENT',
  HasteRating: 'HASTE_RATING_PER_HASTE_PERCENT',
  ExpertiseRating: 'EXPERTISE_RATING_PER_EXPERTISE_PERCENT',
  DodgeRating: 'DODGE_RATING_PER_DODGE_PERCENT',
  ParryRating: 'PARRY_RATING_PER_PARRY_PERCENT',
  BlockRating: 'BLOCK_RATING_PER_BLOCK_PERCENT',
};

async function syncItemEffects() {
  console.log('Fetching WoWSims Forever item database & mechanics for language-independent effects...');
  const [mechText, db] = await Promise.all([
    fetch(`${WOWSIMS_RAW}/ui/sim/constants/mechanics.ts`, { headers: UA }).then(r => r.text()),
    fetch(WOWSIMS_DB_URL, { headers: UA }).then(r => {
      if (!r.ok) throw new Error(`Failed to fetch db.json: HTTP ${r.status}`);
      return r.json();
    }),
  ]);
  const mech = parseMechanicsConstants(mechText);

  const itemsOut = [];
  for (const item of db.items || []) {
    if (!item || !item.id || !Array.isArray(item.itemEffects) || item.itemEffects.length === 0) continue;
    const parsedEffects = [];

    for (const eff of item.itemEffects) {
      const rawStats = eff.scalingOptions && eff.scalingOptions['0'] && eff.scalingOptions['0'].stats;
      if (!rawStats || Object.keys(rawStats).length === 0) continue;

      const mappedStats = {};
      for (const [idStr, val] of Object.entries(rawStats)) {
        const key = DB_STAT_ID_MAP[Number(idStr)];
        if (!key || typeof val !== 'number' || val === 0) continue;
        let scaled = val;
        const divKey = DB_RATING_DIVISORS[key];
        if (divKey && mech[divKey] && mech[divKey] > 0) {
          scaled = val / mech[divKey];
        }
        mappedStats[key] = Number(((mappedStats[key] || 0) + scaled).toFixed(2));
      }
      if (Object.keys(mappedStats).length === 0) continue;

      const durMs = eff.effectDurationMs;
      if (durMs != null && durMs < 0) continue;
      const durS = durMs && durMs > 0 ? Number((durMs / 1000).toFixed(1)) : 15;

      if (eff.onUse) {
        const cdS = eff.onUse.cooldownMs && eff.onUse.cooldownMs > 0
          ? Number((eff.onUse.cooldownMs / 1000).toFixed(1))
          : 120;
        const entry = {
          kind: 'use_stat',
          duration: durS,
          cooldown: cdS,
          stats: mappedStats,
        };
        if (eff.stackingAura && eff.stackingAura.maxCumulativeStacks > 1) {
          entry.stacks = eff.stackingAura.maxCumulativeStacks;
        }
        parsedEffects.push(entry);
      } else if (eff.proc || item.procRate) {
        const entry = {
          kind: 'proc_stat',
          duration: durS,
          stats: mappedStats,
        };
        if (eff.proc && eff.proc.ppm > 0) {
          entry.ppm = Number(eff.proc.ppm.toFixed(2));
        } else if (eff.proc && eff.proc.procChance > 0) {
          entry.procChance = Number(eff.proc.procChance.toFixed(4));
        } else if (item.procRate && item.procRate.kind === 1 && item.procRate.rate > 0) {
          entry.ppm = Number(item.procRate.rate.toFixed(2));
        } else if (item.procRate && item.procRate.kind === 2 && item.procRate.rate > 0) {
          entry.procChance = Number((item.procRate.rate / 100).toFixed(4));
        }
        if (eff.stackingAura && eff.stackingAura.maxCumulativeStacks > 1) {
          entry.stacks = eff.stackingAura.maxCumulativeStacks;
        }
        parsedEffects.push(entry);
      }
    }

    if (parsedEffects.length > 0) {
      itemsOut.push({ id: item.id, name: item.name || ('Item ' + item.id), effects: parsedEffects });
    }
  }

  itemsOut.sort((a, b) => a.id - b.id);

  const lines = [
    '-- GENERATED by tools/sync_forever.js (WoWSims Forever db.json)',
    `-- Updated: ${new Date().toISOString()}`,
    '-- Language-independent pre-parsed Use/Proc stat effects keyed by itemID',
    '-- so non-English clients score Forever trinkets and proc items identically.',
    'local _, OG = ...',
    'if not (OG.Compat and OG.Compat.IS_FOREVER) then return end',
    '',
    'OG.Data = OG.Data or {}',
    'OG.Data.ItemEffects = {',
  ];

  for (const it of itemsOut) {
    const effLua = it.effects.map(e => formatLuaTable(e)).join(', ');
    lines.push(`    [${it.id}] = { ${effLua} }, -- ${it.name}`);
  }
  lines.push('}');

  if (!DRY_RUN) {
    fs.writeFileSync(EFFECTS_OUT, lines.join('\n') + '\n', 'utf8');
  }
  console.log(`[ItemEffects] Generated ${itemsOut.length} items -> ${DRY_RUN ? '(dry-run)' : EFFECTS_OUT}`);
}

async function checkMetaForgeTokens() {
  try {
    const tokensSrc = fs.existsSync(TOKENS_PATH) ? fs.readFileSync(TOKENS_PATH, 'utf8') : '';
    const res = await fetch(`${METAFORGE_API}/items/list?search=Corrupted&limit=50`, {
      headers: getMetaForgeHeaders(),
    });
    if (!res.ok) {
      console.warn(`[MetaForge] Token check skipped (HTTP ${res.status})`);
      return;
    }
    const json = await res.json();
    const tokens = (json.items || []).filter(i => /^Corrupted .+ of the (Harbinger|Sentinel|Warden)$/i.test(i.name || ''));
    const unmapped = tokens.filter(t => !tokensSrc.includes(`[${t.id}]`));
    if (unmapped.length > 0) {
      console.log(`[MetaForge] Found ${unmapped.length} new tier token(s) not yet in Tokens_Forever.lua: ${unmapped.map(t => `${t.id} (${t.name})`).join(', ')}`);
    } else {
      console.log(`[MetaForge] Verified ${tokens.length} Corrupted tier token(s) against Tokens_Forever.lua.`);
    }
  } catch (err) {
    console.warn(`[MetaForge] Token check warning: ${err.message}`);
  }
}

async function main() {
  if (EFFECTS_ONLY) {
    await syncItemEffects();
    return;
  }
  if (!OVERRIDES_ONLY) await syncWeights();
  if (!WEIGHTS_ONLY) {
    await syncOverrides();
    await syncItemEffects();
  }
  await checkMetaForgeTokens();
}

main().catch(err => {
  console.error('[sync_forever] ERROR:', err.message);
  process.exit(1);
});
