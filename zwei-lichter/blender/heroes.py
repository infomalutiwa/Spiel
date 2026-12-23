"""Heroes: one anime rig, swappable parts. hero.glb = skin/face + all clips, hair.glb = 12 styles, outfit_<theme>.glb = cut a (skirt/robe) + b (coat/armour)."""
import sys
from kit import *
from themes import *
S, C_ = math.sin, math.cos
LR = (('L', 1), ('R', -1))
BONES = [('root', None, (0, 0, 0)), ('hips', 'root', (0, .86, 0)), ('spine', 'hips', (0, .97, 0)), ('chest', 'spine', (0, 1.10, 0)), ('neck', 'chest', (0, 1.31, -.005)), ('head', 'neck', (0, 1.37, 0)), *[x for s, g in LR for x in (('eye' + s, 'head', (g * .054, 1.487, .12)), ('arm' + s, 'chest', (g * .145, 1.265, 0)), ('fore' + s, 'arm' + s, (g * .20, 1.03, 0)), ('hand' + s, 'fore' + s, (g * .235, .81, .02)), ('leg' + s, 'hips', (g * .075, .84, 0)), ('shin' + s, 'leg' + s, (g * .085, .46, .01)), ('foot' + s, 'shin' + s, (g * .09, .09, 0)), ('hair' + s, 'head', (g * .13, 1.44, .05)))],
         ('hair1', 'head', (0, 1.42, -.13)), ('hair2', 'hair1', (0, 1.18, -.17)), ('hair3', 'hair2', (0, .95, -.18)), ('cape1', 'chest', (0, 1.24, -.12)), ('cape2', 'cape1', (0, .92, -.17)), ('cape3', 'cape2', (0, .60, -.20)), ('skF', 'hips', (0, .90, .09)), ('skB', 'hips', (0, .90, -.09))]
H = {b[0]: V3(*b[2]) for b in BONES}
Y0 = 1.50
_y = np.array([-.158, -.150, -.115, -.06, .0, .05, .10, .145, .168]); _W = [.004, .026, .076, .114, .128, .132, .118, .072, .004]; _F = [.004, .022, .080, .115, .124, .130, .117, .070, .004]; _B = [.004, .022, .075, .105, .132, .140, .128, .080, .004]; _Z = [.082, .078, .040, .012, .004, .0, -.004, -.006, -.006]
def hd(a, y, off=0):
    W, F, B, Z = (np.interp(y, _y, v) for v in (_W, _F, _B, _Z)); return V3((W + off) * S(a), Y0 + y, Z + ((F if C_(a) > 0 else B) + off) * C_(a))
def fp(x, y, off=.0015):
    W, F, Z = (np.interp(y, _y, v) for v in (_W, _F, _Z)); return V3(x, Y0 + y, Z + F * math.sqrt(max(0, 1 - (x / (W + 1e-6)) ** 2)) + off)
def patch(g, pts, col, off=.0015, kind=MATTE, par=0.):
    pts = np.array(pts, float); c = pts.mean(0); n = len(pts); area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
    if area < 0: pts = pts[::-1]
    P = [[fp(*(c + (q - c) * k), off) for q in pts] for k in (.02, .5, 1)]; V = np.array(P).reshape(-1, 3); F = [(j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n) for j in range(2) for i in range(n)]
    Cc = np.repeat(np.array([rgb(col(p) if callable(col) else col) for p in (c + (pts[:, None] - c) * np.array([.02, .5, 1])[None, :, None]).transpose(1, 0, 2).reshape(-1, 2)]), 1, 0); g.add(V, F, Cc, N=np.tile([0, .15, 1.], (len(V), 1)), kind=kind, par=par)
def ell(cx, cy, rx, ry, n=18, a0=0): return [(cx + rx * C_(a), cy + ry * S(a)) for a in np.linspace(0, TAU, n, False)]
def stroke(g, P, w, col, off=.002):
    Q = smooth_path([(x, y, 0) for x, y in P], 9)[:, :2]; ww = interp(w, np.linspace(0, 1, 9)); d = np.gradient(Q, axis=0); nr = np.stack([-d[:, 1], d[:, 0]], 1); nr /= np.linalg.norm(nr, axis=1)[:, None] + 1e-9
    patch_ = [tuple(q + n * k) for q, n, k in zip(Q, nr, ww)] + [tuple(q - n * k) for q, n, k in list(zip(Q, nr, ww))[::-1]]; n = 9; V = np.array([fp(*p, off) for p in patch_]); F = [(i, i + 1, 2 * n - 2 - i, 2 * n - 1 - i) for i in range(n - 1)]; g.add(np.concatenate([V, V]), F + [tuple(x + 2 * n for x in f[::-1]) for f in F], np.tile(rgb(col), (4 * n, 1)), N=np.tile([0, .15, 1.], (4 * n, 1)), kind=MATTE)

def limb(g, names, rad, col, k=0., **kw): g.skin = list(names); g.tube([H[n] for n in names], np.array(rad) + k, col, 11, n=13, **kw)
def skin(g):
    sk = '#ffe6d6'; bl = '#ffc9bb'; g.skin = 'head'; A = np.linspace(0, TAU, 26, False); g.surf([[hd(-a, y) for a in A] for y in _y], lambda u, v, p: mix(sk, bl, .55 * math.exp(-((abs(p[0]) - .078) / .026) ** 2 - ((p[1] - Y0 + .062) / .022) ** 2) * (p[2] > .02)), kind=SKIN)
    g.spike(fp(0, -.045, -.004), (0, -.15, 1), .011, .017, sk, kind=SKIN)
    for s, sg in LR: g.ball((sg * .131, 1.475, .0), (.016, .034, .024), (bl, sk), 9, 7, kind=SKIN)
    g.skin = ['head', 'neck', 'chest']; g.tube([(0, 1.24, -.01), (0, 1.33, -.005), (0, 1.43, .0)], [.075, .043, .046], sk, 11, n=6, kind=SKIN); g.skin = 'chest'; g.loft([(0, 1.12, 0, .115, .078), (0, 1.22, 0, .135, .075), (0, 1.28, 0, .10, .055)], sk, 14, kind=SKIN)
    for s, sg in LR:
        limb(g, ('arm' + s, 'fore' + s, 'hand' + s), (.040, .032, .024), sk, kind=SKIN); g.ball(H['arm' + s], .043, sk, 9, 7, kind=SKIN); limb(g, ('leg' + s, 'shin' + s, 'foot' + s), (.068, .046, .032), sk, kind=SKIN); g.skin = 'hand' + s; h = H['hand' + s]
        g.ball(h + V3(0, -.035, .004), (.020, .040, .034), sk, 10, 8, kind=SKIN); [g.tube([h + V3(0, -.062, .026 - .017 * k), h + V3(-sg * .006, -.092 + .004 * abs(k - 1), .028 - .018 * k), h + V3(-sg * .028, -.104 + .004 * abs(k - 1), .026 - .017 * k)], [.0095, .0088, .007], sk, 6, n=6, kind=SKIN) for k in range(4)]; g.tube([h + V3(0, -.02, .028), h + V3(-sg * .012, -.05, .052), h + V3(-sg * .026, -.068, .046)], [.011, .009, .007], sk, 6, n=6, kind=SKIN)
