#!/usr/bin/env node
/**
 * OneGear Forever Item Changes, Buff/Nerf & New-Item Watcher
 *
 * Compares the live WoWSims Forever item database + Azeroth DB curated item tooltips
 * against the committed baseline snapshot (tools/forever_db_snapshot.json) to detect:
 *   1. Curated item tooltip/cooldown/stat changes (prioritizing hand-tuned overrides)
 *   2. Existing item effect, proc rate, cooldown, or duration buffs/nerfs
 *   3. Existing item stat, DPS, weapon speed, or item level buffs/nerfs
 *   4. Newly added Forever items
 *   5. Unrecognized tooltip lines on new or effect-changed items via OneGear's parser rules
 *
 * Usage:
 *   node tools/check_item_changes.js [--init] [--no-write] [--delay 200] [--max-audit 40]
 *                                    [--status-out path] [--summary-out path]
 *                                    [--snapshot path] [--db-file path]
 */

const fs = require('fs');
const path = require('path');
const { fetchWowheadForeverItem } = require('./wowhead_forever');
const { stripTags, matchesOneGearParser } = require('./audit_parser');

const WOWSIMS_DB_URL = 'https://raw.githubusercontent.com/wowsims/forever/master/assets/database/db.json';
const AZEROTH_API = 'https://azeroth.wiki/api/forever/items';
const UA = { 'User-Agent': 'OneGear-ItemWatcher/1.0.5' };

const SNAPSHOT_PATH_DEFAULT = path.join(__dirname, 'forever_db_snapshot.json');
const REPORT_PATH = path.join(__dirname, 'item_changes_report.md');
const CURATED_PATH = path.join(__dirname, 'curated_items.json');

const STAT_NAMES = {
  0: 'Strength',
  1: 'Agility',
  2: 'Stamina',
  3: 'Intellect',
  4: 'Healing Power',
  5: 'Spell Damage',
  6: 'Arcane Dmg',
  7: 'Fire Dmg',
  8: 'Frost Dmg',
  9: 'Holy Dmg',
  10: 'Nature Dmg',
  11: 'Shadow Dmg',
  12: 'Spell Penetration',
  13: 'Spirit',
  14: 'Attack Power',
  15: 'Ranged AP',
  16: 'Feral AP',
  17: 'Hit',
  18: 'Crit',
  19: 'Haste',
  20: 'Armor Pen',
  21: 'Expertise',
  22: 'Defense',
  23: 'Block %',
  24: 'Block Value',
  25: 'Dodge',
  26: 'Parry',
  27: 'Armor',
  28: 'Bonus Armor',
  29: 'Health',
  30: 'Mana',
  31: 'MP5',
  32: 'Arcane Res',
  33: 'Fire Res',
  34: 'Frost Res',
  35: 'Nature Res',
  36: 'Shadow Res',
  37: 'Physical Dmg',
  38: 'Flat Armor',
  39: 'HP5',
};

const argv = process.argv.slice(2);
function getFlagValue(name, fallback) {
  const idx = argv.indexOf(name);
  if (idx !== -1 && idx + 1 < argv.length) return argv[idx + 1];
  return fallback;
}

const IS_INIT = argv.includes('--init');
const NO_WRITE = argv.includes('--no-write');
const DELAY_MS = Math.max(50, Number(getFlagValue('--delay', '200')) || 200);
const MAX_AUDIT = Math.max(0, Number(getFlagValue('--max-audit', '40')) || 40);
const STATUS_OUT = getFlagValue('--status-out', '');
const SUMMARY_OUT = getFlagValue('--summary-out', process.env.GITHUB_STEP_SUMMARY || '');
const SNAPSHOT_PATH = getFlagValue('--snapshot', SNAPSHOT_PATH_DEFAULT);
const DB_FILE = getFlagValue('--db-file', '');

const MAX_ROWS_PER_SECTION = 60;
const sleep = ms => new Promise(r => setTimeout(r, ms));

function statLabel(key) {
  return STAT_NAMES[Number(key)] || `Stat#${key}`;
}

