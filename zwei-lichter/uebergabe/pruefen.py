#!/usr/bin/env python3
"""Prüft fertige Modelle gegen MODELLE.json.  Aufruf: python pruefen.py [ordner]   (Standard: ERGEBNIS). Braucht nur Python, mit Pillow prüft es auch die Texturen."""
import io, json, os, struct, sys
H = os.path.dirname(os.path.abspath(__file__)); D = sys.argv[1] if len(sys.argv) > 1 else os.path.join(H, 'ERGEBNIS'); L = json.load(open(os.path.join(H, 'MODELLE.json'), encoding='utf-8'))['modelle']
MIN = dict(held=40000, boss=30000, gegner=15000, gebaeude=4000, boot=6000, env=1500, waffe=2000, klein=300)
def mat(n):
    if 'matrix' in n: m = n['matrix']; return [[m[c * 4 + r] for c in range(4)] for r in range(4)]
    x, y, z, w = n.get('rotation', [0, 0, 0, 1]); s = n.get('scale', [1, 1, 1]); t = n.get('translation', [0, 0, 0])
    R = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    return [[R[r][c] * s[c] for c in range(3)] + [t[r]] for r in range(3)] + [[0, 0, 0, 1]]
def mul(a, b): return [[sum(a[r][k] * b[k][c] for k in range(4)) for c in range(4)] for r in range(4)]
def check(p, m):
    f = open(p, 'rb').read(); E = []
    if f[:4] != b'glTF': return ['keine GLB-Datei'], 0
    n = struct.unpack('<I', f[12:16])[0]; j = json.loads(f[20:20 + n]); b0 = 20 + n + 8; A = j['accessors']; tri = 0; lo = [1e9] * 3; hi = [-1e9] * 3; used = set()
    def walk(i, W):
        nonlocal tri
        N = j['nodes'][i]; W = mul(W, mat(N))
        for q in j['meshes'][N['mesh']]['primitives'] if 'mesh' in N else []:
            a = A[q['attributes']['POSITION']]; tri += (A[q['indices']]['count'] if 'indices' in q else a['count']) // 3; used.add(q.get('material'))
            if 'TEXCOORD_0' not in q['attributes']: E.append('keine UVs')
            for c in range(8):
                v = [a['max' if c >> k & 1 else 'min'][k] for k in range(3)] + [1]
                for r in range(3): x = sum(W[r][k] * v[k] for k in range(4)); lo[r] = min(lo[r], x); hi[r] = max(hi[r], x)
        for c in N.get('children', []): walk(c, W)
    for r in j['scenes'][j.get('scene', 0)]['nodes']: walk(r, [[float(a == b) for b in range(4)] for a in range(4)])
    if not tri: return ['leer'], 0
    s = [hi[i] - lo[i] for i in range(3)]; g = max(m['hoehe_m'], m['breite_m'], m['tiefe_m'])
    if not .75 < max(s) / g < 1.35: E.append(f'Größe {s[0]:.2f}×{s[1]:.2f}×{s[2]:.2f} m (B×H×T), Soll {m["breite_m"]}×{m["hoehe_m"]}×{m["tiefe_m"]}')
    if m['art'] not in ('waffe', 'boot') and m['datei'] not in ('heimat/steg.glb', 'heimat/muehlrad.glb') and abs(lo[1]) > .03 * g: E.append(f'steht nicht auf 0 (unten bei {lo[1]:.2f})')
    if abs(lo[0] + hi[0]) > .3 * g: E.append('nicht mittig')
    if tri > m['max_dreiecke'] * 1.02: E.append(f'zu viele Dreiecke: {tri}')
    if tri < MIN[m['art']]: E.append(f'zu grob: nur {tri} Dreiecke, sieht nach Klötzchen aus')
    B = set()
    for k in used:
        t = j['materials'][k].get('pbrMetallicRoughness', {}).get('baseColorTexture') if k is not None else None
        if t is None: E.append('Material ohne Farbtextur')
        else: x = j['textures'][t['index']]; B.add(x.get('source', x.get('extensions', {}).get('EXT_texture_webp', {}).get('source')))
    for i in B:
        im = j['images'][i]
        if 'bufferView' not in im: E.append('Textur nicht eingebettet'); continue
        v = j['bufferViews'][im['bufferView']]; d = f[b0 + v.get('byteOffset', 0):][:v['byteLength']]
        try:
            from PIL import Image, ImageStat
            I = Image.open(io.BytesIO(d)).convert('RGB'); w = max(I.size)
            if w < m['textur_px'] / 2: E.append(f'Textur zu klein: {w} px')
            if sum(ImageStat.Stat(I.resize((256, 256))).stddev) < 12: E.append('Textur fast einfarbig')
        except ImportError: pass
    return sorted(set(E)), tri
ok = bad = 0; fehlt = {}
for m in L:
    p = os.path.join(D, *m['datei'].split('/'))
    if not os.path.exists(p): fehlt[m['phase']] = fehlt.get(m['phase'], 0) + 1; continue
    try: E, t = check(p, m)
    except Exception as e: E, t = [f'nicht lesbar: {e}'], 0
    ok += not E; bad += bool(E); print('OK    ' if not E else 'FEHLER', m['datei'], f'{t} Dreiecke', '; '.join(E))
print(f'\n{ok} in Ordnung, {bad} mit Fehlern, {sum(fehlt.values())} fehlen noch', ' '.join(f'(Paket {k}: {v})' for k, v in sorted(fehlt.items())))
