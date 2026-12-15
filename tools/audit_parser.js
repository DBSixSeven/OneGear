#!/usr/bin/env node
/**
 * OneGear Forever Parser Audit Tool
 * Scans Forever items from wowsims/forever + azeroth.wiki against OneGear's
 * tooltip parsing rules so unrecognized Equip:/Use:/Chance on hit: lines are
 * discovered proactively instead of waiting on manual user bug reports.
 *
 * Usage:
 *   node tools/audit_parser.js [--category relics|trinkets|effects|all] [--limit 60] [--delay 200] [--refresh] [--summary-out path]
 */

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..');
const OVERRIDES_PATH = path.join(ROOT, 'Data', 'Overrides_Forever.lua');
const CACHE_PATH = path.join(__dirname, '.audit_cache.json');
const REPORT_PATH = path.join(__dirname, 'parser_audit_report.md');

const WOWSIMS_DB_URL = 'https://raw.githubusercontent.com/wowsims/forever/master/assets/database/db.json';
const AZEROTH_API = 'https://azeroth.wiki/api/forever/items';
const UA = { 'User-Agent': 'OneGear-ParserAudit/1.0.5' };

const argv = process.argv.slice(2);
function getFlagValue(name, fallback) {
  const idx = argv.indexOf(name);
  if (idx !== -1 && idx + 1 < argv.length) return argv[idx + 1];
  return fallback;
}

const CATEGORY = getFlagValue('--category', 'relics').toLowerCase();
const LIMIT = Math.max(1, Number(getFlagValue('--limit', '60')) || 60);
const DELAY_MS = Math.max(50, Number(getFlagValue('--delay', '200')) || 200);
const REFRESH = argv.includes('--refresh');
const SUMMARY_OUT = getFlagValue('--summary-out', process.env.GITHUB_STEP_SUMMARY || '');

const sleep = ms => new Promise(r => setTimeout(r, ms));

const NON_COMBAT_PROFESSIONS = new Set([
  'fishing', 'herbalism', 'mining', 'skinning', 'alchemy', 'blacksmithing',
  'enchanting', 'engineering', 'leatherworking', 'tailoring', 'cooking',
  'first aid', 'lockpicking', 'jewelcrafting', 'inscription', 'archaeology',
]);

function loadCuratedOverrideIds() {
  const ids = new Set();
  if (!fs.existsSync(OVERRIDES_PATH)) return ids;
  const src = fs.readFileSync(OVERRIDES_PATH, 'utf8');
  for (const m of src.matchAll(/^\s*\[(\d+)\]\s*=/gm)) {
    ids.add(Number(m[1]));
  }
  return ids;
}

function loadCache() {
  if (REFRESH || !fs.existsSync(CACHE_PATH)) return {};
  try {
    return JSON.parse(fs.readFileSync(CACHE_PATH, 'utf8')) || {};
  } catch {
    return {};
  }
}

function saveCache(cache) {
  fs.writeFileSync(CACHE_PATH, JSON.stringify(cache, null, 2), 'utf8');
}

function stripTags(raw) {
  return String(raw || '')
    .replace(/\|c[0-9a-fA-F]{8}/g, '')
    .replace(/\|r/g, '')
    .replace(/\|T.*?\|t/g, '')
    .replace(/\|4([^:;]+):([^:;]+)[^;]*;/g, '$2')
    .replace(/\u00a0/g, ' ')
    .trim();
}

function isIgnoredProfession(body) {
  const low = body.toLowerCase().replace(/\.$/, '');
  const m = low.match(/^increased\s+([a-z\s]+?)\s*\+\d+$/)
    || low.match(/^([a-z\s]+?)\s*\+\d+$/)
    || low.match(/^\+\d+\s+([a-z\s]+?)\s*skill$/)
    || low.match(/^\+\d+\s+([a-z\s]+)$/)
    || low.match(/^increases?\s+(?:your\s+)?([a-z\s]+?)\s+(?:skill\s+)?by\s+\d+$/);
  return !!(m && NON_COMBAT_PROFESSIONS.has(m[1].trim()));
}

function isSpellSpecificEquip(body) {
  const low = body.toLowerCase().replace(/\.$/, '');
  if (/reduces?\s+the\s+(?:base\s+)?(?:mana|energy|rage)\s+cost\s+of\s+.+?\s+by\s+\d/.test(low)) return true;
  if (/reduces?\s+the\s+cost\s+of\s+.+?\s+by\s+\d/.test(low)) return true;
  if (/increases?\s+the\s+critical\s+strike\s+chance\s+of\s+.+?\s+by\s+\d/.test(low)) return true;
  if (/increases?\s+the\s+attack\s+power\s+bonus\s+of\s+.+?\s+by\s+\d/.test(low)) return true;
  if (/increases?\s+(?:the\s+)?healing\s+done\s+by\s+.+?\s+by\s+(?:up\s+to\s+)?\d/.test(low)) return true;
  if (/increases?\s+(?:the\s+)?damage\s+(?:dealt\s+by|of)\s+.+?\s+by\s+(?:up\s+to\s+)?\d/.test(low)) return true;
  if (/increases?\s+the\s+duration\s+of\s+.+?\s+by\s+\d+(?:\.\d+)?\s*sec/.test(low)) return true;
  return false;
}