function deepEqual(a, b) {
  if (a === b) return true;
  if (a == null || b == null || typeof a !== typeof b) return false;
  if (Array.isArray(a)) {
    if (!Array.isArray(b) || a.length !== b.length) return false;
    for (let i = 0; i < a.length; i++) {
      if (!deepEqual(a[i], b[i])) return false;
    }
    return true;
  }
  if (typeof a === 'object') {
    const ka = Object.keys(a);
    const kb = Object.keys(b);
    if (ka.length !== kb.length) return false;
    for (const k of ka) {
      if (!Object.prototype.hasOwnProperty.call(b, k) || !deepEqual(a[k], b[k])) return false;
    }
    return true;
  }
  return false;
}

function sortNumericKeys(obj) {
  if (!obj || typeof obj !== 'object') return undefined;
  const keys = Object.keys(obj).sort((a, b) => Number(a) - Number(b));
  if (keys.length === 0) return undefined;
  const out = {};
  for (const k of keys) out[k] = obj[k];
  return out;
}

function compactItem(it) {
  const sc = (it.scalingOptions && it.scalingOptions['0']) || {};
  const out = { n: it.name || '' };
  if (sc.ilvl != null) out.ilvl = sc.ilvl;
  if (it.quality != null) out.q = it.quality;
  if (it.type != null) out.t = it.type;
  if (it.reqLvl != null) out.req = it.reqLvl;
  if (it.weaponSpeed != null) out.spd = Number(Number(it.weaponSpeed).toFixed(2));
  if (sc.unroundedDps != null) out.dps = Number(Number(sc.unroundedDps).toFixed(2));

  const sortedStats = sortNumericKeys(sc.stats);
  if (sortedStats) out.st = sortedStats;

  if (Array.isArray(it.itemEffects) && it.itemEffects.length > 0) {
    out.eff = it.itemEffects.map(e => {
      const o = {};
      if (e.buffId != null) o.id = e.buffId;
      if (e.buffName) o.bn = e.buffName;
      if (e.effectDurationMs != null) o.d = e.effectDurationMs;
      if (e.onUse && e.onUse.cooldownMs != null) o.cd = e.onUse.cooldownMs;
      if (e.proc) {
        if (e.proc.ppm != null) o.ppm = e.proc.ppm;
        if (e.proc.procChance != null) o.pc = e.proc.procChance;
        if (e.proc.icdMs != null) o.icd = e.proc.icdMs;
      }
      const esc = e.scalingOptions && e.scalingOptions['0'] && e.scalingOptions['0'].stats;
      const sortedEsc = sortNumericKeys(esc);
      if (sortedEsc) o.st = sortedEsc;
      return o;
    });
  }

  if (it.procRate) {
    const pr = {};
    if (it.procRate.kind != null) pr.k = it.procRate.kind;
    if (it.procRate.rate != null) pr.r = it.procRate.rate;
    if (Object.keys(pr).length > 0) out.pr = pr;
  }

  return out;
}

function serializeSnapshot(snap) {
  const lines = ['{'];
  lines.push(`  "generatedAt": ${JSON.stringify(snap.generatedAt)},`);
  lines.push('  "curatedEffects": {');
  const cIds = Object.keys(snap.curatedEffects).sort((a, b) => Number(a) - Number(b));
  cIds.forEach((id, idx) => {
    const comma = idx < cIds.length - 1 ? ',' : '';
    lines.push(`    ${JSON.stringify(id)}: ${JSON.stringify(snap.curatedEffects[id])}${comma}`);
  });
  lines.push('  },');
  lines.push('  "items": {');
  const iIds = Object.keys(snap.items).sort((a, b) => Number(a) - Number(b));
  iIds.forEach((id, idx) => {
    const comma = idx < iIds.length - 1 ? ',' : '';
    lines.push(`    ${JSON.stringify(id)}: ${JSON.stringify(snap.items[id])}${comma}`);
  });
  lines.push('  }');
  lines.push('}');
  return lines.join('\n') + '\n';
}

function isRelicOrTrinketOrEffect(item) {
  if (!item) return false;
  const isRelic = item.t === 14 || /\b(?:Idol|Libram|Totem)\b/i.test(item.n || '');
  const isTrinket = item.t === 12;
  const hasEff = Array.isArray(item.eff) && item.eff.length > 0;
  return isRelic || isTrinket || hasEff;
}

