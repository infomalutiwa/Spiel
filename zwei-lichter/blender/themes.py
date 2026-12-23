"""The ten style worlds. Every weapon, enemy, outfit, boat and prop is built once per theme with its own shapes."""
from kit import *


class T: pass
def _t(i, key, name, **k):
    t = T(); t.i, t.key, t.name = i, key, name
    for a, b in k.items(): setattr(t, a, b)
    return t


THEMES = [
    _t(0, 'bluete', 'Blütenhain', main='#7fc46a', dark='#2f7a55', light='#ffd3de', accent='#f59ab5', glow='#ffe08a', metal='#e8c46a', steel='#e9f2e4', wood='#8a5f45', bone='#fff3e0', cloth='#f7f1e6'),
    _t(1, 'frost', 'Frostgipfel', main='#6fa9e6', dark='#2c4a86', light='#eaf6ff', accent='#a9dcff', glow='#8fe9ff', metal='#cfdcf0', steel='#d9ecfb', wood='#6d6a86', bone='#f3f8ff', cloth='#f0f4fc'),
    _t(2, 'glut', 'Glutschlund', main='#c23a2e', dark='#3a2430', light='#ffb45a', accent='#ff7a33', glow='#ff9a3c', metal='#d99a4a', steel='#5a4654', wood='#4c3236', bone='#e9d2bd', cloth='#5b2a30'),
    _t(3, 'pilz', 'Pilzmoor', main='#8d6bb8', dark='#33455c', light='#f1dcc4', accent='#e8657a', glow='#7ef2c0', metal='#b9a26a', steel='#c9d6c4', wood='#6a5848', bone='#efe2c9', cloth='#5b7a70'),
    _t(4, 'koralle', 'Korallenriff', main='#2fb0b5', dark='#1e4f80', light='#ffe6d0', accent='#ff8a76', glow='#7ff5ea', metal='#f0c987', steel='#c4ecec', wood='#a87a62', bone='#fff0e2', cloth='#e9f7f5'),
    _t(5, 'duene', 'Dünenruinen', main='#d9a75a', dark='#7a4a3a', light='#f7e6bd', accent='#2f9aa8', glow='#ffd45e', metal='#f0bf4c', steel='#f3dfae', wood='#94663f', bone='#f4e6c8', cloth='#f3e4c4'),
    _t(6, 'sturm', 'Sturmklippen', main='#5a6f9c', dark='#262f52', light='#dfe7f5', accent='#ffd84a', glow='#fff07a', metal='#b8c4d9', steel='#c6d2ea', wood='#5c5664', bone='#eef0f7', cloth='#3f4f80'),
    _t(7, 'uhrwerk', 'Uhrwerkstadt', main='#b9803f', dark='#4a3530', light='#f0dcb4', accent='#3f8f86', glow='#ffb84a', metal='#dba04a', steel='#a7a9ad', wood='#6d4634', bone='#e7d8bd', cloth='#7a4a3a'),
    _t(8, 'stern', 'Sternenfeld', main='#6a55c8', dark='#231f55', light='#e6dcff', accent='#ff9ae0', glow='#c9a4ff', metal='#d9d2ff', steel='#b9b0f2', wood='#4d4270', bone='#f2ecff', cloth='#39307a'),
    _t(9, 'nebel', 'Nebelkern', main='#3b3a5c', dark='#16152b', light='#d9d4e6', accent='#b03a5b', glow='#ff5f7f', metal='#8d88a8', steel='#4a4768', wood='#2e2a40', bone='#f3edf3', cloth='#24223a'),
]
BY = {t.key: t for t in THEMES}


def frame(d):
    d = norm(d); a = norm(np.cross(d, (0, 1, 0) if abs(d[1]) < .9 else (1, 0, 0))); return d, a, np.cross(d, a)


def blossom(g, p, d, r, t, n=5, c=None):
    d, a, b = frame(d)
    for k in range(n): q = a * math.cos(k * TAU / n) + b * math.sin(k * TAU / n); g.leaf(np.asarray(p) + q * r * .1, q + d * .35, d, r, r * .42, lite(c or t.accent, .1), lite(c or t.accent, .55), bend=.15, wind=.1, n=3, kind=CLOTH)
    g.ball(np.asarray(p) + d * r * .12, r * .2, t.glow, 8, 5, kind=GLOW, par=.5)


def mushroom(g, p, d, s, cap, stem, spots=True, glow=None):
    with g.push(p, R=look(d)):
        g.lathe([(.16 * s, 0), (.11 * s, .3 * s), (.12 * s, .62 * s)], (dark(stem, .8), stem), 8)
        g.lathe([(.05 * s, .56 * s), (.46 * s, .52 * s), (.50 * s, .60 * s), (.40 * s, .80 * s), (.18 * s, .93 * s), (0.001, .96 * s)], [glow or lite(stem, .1), glow or lite(stem, .1), dark(cap, .8), cap, lite(cap, .15), lite(cap, .2)], 14, caps=(1, 0))
        if spots:
            for k in range(5): a = k * 2.4; q = .30 * s; g.ball((q * math.cos(a), (.84 - .03 * (k % 2)) * s, q * math.sin(a)), (.07 * s, .04 * s, .07 * s), '#fff3e2', 7, 4)