function matchesOneGearParser(rawDesc, triggerType) {
  let desc = stripTags(rawDesc);
  if (!desc) return true;

  // Strip prefix if Azeroth DB includes it, or infer triggerType (0=Use, 1=Equip, 2=Chance on hit)
  const prefixMatch = desc.match(/^(Use|Equip|Chance on hit):\s*(.+)$/i);
  const kind = prefixMatch ? prefixMatch[1].toLowerCase()
    : (triggerType === 0 ? 'use' : triggerType === 2 ? 'chance on hit' : 'equip');
  const body = prefixMatch ? prefixMatch[2].trim() : desc;
  const low = body.toLowerCase();

  if (kind === 'use') {
    if (/(?:increases?|grants?|restores?|absorbs?|inflicts?|deals?)/i.test(low)) {
      if (/restores?\s+\d[\d,]*(?:\s+to\s+\d[\d,]*)?\s+(?:mana|health)/i.test(low)) return true;
      if (/absorbs?\s+\d[\d,]*\s+[a-z\s]*damage/i.test(low)) return true;
      if (/(?:\d[\d,]*\s+to\s+\d[\d,]*|(?:inflicts?|deals?|for)\s+\d[\d,]*)\s+[a-z\s]*damage/i.test(low)) return true;
      if (/attack power|strength|agility|stamina|intellect|spirit|spell|healing|crit|hit|haste|armor|defense|dodge|parry|block|resistance/i.test(low)) return true;
    }
    return false;
  }

  // Utility / non-gear-value effects (stealth, summons, decoys, instant-cast utility)
  if (/cast instantly|summons\b|deceive|look-alike|alternates your attack speed|static electricity/i.test(low)) return true;

  // Procs
  if (/extra attack|additional attack/i.test(low)) return true;
  if (/(?:when struck|strikes you|hits you).*\d.*damage/i.test(low)) return true;
  if (/steals\s+\d[\d,]*\s+life|inflicts?\s+\d[\d,]*.*heals/i.test(low)) return true;
  if (/(?:\d[\d,]*\s+to\s+\d[\d,]*|(?:inflicts?|deals?|dealing|causes?|causing|for)\s+\d[\d,]*)\s+[a-z\s]*damage/i.test(low)) return true;
  if (/restores?\s+\d[\d,]*(?:\s+to\s+\d[\d,]*)?\s+(?:mana|health)|heals?\s+.*\d/i.test(low)) return true;
  if (/^defense\s*\+\d/i.test(low)) return true;
  if (/(?:chance|striking|increases?|grants?).*(?:strength|agility|haste|attack speed|attack power|spell|crit|armor|defense\s*\+\d)/i.test(low)) return true;

  // Static Equip lines (mirroring Core/Parser.lua parseEquipStatLine)
  if (isIgnoredProfession(body)) return true;
  if (isSpellSpecificEquip(body)) return true;

  const statChecks = [
    /restores?\s+\d[\d,.]*\s+(?:mana|health)\s+(?:per|every)\s+5/i,
    /damage and healing done by magical spells and effects/i,
    /healing done by spells and effects/i,
    /damage done by (?:arcane|fire|frost|holy|nature|shadow) spells and effects/i,
    /chance to hit with (?:all )?spells/i,
    /chance to get a critical strike with spells/i,
    /critical strike chance by/i,
    /chance to hit by/i,
    /decreases the magical resistances of your spell targets/i,
    /weapon attack damage by/i,
    /melee attacks ignore .* armor/i,
    /ranged attack power by/i,
    /attack power (?:in cat, bear|by \d)/i,
    /attack power when fighting/i,
    /block value of your shield by/i,
    /chance to block attacks with a shield by/i,
    /chance to dodge an attack by/i,
    /chance to parry an attack by/i,
    /defense (?:rating )?by/i,
    /all resistances by/i,
    /(?:improved|increased)\s+(?:attack|cast|ranged attack) speed|haste/i,
    /(?:weapon )?(?:expertise|skill) by/i,
    /^(?:increases?|improves?|grants?|\+)/i,
  ];

  // Ensure generic "+ / Increases ..." actually mentions a recognizable stat word
  const statWord = /(?:strength|agility|stamina|intellect|spirit|armor|health|mana|hp5|mp5|hit|crit|haste|expertise|defense|dodge|parry|block|attack power|spell damage|healing|resistance|damage|penetration|feral)/i;
  for (let i = 0; i < statChecks.length - 1; i++) {
    if (statChecks[i].test(body)) return true;
  }
  if (statChecks[statChecks.length - 1].test(body) && statWord.test(body)) return true;

  return false;
}