def eyes_(g, iris):
    for s, sg in LR:
        g.skin = 'eye' + s; cx, cy = sg * .054, -.013; F = lambda P: [(cx + sg * x, cy + y) for x, y in P]
        if iris: patch(g, ell(cx - sg * .001, cy + .001, .0215, .031), lambda p: mix('#ffffff', '#4a4a66', np.clip((p[1] - cy + .022) / .052, 0, 1)), .0030); continue
        patch(g, F([(-.029, .008), (-.020, .025), (.0, .032), (.022, .024), (.033, .006), (.024, -.024), (.004, -.031), (-.019, -.025)]), lambda p: mix('#ffffff', '#c3bfdc', np.clip((p[1] - cy) / .03, 0, 1)), .0022)
        patch(g, ell(cx - sg * .001, cy + .004, .0095, .0145, 12), '#171228', .0036); patch(g, ell(cx - .008, cy + .015, .0072, .0088, 10), '#ffffff', .0044, GLOW, .2); patch(g, ell(cx + .009, cy - .014, .0042, .0050, 8), '#ffffff', .0044, GLOW, .1)
        stroke(g, F([(-.032, .008), (-.020, .029), (.002, .037), (.024, .029), (.040, .010)]), [.0012, .0045, .0055, .0052, .0008], '#2a1a26', .0050); stroke(g, F([(.030, .020), (.040, .022), (.047, .027)]), [.0035, .0022, .0004], '#2a1a26', .0050); stroke(g, F([(.034, .010), (.043, .009), (.049, .012)]), [.0028, .0018, .0004], '#2a1a26', .0050)
        stroke(g, F([(-.014, -.032), (.004, -.035), (.022, -.028)]), [.0006, .0014, .0008], '#5a3a44', .0030); stroke(g, F([(-.022, .040), (.004, .047), (.028, .038)]), [.0003, .0010, .0003], '#8a5a5a', .0024)
def brows(g): g.skin = 'head'; [stroke(g, [(sg * .028, .042), (sg * .056, .054), (sg * .084, .044)], [.0032, .0036, .0008], '#ffffff', .0045) for sg in (-1, 1)]
def mouth(g, m):
    g.skin = 'head'
    if m == 0: stroke(g, [(-.018, -.092), (0, -.099), (.018, -.092)], [.0006, .0019, .0006], '#a5434f', .0030)
    elif m == 1: patch(g, [(-.021, -.086), (0, -.089), (.021, -.086), (.014, -.103), (0, -.109), (-.014, -.103)], '#8f2f42', .0030); patch(g, [(-.017, -.0875), (0, -.090), (.017, -.0875), (.012, -.093), (-.012, -.093)], '#ffffff', .0038); patch(g, ell(0, -.103, .009, .004, 10), '#ff8f8f', .0038)
    else: patch(g, ell(0, -.096, .009, .008, 12), '#8f2f42', .0030)

# ---------------------------------------------------------------- hair (white, tinted in the engine)
HC = ('#8f8aa6', '#e9e6f0', '#ffffff')
def cap(g, back=.03):
    g.skin = 'head'; A = np.linspace(0, TAU, 28, False); Y = [-.10, -.05, .0, .05, .10, .145, .178, .190]
    def p(a, y):
        f = C_(a); lim = .062 + .07 * max(0, f) if f > -.1 else -9; yy = max(y, min(.15, lim)) if f > .0 else y; q = hd(a, min(yy, .166), .020 + (.012 if f < 0 else 0)); q[1] = Y0 + yy; return q
    P = [[p(-a, y) for a in A] for y in Y]; P[-1] = [V3(0, Y0 + .186, -.01) + (q - V3(0, q[1], -.01)) * .15 * V3(1, 0, 1) for q in P[-2]]; g.surf(P, lambda u, v, p: mix('#a9a4bd', '#ffffff', v), kind=HAIR, caps=(0, 1))
def lock(g, P, w, sk='head', th=.42, col=HC, n=9, up=None):
    P = np.array(P, float); g.skin = sk; m = P.mean(0); up = up if up is not None else norm((P[0] + P[-1]) / 2 - V3(0, Y0 - .02 if m[1] > 1.3 else m[1], 0) + 1e-4); g.tube(P, [w * .75, w, w * .8, w * .03], col, 8, n=n, squash=th, up=up, kind=HAIR)
def fr(a, y, off): q = hd(a, y, off); return q
def bangs(g, spec, sk='head', top=.165, w=.028):
    for a0, a1, y1, ww in spec: lock(g, [hd(a0 * .35, .150, .018) + V3(0, .016, 0), hd(a0 * .8, .115, .036), hd(a0 * .6 + a1 * .4, (.09 + y1) / 2, .036), hd(a1, y1, .018)], ww, sk)
def side(g, L, w=.024, wave=0):
    for s, sg in LR: lock(g, [hd(sg * 1.05, .11, .03), hd(sg * 1.12, .02, .034), V3(sg * (.135 + wave), Y0 - L * .55, .055), V3(sg * .118, Y0 - L, .06)], w, ['hair' + s])
BK = ['head', 'hair1', 'hair2', 'hair3']
def backl(g, n, L, w, spread=1.25, flare=.05, jag=.06, y=.06, bow=.03):
    for r_ in range(2):
        for k in range(n):
            a = math.pi + (k + .5 * r_ - (n - 1) / 2) / n * 2 * spread; q = hd(a, y + .04 * r_, .030); ll = L - jag * (k % 2) - .05 * r_; e = V3(S(a) * (.12 + flare), Y0 - ll, C_(a) * (.10 + flare) - .02); lock(g, [q + V3(0, .04, 0), hd(a, -.05, .038 + bow), (q + e) / 2 + V3(S(a), 0, C_(a)) * bow, e], w, BK, .5, n=10)
F1 = [(-.95, -1.0, -.02, .024), (-.55, -.62, .012, .028), (-.18, -.30, .018, .027), (.16, .02, .010, .026), (.50, .45, .016, .028), (.95, 1.0, -.02, .024)]
F2 = [(-.9, -1.05, .0, .026), (-.5, -.80, .02, .028), (-.2, -.52, .035, .028), (.35, .45, .035, .032), (.7, .85, .0, .030)]
F3 = [(-1.0, -1.0, .0, .03), (-.62, -.62, .008, .032), (-.21, -.21, .008, .032), (.21, .21, .008, .032), (.62, .62, .008, .032), (1.0, 1.0, .0, .03)]
def spikes(g, n, L, seed=1, up=.5, w=.036):
    R_ = random.Random(seed)
    for k in range(n): a = k * 2.399; y = .15 * (1 - k / n) ** .6 + .0; a = a if C_(a) < .35 or y > .11 else a + math.pi; q = hd(a, y, .012); d = norm(V3(S(a), up + R_.uniform(-.15, .3), C_(a) - .35)); l = L * R_.uniform(.75, 1.2); lock(g, [q - d * .02, q + d * l * .4, q + d * l * .8 + V3(0, -.01, 0), q + d * l * 1.15 + V3(0, -.05, 0)], w, 'head', .55, up=d)
