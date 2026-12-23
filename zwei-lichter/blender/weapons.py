"""10 weapon types x 10 themes = 100 models. Grip at the origin, business end +Y, edge along X, front +Z."""
import sys, os
from kit import *
from themes import *
S = math.sin
# blade silhouettes per theme: centre offset c(t), half width w(t), stations n
SHAPE = {
    'bluete': (lambda t: .25 * S(t * 3.1), lambda t: (.55 + .55 * S(math.pi * min(1, t * 1.05))) * (1 - t ** 5) + .02, 16),
    'frost': (lambda t: 0, lambda t: [1., .78, 1.12, .80, 1.0, .66, .82, .5, .55, .02][min(9, int(t * 9.01))], 10),
    'glut': (lambda t: .22 * S(t * 13), lambda t: (.95 - .25 * t) * (1 - t ** 6) + .02, 26),
    'pilz': (lambda t: .10 * S(t * 5), lambda t: (.62 + .55 * t ** 2 + .1 * S(t * 16)) * (1 - max(0, (t - .82) / .18) ** 2) + .02, 20),
    'koralle': (lambda t: .5 * t * t, lambda t: (.85 + .22 * abs(S(t * 15))) * (1 - t ** 3.5) + .02, 26),
    'duene': (lambda t: .9 * max(0, S((t - .32) * 4.4)) - .05, lambda t: (.62 if t < .3 else .62 + .45 * S((t - .3) * 3.6)) * (1 - max(0, (t - .85) / .15) ** 2) + .02, 20),
    'sturm': (lambda t: [0, .35, -.3, .3, -.22, .2, 0][min(6, int(t * 6.01))], lambda t: [1., .72, .78, .62, .60, .40, .02][min(6, int(t * 6.01))], 7),
    'uhrwerk': (lambda t: 0, lambda t: (.82 + (.16 if int(t * 22) % 2 else 0)) * (1 if t < .86 else (1 - t) / .14) + .02, 23),
    'stern': (lambda t: 0, lambda t: (.45 + .75 * t if t < .62 else (1 - t) / .38 * .92) + .02, 9),
    'nebel': (lambda t: -.55 * t * t + .25 * S(t * 3), lambda t: (.9 - .1 * t + (.28 if .28 < t < .36 or .55 < t < .62 else 0)) * (1 - t ** 4) + .02, 22),
}


def bl(g, t, L, W, th, base=(0, 0, 0), glow=True, flip=1, **kw):
    c, w, n = SHAPE[t.key]; g.blade(L, W, th, t.steel, lite(t.steel, .55) if t.key != 'nebel' else t.glow, (lambda x: flip * c(x)), w, n, glow=t.glow if glow else None, base=base, **kw)


def grip(g, t, y0, y1, r=.017):
    g.tube([(0, y0, 0), (0, y1, 0)], r, (dark(t.wood, .8), t.wood), 8); n = max(3, int((y1 - y0) / .035))
    for i in range(n): g.torus(r * 1.02, r * .22, t.cloth if i % 2 else dark(t.cloth, .75), (0, y0 + (i + .5) * (y1 - y0) / n, 0), seg=8, sides=4)


def pommel(g, t, y, r=.03): g.ball((0, y, 0), r, t.metal, 10, 7, kind=METAL); g.ball((0, y - r * .55, 0), r * .62, t.glow, 8, 6, kind=GLOW, par=.6)


def guard(g, t, y, w, r=.018):
    """cross guard with a theme silhouette"""
    k = t.i % 5
    for sg in (-1, 1):
        P = [[(0, y, 0), (sg * w * .6, y + .01, 0), (sg * w, y + w * .45, 0)], [(0, y, 0), (sg * w * .5, y - .01, 0), (sg * w * .9, y - w * .4, 0)], [(0, y, 0), (sg * w, y, 0)], [(0, y, 0), (sg * w * .7, y + w * .25, 0), (sg * w * .75, y + w * .7, 0), (sg * w * .4, y + w * .75, 0)], [(0, y, 0), (sg * w * .8, y - w * .1, 0), (sg * w * 1.1, y + w * .25, 0)]][k]
        g.tube(P, [r * 1.3, r, r * .45], (t.metal, lite(t.metal, .25)), 8, kind=METAL)
    g.ball((0, y, 0), (r * 2.1, r * 1.9, r * 1.9), t.metal, 10, 7, kind=METAL); g.ball((0, y, r * 1.5), r * 1.05, t.glow, 8, 6, kind=GLOW, par=1.)


