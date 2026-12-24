import { MAPS, STRUCTURES, type Command, type GameState, type PlayerId } from '@talwacht/shared';
import { build, isCells, repair, sell, upgrade, type Result } from './build';
import { structById } from './state';

export type Handler = (s: GameState, p: PlayerId, cmd: Command) => Result;
/** later systems (training, orders, traps, waves) register their commands here */
export const handlers: Partial<Record<Command['c'], Handler>> = {};

export function applyCommand(s: GameState, p: PlayerId, cmd: Command): Result {
  if (s.phase !== 'play') return { ok: false, reason: 'game_over' };
  if (!cmd || typeof cmd !== 'object') return { ok: false, reason: 'bad_command' };
  if ('x' in cmd || 'y' in cmd) { // every position from the network ends up on the map
    const at = cmd as { x: number; y: number }, m = MAPS[s.mapId];
    if (!Number.isFinite(at.x) || !Number.isFinite(at.y)) return { ok: false, reason: 'bad_command' };
    at.x = Math.min(m.w, Math.max(0, at.x)); at.y = Math.min(m.d, Math.max(0, at.y));
  }
  switch (cmd.c) {
    case 'build': return build(s, p, cmd.kind, cmd.cells);
    case 'upgrade': case 'repair': case 'sell': {
      const st = structById(s, cmd.id);
      if (!st) return { ok: false, reason: 'not_found' };
      return cmd.c === 'upgrade' ? upgrade(s, p, st) : cmd.c === 'repair' ? repair(s, p, st) : sell(s, p, st);
    }
    case 'preview':
      s.previews[p] = typeof cmd.kind === 'string' && Object.hasOwn(STRUCTURES, cmd.kind) && isCells(cmd.cells) ? { kind: cmd.kind, cells: cmd.cells } : null;
      return { ok: true };
    case 'ping':
      s.pings.push({ p, x: +cmd.x || 0, y: +cmd.y || 0, kind: (cmd.kind | 0) & 3, t: s.time });
      s.events.push({ k: 'ping', p, x: +cmd.x || 0, y: +cmd.y || 0, kind: (cmd.kind | 0) & 3 });
      if (s.pings.length > 6) s.pings.shift();
      return { ok: true };
    default: {
      const h = handlers[cmd.c];
      return h ? h(s, p, cmd) : { ok: false, reason: 'bad_command' };
    }
  }
}