function itemTag(item) {
  const tags = [];
  if (item.t === 12) tags.push('Trinket');
  if (item.t === 14 || /\b(?:Idol|Libram|Totem)\b/i.test(item.n || '')) tags.push('Relic');
  if (Array.isArray(item.eff) && item.eff.length > 0) tags.push('Effect');
  return tags.length > 0 ? tags.join('/') : 'Gear';
}

function formatMs(ms) {
  if (ms == null) return 'none';
  if (ms < 0) return 'passive';
  if (ms % 1000 === 0) return `${ms / 1000}s`;
  return `${(ms / 1000).toFixed(1)}s`;
}

function formatDelta(oldVal, newVal) {
  if (typeof oldVal !== 'number' || typeof newVal !== 'number') return '';
  const diff = Number((newVal - oldVal).toFixed(2));
  if (diff === 0) return '';
  return diff > 0 ? ` (+${diff})` : ` (${diff})`;
}

function diffStats(oldSt = {}, newSt = {}) {
  const diffs = [];
  const allKeys = new Set([...Object.keys(oldSt), ...Object.keys(newSt)]);
  const sorted = [...allKeys].sort((a, b) => Number(a) - Number(b));
  for (const k of sorted) {
    const ov = oldSt[k] ?? 0;
    const nv = newSt[k] ?? 0;
    if (ov !== nv) {
      diffs.push(`${statLabel(k)} ${ov} -> ${nv}${formatDelta(ov, nv)}`);
    }
  }
  return diffs;
}

function diffItemStatsAndMeta(oldIt, newIt) {
  const diffs = [];
  if ((oldIt.n || '') !== (newIt.n || '')) diffs.push(`Name "${oldIt.n}" -> "${newIt.n}"`);
  if ((oldIt.ilvl ?? null) !== (newIt.ilvl ?? null)) diffs.push(`iLvl ${oldIt.ilvl ?? '-'} -> ${newIt.ilvl ?? '-'}`);
  if ((oldIt.req ?? null) !== (newIt.req ?? null)) diffs.push(`ReqLvl ${oldIt.req ?? '-'} -> ${newIt.req ?? '-'}`);
  if ((oldIt.q ?? null) !== (newIt.q ?? null)) diffs.push(`Quality ${oldIt.q ?? '-'} -> ${newIt.q ?? '-'}`);
  if ((oldIt.dps ?? null) !== (newIt.dps ?? null)) diffs.push(`DPS ${oldIt.dps ?? '-'} -> ${newIt.dps ?? '-'}${formatDelta(oldIt.dps, newIt.dps)}`);
  if ((oldIt.spd ?? null) !== (newIt.spd ?? null)) diffs.push(`Speed ${oldIt.spd ?? '-'} -> ${newIt.spd ?? '-'}`);
  diffs.push(...diffStats(oldIt.st, newIt.st));
  return diffs;
}

function diffEffectArray(oldEff = [], newEff = []) {
  const diffs = [];
  if (oldEff.length !== newEff.length) {
    diffs.push(`Effects count ${oldEff.length} -> ${newEff.length}`);
  }
  const len = Math.max(oldEff.length, newEff.length);
  for (let i = 0; i < len; i++) {
    const o = oldEff[i];
    const n = newEff[i];
    const pfx = len > 1 ? `[#${i + 1}] ` : '';
    if (!o && n) {
      diffs.push(`${pfx}Added ${n.bn || `buff ${n.id || '?'}`}`);
      continue;
    }
    if (o && !n) {
      diffs.push(`${pfx}Removed ${o.bn || `buff ${o.id || '?'}`}`);
      continue;
    }
    if ((o.id ?? null) !== (n.id ?? null) || (o.bn || '') !== (n.bn || '')) {
      diffs.push(`${pfx}Buff ${o.bn || o.id || '-'} -> ${n.bn || n.id || '-'}`);
    }
    if ((o.cd ?? null) !== (n.cd ?? null)) {
      diffs.push(`${pfx}CD ${formatMs(o.cd)} -> ${formatMs(n.cd)}`);
    }
    if ((o.d ?? null) !== (n.d ?? null)) {
      diffs.push(`${pfx}Dur ${formatMs(o.d)} -> ${formatMs(n.d)}`);
    }
    if ((o.ppm ?? null) !== (n.ppm ?? null)) {
      diffs.push(`${pfx}PPM ${o.ppm ?? '-'} -> ${n.ppm ?? '-'}`);
    }
    if ((o.pc ?? null) !== (n.pc ?? null)) {
      const op = o.pc != null ? `${(o.pc * 100).toFixed(1)}%` : '-';
      const np = n.pc != null ? `${(n.pc * 100).toFixed(1)}%` : '-';
      diffs.push(`${pfx}Proc% ${op} -> ${np}`);
    }
    if ((o.icd ?? null) !== (n.icd ?? null)) {
      diffs.push(`${pfx}ICD ${formatMs(o.icd)} -> ${formatMs(n.icd)}`);
    }
    for (const sd of diffStats(o.st, n.st)) {
      diffs.push(`${pfx}Effect ${sd}`);
    }
  }
  return diffs;
}