def hair(g, i):
    cap(g)
    if i == 0: bangs(g, F1); side(g, .20); backl(g, 7, .62, .040, flare=.06)                                                   # long flowing
    if i == 1: bangs(g, F2); spikes(g, 20, .12, 2, .45)                                                                        # wild short
    if i == 2:                                                                                                                 # twin tails
        bangs(g, F3); side(g, .17); [g.ball(hd(a, -.03, .02), (.05, .07, .05), HC, 8, 6, kind=HAIR) for a in (2.4, 3.14, 3.88)]
        for s, sg in LR:
            b = V3(sg * .145, Y0 + .07, -.05); g.skin = 'hair' + s; g.torus(.026, .012, '#ffffff', b, M=look((sg, .2, -.2)), seg=12); [lock(g, [b, b + V3(sg * (.10 + .03 * k), .02, -.03 * k), b + V3(sg * (.13 + .02 * k), -.28, -.02 - .03 * k), b + V3(sg * (.09 + .05 * k), -.58 + .05 * k, .03 - .04 * k)], .042, ['hair' + s], .7, up=(0, 0, 1), n=11) for k in range(3)]
    if i == 3: bangs(g, F2); side(g, .16); g.skin = 'hair1'; b = V3(0, Y0 + .10, -.165); g.torus(.028, .013, '#fff', b, M=look((0, .4, -1)), seg=12); [lock(g, [b, b + V3(.02 * k, .06, -.09), b + V3(.05 * k, -.22, -.16 - .02 * abs(k)), b + V3(.045 * k, -.52 + .05 * abs(k), -.08)], .040, ['hair1', 'hair2', 'hair3'], .75, up=(0, 0, 1), n=12) for k in range(-2, 3)]   # high ponytail
    if i == 4: bangs(g, F3); backl(g, 9, .16, .036, 1.45, .035, .015, bow=.022); [lock(g, [hd(sg * 1.2, .10, .03), hd(sg * 1.25, .0, .045), hd(sg * 1.2, -.08, .05), hd(sg * 1.05, -.135, .055) * V3(1, 1, 1)], .034, 'head', .5) for sg in (-1, 1)]                                                                            # bob
    if i == 5: bangs(g, F1); side(g, .12); g.skin = 'head'; [g.ball((sg * .10, Y0 + .175, -.03), (.056, .054, .056), HC, 12, 9, kind=HAIR) for sg in (-1, 1)]; [g.torus(.042, .010, '#d9d4e8', (sg * .10, Y0 + .175 + .012 * k, -.03), seg=14, kind=HAIR) for sg in (-1, 1) for k in (-1, 1)]; backl(g, 7, .15, .032, 1.2, .01, .01)   # space buns
    if i == 6: bangs(g, F2); side(g, .22, .02, .02); g.skin = ['hair1', 'hair2', 'hair3']; backl(g, 7, .13, .034, 1.2, .0, 0); [g.ball((.022 * (-1) ** k, Y0 - .10 - .058 * k, -.165 - .012 * S(k * .5)), (.046 - .0025 * k, .040, .040 - .002 * k), HC, 9, 7, kind=HAIR, bone=['hair1', 'hair2', 'hair3']) for k in range(10)]; g.skin = 'hair3'; lock(g, [(0, .84, -.17), (.01, .80, -.18), (0, .76, -.18), (0, .70, -.16)], .03, 'hair3')   # braid
    if i == 7: spikes(g, 26, .16, 5, .9, .040); bangs(g, [(-.6, -.9, .03, .03), (.1, -.25, .03, .03), (.7, .8, .02, .03)])     # hero spikes
    if i == 8:                                                                                                                 # wavy cloud
        bangs(g, F1, w=.03); side(g, .26, .03, .035); R_ = random.Random(3)
        for k in range(26): a = math.pi + R_.uniform(-1.35, 1.35); y = R_.uniform(-.42, .10); g.skin = BK; g.ball(V3(S(a) * (.125 + .10 * -min(0, y)), Y0 + y, C_(a) * (.13 + .10 * -min(0, y)) - .01), R_.uniform(.042, .062), HC, 8, 6, kind=HAIR)
    if i == 9: bangs(g, F2); backl(g, 6, .15, .032, 1.2, .0, .02); [lock(g, [hd(.4 + k * .5, .15, .02), hd(1.2 + .1 * k, .06, .04), V3(.15, Y0 - .10 - .02 * k, .03 - .03 * k), V3(.12, Y0 - .32 - .03 * k, .06 - .03 * k)], .034, ['hairL'], .55) for k in range(4)]   # side swept
    if i == 10: bangs(g, F3); backl(g, 9, .80, .040, 1.35, .02, .02, bow=.015); side(g, .34, .03)                              # hime
    if i == 11: bangs(g, F2); side(g, .10); g.skin = 'hair1'; g.torus(.022, .010, '#fff', (0, Y0 - .06, -.155), M=look((0, -.3, -1)), seg=10); [lock(g, [(0, Y0 - .06, -.15), (.02 * k, Y0 - .10, -.20), (.03 * k, Y0 - .26, -.20), (.02 * k, Y0 - .40, -.17)], .026, ['hair1', 'hair2'], .7, up=(0, 0, 1)) for k in (-1, 0, 1)]; backl(g, 7, .12, .03, 1.2, .0, .01)   # low tail

# ---------------------------------------------------------------- outfits
CUT = {  # theme: ((sleeve, bottom, back) cut a, cut b)
    'bluete': (('puff', 'petal', 'ribbon'), ('roll', 'pants', 'scarf')), 'frost': (('wide', 'long', 'cape'), ('fit', 'coat', 'furcape')), 'glut': (('bare', 'slit', 'ribbon'), ('plate', 'pants', 'cape')), 'pilz': (('wide', 'tier', 'hood'), ('roll', 'shorts', 'hood')), 'koralle': (('off', 'fin', 'ribbon'), ('bare', 'shorts', 'scarf')),
    'duene': (('off', 'long', 'ribbon'), ('wide', 'wrap', 'scarf')), 'sturm': (('puff', 'tier', 'cape'), ('fit', 'coat', 'scarf')), 'uhrwerk': (('puff', 'tier', 'pack'), ('roll', 'coat', 'pack')), 'stern': (('wide', 'long', 'cape'), ('fit', 'wrap', 'cape')), 'nebel': (('off', 'slit', 'cape'), ('plate', 'coat', 'hood'))}
def cloth_sheet(g, w0, w1, y1, col, edge, jag=0., bones=('cape1', 'cape2', 'cape3'), z=0.):
    g.skin = list(bones); P = [[V3((w0 + (w1 - w0) * v) * u, 1.275 - (1.275 - y1) * v - .03 * u * u * (1 - v) - jag * v ** 6 * (abs(S(u * 7)) if jag else 0), -.085 - .02 * (1 - u * u) - .16 * v ** .8 + .018 * S(u * 9) * v + z) for u in np.linspace(-1, 1, 13)] for v in np.linspace(0, 1, 11)]; c = lambda u, v, p: edge if v > .92 or abs(u - .46) > .43 else mix(col, dark(col, .8), v * .6)
    g.surf(P, c, closed=False, kind=CLOTH, par=0.); g.surf([[q + V3(0, 0, .006) for q in r[::-1]] for r in P], (dark(edge, .9), dark(edge, .75)), closed=False, kind=CLOTH)
