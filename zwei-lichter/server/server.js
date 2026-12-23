// serves the exported game and relays messages between the two players of a room
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import zlib from 'node:zlib'; import { fileURLToPath } from 'node:url'; import { randomInt } from 'node:crypto'; import { WebSocketServer } from 'ws';
const ROOT = path.resolve(process.env.GAME_DIR || path.join(path.dirname(fileURLToPath(import.meta.url)), '../game/build')), PORT = +(process.env.PORT || 8790);
const TYPE = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.svg': 'image/svg+xml', '.json': 'application/json' }, cache = new Map();
const srv = http.createServer((q, r) => {
  let u; try { u = decodeURIComponent(q.url.split('?')[0]); } catch { r.writeHead(400); return r.end(); }
  if (u === '/health') { r.writeHead(200); return r.end('ok'); }
  const f = path.join(ROOT, u === '/' ? 'index.html' : u); if (f !== ROOT && !f.startsWith(ROOT + path.sep)) { r.writeHead(403); return r.end(); }
  fs.stat(f, (e, s) => {
    if (e || !s.isFile()) { r.writeHead(404); return r.end('nicht gefunden'); }
    const tag = `"${s.size}-${s.mtimeMs | 0}"`, h = { 'content-type': TYPE[path.extname(f)] || 'application/octet-stream', etag: tag, 'cache-control': 'no-cache', 'x-content-type-options': 'nosniff' };
    if (q.headers['if-none-match'] === tag) { r.writeHead(304, h); return r.end(); }
    if (/\.(js|wasm|html|pck)$/.test(f) && /\bgzip\b/.test(q.headers['accept-encoding'] || '')) {
      h['content-encoding'] = 'gzip'; h.vary = 'accept-encoding'; const c = cache.get(f + tag); if (c) { r.writeHead(200, { ...h, 'content-length': c.length }); return r.end(c); }
      fs.readFile(f, (e2, d) => e2 ? (r.writeHead(500), r.end()) : zlib.gzip(d, { level: 6 }, (e3, z) => { if (e3) { r.writeHead(500); return r.end(); } cache.set(f + tag, z); r.writeHead(200, { ...h, 'content-length': z.length }); r.end(z); })); return;
    }
    r.writeHead(200, { ...h, 'content-length': s.size }); fs.createReadStream(f).pipe(r);
  });
});
const rooms = new Map(), ABC = 'ABCDEFGHJKMNPQRSTUVWXYZ', wss = new WebSocketServer({ server: srv, path: '/ws', maxPayload: 1 << 19 });
const say = (w, o) => w && w.readyState === 1 && w.send(JSON.stringify(o));
wss.on('connection', w => {
  w.alive = true; w.n = 0; w.on('pong', () => w.alive = true); w.on('error', () => {});
  w.on('message', (d, bin) => {
    if (++w.n > 400) return;                                   // per second, reset below
    if (bin) { const o = w.room && (w.room.a === w ? w.room.b : w.room.a); if (o && o.readyState === 1 && o.bufferedAmount < 1 << 20) o.send(d, { binary: true }); return; }
    if (w.room) return; let m; try { m = JSON.parse(d); } catch { return; }
    if (m.t === 'host') {
      if (rooms.size > 2000) return say(w, { t: 'err', m: 'Gerade ist alles voll.' }); let c; do c = Array.from({ length: 4 }, () => ABC[randomInt(ABC.length)]).join(''); while (rooms.has(c));
      w.room = { code: c, a: w, b: null }; rooms.set(c, w.room); say(w, { t: 'code', code: c });
    } else if (m.t === 'guest') {
      const r = rooms.get(String(m.code || '').toUpperCase()); if (!r) return say(w, { t: 'err', m: 'Diesen Raum gibt es nicht.' }); if (r.b) return say(w, { t: 'err', m: 'Der Raum ist schon voll.' });
      r.b = w; w.room = r; say(r.a, { t: 'join' }); say(w, { t: 'join' });
    }
  });
  w.on('close', () => { const r = w.room; if (!r) return; if (r.a === w) { rooms.delete(r.code); if (r.b) r.b.close(); } else { r.b = null; say(r.a, { t: 'left' }); } });
});
setInterval(() => { for (const w of wss.clients) w.n = 0; }, 1000);
setInterval(() => { for (const w of wss.clients) { if (!w.alive) { w.terminate(); continue; } w.alive = false; w.ping(); } }, 25000);
srv.listen(PORT, () => console.log(`Zwei Lichter: http://localhost:${PORT}`));