function diffItemEffects(oldIt, newIt) {
  const diffs = diffEffectArray(oldIt.eff || [], newIt.eff || []);
  const opr = oldIt.pr || {};
  const npr = newIt.pr || {};
  if ((opr.k ?? null) !== (npr.k ?? null) || (opr.r ?? null) !== (npr.r ?? null)) {
    const label = npr.k === 1 || opr.k === 1 ? 'PPM' : (npr.k === 2 || opr.k === 2 ? 'ProcRate' : 'Proc');
    diffs.push(`${label} ${opr.r ?? '-'} -> ${npr.r ?? '-'}`);
  }
  return diffs;
}

function diffCuratedEffects(oldC, newC) {
  const diffs = [];
  const oe = (oldC && oldC.effects) || [];
  const ne = (newC && newC.effects) || [];
  if (oe.length !== ne.length) {
    diffs.push(`Tooltip effect lines ${oe.length} -> ${ne.length}`);
  }
  const len = Math.max(oe.length, ne.length);
  for (let i = 0; i < len; i++) {
    const o = oe[i];
    const n = ne[i];
    if (!o && n) {
      diffs.push(`Added tooltip line: "${n.description}"`);
    } else if (o && !n) {
      diffs.push(`Removed tooltip line: "${o.description}"`);
    } else if (o && n) {
      if ((o.description || '') !== (n.description || '')) {
        diffs.push(`Tooltip "${o.description}" -> "${n.description}"`);
      }
      if ((o.cooldownMs ?? null) !== (n.cooldownMs ?? null)) {
        diffs.push(`CD ${formatMs(o.cooldownMs)} -> ${formatMs(n.cooldownMs)}`);
      }
      if ((o.durationMs ?? null) !== (n.durationMs ?? null)) {
        diffs.push(`Dur ${formatMs(o.durationMs)} -> ${formatMs(n.durationMs)}`);
      }
    }
  }
  return diffs;
}

async function fetchAzerothItem(itemId) {
  const res = await fetch(`${AZEROTH_API}/${itemId}`, { headers: UA });
  if (res.status === 429) {
    return { rateLimited: true, status: 429, data: null };
  }
  if (!res.ok) {
    return { rateLimited: false, status: res.status, data: null };
  }
  const json = await res.json();
  return { rateLimited: false, status: res.status, data: json && json.data ? json.data : null };
}

async function fetchItemWithWowheadFallback(itemId, skipAzeroth) {
  let az = { rateLimited: false, status: 0, data: null };
  if (!skipAzeroth) {
    az = await fetchAzerothItem(itemId);
  }
  const hasAzEffects = az.data && Array.isArray(az.data.effects) && az.data.effects.length > 0;
  if (hasAzEffects) {
    return { rateLimited: az.rateLimited, status: az.status, data: az.data, source: 'azeroth' };
  }
  const wh = await fetchWowheadForeverItem(itemId, UA);
  if (wh.ok && wh.data && (wh.data.effects.length > 0 || !az.data)) {
    return {
      rateLimited: az.rateLimited,
      status: wh.status,
      source: 'wowhead',
      data: {
        ...(az.data || {}),
        name: (az.data && az.data.name) || wh.data.name,
        itemLevel: (az.data && az.data.itemLevel) || wh.data.itemLevel,
        effects: (wh.data.effects && wh.data.effects.length > 0) ? wh.data.effects : ((az.data && az.data.effects) || []),
      },
    };
  }
  return { rateLimited: az.rateLimited, status: az.status || wh.status, data: az.data, source: 'azeroth' };
}

