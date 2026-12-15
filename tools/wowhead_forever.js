/**
 * Shared Wowhead Forever tooltip fetcher & parser.
 * Uses https://nether.wowhead.com/forever/tooltip/item/<id> as a fallback
 * and cross-check source for OneGear's Forever data sync and item-change audit.
 */

const WOWHEAD_TOOLTIP_API = 'https://nether.wowhead.com/forever/tooltip/item';

function decodeHtmlEntities(str) {
  return String(str || '')
    .replace(/&nbsp;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/&lt;/gi, '<')
    .replace(/&gt;/gi, '>')
    .replace(/&quot;/gi, '"')
    .replace(/&#0*39;|&apos;/gi, "'");
}

function parseCooldownMs(text) {
  const m = String(text || '').match(/\((?:(\d+)\s*Min|(\d+)\s*Sec)\s*Cooldown\)/i);
  if (!m) return null;
  if (m[1]) return Number(m[1]) * 60000;
  if (m[2]) return Number(m[2]) * 1000;
  return null;
}

function parseWowheadTooltip(json) {
  if (!json || typeof json.tooltip !== 'string') return null;

  const cleanedHtml = json.tooltip
    .replace(/<div\s+class="whtt-[^"]*"[^>]*>[\s\S]*?<\/div>/gi, '')
    .replace(/<!--[\s\S]*?-->/g, '')
    .replace(/<br\s*\/?>|<\/tr>|<\/div>|<\/p>/gi, '\n')
    .replace(/<[^>]+>/g, ' ');

  const lines = decodeHtmlEntities(cleanedHtml)
    .split('\n')
    .map(l => l.replace(/\s+/g, ' ').trim())
    .filter(Boolean);

  let itemLevel = null;
  const effects = [];

  for (const line of lines) {
    if (itemLevel == null) {
      const ilvlMatch = line.match(/^Item Level\s+(\d+)$/i);
      if (ilvlMatch) {
        itemLevel = Number(ilvlMatch[1]);
        continue;
      }
    }

    const effMatch = line.match(/^(Use|Equip|Chance on hit):\s*(.+)$/i);
    if (effMatch) {
      const kind = effMatch[1].toLowerCase();
      const triggerType = kind === 'use' ? 0 : (kind === 'equip' ? 1 : 2);
      effects.push({
        description: line,
        triggerType,
        cooldownMs: parseCooldownMs(line),
        durationMs: null,
      });
    }
  }

  return {
    name: json.name || null,
    itemLevel,
    effects,
    source: 'wowhead-forever',
  };
}

async function fetchWowheadForeverItem(itemId, headers) {
  const url = `${WOWHEAD_TOOLTIP_API}/${itemId}`;
  const res = await fetch(url, { headers: headers || { 'User-Agent': 'OneGear-DataSync/1.1' } });
  if (!res.ok) {
    return { ok: false, status: res.status, data: null };
  }
  const json = await res.json();
  const parsed = parseWowheadTooltip(json);
  return { ok: Boolean(parsed), status: res.status, data: parsed };
}

module.exports = {
  WOWHEAD_TOOLTIP_API,
  parseWowheadTooltip,
  fetchWowheadForeverItem,
};