def schwert(g, t): grip(g, t, -.09, .09); pommel(g, t, -.11, .024); guard(g, t, .105, .12); bl(g, t, .82, .048, .012, (0, .12, 0)); adorn(g, t, (0, .10, -.02), (0, .4, -1), .07)
def grossschwert(g, t): grip(g, t, -.20, .16, .021); pommel(g, t, -.23, .036); guard(g, t, .18, .20, .026); bl(g, t, 1.28, .105, .022, (0, .21, 0)); [adorn(g, t, (sg * .07, .22, 0), (sg, .7, 0), .13) for sg in (-1, 1)]
def doppelklingen(g, t): grip(g, t, -.075, .075, .015); pommel(g, t, -.09, .02); guard(g, t, .085, .07, .013); bl(g, t, .44, .042, .010, (0, .095, 0)); g.torus(.045, .009, t.metal, (.045, .0, 0), M=look((0, 0, 1)), seg=14, kind=METAL)
def speer(g, t):
    g.tube([(0, -.85, 0), (0, .95, 0)], .016, (t.dark, t.wood), 8); g.spike((0, -.84, 0), (0, -1, 0), .018, .12, t.metal, kind=METAL)
    for y in (-.6, -.12, .12, .62, .9): g.torus(.018, .006, t.metal, (0, y, 0), seg=10, kind=METAL)
    grip(g, t, -.12, .12, .018); guard(g, t, .95, .09, .015); bl(g, t, .46, .062, .014, (0, .97, 0)); adorn(g, t, (0, .88, .01), (0, -.2, 1), .10)
    for i in range(3): g.leaf((0, .86, 0), (S(i * 2.1), -1.2, math.cos(i * 2.1)), (0, 0, 1), .26, .022, t.accent, t.cloth, bend=.1, kind=CLOTH, wind=1.)