def outfit(g, t, cut):
    sl, bo, bk = CUT[t.key][cut]; w, m, d, a, me = t.cloth, t.main, t.dark, t.accent, t.metal; base, sec = ((w, m) if cut == 0 else (m, d)) if t.key not in ('glut', 'nebel') else ((d, a) if cut else (m, d)); trim = me
    g.skin = ['hips', 'spine', 'chest']; top = 1.285 if sl != 'off' else 1.235; g.loft([(0, .80, 0, .118, .092), (0, .87, 0, .122, .094), (0, .98, 0, .096, .074), (0, 1.09, .004, .120, .090), (0, 1.17, .006, .133, .096), (0, top - .02, 0, .125 if sl != 'off' else .134, .080), (0, top + .015, 0, .066 if sl != 'off' else .128, .060 if sl != 'off' else .076)], (dark(base, .85), base, base), 20, kind=CLOTH)
    g.loft([(0, .93, 0, .107, .083), (0, .98, 0, .101, .079), (0, 1.03, .001, .110, .084)], sec, 20, kind=CLOTH, caps=(0, 0)); g.torus(.105, .009, trim, (0, 1.032, 0), M=np.diag([1.05, 1, .82]), seg=22, kind=METAL); g.torus(.112, .011, trim, (0, .925, 0), M=np.diag([1.0, 1, .80]), seg=22, kind=METAL)
    g.skin = 'chest'; [g.ball((0, 1.09 + .05 * k, .100 - .006 * k), .008, trim, 7, 5, kind=METAL) for k in range(3)]
    if sl != 'off': g.torus(.058, .016, sec, (0, 1.30, 0), M=rot(.18) @ np.diag([1.05, 1.3, .95]), seg=18, kind=CLOTH); g.crystal((0, 1.262, .082), (0, -1, .15), .015, .045, a) if t.key != 'nebel' else eye(g, (0, 1.26, .085), (0, 0, 1), .02, t)
    [g.leaf((0, 1.262, .078), (sg, -.35, .15), (0, 0, 1), .10, .034, a, lite(a, .4), kind=CLOTH, wind=0, bend=.2) for sg in (-1, 1)]
    g.skin = 'hips'; adorn(g, t, (.108, .925, .045), (.7, .1, .5), .085); g.ball((0, .925, .090), .017, t.glow, 9, 7, kind=GLOW, par=.8)
    for s, sg in LR:                                              # sleeves, gloves
        A, F_, Hn = H['arm' + s], H['fore' + s], H['hand' + s]; an = ('arm' + s, 'fore' + s, 'hand' + s)
        if sl in ('fit', 'roll', 'wide'): g.skin = ['chest', 'arm' + s]; g.ball(A + V3(-sg * .004, .004, 0), (.056, .050, .055), base, 12, 8, kind=CLOTH)
        if sl == 'puff': g.skin = 'arm' + s; g.ball(A + V3(sg * .018, -.055, 0), (.068, .080, .068), (dark(base, .85), base), 13, 9, amp=.10, freq=4, kind=CLOTH); g.torus(.046, .008, trim, A * .52 + F_ * .48, M=look(F_ - A), seg=12, kind=METAL); limb(g, an, (.038, .036, .030), sec, .003, kind=CLOTH)
        if sl == 'fit': limb(g, an, (.050, .040, .034), base, .003, kind=CLOTH); g.skin = 'fore' + s; g.lathe([(.040, .0), (.048, .05), (.046, .07)], sec, 12, c=Hn + V3(-sg * .004, .0, 0), kind=CLOTH); g.torus(.049, .006, trim, Hn + V3(-sg * .008, .06, 0), seg=12, kind=METAL)
        if sl == 'roll': g.skin = ['arm' + s, 'fore' + s]; g.tube([A + V3(0, .01, 0), A * .4 + F_ * .6, F_ * .9 + Hn * .1], [.052, .046, .044], base, 11, kind=CLOTH); g.torus(.044, .011, sec, F_ * .92 + Hn * .08, M=look(Hn - F_), seg=12, kind=CLOTH); g.skin = 'fore' + s; g.tube([F_ * .35 + Hn * .65, Hn - V3(0, .01, 0)], [.036, .033], sec, 10, kind=CLOTH)
        if sl == 'wide': g.skin = list(an); g.tube([A, F_, Hn + V3(sg * .01, .02, -.01)], [.052, .058, .098], (base, base, dark(base, .92)), 14, n=10, kind=CLOTH, caps=(1, 0)); g.torus(.097, .008, trim, Hn + V3(sg * .009, .022, -.01), M=look(Hn - F_), seg=16, kind=CLOTH); limb(g, an, (.034, .034, .030), sec, .002, kind=CLOTH)
        if sl in ('bare', 'off'): g.skin = 'fore' + s; g.tube([F_ * .8 + Hn * .2, Hn], [.042, .034], sec, 11, kind=CLOTH); g.torus(.041, .008, trim, F_ * .8 + Hn * .2, M=look(Hn - F_), seg=12, kind=METAL); g.skin = 'arm' + s; g.torus(.038, .007, trim, A * .55 + F_ * .45, M=look(F_ - A), seg=12, kind=METAL)
        if sl == 'off': g.skin = 'chest'; g.leaf(A + V3(-sg * .03, -.005, .03), (sg * .8, -.8, .1), (0, 0, 1), .13, .06, base, lite(base, .3), kind=CLOTH, wind=0); g.leaf(A + V3(-sg * .03, -.005, -.03), (sg * .8, -.8, -.1), (0, 0, -1), .13, .06, base, lite(base, .3), kind=CLOTH, wind=0)
        if sl == 'plate': limb(g, an, (.046, .038, .034), sec, .003, kind=CLOTH); g.skin = 'arm' + s; [g.ball(A + V3(sg * (.018 + .014 * k), .012 - .035 * k, 0), (.074 - .006 * k, .040, .070 - .006 * k), (dark(me), me, lite(me, .3)), 13, 7, kind=METAL) for k in (2, 1, 0)]; g.skin = 'fore' + s; g.tube([F_ * .75 + Hn * .25, Hn], [.050, .040], (t.steel, me), 8, flat=True, kind=METAL)
        if (cut == 1 and s == 'L') or (sl == 'plate'): g.skin = 'arm' + s; g.ball(A + V3(sg * .020, .010, 0), (.066, .042, .066), (dark(me), me), 13, 7, kind=METAL); adorn(g, t, A + V3(sg * .045, .035, 0), (sg, .9, 0), .13)
        lg = ('leg' + s, 'shin' + s, 'foot' + s); L_, K, Ft = (H[x] for x in lg)   # legs
        if bo in ('pants', 'coat', 'wrap'): limb(g, lg, (.082, .062 if bo != 'wrap' else .080, .050 if bo != 'wrap' else .072), sec if bo != 'pants' else d, .002, kind=CLOTH)
        if bo == 'shorts': g.skin = 'leg' + s; g.tube([L_ + V3(0, .01, 0), L_ * .45 + K * .55], [.086, .080], sec, 13, kind=CLOTH); g.torus(.080, .007, trim, L_ * .46 + K * .54, M=look(K - L_), seg=14, kind=CLOTH)
        if bo in ('petal', 'tier', 'slit', 'fin'): g.skin = 'leg' + s; (limb(g, lg, (.070, .050, .040), sec if t.key != 'bluete' else '#fff7f0', .003, kind=CLOTH) if bo in ('tier', 'petal') else g.torus(.062, .007, trim, L_ * .45 + K * .55, M=look(K - L_), seg=14, kind=METAL))
        hi = bo in ('coat', 'slit', 'tier', 'pants'); bt = K * .92 + Ft * .08 if hi else K * .35 + Ft * .65; g.skin = ['shin' + s, 'foot' + s]; bc = d if sec is not d else dark(m, .7) if cut else m; g.tube([bt, K * .35 + Ft * .65, Ft + V3(0, .0, 0)], [.060 if hi else .050, .050, .045], (bc, bc, dark(bc, .85)), 12, n=9, kind=CLOTH); g.torus(.060 if hi else .050, .010, trim if t.key != 'frost' else '#ffffff', bt, seg=14, kind=METAL if t.key != 'frost' else CLOTH)
        g.skin = 'foot' + s; g.tube([Ft + V3(0, -.035, -.045), Ft + V3(0, -.040, .03), Ft + V3(sg * .006, -.055, .115), Ft + V3(sg * .006, -.066, .150)], [.040, .046, .040, .012], bc, 11, n=9, squash=1., kind=CLOTH); g.box((.070, .022, .205), dark(bc, .5), Ft + V3(sg * .003, -.080, .045), .010); g.box((.055, .03, .05), dark(bc, .5), Ft + V3(0, -.075, -.035), .008)
        if t.key in ('duene', 'sturm', 'bluete'): g.skin = 'foot' + s; [g.leaf(Ft + V3(sg * .045, .01 + .03 * k, -.02), (sg * .5, .6, -1), (sg, 0, 0), .11 - .02 * k, .022, a, t.light, kind=CLOTH, wind=0) for k in range(2)]
    SK = ['hips', 'skF', 'skB', 'legL', 'legR']; g.skin = SK        # skirts & coat tails
    ruf = lambda n, k: (lambda f, x: 1 + k * f * S(x * n))
    if bo == 'petal': [g.leaf((.085 * S(x), .925, .070 * C_(x)), (S(x) * .62, -1, C_(x) * .62), (S(x), .3, C_(x)), .30 - .05 * r_, .078, [m, a][r_], lite([a, w][r_], .3), bend=-.22, kind=CLOTH, wind=0, n=6, bone=SK) for r_ in (0, 1) for x in np.linspace(0, TAU, 9)[:-1] + .39 * r_]; g.lathe([(.10, .92), (.175, .72)], w, 22, mod=ruf(11, .06), caps=(0, 0), kind=CLOTH)
    if bo == 'tier': [g.lathe([(.10 + .03 * k, .925 - .075 * k), (.150 + .036 * k, .83 - .078 * k), (.166 + .036 * k, .795 - .078 * k)], (c, c, trim), 30, mod=ruf(12, .07), caps=(0, 0), kind=CLOTH) for k, c in enumerate((base, sec, base))]
    if bo in ('long', 'slit', 'fin'):
        N = 34; ln = {'long': .17, 'slit': .20, 'fin': .30}[bo]
        def ed(x): f = (S(x) + 1) / 2; return {'long': ln, 'slit': ln + .36 * max(0, S(x - .9)) ** .7, 'fin': ln + .30 * f ** 2}[bo]   # x: 90 deg = front
        P = [[V3(C_(x) * r_, .925 - (.925 - ed(x)) * v, S(x) * r_ * .84) for x in np.linspace(0, TAU, N, False) for r_ in [(.105 + (.115 if bo == 'long' else .09) * v ** .8) * (1 + .07 * v * S(x * 9))]] for v in np.linspace(0, 1, 10)]; g.surf(P, lambda u, v, p: trim if v > .94 else mix(base, sec if bo == 'fin' else dark(base, .85), v * (.9 if bo == 'fin' else .5)), caps=(0, 0), kind=CLOTH); g.surf([[V3(q[0] * .985, q[1] + .002, q[2] * .985) for q in r] for r in P], dark(sec, .8), caps=(0, 0), kind=CLOTH)
        g.skin = ['hips', 'skF']; g.surf([[(x * (.034 + .012 * v), .925 - .42 * v, .092 + .10 * v ** .8) for x in (-1, 0, 1)] for v in np.linspace(0, 1, 6)][::-1], (a, a, trim), closed=False, kind=CLOTH)
    if bo in ('coat', 'wrap'):
        e = .42 if bo == 'coat' else .55
        for x0, x1 in ((.62, 2.9), (3.38, 5.66)) if bo == 'coat' else ((.35, 5.93),): P = [[V3(S(x) * r_, .925 - (.925 - e) * v, C_(x) * r_ * .84) for x in np.linspace(x0, x1, 12) for r_ in [.108 + .11 * v ** .85 + .008 * v * S(x * 8)]] for v in np.linspace(0, 1, 9)]; g.surf([r[::-1] for r in P], lambda u, v, p: trim if v > .94 or u < .03 or u > .88 else mix(base, dark(base, .8), v), closed=False, kind=CLOTH); g.surf([[q * V3(.98, 1, .98) for q in r] for r in P], lite(a, .1), closed=False, kind=CLOTH)
    if bo == 'pants': g.skin = ['hips', 'legL']; [g.leaf((sg * .075, .92, .06), (sg * .25, -1, .15), (0, 0, 1), .30, .05, a, trim, kind=CLOTH, wind=0, bend=0, bone=['hips', 'legL' if sg > 0 else 'legR']) for sg in (-1, 1)]
    cc = {'glut': a, 'nebel': d, 'stern': d, 'frost': m, 'sturm': d}.get(t.key, m)  # back piece
    if bk == 'cape': cloth_sheet(g, .125, .24, .34, cc, trim, .05 if t.key in ('nebel', 'glut') else 0); g.skin = 'chest'; [g.ball((sg * .115, 1.27, .03), .020, t.glow, 9, 7, kind=GLOW, par=.8) for sg in (-1, 1)]; g.torus(.12, .012, trim, (0, 1.275, -.005), M=rot(.12) @ np.diag([1.08, 1, .75]), seg=22, kind=METAL)
    if bk == 'furcape': cloth_sheet(g, .15, .26, .38, cc, '#ffffff'); g.skin = 'chest'; [g.ball((.135 * S(x), 1.275 + .012 * C_(x * 3), -.012 + .098 * C_(x)), .045, ('#c4d6f2', '#ffffff'), 8, 6, kind=CLOTH) for x in np.linspace(.6, TAU - .6, 14)]
    if bk == 'ribbon': g.skin = ['cape1', 'cape2', 'cape3']; [g.leaf((sg * .02, 1.06, -.092), (sg * 1., .45, -.35), (0, 0, -1), .17, .055, a, lite(a, .4), kind=CLOTH, wind=0, bend=.3, bone='chest') for sg in (-1, 1)]; [g.surf([[(sg * (.02 + .10 * v) + x * .034 * (1 + v), 1.06 - .62 * v - .03 * abs(x) * v, -.095 - .12 * v ** .7 - .02 * S(v * 6)) for x in ((1, -1) if o else (-1, 1))] for v in np.linspace(0, 1, 9)], (a, lite(a, .35)), closed=False, kind=CLOTH) for sg in (-1, 1) for o in (0, 1)]; g.ball((0, 1.06, -.10), .024, trim, 9, 7, kind=METAL, bone='chest')
    if bk == 'scarf': g.skin = 'chest'; g.torus(.088, .034, a, (0, 1.295, .0), M=rot(.15) @ np.diag([1.1, .9, 1]), seg=20, kind=CLOTH); g.skin = ['cape1', 'cape2', 'cape3']; [g.surf([[(sg * (.03 + .09 * v) + x * (.040 + .02 * v), 1.28 - .70 * v, -.085 - .16 * v ** .6 - .025 * S(v * 7 + sg)) for x in ((1, -1) if o else (-1, 1))] for v in np.linspace(0, 1, 10)], (a, a, t.light), closed=False, kind=CLOTH) for sg in (-1, 1) for o in (0, 1)]
    if bk == 'hood': cloth_sheet(g, .13, .20, .62, cc, trim, .03); g.skin = 'chest'; g.torus(.100, .044, cc, (0, 1.29, -.025), M=rot(-.25) @ np.diag([1.05, .9, 1]), seg=20, kind=CLOTH); g.ball((0, 1.24, -.13), (.085, .075, .045), dark(cc, .9), 11, 8, kind=CLOTH); adorn(g, t, (.09, 1.30, .05), (.8, .6, .4), .09)
    if bk == 'pack': g.skin = 'chest'; g.box((.17, .20, .09), (dark(t.wood, .8), t.wood), (0, 1.13, -.135), .02); g.gear((0, 1.15, -.185), .062, .010, me, 9, M=look((0, 0, 1))); [g.lathe([(.022, .98), (.026, 1.02), (.026, 1.22), (.014, 1.28)], (me, lite(me, .2)), 10, c=(sg * .115, .0, -.13), kind=METAL) for sg in (-1, 1)]; [g.torus(.062, .011, t.dark, (sg * .075, 1.17, .0), M=look((1, 0, 0)) @ np.diag([1.45, 1, 1.5]), seg=16) for sg in (-1, 1)]; g.ball((0, 1.265, -.13), .022, t.glow, 8, 6, kind=GLOW, par=1.)
    g.skin = 'head'; adorn(g, t, hd(1.05, .135, .035), (.8, .7, .25), .085 if cut else .11)     # hair ornament
    if t.key == 'nebel' and cut == 0 or t.key == 'stern' and cut == 0: g.torus(.135, .007, t.glow, (0, Y0 + .30, -.02), M=rot(-.2), seg=30, kind=GLOW, par=.9)
    if t.key == 'uhrwerk': g.torus(.145, .010, t.wood, (0, Y0 + .075, -.005), M=rot(-.1), seg=26); [(g.torus(.030, .009, me, hd(sg * .40, .090, .034), M=look(norm(V3(sg * .4, .3, 1))), seg=14, kind=METAL), g.ball(hd(sg * .40, .090, .030), (.026, .026, .010), a, 9, 6, kind=CRYSTAL)) for sg in (-1, 1)]