def coral(g, p, d, s, col, depth=2):
    p, d = np.asarray(p, float), norm(d); e = p + d * s; g.tube([p, p + d * s * .5 + np.array([.04, .02, -.03]) * s, e], [s * .13, s * .10, s * .085], (dark(col, .85), lite(col, .15)), sides=6, n=4)
    if depth:
        f, a, b = frame(d)
        for k in range(3): q = k * TAU / 3 + g.rnd.random(); coral(g, p + d * s * (.45 + .2 * k), d * .75 + (a * math.cos(q) + b * math.sin(q)) * .85, s * .6, col, depth - 1)
    else: g.ball(e, s * .15, lite(col, .4), 6, 5)


def feather(g, p, d, up, L, t, c=None): g.leaf(p, d, up, L, L * .16, c or t.main, t.light, bend=.12, kind=CLOTH, wind=.15, n=5)


def eye(g, p, d, r, t):
    f, a, b = frame(d)
    with g.push(p, R=np.stack([a, b, f], 1)): g.ball((0, 0, 0), (r * 1.25, r * .8, r * .5), '#1a1426', 10, 7); g.ball((0, 0, r * .28), (r * .72, r * .5, r * .3), t.glow, 10, 7, kind=GLOW, par=1.)


def adorn(g, t, p, d, s, rich=1.):
    """theme ornament of size s growing from p along d"""
    p = np.asarray(p, float); d, a, b = frame(d); r = g.rnd; k = t.key; n = lambda x: max(1, int(round(x * rich)))
    if k == 'bluete':
        for i in range(n(3)): q = i * 2.2 + r.random(); g.leaf(p, d * .5 + a * math.cos(q) + b * math.sin(q), d, s * .85, s * .24, t.dark, t.main, wind=.15)
        blossom(g, p + d * s * .15, d, s * .5, t)
    elif k == 'frost':
        for i in range(n(4)): q = i * 2.4 + r.random(); w = .15 + .2 * i / 3; g.crystal(p + (a * math.cos(q) + b * math.sin(q)) * s * .12 * i, d + (a * math.cos(q) + b * math.sin(q)) * w * i * .8, s * (.17 - .02 * i), s * (1.05 - .18 * i), t.accent)
    elif k == 'glut':
        for i in range(n(3)): q = i * 2.3 + r.random(); u = d + (a * math.cos(q) + b * math.sin(q)) * .45 * i; g.spike(p, u, s * (.2 - .03 * i), s * (1. - .2 * i), (t.dark, t.steel), sides=5, flat=True); g.spike(p + norm(u) * s * .05, u, s * .1, s * (1.02 - .2 * i), (t.glow, t.accent), sides=4, kind=GLOW, par=.8)
    elif k == 'pilz':
        for i in range(n(3)): q = i * 2.3 + r.random(); mushroom(g, p + (a * math.cos(q) + b * math.sin(q)) * s * .22 * i, d + (a * math.cos(q) + b * math.sin(q)) * .3 * i, s * (.95 - .22 * i), [t.accent, t.main, '#4aa89a'][i % 3], t.light, i == 0, t.glow)
    elif k == 'koralle': coral(g, p, d, s * .55, t.accent, 2 if rich >= 1 else 1)
    elif k == 'duene':
        for sg in (-1, 1): g.spike(p, d + a * sg * .5, s * .11, s * .85, (t.metal, lite(t.metal, .3)), bend=-a * sg * .55, kind=METAL)
        g.ball(p + d * s * .42, (s * .20,) * 3, t.accent, 10, 7, kind=CRYSTAL); g.torus(s * .25, s * .04, t.metal, p + d * s * .42, M=look(b), seg=16, kind=METAL)
    elif k == 'sturm':
        for i in range(n(4)): feather(g, p, d + a * (i - 1.5) * .42 + b * .1 * (i % 2), b, s * (1.05 - .12 * abs(i - 1.5)), t, [t.dark, t.main][i % 2])
        g.ball(p + d * s * .1, s * .13, t.accent, 8, 6, kind=METAL)
    elif k == 'uhrwerk':
        g.gear(p + d * s * .30, s * .42, s * .06, t.metal, 9, M=look(b)); g.gear(p + d * s * .62 + a * s * .38, s * .26, s * .05, t.steel, 7, M=look(b)); g.ball(p + d * s * .3 + b * s * .06, s * .1, t.glow, 8, 6, kind=GLOW, par=.8)
    elif k == 'stern':
        for i in range(n(3)): q = i * 2.1 + r.random(); g.crystal(p, d + (a * math.cos(q) + b * math.sin(q)) * .42 * i, s * .13, s * (.9 - .15 * i), t.main if i else t.accent, sides=4, tip=.5)
        for i in range(4): q = i * TAU / 4; g.spike(p + d * s * 1.05, d * math.cos(q) + a * math.sin(q), s * .07, s * .26, t.glow, sides=4, kind=GLOW, par=1.)
    elif k == 'nebel':
        for i in range(n(4)): q = i * 1.7 + r.random(); u = a * math.cos(q) + b * math.sin(q); g.tube([p, p + d * s * .4 + u * s * .12, p + d * s * .75 + u * s * .45, p + d * s * (1.05 - .1 * i) + u * s * .25], [s * .11, s * .09, s * .055, .002], (t.dark, t.main, t.accent), sides=6, n=8)
        eye(g, p + d * s * .18 + b * s * .1, b + d * .2, s * .16, t)