def hammer(g, t):
    g.tube([(0, -.55, 0), (0, .72, 0)], .021, (t.dark, t.wood), 8); grip(g, t, -.35, .05, .024); pommel(g, t, -.57, .034); y = .80; k = t.key
    if k == 'bluete': g.tube([(-.26, y, 0), (.26, y, 0)], [.13, .15, .13], (t.wood, lite(t.wood, .2)), 9); [blossom(g, (sg * .26, y, 0), (sg, 0, 0), .15, t) for sg in (-1, 1)]; [g.leaf((0, y + .12, 0), (S(i * 1.3), .8, math.cos(i * 1.3)), (0, 1, 0), .22, .06, t.dark, t.main, wind=.3) for i in range(5)]
    elif k == 'frost': [g.crystal((sg * .02, y, 0), (sg, .06, 0), .15, .34, t.accent, tip=.3) for sg in (-1, 1)]; adorn(g, t, (0, y + .1, 0), (0, 1, 0), .22)
    elif k == 'glut': g.box((.50, .28, .28), (t.dark, t.steel), (0, y, 0), .05, flat=False); [g.box((.03, .30, .30), t.glow, (x, y, 0), .008, kind=GLOW, par=1.) for x in (-.16, 0, .16)]; adorn(g, t, (0, y + .12, 0), (0, 1, 0), .22)
    elif k == 'pilz': [g.push((sg * .02, y, 0), R=look((sg, .02, 0))) and (g.lathe([(.09, 0), (.10, .12), (.19, .13), (.20, .18), (.13, .27), (.001, .30)], (t.light, t.light, t.glow, t.accent, t.accent, lite(t.accent, .2)), 14), g.stack.pop()) for sg in (-1, 1)]; adorn(g, t, (0, y + .08, 0), (0, 1, 0), .2)
    elif k == 'koralle': g.ball((0, y, 0), (.25, .17, .17), (t.main, t.light), 16, 10, deform=lambda P: P * (1 + .09 * np.cos(np.arctan2(P[..., 1:2], P[..., 2:3]) * 9))); [coral(g, (sg * .2, y, 0), (sg, .3, 0), .14, t.accent, 1) for sg in (-1, 1)]
    elif k == 'duene': g.box((.44, .24, .24), (t.main, t.light), (0, y, 0), .03); [g.box((.05, .30, .30), t.metal, (sg * .20, y, 0), .012, kind=METAL) for sg in (-1, 1)]; [adorn(g, t, (0, y, sg * .12), (0, 0, sg), .16) for sg in (1,)]
    elif k == 'sturm': g.box((.26, .26, .24), (t.dark, t.main), (0, y, 0), .05); [g.spike((sg * .12, y, 0), (sg, .1 * sg, 0), .11, .30, t.metal, sides=4, kind=METAL, flat=True) for sg in (-1, 1)]; [g.tube([(x, y + .15, .02), (x + .05, y + .27, .02), (x - .03, y + .28, .02), (x + .04, y + .42, .02)], [.014, .003], t.glow, 5, n=4, kind=GLOW, par=1.) for x in (-.08, .06)]
    elif k == 'uhrwerk': g.tube([(-.24, y, 0), (.24, y, 0)], .11, t.steel, 14, kind=METAL); [g.gear((x, y, 0), .175, .022, t.metal, 11, M=look((1, 0, 0))) for x in (-.2, 0, .2)]; g.tube([(.02, y + .1, 0), (.02, y + .28, 0)], [.03, .04], t.metal, 8, kind=METAL)
    elif k == 'stern': g.crystal((-.30, y, 0), (1, 0, 0), .16, .60, t.main, sides=5, tip=.45); g.torus(.23, .018, t.metal, (0, y, 0), M=look((.4, .9, 0)), seg=24, kind=METAL); g.torus(.27, .012, t.accent, (0, y, 0), M=look((-.5, .8, .3)), seg=24, kind=GLOW, par=.8)
    else: g.ball((0, y, 0), (.24, .17, .17), (t.dark, t.main), 14, 9, amp=.25, seed=3); g.ball((0, y - .02, .12), (.13, .15, .07), t.bone, 12, 8); [g.ball((sg * .05, y, .185), (.03, .02, .012), t.glow, 7, 5, kind=GLOW, par=1.) for sg in (-1, 1)]; [horn(g, t, (sg * .14, y + .1, 0), (sg, .5, 0), .20, .03, sg) for sg in (-1, 1)]
    g.torus(.032, .012, t.metal, (0, y - .17, 0), seg=10, kind=METAL)
def bogen(g, t):
    grip(g, t, -.075, .075, .019); k = t.i
    for sg in (-1, 1):
        cv = [(.10, .30, .34), (.02, .26, .48), (.16, .34, .20), (.12, .18, .38), (.14, .36, .30)][k % 5]
        P = [(0, sg * .07, 0), (0, sg * .26, cv[0]), (0, sg * .50, cv[1] * .55), (0, sg * .72, cv[2] * -.25)]; g.tube(P, [.026, .024, .018, .007], (t.dark if k in (1, 6, 9) else t.wood, t.main, t.metal), 8, n=14, up=(1, 0, 0), squash=.7 + .5 * (k % 3 == 0)); Q = smooth_path(P, 14)
        for j in (3, 6, 9): g.torus(.024, .007, t.metal, Q[j], M=look(Q[j + 1] - Q[j]), seg=9, kind=METAL)
        adorn(g, t, Q[5], (0, sg * .35, 1), .13); c, w, n = SHAPE[t.key]
        with g.push(Q[7], R=look(Q[12] - Q[7])): g.blade(.24, .028, .007, t.steel, lite(t.steel, .5), c, w, n, base=(0, 0, .012))
    tip = -.2 * 0; g.tube([(0, -.70, P[-1][2]), (0, .70, P[-1][2])], .0035, t.glow, 4, kind=GLOW, par=.5); g.ball((0, 0, .03), .02, t.glow, 8, 6, kind=GLOW, par=1.)