# ---------------------------------------------------------------- clips
def P(hip=None, sp=None, ch=None, hd=None, ra=None, la=None, rl=None, ll=None, root=None):
    """arms (up, out, elbow, wrist[, turn])  legs (swing, out, knee, foot)"""
    o = {}
    for k, v in (('hips', hip), ('spine', sp), ('chest', ch), ('head', hd), ('root', root)):
        if v is not None: o[k] = v
    for s, sg, a, l in (('R', -1, ra, rl), ('L', 1, la, ll)):
        if a: o['arm' + s] = (a[0], a[4] if len(a) > 4 else 0, sg * a[1]); o['fore' + s] = (a[2], 0, 0); o['hand' + s] = (a[3], 0, 0)
        if l: o['leg' + s] = (l[0], 0, sg * l[1]); o['shin' + s] = (l[2], 0, 0); o['foot' + s] = (l[3], 0, 0)
    return o
Z0 = (0,) * 6
REST = P((0, 0, 0, 0, 0, 0), Z0, Z0, Z0, (0, 9, -12, 0), (0, 9, -12, 0), (0, 3, 0, 0), (0, 3, 0, 0), Z0)
G1 = P((2, -24, 0, 0, -.045, 0), (4, 4, 0), (4, 10, 0), (-4, 14, 0), (-24, 14, -46, 38), (-34, 18, -62, 0), (16, 8, 22, -34), (-26, 8, 30, -6))      # guard
G2 = P((4, -34, 0, 0, -.06, 0), (6, -4, 0), (4, -6, 0), (-4, 34, 0), (-18, 24, -58, 30), (-52, -6, -66, 0, -26), (20, 9, 24, -40), (-30, 9, 34, -6))
def runf(f, lean=12, a=46, arm=44, up=.05, tw=9, elb=-78):
    q = f * TAU; o = {}
    for s, ph in (('L', 0), ('R', math.pi)): x = q + ph; o['leg' + s] = (-a * S(x) - 8, 0, 0); o['shin' + s] = (18 + 62 * max(0, C_(x)) ** 1.2 + 6 * S(x), 0, 0); o['foot' + s] = (12 * S(x) + 8, 0, 0); o['arm' + s] = (arm * S(x) + 6, 0, (1 if s == 'L' else -1) * 14); o['fore' + s] = (elb + 14 * S(x), 0, 0)
    o['hips'] = (lean * .6, tw * S(q), 3 * C_(q), 0, up * abs(S(q + .5)) - .03, 0); o['chest'] = (lean * .5, -tw * 1.7 * S(q), 0); o['head'] = (-lean * .7, tw * .8 * S(q), 0); return o
