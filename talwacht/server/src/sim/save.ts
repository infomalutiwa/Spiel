import { DIFFICULTY, ENEMIES, MAPS, SAVE_VERSION, STRUCTURES, TROOPS, type GameState } from '@talwacht/shared';
import { terrainFor } from './state';

export const MAX_SAVE = 1_500_000;

export function serialize(s: GameState): string {
  return JSON.stringify({ ...s, events: [] });
}

/** plain data only: finite numbers, short strings, no endless lists */
function sane(v: unknown, depth = 0): boolean {
  if (typeof v === 'number') return Math.abs(v) <= 1e10;
  if (typeof v === 'string') return v.length <= 300;
  if (v === null || typeof v === 'boolean') return true;
  if (typeof v !== 'object' || depth > 8) return false;
  const list = Array.isArray(v) ? v : Object.values(v as object);
  return list.length <= 5000 && list.every(x => sane(x, depth + 1));
}
const known = (o: object, k: unknown) => typeof k === 'string' && Object.hasOwn(o, k);

/** saves are uploaded by the browser, so nothing in them can be trusted */
function valid(o: GameState): boolean {
  const lists = ['structs', 'units', 'squads', 'formations', 'shells', 'groups', 'plans', 'spawnQ', 'spent', 'pings', 'talents', 'unlocks', 'research'] as const;
  if (!known(MAPS, o.mapId) || !known(DIFFICULTY, o.diff) || o.phase !== 'play' || lists.some(k => !Array.isArray(o[k])) || !sane(o)) return false;
  if ([o.time, o.tick, o.wave, o.waveCount, o.nextWaveAt, o.nextId, o.sRev, o.rngState, o.res?.wood, o.res?.stone, o.res?.food, o.res?.gold].some(n => typeof n !== 'number')) return false;
  const t = terrainFor(o.mapId), m = MAPS[o.mapId];
  const structOk = o.structs.every(st => {
    if (!st || !known(STRUCTURES, st.kind)) return false;
    const d = STRUCTURES[st.kind];
    return [st.id, st.cx, st.cy, st.level].every(Number.isInteger) && st.w === d.w && st.h === d.h && st.cx >= 0 && st.cy >= 0
      && st.cx + st.w <= t.cw && st.cy + st.h <= t.ch && st.level >= 1 && st.level <= d.up.length + 1 && Array.isArray(st.queue);
  });
  return structOk && o.structs.some(st => st.id === o.keepId && st.kind === 'keep')
    && o.units.every(u => u && (known(TROOPS, u.type) || known(ENEMIES, u.type)) && u.x > -200 && u.x < m.w + 200 && u.y > -200 && u.y < m.d + 200)
    && o.squads.every(q => q && known(TROOPS, q.type) && Array.isArray(q.members));
}

export function deserialize(str: string): GameState | { error: string } {
  if (typeof str !== 'string') return { error: 'save_invalid' };
  if (str.length > MAX_SAVE) return { error: 'save_too_big' };
  let o: GameState;
  try { o = JSON.parse(str); } catch { return { error: 'save_invalid' }; }
  if (!o || typeof o !== 'object') return { error: 'save_invalid' };
  if (o.v !== SAVE_VERSION) return { error: o.v === undefined ? 'save_invalid' : 'save_version' };
  if (!valid(o)) return { error: 'save_invalid' };
  o.events = [];
  o.previews = [null, null];
  return o;
}