def stab(g, t):
    g.tube([(0, -.72, 0), (.012 if t.i % 3 == 0 else 0, 0, 0), (0, .66, 0)], [.013, .017, .021], (t.metal, t.wood, t.wood), 8, n=9); grip(g, t, -.10, .10, .019); y = .70
    for q in (-.5, .3, .55): g.torus(.022, .007, t.metal, (0, q, 0), seg=10, kind=METAL)
    k = t.i % 5
    if k == 0: [g.tube([(0, y - .06, 0), (sg * .15, y + .02, 0), (sg * .17, y + .20, 0), (sg * .04, y + .33, 0)], [.018, .018, .013, .003], t.metal, 7, n=12, kind=METAL) for sg in (-1, 1)]
    elif k == 1: g.torus(.15, .015, t.metal, (0, y + .14, 0), M=look((0, 0, 1)), seg=26, kind=METAL); [g.spike((.15 * math.cos(a), y + .14 + .15 * S(a), 0), (math.cos(a), S(a), 0), .018, .09, t.accent, sides=4) for a in [i * TAU / 6 + .5 for i in range(6)]]
    elif k == 2: [g.tube([(0, y - .08, 0), (.13 * math.cos(a), y + .04, .13 * S(a)), (.10 * math.cos(a), y + .24, .10 * S(a))], [.015, .015, .004], t.metal, 6, n=8, kind=METAL) for a in [i * TAU / 4 for i in range(4)]]
    elif k == 3: g.tube([(.012 * 0, y - .06, 0), (.02, y + .12, 0), (.15, y + .24, 0), (.21, y + .10, 0), (.11, y + .04, 0)], [.021, .02, .016, .012, .004], t.metal if t.key != 'stern' else t.main, 8, n=18, kind=METAL)
    else: g.lathe([(.02, -.05), (.10, .0), (.12, .03), (.03, .05)], t.metal, 12, c=(0, y, 0), kind=METAL); [g.tube([(sg * .09, y + .02, 0), (sg * .16, y + .16, 0), (sg * .07, y + .30, 0)], [.014, .012, .003], t.bone, 6, n=8) for sg in (-1, 1)]
    c = (0, y + .14, 0)
    if t.key in ('frost', 'stern', 'sturm'): g.crystal((0, y + .02, 0), (0, 1, 0), .05, .26, t.accent, glow=True)
    else: g.ball(c, .062, t.glow, 14, 10, kind=GLOW, par=1.)
    adorn(g, t, (0, y - .02, .02), (0, .2, 1), .14); adorn(g, t, (0, y - .02, -.02), (0, .2, -1), .14)
def sense(g, t):
    g.tube([(0, -.85, 0), (.03, -.2, 0), (-.03, .4, 0), (0, .92, 0)], .019, (t.dark, t.wood), 8, n=14); grip(g, t, -.42, -.18, .022); grip(g, t, .05, .22, .022); pommel(g, t, -.87, .03); c, w, n = SHAPE[t.key]; m = 26; V, F, C = [], [], []
    for i in range(m):
        q = i / (m - 1); a = 1.35 - 2.0 * q; R = .62; cx, cy = .12, .32; ww = .085 * (1 - q ** 2.2) * (.75 + .45 * w(q * .85)) + .003; p = V3(cx + R * math.cos(a) * 1.1 - .12, cy + R * S(a) + .02, 0); d = V3(math.cos(a), S(a), 0)
        for r_, z, e in ((ww, 0, 1), (ww * .1, .013 * (1 - q), 0), (-ww * .8, .004, 0), (-ww * .8, -.004, 0), (ww * .1, -.013 * (1 - q), 0)): V.append(p - d * r_ + V3(0, 0, z)); C.append(lite(t.steel, .5) if e else mix(t.steel, dark(t.steel, .7), q))
    for i in range(m - 1): F += [(i * 5 + k, i * 5 + (k + 1) % 5, (i + 1) * 5 + (k + 1) % 5, (i + 1) * 5 + k) for k in range(5)]
    g.add(V, F, np.array(C), flat=True, fix=True, kind=METAL); g.ball((.02, .92, 0), (.06, .055, .05), t.metal, 10, 7, kind=METAL); g.ball((.02, .92, .045), .028, t.glow, 8, 6, kind=GLOW, par=1.)
    adorn(g, t, (-.02, .93, 0), (-1, .4, 0), .24); adorn(g, t, (0, .82, .01), (0, -.3, 1), .1)
