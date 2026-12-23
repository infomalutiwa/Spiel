// Lets the game's co-op run over the page's live "room" (everyone who has the page open) instead of the relay server.
// The game only knows a WebSocket ending in /ws; this class behaves like one. Messages in the room can get lost,
// so packets are numbered, acknowledged and sent again until they arrive.
(() => {
  const Real = window.WebSocket, ABC = 'ABCDEFGHJKMNPQRSTUVWXYZ', TICK = 60, PART = 2700;
  const room = window.claude?.use ? window.claude.use('room').catch(() => null) : Promise.resolve(null);
  const b64 = u => { let s = ''; for (let i = 0; i < u.length; i += 4096) s += String.fromCharCode(...u.subarray(i, i + 4096)); return btoa(s); };
  const un64 = s => Uint8Array.from(atob(s), c => c.charCodeAt(0));
  const pipe = async (u, t) => new Uint8Array(await new Response(new Blob([u]).stream().pipeThrough(t)).arrayBuffer());
  const cat = a => { const o = new Uint8Array(a.reduce((n, x) => n + x.length, 0)); let i = 0; for (const x of a) { o.set(x, i); i += x.length; } return o; };
  class RoomSocket {
    constructor() {
      Object.assign(this, { CONNECTING: 0, OPEN: 1, CLOSING: 2, CLOSED: 3, readyState: 0, protocol: '', binaryType: 'arraybuffer', bufferedAmount: 0 }); this.reset();
      Promise.race([room, new Promise(r => setTimeout(r, 15000, null))]).then(r => {
        if (this.readyState) return; this.lobby = r; this.readyState = 1; this.onopen?.({});
      });
    }
    reset() { this.out = []; this.wait = []; this.seq = 0; this.want = 0; this.got = new Map(); this.parts = []; this.acked = -1; this.busy = false; this.inn = Promise.resolve(); }
    say(o) { if (this.readyState === 1) this.onmessage?.({ data: JSON.stringify(o) }); }
    send(d) {
      if (typeof d === 'string') return void this.command(JSON.parse(d));
      if (this.mate) this.out.push(new Uint8Array(d instanceof ArrayBuffer ? d.slice(0) : d.slice()));
    }
    async command(m) {
      if (this.role) return; this.role = m.t;
      if (!this.lobby) return this.say({ t: 'err', m: 'Zu zweit geht es nur, wenn ihr beide bei Claude angemeldet seid.' });
      const code = m.t === 'host' ? Array.from(crypto.getRandomValues(new Uint8Array(4)), x => ABC[x % ABC.length]).join('') : String(m.code).toUpperCase().replace(/[^A-Z]/g, '').slice(0, 4);
      if (code.length < 4) return this.say({ t: 'err', m: 'Der Code hat vier Buchstaben.' });
      try { this.r = await this.lobby.join('zl-' + code.toLowerCase()); } catch (e) { return this.say({ t: 'err', m: 'Der Raum lässt sich gerade nicht öffnen.' }); }
      if (this.readyState !== 1) return void this.r.leave();
      this.r.on('m', x => this.hear(x)); this.r.onPeers(() => this.look()); this.r.presence({ r: m.t === 'host' ? 'h' : 'g', g: null });
      this.timer = setInterval(() => this.flush(), TICK); this.eye = setInterval(() => this.look(), 1000);
      if (m.t === 'host') this.say({ t: 'code', code });
      else setTimeout(() => { if (!this.mate) { this.say({ t: 'err', m: 'Diesen Raum gibt es nicht.' }); this.close(); } }, 8000);
    }
    look() {
      if (!this.r) return; const P = this.r.peers(), me = P.find(p => p.sameTab), others = P.filter(p => !p.sameTab);
      if (this.mate) {
        if (others.some(p => p.peer === this.mate)) { this.gone = 0; return; }
        this.gone ||= Date.now(); if (Date.now() - this.gone < 5000) return;      // short reconnects are normal
        this.mate = null; this.gone = 0; this.reset(); this.say({ t: 'left' }); if (this.role === 'guest') this.close(); else this.r.presence({ g: null }); return;
      }
      if (this.role === 'host') { const g = others.find(p => p.presence.r === 'g'); if (g) { this.reset(); this.mate = g.peer; this.r.presence({ g: g.peer }); this.say({ t: 'join' }); } }
      else {
        const h = others.find(p => p.presence.r === 'h'); if (!h || !h.presence.g || !me) return;
        if (h.presence.g === me.peer) { this.reset(); this.mate = h.peer; this.say({ t: 'join' }); } else { this.say({ t: 'err', m: 'Der Raum ist schon voll.' }); this.close(); }
      }
    }
    async flush() {
      if (!this.mate || this.busy) return; const now = Date.now();
      if (this.out.length && this.wait.length < 24) {
        this.busy = true; const all = this.out.splice(0), L = [];
        for (const p of all) { const h = new Uint8Array(4); new DataView(h.buffer).setUint32(0, p.length); L.push(h, p); }
        const z = await pipe(cat(L), new CompressionStream('deflate-raw')); this.busy = false;
        for (let i = 0; i < z.length; i += PART) this.wait.push({ s: this.seq++, e: i + PART >= z.length ? 1 : 0, d: b64(z.subarray(i, i + PART)), t: 0 });
      }
      let n = 0; for (const w of this.wait) if (now - w.t > (w.t ? 300 : 0) && n++ < 4) { w.t = now; this.emit({ s: w.s, e: w.e, d: w.d }); }
      if (!n && this.acked !== this.want) this.emit({});
      this.bufferedAmount = this.wait.length * PART;
    }
    emit(o) { this.acked = this.want; this.r.emit('m', { ...o, a: this.want, to: this.mate }).catch(() => {}); }
    hear(x) {
      const m = x.data; if (x.peer !== this.mate || !m || typeof m !== 'object' || m.to !== this.r.peers().find(p => p.sameTab)?.peer) return;
      if (Number.isInteger(m.a)) this.wait = this.wait.filter(w => w.s >= m.a);
      if (!Number.isInteger(m.s) || typeof m.d !== 'string') return; this.acked = -1; if (m.s < this.want || m.s > this.want + 200) return; this.got.set(m.s, m);
      while (this.got.has(this.want)) {
        const p = this.got.get(this.want); this.got.delete(this.want++); try { this.parts.push(un64(p.d)); } catch { continue; }
        if (p.e) { const z = cat(this.parts.splice(0)); this.inn = this.inn.then(async () => { const u = await pipe(z, new DecompressionStream('deflate-raw')), v = new DataView(u.buffer); for (let i = 0; i + 4 <= u.length;) { const n = v.getUint32(i); i += 4; if (i + n > u.length) break; if (this.readyState === 1) this.onmessage?.({ data: u.slice(i, i + n).buffer }); i += n; } }).catch(() => {}); }
      }
    }
    close(code = 1000, reason = '') {
      if (this.readyState > 1) return; this.readyState = 3; clearInterval(this.timer); clearInterval(this.eye); this.mate = null; this.r?.leave().catch(() => {}); this.r = null; setTimeout(() => this.onclose?.({ code, reason, wasClean: true }), 0);
    }
  }
  window.WebSocket = new Proxy(Real, { construct: (T, a) => /\/ws$/.test(a[0]) ? new RoomSocket() : new T(...a) });
})();
