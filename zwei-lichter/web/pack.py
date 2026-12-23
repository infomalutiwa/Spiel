#!/usr/bin/env python3
"""Turns the exported game (game/build) into a page that needs no server: python3 pack.py <outdir>
Big files are compressed and cut into parts; co-op runs over room.js."""
import base64, gzip, json, os, re, shutil, sys
here = os.path.dirname(os.path.abspath(__file__)); src = here + '/../game/build/'; out = sys.argv[1].rstrip('/') + '/'; os.makedirs(out, exist_ok=True); parts = {}; total = 0
for f in ['index.wasm', 'index.pck']:
    z = gzip.compress(open(src + f, 'rb').read(), 9, mtime=0); parts[f] = []; total += len(z)
    for i in range(0, len(z), 12 << 20):
        n = f"{f.split('.')[1]}{len(parts[f])}.json"; json.dump(base64.b64encode(z[i:i + (12 << 20)]).decode(), open(out + n, 'w')); parts[f].append(n)
for f in ['index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js', 'index.icon.png', 'index.apple-touch-icon.png']: shutil.copy(src + f, out + f)
shutil.copy(here + '/room.js', out + 'room.js'); s = open(src + 'index.html').read()
s = s.replace('</title>', '</title>\n<meta name="claude:search" content="Zwei Lichter: ein buntes 3D-Abenteuer im Anime-Look für ein oder zwei Spieler. Man erkundet schwebende Inseln über den Wolken, kämpft gegen Monster und Bosse, sammelt Waffen, baut die Heimatinsel aus und fliegt mit dem Boot. Action-Rollenspiel, Koop, Browserspiel mit Tastatur, Gamepad oder Touch.">', 1)
s = s.replace('</style>', '#sh{position:absolute;right:18px;top:16px;z-index:5}</style>', 1).replace('<div id="l">', '<div id="sh"><claude-share></claude-share></div>\n<div id="l">', 1)
load = '''<script src="room.js"></script><script>
window.zlTitle = on => { document.getElementById('sh').hidden = !on; };
// the two big files arrive as compressed parts; hand them to the engine under their usual names
const PARTS = %s, TOTAL = %d; let have = 0; const F = window.fetch.bind(window), bar = document.getElementById('p');
const big = Object.fromEntries(Object.entries(PARTS).map(([name, list]) => [name, Promise.all(list.map(async u => { const r = await F(u); if (!r.ok) throw Error(u + ' ' + r.status); const rd = r.body.getReader(), c = []; for (;;) { const { done, value } = await rd.read(); if (done) break; c.push(value); have += value.length * .75; bar.style.width = Math.min(97, have / TOTAL * 97) + '%%'; } return new Blob([Uint8Array.from(atob(JSON.parse(await new Blob(c).text())), x => x.charCodeAt(0))]); })).then(b => new Response(new Blob(b).stream().pipeThrough(new DecompressionStream('gzip'))).blob())]));
window.fetch = async (u, o) => { const n = String(u.url || u).split('/').pop().split('?')[0]; return big[n] ? new Response(await big[n], { headers: { 'content-type': n.endsWith('wasm') ? 'application/wasm' : 'application/octet-stream' } }) : F(u, o); };
</script>''' % (repr(parts).replace("'", '"'), total)
s = s.replace('<script src="index.js"></script>', load + '\n<script src="index.js"></script>', 1); s = re.sub(r"p\.style\.width=[^;]+;", '', s, count=1); assert 'room.js' in s; open(out + 'index.html', 'w').write(s); print(parts, total >> 20, 'MB')