def atk(name, wind, hit, t0=.12, t1=.20, hold=.08, L=.46, ez='x', st=G1):
    return Clip(name, [(0, st), (t0, wind, 'o'), (t1, hit, ez), (t1 + hold, {}), (L, st, 's')])
def brth(k=1.): return lambda f: {'chest': (1.6 * k * S(f * TAU), 0, 0), 'armL': (0, 0, 1.5 * k * S(f * TAU)), 'armR': (0, 0, -1.5 * k * S(f * TAU)), 'head': (-1.2 * k * S(f * TAU), 3 * k * S(f * TAU), 0), 'hips': (0, 0, 0, 0, .004 * k * S(f * TAU), 0)}
def spin(cl, deg, a=.2, b=.8):                                 # add a full body turn to an attack
    n = len(cl.times); f = np.clip((cl.times / cl.length - a) / (b - a), 0, 1); f = f * f * (3 - 2 * f); r = cl.tracks.setdefault('root', np.zeros((n, 6))); r[:, 1] += deg * f; return cl
def clips():
    ST = lambda f, b, r=0: P(ll=(-f, 6, f * .9, 0), rl=(b, 8, 14, -b * .8)) if not r else P(rl=(-f, 6, f * .9, 0), ll=(b, 8, 14, -b * .8))
    J = lambda *d: {k: v for x in d for k, v in x.items()}
    C = [Clip('idle', [(0, J(REST, P((0, 6, 1), hd=(0, -4, 0), ra=(6, 10, -14, 0), la=(-6, 10, -18, 0), ll=(-3, 4, 5, 0), rl=(3, 4, 4, 0)))), (2.4, {})], fn=brth(), loop=True), Clip('guard', [(0, G1), (1.6, {})], fn=brth(1.4), loop=True),
         Clip('walk', length=.95, loop=True, fn=lambda f: runf(f, 4, 26, 24, .02, 5, -24)), Clip('run', length=.62, loop=True, fn=runf), Clip('sprint', length=.5, loop=True, fn=lambda f: runf(f, 26, 56, 18, .07, 8, -40)),
         Clip('jump', [(0, P((8, 0, 0, 0, -.06, 0), ra=(20, 14, -30, 0), la=(20, 14, -30, 0), ll=(-34, 5, 60, 0), rl=(-34, 5, 60, 0))), (.12, P((-6, 0, 0, 0, 0, 0), ra=(-130, 24, -20, 0), la=(-130, 24, -20, 0), ll=(-60, 5, 80, 20), rl=(16, 5, 20, 30)), 'o'), (.4, {})]), Clip('fall', [(0, P((6, 0, 0), ra=(-60, 62, -24, 0), la=(-60, 62, -24, 0), ll=(-40, 6, 56, 14), rl=(10, 6, 34, 26))), (.7, {})], fn=lambda f: {'armL': (0, 0, 9 * S(f * TAU)), 'armR': (0, 0, -9 * S(f * TAU))}, loop=True),
         Clip('glide', [(0, P((40, 0, 0), (-8, 0, 0), (-10, 0, 0), (-26, 0, 0), (-30, 84, -8, 0), (-30, 84, -8, 0), (18, 6, 14, 30), (26, 6, 20, 30))), (1.6, {})], fn=lambda f: {'root': (0, 0, 4 * S(f * TAU)), 'legL': (6 * S(f * TAU), 0, 0), 'legR': (-6 * S(f * TAU), 0, 0)}, loop=True), Clip('land', [(0, P((14, 0, 0, 0, -.20, 0), (10, 0, 0), ra=(30, 34, -30, 0), la=(30, 34, -30, 0), ll=(-56, 10, 88, -20), rl=(-40, 10, 84, -30))), (.28, REST, 's')]),
         Clip('dash', [(0, P((30, 0, 0, 0, -.10, 0), (8, 0, 0), hd=(-24, 0, 0), ra=(62, 18, -16, 0), la=(62, 18, -16, 0), ll=(-66, 4, 70, 0), rl=(38, 4, 26, 30))), (.26, {}), (.4, G1, 's')]), Clip('roll', [(0, P((30, 0, 0, 0, -.32, 0), (30, 0, 0), (20, 0, 0), (30, 0, 0), (-70, 10, -90, 0), (-70, 10, -90, 0), (-100, 6, 130, 0), (-100, 6, 130, 0))), (.4, {}), (.5, G1)]),
         Clip('hurt', [(0, G1), (.07, P((-16, 14, 0, 0, -.04, -.06), (-14, 0, 0), (-10, 0, 0), (18, 0, 0), (-40, 50, -40, 0), (-20, 56, -40, 0)), 'o'), (.4, G1)]), Clip('down', [(0, P((8, 0, 0, 0, -.40, 0), (26, 0, 0), (18, 0, 0), (24, 0, 0), (-34, 8, -30, 0), (-30, 14, -26, 0), (-78, 8, 128, 30), (-10, 10, 100, 40))), (2., {})], fn=brth(3), loop=True), Clip('revive', [(0, P((10, 0, 0, 0, -.38, 0), (18, 0, 0), (12, 0, 0), (10, 0, 0), (-66, 4, -30, 0), (-66, 4, -30, 0), (-84, 6, 100, -10), (-4, 8, 96, 40))), (1.2, {})], fn=brth(2), loop=True),
         Clip('cheer', [(0, REST), (.3, P((6, 0, 0, 0, -.10, 0), ra=(-20, 20, -90, 0), la=(-20, 20, -90, 0), ll=(-30, 6, 50, -10), rl=(-30, 6, 50, -10)), 'o'), (.5, P((-6, 0, 0, 0, .22, 0), hd=(-16, 0, 0), ra=(-166, 18, -14, 0), la=(-166, 18, -14, 0), ll=(-10, 8, 60, 20), rl=(14, 8, 30, 20)), 'o'), (.75, P((0, 0, 0, 0, -.05, 0), ll=(-14, 6, 24, 0), rl=(-14, 6, 24, 0)), 'i'), (1.2, {}), (1.6, REST)]), Clip('wave', [(0, J(REST, P(hd=(0, 0, 8), ra=(-150, 34, -20, 0)))), (.8, {})], fn=lambda f: {'foreR': (0, 0, -26 * S(f * TAU))}, loop=True),
         Clip('sit', [(0, P((-6, 0, 0, 0, -.62, 0), (6, 0, 0), hd=(-6, 0, 0), ra=(22, 24, -4, -40), la=(22, 24, -4, -40), ll=(-82, 6, 8, 0), rl=(-100, 8, 62, 0))), (3., {})], fn=brth(1.5), loop=True), Clip('dance', length=1.6, loop=True, fn=lambda f: P((4 * S(f * 4 * TAU), 22 * S(f * TAU * 2), 5 * S(f * TAU * 2), .04 * S(f * TAU * 2), -.05 + .04 * abs(S(f * TAU * 2)), 0), ch=(0, -24 * S(f * TAU * 2), 0), hd=(0, 0, 10 * S(f * TAU * 2)), ra=(-90 - 60 * S(f * TAU), 40, -50, 0), la=(-90 + 60 * S(f * TAU), 40, -50, 0), ll=(-14 - 14 * S(f * TAU * 2), 6, 34, 0), rl=(-14 + 14 * S(f * TAU * 2), 6, 34, 0))),
         Clip('hug', [(0, J(REST, P((4, 0, 0), ch=(4, 0, 0), hd=(6, 14, 8), ra=(-74, 6, -40, 0, 26), la=(-60, 6, -50, 0, -26)))), (2., {})], fn=brth(1.5), loop=True),
         Clip('chop', [(0, G1), (.28, P((-6, -30, 0, 0, 0, 0), (-8, 0, 0), (-8, -26, 0), ra=(-164, 10, -46, -20), la=(-150, -8, -50, 0)), 'o'), (.42, P((16, 24, 0, 0, -.08, .02), (14, 0, 0), (10, 22, 0), ra=(-44, 2, -8, 24), la=(-40, -8, -14, 0)), 'x'), (.56, {}), (.8, G1)], loop=True), Clip('pick', [(0, REST), (.25, P((30, 0, 0, 0, -.30, -.05), (18, 0, 0), ra=(-60, 6, -10, 0), la=(-20, 14, -20, 0), ll=(-80, 8, 100, -16), rl=(-40, 8, 96, 0)), 'o'), (.4, {}), (.65, REST)]), Clip('cast', [(0, G1), (.22, P((-8, 10, 0), (-6, 0, 0), ra=(-60, 60, -60, 0), la=(-120, 20, -40, 0)), 'o'), (.34, P((12, -10, 0), (6, 0, 0), ra=(40, 40, -20, 0), la=(-92, 0, 0, -40)), 'x'), (.5, {}), (.7, G1)])]
    # sword
    C += [atk('schwert1', J(ST(20, 20), P((0, -40, 0, 0, -.05, -.02), (0, -14, 0), (-4, -34, 0), (0, 50, 0), (-118, 46, -70, 10, -20), (-30, 20, -60, 0))), J(ST(46, 34), P((10, 34, 0, 0, -.12, .10), (6, 16, 0), (6, 34, 0), (0, -46, 0), (-62, -18, -6, 20, 50), (30, 34, -40, 0)))),
          atk('schwert2', J(ST(30, 26), P((4, 40, 0, 0, -.08, .02), (0, 14, 0), (0, 36, 0), (0, -50, 0), (-70, -34, -50, 0, 56), (10, 30, -60, 0))), J(ST(46, 34, 1), P((6, -36, 0, 0, -.10, .12), (0, -16, 0), (-6, -40, 0), (0, 50, 0), (-104, 60, -4, 20, -30), (24, 40, -40, 0)))),
          atk('schwert3', J(ST(10, 10), P((-8, -20, 0, 0, .10, 0), (-10, 0, 0), (-12, -20, 0), ra=(-172, 6, -60, -20), la=(-130, 10, -40, 0))), J(ST(60, 40), P((26, 14, 0, 0, -.20, .16), (14, 0, 0), (12, 14, 0), (-20, 0, 0), (-34, 2, -4, 30), (40, 40, -30, 0))), .20, .28, .14, .66),
    # heavy
          atk('schwer1', J(ST(20, 24), P((-4, -56, 0, 0, -.06, -.04), (0, -20, 0), (-6, -40, 0), (0, 70, 0), (-84, 70, -30, 20, -50), (-90, -30, -60, 0, -60))), J(ST(56, 40), P((14, 50, 0, 0, -.18, .14), (8, 24, 0), (8, 44, 0), (0, -70, 0), (-76, -26, -4, 40, 60), (-60, 30, -40, 0, 40))), .30, .42, .14, .86, st=G2),
          atk('schwer2', J(ST(20, 20), P((-14, -10, 0, 0, .06, -.04), (-14, 0, 0), (-16, 0, 0), (10, 0, 0), (-176, 0, -50, -30), (-172, -6, -54, 0))), J(ST(66, 40), P((34, 6, 0, 0, -.26, .18), (18, 0, 0), (14, 0, 0), (-28, 0, 0), (-40, -4, -4, 40), (-40, -10, -10, 0))), .32, .44, .20, .95, st=G2),
          spin(atk('schwer3', J(ST(24, 24), P((0, -40, 0, 0, -.10, 0), ch=(0, -30, 0), ra=(-86, 70, -6, 40), la=(-80, 40, -40, 0))), J(ST(40, 40), P((8, 10, 0, 0, -.14, .05), ch=(0, 10, 0), ra=(-88, 60, 0, 60), la=(-70, 50, -20, 0))), .24, .40, .34, 1.0, st=G2), 720, .22, .74),
    # dual / fists
          atk('duo1', J(ST(20, 20), P((0, -30, 0, 0, -.06, 0), ch=(0, -30, 0), ra=(-50, 40, -110, 0), la=(-80, 10, -40, 20))), J(ST(44, 30), P((10, 28, 0, 0, -.10, .10), ch=(4, 34, 0), hd=(0, -40, 0), ra=(-94, -8, -4, 30, 14), la=(-20, 30, -110, 20))), .08, .14, .05, .32), atk('duo2', J(ST(30, 20), P((4, 30, 0, 0, -.08, 0), ch=(0, 32, 0), ra=(-20, 30, -110, 20), la=(-50, 40, -110, 0))), J(ST(44, 30, 1), P((10, -28, 0, 0, -.10, .10), ch=(4, -34, 0), hd=(0, 40, 0), ra=(-20, 30, -110, 20), la=(-94, -8, -4, 30, -14))), .08, .14, .05, .32), spin(atk('duo3', J(ST(20, 20), P((0, 0, 0, 0, .04, 0), ra=(-90, 70, -70, 0), la=(-90, 70, -70, 0))), J(ST(50, 36), P((14, 0, 0, 0, -.14, .10), ch=(8, 0, 0), ra=(-84, 78, 0, 60), la=(-84, 78, 0, 60))), .12, .24, .18, .6), 360, .15, .6),
    # spear
          atk('speer1', J(ST(16, 26), P((-4, -50, 0, 0, -.08, -.08), ch=(0, -24, 0), hd=(0, 70, 0), ra=(24, 30, -96, 62), la=(-70, -10, -50, 0, -20))), J(ST(62, 44), P((14, -14, 0, 0, -.18, .20), ch=(6, 6, 0), hd=(-6, 10, 0), ra=(-86, 2, -6, 92), la=(-60, 10, -40, 0))), .12, .20, .08, .48), spin(atk('speer2', J(ST(24, 24), P((0, -30, 0, 0, -.08, 0), ra=(-88, 60, -20, 60), la=(-60, 40, -40, 0))), J(ST(44, 36), P((8, 30, 0, 0, -.12, .08), ra=(-86, 30, 0, 90), la=(-40, 60, -20, 0))), .14, .28, .12, .62), 360, .16, .62), atk('speer3', J(ST(-20, 40), P((-10, -30, 0, 0, .30, 0), ch=(-10, -20, 0), ra=(-160, 20, -70, 40), la=(-120, 20, -20, 0))), J(ST(66, 44), P((30, 10, 0, 0, -.22, .18), ch=(12, 0, 0), hd=(-24, 0, 0), ra=(-64, 0, -4, 100), la=(30, 50, -20, 0))), .24, .34, .14, .74),
    # bow (left hand holds)
          Clip('bogen1', [(0, G1), (.16, J(ST(20, 22), P((0, -62, 0, 0, -.05, 0), ch=(0, -16, 0), hd=(0, 76, 0), la=(-88, 12, 0, 0, 74), ra=(-86, 64, -118, 0, -8))), 'o'), (.26, {}), (.30, P(ra=(-80, 84, -70, 0, -20)), 'o'), (.38, {}), (.52, G1)]), Clip('bogen2', [(0, G1), (.4, J(ST(30, 26), P((-6, -62, 0, 0, -.12, 0), ch=(-10, -16, 0), hd=(-6, 76, 0), la=(-96, 12, 0, 0, 74), ra=(-90, 64, -126, 0, -8))), 's'), (.62, {}), (.67, P((0, -56, 0, 0, -.10, -.06), ra=(-76, 90, -40, 0, -26)), 'o'), (.8, {}), (1.0, G1)]),
    # staff / chakram
          atk('stab1', J(ST(16, 16), P((-4, -26, 0), ch=(-6, -20, 0), ra=(-130, 40, -50, 0), la=(-40, 20, -70, 0))), J(ST(36, 26), P((10, 14, 0, 0, -.06, .05), ch=(6, 14, 0), ra=(-80, 6, -4, 10), la=(20, 30, -40, 0))), .14, .22, .10, .5), atk('stab2', J(ST(16, 16), P((0, 26, 0), ch=(0, 26, 0), ra=(-70, -30, -60, 0, 30), la=(-60, 30, -60, 0))), J(ST(36, 26, 1), P((4, -24, 0, 0, -.05, .05), ch=(0, -24, 0), hd=(0, 34, 0), ra=(-92, 46, -4, 10), la=(-90, 6, -10, -40))), .14, .22, .10, .5), atk('stab3', J(ST(6, 6), P((-10, 0, 0, 0, .12, 0), (-8, 0, 0), ra=(-176, 6, -10, -80), la=(-150, 24, -20, 0))), J(ST(30, 30), P((18, 0, 0, 0, -.14, .04), (12, 0, 0), ra=(-60, 4, -20, -20), la=(-60, 30, -10, -30))), .26, .36, .14, .74),
          spin(atk('wurf1', J(ST(20, 26), P((0, -60, 0, 0, -.08, -.02), ch=(0, -30, 0), hd=(0, 80, 0), ra=(-70, 80, -40, 0, -40), la=(-60, 10, -60, 0))), J(ST(44, 34), P((8, 30, 0, 0, -.10, .10), ch=(0, 34, 0), hd=(0, -50, 0), ra=(-88, -6, 0, 0, 30), la=(20, 50, -30, 0))), .16, .24, .08, .52), 0),
    # skills
          atk('hieb', J(ST(-30, 40), P((-16, -30, 0, 0, .45, 0), (-16, 0, 0), (-14, -20, 0), ra=(-178, 10, -50, -30), la=(-150, 20, -40, 0))), J(ST(76, 40), P((36, 10, 0, 0, -.32, .15), (20, 0, 0), (14, 10, 0), (-30, 0, 0), (-30, 4, -4, 40), (50, 40, -20, 0))), .30, .40, .24, .95), spin(atk('wirbel', J(ST(20, 20), P((0, 0, 0, 0, .05, 0), ra=(-88, 76, 0, 60), la=(-88, 76, 0, 60))), J(ST(30, 30), P((6, 0, 0, 0, .10, 0), ra=(-90, 80, 0, 60), la=(-90, 80, 0, 60))), .14, .30, .40, .95), 1080, .1, .82),
          Clip('ulti', [(0, G1), (.35, P((10, 0, 0, 0, -.16, 0), (14, 0, 0), (12, 0, 0), (20, 0, 0), (-40, 10, -110, 0, 30), (-40, 10, -110, 0, -30), (-50, 8, 80, -20), (-30, 8, 70, -20)), 's'), (.75, P((-12, 0, 0, 0, .75, 0), (-14, 0, 0), (-14, 0, 0), (-24, 0, 0), (-120, 62, -10, -30), (-120, 62, -10, -30), (-14, 6, 44, 34), (12, 6, 22, 34)), 'o'), (1.5, P((-14, 0, 0, 0, .82, 0))), (1.65, P((30, 0, 0, 0, -.24, .08), (18, 0, 0), (10, 0, 0), (-24, 0, 0), (-50, 20, -6, 30), (-50, 20, -6, 0), (-74, 8, 100, -20), (-10, 10, 70, 20)), 'x'), (1.95, {}), (2.3, G1)]),
          Clip('band', [(0, G1), (.18, P((0, -30, 0), ch=(0, -20, 0), la=(-90, 60, -40, 0, 20), ra=(-60, 40, -60, 0)), 'o'), (.30, J(ST(40, 30), P((8, 30, 0, 0, -.10, .04), ch=(4, 20, 0), la=(-90, -10, 0, 0, -30), ra=(20, 50, -30, 0))), 'x'), (.45, {}), (.6, G1)])]
    return C
TYPES = ['hero', 'hair'] + [t.key for t in THEMES]
if __name__ == '__main__':
    o = sys.argv[1]
    for n in sys.argv[2:]:
        if n == 'hero':
            M = []
            for nm, f in (('skin', skin), ('eyes', lambda g: eyes_(g, 0)), ('iris', lambda g: eyes_(g, 1)), ('brows', brows), ('mouth0', lambda g: mouth(g, 0)), ('mouth1', lambda g: mouth(g, 1)), ('mouth2', lambda g: mouth(g, 2))): g = Geo(nm, 1); f(g); M.append(g.bake(ao=.35 if nm == 'skin' else 0, bones=BONES))
            write_glb(f'{o}/hero.glb', M, BONES, clips())
        elif n == 'hair': write_glb(f'{o}/hair.glb', [(lambda g: (hair(g, i), g.bake(ao=.55, bones=BONES))[1])(Geo(f'hair_{i}', i)) for i in range(12)], BONES)
        else: t = BY[n]; write_glb(f'{o}/o_{n}.glb', [(lambda g: (outfit(g, t, c), g.bake(ao=.5, bones=BONES))[1])(Geo(f'outfit_{n}_{"ab"[c]}', c)) for c in (0, 1)], BONES)