def faeuste(g, t):
    """gauntlet worn over the fist: origin = fist centre, +Y = knuckles forward"""
    g.lathe([(.052, -.24), (.066, -.23), (.060, -.12), (.068, -.03), (.074, .03), (.05, .07), (.001, .075)], (dark(t.main, .8), t.main, t.main, lite(t.main, .1)), 12, sq=(1, .85))
    for y in (-.23, -.14, -.05): g.torus(.066, .008, t.metal, (0, y, 0), seg=14, kind=METAL)
    c, w, n = SHAPE[t.key]; k = t.i % 3
    for i, x in enumerate((-.045, 0, .045)):
        if k == 0: g.tube([(x, .04, .03), (x * 1.1, .16, .035), (x * 1.25, .27, .0)], [.014, .012, .002], (t.metal, t.steel), 6, n=8, kind=METAL)
        elif k == 1: g.blade(.24, .02, .007, t.steel, lite(t.steel, .5), c, w, n, base=(x, .05, .02), glow=t.glow)
        else: g.ball((x, .07, .01), .028, t.metal, 8, 6, kind=METAL); g.spike((x, .08, .01), (x * 3, 1, .1), .02, .09, t.accent, sides=5, flat=True)
    adorn(g, t, (0, -.10, .055), (0, .15, 1), .13); g.ball((0, -.02, .062), .024, t.glow, 8, 6, kind=GLOW, par=1.)
def chakram(g, t):
    c, w, n = SHAPE[t.key]; m = [8, 6, 7, 5, 6, 4, 3, 12, 5, 4][t.i]; g.torus(.20, .017, t.metal, M=look((0, 0, 1)), seg=30, sides=8, kind=METAL); g.torus(.165, .007, t.glow, M=look((0, 0, 1)), seg=28, kind=GLOW, par=.8)
    g.tube([(-.19, 0, 0), (.19, 0, 0)], .016, t.wood, 8)
    for i in range(m):
        a = i * TAU / m; d = V3(math.cos(a), S(a), 0)
        with g.push(d * .20, R=look(d + V3(-d[1], d[0], 0) * (.8 if m < 9 else .3), (0, 0, 1)) @ rot(0, math.pi / 2 * 0, 0)): g.blade(.19 if m < 9 else .09, .05 if m < 9 else .035, .009, t.steel, lite(t.steel, .5), c, w, n, glow=t.glow if m < 7 else None)
    for sg in (-1, 1): adorn(g, t, (sg * .17, 0, .012), (0, 0, 1), .09)


TYPES = dict(schwert=schwert, grossschwert=grossschwert, doppelklingen=doppelklingen, speer=speer, hammer=hammer, bogen=bogen, stab=stab, sense=sense, faeuste=faeuste, chakram=chakram)
def build(out, only=None):
    for n, f in TYPES.items():
        if only and n not in only: continue
        M = []
        for t in THEMES: g = Geo(f'{n}_{t.key}', t.i * 7 + 1); f(g, t); M.append(g.bake(ao=.45))
        write_glb(f'{out}/w_{n}.glb', M)


if __name__ == '__main__': build(sys.argv[1], sys.argv[2:] or None)