function escMd(text) {
  return String(text || '').replace(/\|/g, '/').replace(/\r?\n/g, ' ');
}

function pushTruncatedTable(md, heading, headers, rows) {
  if (rows.length === 0) return;
  md.push(`### ${heading} (${rows.length})`);
  md.push('');
  md.push(`| ${headers.join(' | ')} |`);
  md.push(`| ${headers.map(() => ':---').join(' | ')} |`);
  const shown = rows.slice(0, MAX_ROWS_PER_SECTION);
  for (const r of shown) {
    md.push(`| ${r.map(escMd).join(' | ')} |`);
  }
  if (rows.length > MAX_ROWS_PER_SECTION) {
    md.push('');
    md.push(`*...and ${rows.length - MAX_ROWS_PER_SECTION} more (truncated at ${MAX_ROWS_PER_SECTION} rows).*`);
  }
  md.push('');
}

async function main() {
  let db;
  if (DB_FILE) {
    console.log(`Reading local Forever DB from ${DB_FILE}...`);
    db = JSON.parse(fs.readFileSync(DB_FILE, 'utf8'));
  } else {
    console.log('Downloading WoWSims Forever item database...');
    const dbRes = await fetch(WOWSIMS_DB_URL, { headers: UA });
    if (!dbRes.ok) throw new Error(`Failed to fetch db.json: HTTP ${dbRes.status}`);
    db = await dbRes.json();
  }

  const nextItems = {};
  for (const raw of db.items || []) {
    if (raw && raw.id != null) {
      nextItems[String(raw.id)] = compactItem(raw);
    }
  }
  const itemCount = Object.keys(nextItems).length;
  console.log(`Loaded ${itemCount} items from WoWSims Forever database.`);

  let prevSnapshot = null;
  if (!IS_INIT && fs.existsSync(SNAPSHOT_PATH)) {
    try {
      prevSnapshot = JSON.parse(fs.readFileSync(SNAPSHOT_PATH, 'utf8'));
    } catch (err) {
      console.warn(`[warn] Failed to parse previous snapshot (${err.message}); treating as baseline init.`);
    }
  }

  const curatedList = fs.existsSync(CURATED_PATH)
    ? JSON.parse(fs.readFileSync(CURATED_PATH, 'utf8'))
    : [];
  const curatedById = new Map(curatedList.map(c => [String(c.itemID), c]));

  console.log(`Fetching ${curatedList.length} curated item tooltips from azeroth.wiki...`);
  const nextCuratedEffects = {};
  let rateLimited = false;

  for (const cfg of curatedList) {
    const id = String(cfg.itemID);
    const prevC = prevSnapshot && prevSnapshot.curatedEffects && prevSnapshot.curatedEffects[id];
    const res = await fetchItemWithWowheadFallback(id, rateLimited);
    if (res.rateLimited && !rateLimited) {
      console.warn(`[warn] HTTP 429 from azeroth.wiki at curated item ${id}; using Wowhead Forever fallback for remaining items.`);
      rateLimited = true;
    }
    if (res.data) {
      const effects = Array.isArray(res.data.effects)
        ? res.data.effects.map(e => ({
            description: stripTags(e.description || ''),
            triggerType: e.triggerType ?? null,
            cooldownMs: e.cooldownMs ?? null,
            durationMs: e.durationMs ?? null,
          }))
        : [];
      nextCuratedEffects[id] = {
        name: res.data.name || cfg.name,
        handTuned: cfg.autoFromEffects !== true,
        effects,
      };
    } else {
      console.warn(`[warn] azeroth.wiki returned ${res.status} for curated item ${id} (${cfg.name})`);
      if (prevC) nextCuratedEffects[id] = prevC;
    }
    await sleep(DELAY_MS);
  }

  const hasBaseline = Boolean(prevSnapshot && prevSnapshot.items);
  const curatedChanges = [];
  const effectChanges = [];
  const statChanges = [];
  const newItems = [];
  const removedItems = [];
  const unrecognizedEffects = [];
  const auditTargets = [];

  if (hasBaseline) {
    const prevItems = prevSnapshot.items || {};
    const prevCurated = prevSnapshot.curatedEffects || {};

    // 1. Curated items check (tooltip + DB stats/effects)
    for (const [id, cfg] of curatedById.entries()) {
      const diffs = [];
      diffs.push(...diffCuratedEffects(prevCurated[id], nextCuratedEffects[id]));
      if (prevItems[id] && nextItems[id]) {
        diffs.push(...diffItemEffects(prevItems[id], nextItems[id]));
        diffs.push(...diffItemStatsAndMeta(prevItems[id], nextItems[id]));
      } else if (!prevItems[id] && nextItems[id]) {
        diffs.push('Newly present in WoWSims DB');
      }
      if (diffs.length > 0) {
        const handTuned = cfg.autoFromEffects !== true;
        curatedChanges.push({
          id,
          name: (nextCuratedEffects[id] && nextCuratedEffects[id].name) || cfg.name,
          tag: handTuned ? 'REVIEW HAND-TUNED' : 'Auto-synced',
          summary: diffs.join('; '),
        });
      }
    }

    // 2. Existing & new items in WoWSims DB
    for (const [id, cur] of Object.entries(nextItems)) {
      const prev = prevItems[id];
      if (!prev) {
        newItems.push({
          id,
          name: cur.n,
          tag: itemTag(cur),
          ilvl: cur.ilvl ?? '-',
        });
        if (!curatedById.has(id) && isRelicOrTrinketOrEffect(cur)) {
          auditTargets.push({ id, item: cur, reason: 'New' });
        }
        continue;
      }

      if (!curatedById.has(id)) {
        const effDiffs = diffItemEffects(prev, cur);
        const stDiffs = diffItemStatsAndMeta(prev, cur);
        if (effDiffs.length > 0) {
          effectChanges.push({
            id,
            name: cur.n,
            summary: effDiffs.join('; '),
          });
          if (isRelicOrTrinketOrEffect(cur)) {
            auditTargets.push({ id, item: cur, reason: 'Effect changed' });
          }
        }
        if (stDiffs.length > 0) {
          statChanges.push({
            id,
            name: cur.n,
            summary: stDiffs.join('; '),
          });
        }
      }
    }

    // 3. Removed items
    for (const [id, prev] of Object.entries(prevItems)) {
      if (!nextItems[id]) {
        removedItems.push({ id, name: prev.n, tag: itemTag(prev) });
      }
    }

    // 4. Parser coverage check on new or effect-changed items (relics, trinkets, effect gear)
    if (auditTargets.length > 0 && MAX_AUDIT > 0) {
      const batch = auditTargets.slice(0, MAX_AUDIT);
      console.log(`Auditing ${batch.length}/${auditTargets.length} new/effect-changed items (azeroth.wiki + Wowhead Forever fallback)...`);
      for (const target of batch) {
        const res = await fetchItemWithWowheadFallback(target.id, rateLimited);
        if (res.rateLimited && !rateLimited) {
          console.warn(`[warn] HTTP 429 from azeroth.wiki during audit at item ${target.id}; switching remaining fetches to Wowhead Forever.`);
          rateLimited = true;
        }
        if (res.data && Array.isArray(res.data.effects)) {
          for (const eff of res.data.effects) {
            const desc = stripTags(eff.description || '');
            if (!desc) continue;
            if (!matchesOneGearParser(desc, eff.triggerType)) {
              unrecognizedEffects.push({
                id: target.id,
                name: res.data.name || target.item.n,
                reason: target.reason,
                description: desc,
              });
            }
          }
        }
        await sleep(DELAY_MS);
      }
    }
  }

  const dataUnchanged = hasBaseline
    && deepEqual(prevSnapshot.items, nextItems)
    && deepEqual(prevSnapshot.curatedEffects, nextCuratedEffects);

  const nextSnapshot = {
    generatedAt: dataUnchanged ? prevSnapshot.generatedAt : new Date().toISOString(),
    curatedEffects: nextCuratedEffects,
    items: nextItems,
  };

  if (!NO_WRITE) {
    if (!dataUnchanged || !fs.existsSync(SNAPSHOT_PATH)) {
      fs.writeFileSync(SNAPSHOT_PATH, serializeSnapshot(nextSnapshot), 'utf8');
      console.log(`Snapshot written to: ${SNAPSHOT_PATH}`);
    } else {
      console.log('Snapshot unchanged; preserving committed file.');
    }
  }

  const hasAlert = hasBaseline && (
    curatedChanges.length > 0
    || effectChanges.length > 0
    || statChanges.length > 0
    || newItems.length > 0
    || unrecognizedEffects.length > 0
  );

  const md = [
    '# Forever Item Watch & Parser Audit',
    '',
    `- **Checked:** ${new Date().toISOString()} (${itemCount} items, ${curatedList.length} curated items)`,
    hasBaseline
      ? `- **Summary:** ${curatedChanges.length} curated changed · ${effectChanges.length} effect/proc changes · ${statChanges.length} stat/DPS changes · ${newItems.length} new items · ${removedItems.length} removed · ${unrecognizedEffects.length} unrecognized effect lines`
      : '- **Summary:** Initialized baseline snapshot (`tools/forever_db_snapshot.json`). Future runs will diff against this baseline.',
    '',
  ];

  if (curatedChanges.length > 0) {
    pushTruncatedTable(
      md,
      'Curated Item Changes (Check Overrides)',
      ['Item ID', 'Item', 'Mode', 'What Changed'],
      curatedChanges.map(c => [c.id, c.name, c.tag, c.summary])
    );
  }
  if (unrecognizedEffects.length > 0) {
    pushTruncatedTable(
      md,
      'Unrecognized Effect Lines (Parser Gaps)',
      ['Item ID', 'Item', 'Trigger', 'Effect Line'],
      unrecognizedEffects.map(u => [u.id, u.name, u.reason, u.description])
    );
  }
  if (effectChanges.length > 0) {
    pushTruncatedTable(
      md,
      'Existing Item Effect / Proc / Cooldown Changes',
      ['Item ID', 'Item', 'Changes'],
      effectChanges.map(e => [e.id, e.name, e.summary])
    );
  }
  if (statChanges.length > 0) {
    pushTruncatedTable(
      md,
      'Existing Item Stat / DPS / iLvl Buffs & Nerfs',
      ['Item ID', 'Item', 'Changes'],
      statChanges.map(s => [s.id, s.name, s.summary])
    );
  }
  if (newItems.length > 0) {
    pushTruncatedTable(
      md,
      'New Items Added to Forever DB',
      ['Item ID', 'Item', 'Category', 'iLvl'],
      newItems.map(n => [n.id, n.name, n.tag, n.ilvl])
    );
  }
  if (removedItems.length > 0) {
    pushTruncatedTable(
      md,
      'Removed Items',
      ['Item ID', 'Item', 'Category'],
      removedItems.map(r => [r.id, r.name, r.tag])
    );
  }
  if (hasBaseline && !hasAlert && removedItems.length === 0) {
    md.push('No item changes, buffs/nerfs, new items, or unrecognized effects detected.');
    md.push('');
  }

  fs.writeFileSync(REPORT_PATH, md.join('\n'), 'utf8');
  console.log(`Report saved to: ${REPORT_PATH}`);
  console.log(`hasAlert=${hasAlert} (curated=${curatedChanges.length}, effect=${effectChanges.length}, stat=${statChanges.length}, new=${newItems.length}, unparsed=${unrecognizedEffects.length})`);

  if (SUMMARY_OUT) {
    fs.appendFileSync(SUMMARY_OUT, '\n' + md.join('\n'), 'utf8');
  }

  if (STATUS_OUT) {
    const status = {
      hasAlert,
      hasBaseline,
      curatedChanged: curatedChanges.length,
      effectChanged: effectChanges.length,
      statChanged: statChanges.length,
      newItems: newItems.length,
      removedItems: removedItems.length,
      unrecognizedEffects: unrecognizedEffects.length,
      reportPath: REPORT_PATH,
    };
    fs.writeFileSync(STATUS_OUT, JSON.stringify(status, null, 2), 'utf8');
  }
}

main().catch(err => {
  console.error('[check_item_changes] ERROR:', err.message);
  process.exit(1);
});