def horn(g, t, p, d, L, r, side=1):
    """species-independent theme horn"""
    p = np.asarray(p, float); d = norm(d); up = V3(0, 1, 0); out = V3(side, 0, 0); k = t.key; B = (dark(t.bone, .75), t.bone)
    if k == 'bluete':
        g.tube([p, p + d * L * .5, p + d * L * .8 + up * L * .3], [r, r * .7, r * .3], (t.wood, lite(t.wood, .2)), 6)
        for q in (.45, .7, 1.): g.leaf(p + d * L * q * .85 + up * L * .2 * q * q, out * .7 + up * .6 + V3(0, 0, .3 - q * .5), up, L * .38, L * .12, t.dark, t.main, wind=.2)
        blossom(g, p + d * L * .5, out + up * .4, L * .2, t)
    elif k == 'frost': [g.crystal(p + d * L * .18 * i, d + up * .3 * i - V3(0, 0, .25 * i), r * (1.1 - .2 * i), L * (1.05 - .22 * i), t.accent) for i in range(3)]
    elif k == 'glut': g.tube([p, p + d * L * .5 - up * L * .05, p + d * L * .85 + up * L * .4, p + d * L * .7 + up * L * .85], [r * 1.25, r, r * .6, .004], (t.dark, t.steel, t.glow), 6, flat=True)
    elif k == 'pilz': mushroom(g, p, d, L * .8, t.accent, t.light, True, t.glow); mushroom(g, p + V3(0, 0, -r), d + V3(side * .5, .1, -.6), L * .45, t.main, t.light, False, t.glow)
    elif k == 'koralle': coral(g, p, d + up * .4, L * .55, t.accent, 2)
    elif k == 'duene':
        P = [p, p + d * L * .45, p + d * L * .6 - up * L * .35 - V3(0, 0, L * .1), p + d * L * .25 - up * L * .5 + V3(0, 0, L * .2), p + d * L * .5 - up * L * .25 + V3(0, 0, L * .42)]; g.tube(P, [r * 1.3, r * 1.15, r * .95, r * .65, .004], B, 8, n=16)
        for q in (.12, .3, .45): g.torus(r * 1.35 * (1 - q * .4), r * .2, t.metal, smooth_path(P, 41)[int(q * 40)], M=look(smooth_path(P, 41)[int(q * 40) + 1] - smooth_path(P, 41)[int(q * 40)]), seg=10, kind=METAL)
    elif k == 'sturm':
        z = [p, p + d * L * .4 + up * L * .05, p + d * L * .35 + up * L * .32, p + d * L * .8 + up * L * .45, p + d * L * .72 + up * L * .95]
        for i in range(4): g.tube(z[i:i + 2], [r * (1 - .22 * i), r * (1 - .22 * (i + 1)) + .002], t.accent if i % 2 else t.metal, 5, kind=METAL)
    elif k == 'uhrwerk':
        g.tube([p, p + d * L * .35], r, t.metal, 8, kind=METAL); g.gear(p + d * L * .35, r * 2.1, r * .35, t.steel, 8, M=look(d)); g.tube([p + d * L * .35, p + d * L * .8 + up * L * .1], [r * .8, r * .5], t.metal, 8, kind=METAL); g.ball(p + d * L * .85 + up * L * .1, r * .85, t.glow, 8, 6, kind=GLOW, par=1.)
    elif k == 'stern': g.torus(L * .42, r * .55, t.metal, p + d * L * .5, M=look(V3(0, 0, 1)), seg=16, sides=6, arc=.72, kind=METAL); g.crystal(p + d * L * .35, d + up * .6, r * .9, L * .6, t.accent, sides=4, tip=.5)
    else: g.tube([p, p + d * L * .5 + up * L * .1, p + d * L * .7 + up * L * .55, p + d * L * .35 + up * L * 1.05], [r * 1.2, r, r * .7, .004], (t.dark, t.main, t.bone), 7, n=12)