function selectItems(items, category) {
  return items.filter(it => {
    const isRelic = it.type === 14 || /\b(?:Idol|Libram|Totem)\b/i.test(it.name || '');
    const isTrinket = it.type === 12;
    const hasEff = Array.isArray(it.itemEffects) && it.itemEffects.length > 0;
    if (category === 'relics') return isRelic;
    if (category === 'trinkets') return isTrinket;
    if (category === 'effects') return hasEff;
    return isRelic || isTrinket || hasEff;
  });
}

async function main() {
  console.log(`Downloading WoWSims Forever item database...`);
  const dbRes = await fetch(WOWSIMS_DB_URL, { headers: UA });
  if (!dbRes.ok) throw new Error(`Failed to fetch db.json: HTTP ${dbRes.status}`);
  const db = await dbRes.json();
  const candidates = selectItems(db.items || [], CATEGORY).slice(0, LIMIT);
  console.log(`Selected ${candidates.length} '${CATEGORY}' items (limit=${LIMIT}).`);

  const curatedIds = loadCuratedOverrideIds();
  const cache = loadCache();
  let fetched = 0;
  let rateLimited = false;

  const recognizedItems = [];
  const unrecognized = [];

  for (const item of candidates) {
    let entry = cache[item.id];
    if (!entry) {
      const res = await fetch(`${AZEROTH_API}/${item.id}`, { headers: UA });
      if (res.status === 429) {
        console.warn(`[warn] HTTP 429 Rate Limited at item ${item.id} (${item.name}); stopping network fetches cleanly.`);
        rateLimited = true;
        break;
      }
      if (res.ok) {
        const json = await res.json();
        const data = json && json.data ? json.data : null;
        entry = {
          id: item.id,
          name: (data && data.name) || item.name,
          effects: Array.isArray(data && data.effects) ? data.effects.map(e => ({
            description: e.description || '',
            triggerType: e.triggerType,
          })) : [],
          fetchedAt: new Date().toISOString(),
        };
        cache[item.id] = entry;
        fetched++;
      } else {
        entry = { id: item.id, name: item.name, effects: [], status: res.status };
      }
      await sleep(DELAY_MS);
    }

    const effects = entry.effects || [];
    if (curatedIds.has(item.id)) {
      recognizedItems.push({ id: item.id, name: entry.name, source: 'Curated' });
      continue;
    }

    let itemHasUnparsed = false;
    for (const eff of effects) {
      const desc = stripTags(eff.description);
      if (!desc) continue;
      if (!matchesOneGearParser(desc, eff.triggerType)) {
        itemHasUnparsed = true;
        unrecognized.push({
          id: item.id,
          name: entry.name,
          triggerType: eff.triggerType,
          description: desc,
        });
      }
    }
    if (!itemHasUnparsed) {
      recognizedItems.push({ id: item.id, name: entry.name, source: 'Parser' });
    }
  }

  saveCache(cache);

  const totalChecked = recognizedItems.length + new Set(unrecognized.map(u => u.id)).size;
  const pct = totalChecked > 0 ? ((recognizedItems.length / totalChecked) * 100).toFixed(1) : '0.0';

  const md = [
    `# OneGear Forever Parser Audit (${CATEGORY})`,
    '',
    `- **Audited items:** ${totalChecked} (fetched fresh: ${fetched}, cached: ${totalChecked - fetched}${rateLimited ? ', stopped early on HTTP 429' : ''})`,
    `- **Covered by Parser / Curated Overrides:** ${recognizedItems.length} / ${totalChecked} (${pct}%)`,
    `- **Unrecognized effect lines found:** ${unrecognized.length}`,
    '',
  ];

  if (unrecognized.length > 0) {
    md.push('| Item ID | Item | Effect Line |');
    md.push('| :--- | :--- | :--- |');
    for (const u of unrecognized) {
      md.push(`| ${u.id} | ${u.name.replace(/\|/g, '/')} | ${u.description.replace(/\|/g, '/')} |`);
    }
  } else {
    md.push('All audited effect lines are recognized!');
  }
  md.push('');

  fs.writeFileSync(REPORT_PATH, md.join('\n'), 'utf8');
  console.log(`Coverage: ${recognizedItems.length}/${totalChecked} (${pct}%), unrecognized lines: ${unrecognized.length}`);
  console.log(`Report saved to: ${REPORT_PATH}`);

  if (SUMMARY_OUT) {
    fs.appendFileSync(SUMMARY_OUT, '\n' + md.join('\n'), 'utf8');
  }
}

module.exports = {
  stripTags,
  matchesOneGearParser,
  selectItems,
};

if (require.main === module) {
  main().catch(err => {
    console.error(err);
    process.exit(1);
  });
}
