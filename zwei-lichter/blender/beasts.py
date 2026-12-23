"""30 biome-exclusive creatures + 2 grand bosses. Every one has its own body plan; clips come from a gait/attack mixer."""
import sys
from kit import *
from themes import *
from enemies import fur, eyes, halo, LR, S, C_, hum, hum_c, common, wolf_c
import weapons as Wp
TH = {t.key: t for t in THEMES}
Z6 = (0,) * 6


# ---------------------------------------------------------------- animation mixer
def mixer(gait='float', body='body', head=None, jaw=None, legs=(), wings=(), tents=(), arms=(), tail=(), wheels=(), att=('lunge', 'spin', 'slam'), spd=.8, flap=34, bob=.08, amp=1.):
    """legs [(up, low|None, phase)]  wings [(w, tip|None, side)]  tents [(bones, dx, dz)]  arms [(arm, fore|None, side)]"""
    def life(f, k=1., n=1):
        q = f * TAU * n; o = {}
        for i, (b, tp, sd) in enumerate(wings): o[b] = (0, 0, sd * flap * k * S(q * (2 if gait != 'fly' else 1))); o.update({tp: (0, 0, sd * flap * .6 * k * S(q * (2 if gait != 'fly' else 1) - .9))} if tp else {})
        for i, (bs, dx, dz) in enumerate(tents):
            for j, b in enumerate(bs): m = (9 + 4 * j) * amp * S(q - j * .8 + i * 1.7); o[b] = (m * dz - m * .4 * dx, 0, -m * dx + m * .4 * dz * S(q + i))
        for j, b in enumerate(tail): o[b] = (4 * S(q + j), (10 + 5 * j) * amp * S(q - j * .8), 0)
        return o
    def idle(f):
        q = f * TAU; o = life(f, .8); o['root'] = (0, 0, 0, 0, bob * S(q) if gait in ('float', 'fly', 'swim') else 0, 0); o[body] = (2.5 * S(q), 0, 1.5 * S(q), 0, 0 if gait in ('float', 'fly', 'swim') else .015 * S(q * 2), 0)
        if head: o[head] = (3 * S(q * 2), 11 * S(q + 1), 0)
        if jaw: o[jaw] = (6 + 6 * S(q * 2), 0, 0)
        for b, fo, sd in arms: o[b] = (5 * S(q + sd), 0, sd * (7 + 4 * S(q))); o.update({fo: (-14 + 4 * S(q), 0, 0)} if fo else {})
        return o
    def move(f):
        q = f * TAU; o = life(f, 1.15); o[body] = {'float': (14, 0, 4 * S(q)), 'fly': (12, 0, 0), 'hop': (12 * C_(q), 0, 0), 'walk': (4, 4 * S(q), 3 * C_(q)), 'crawl': (0, 3 * S(q), 3 * S(q)), 'roll': (360 * f, 0, 0), 'swim': (4 * S(q), 12 * S(q), 5 * S(q)), 'wheel': (1.5 * S(q * 3), 0, 1.5 * S(q * 2)), 'slide': (6 * S(q), 0, 0)}[gait]
        o['root'] = (0, 0, 0, 0, {'hop': max(0, S(q)) * bob * 4, 'walk': bob * abs(S(q)) * .5, 'float': bob * S(q), 'fly': -bob * S(q), 'swim': bob * S(q)}.get(gait, 0), 0)
        for u, lo, ph in legs:
            p = q + ph * TAU
            if gait == 'crawl': sd = 1 if u.endswith('L') else -1; o[u] = (0, 22 * S(p), sd * 20 * max(0, C_(p))); o.update({lo: (0, 0, -sd * 12 * max(0, C_(p)))} if lo else {})
            elif gait == 'hop': o[u] = (34 * S(q), 0, 0); o.update({lo: (-40 * S(q), 0, 0)} if lo else {})
            else: o[u] = (32 * S(p), 0, 0); o.update({lo: (36 * max(0, C_(p)), 0, 0)} if lo else {})
        for b, fo, sd in arms: o[b] = (26 * S(q) * sd, 0, sd * 10); o.update({fo: (-22, 0, 0)} if fo else {})
        for w in wheels: o[w] = (360 * f, 0, 0)
        if head: o[head] = (-4, 4 * S(q), 0)
        if jaw: o[jaw] = (8 + 5 * S(q * 2), 0, 0)
        return o
    z = {k: Z6 for k in ['root', body] + ([head] if head else []) + ([jaw] if jaw else []) + [x for b, fo, _ in arms for x in (b, fo) if x] + [x for u, l, _ in legs for x in (u, l) if x] + list(tail)}
    H = lambda a, j=0: {**({head: (a, 0, 0)} if head else {}), **({jaw: (j, 0, 0)} if jaw else {})}
    def A(up, out=14, fo=-30): return {k: v for b, f_, sd in arms for k, v in ((b, (up, 0, sd * out)), (f_, (fo, 0, 0))) if k}
    def style(n):
        if n == 'lunge': return [(0, z), (.4, {body: (-20, 0, 0, 0, .06, -.2), **H(-14, 34), **A(20, 40)}, 'o'), (.54, {}), (.68, {body: (26, 0, 0, 0, 0, .6), **H(12, 0), **A(-70, 4, -5)}, 'x'), (.86, {}), (1.2, z)]
        if n == 'slam': return [(0, z), (.5, {body: (-26, 0, 0, 0, .28, 0), **H(-16, 20), **A(-165, 12)}, 'o'), (.66, {}), (.78, {body: (34, 0, 0, 0, -.10, .2), **H(14, 0), **A(-45, 6, 0)}, 'x'), (1.05, {}), (1.45, z)]
        if n == 'spin': return [(0, z), (.4, {'root': (0, -50, 0), **A(-20, 78, 0)}, 'o'), (.95, {'root': (0, 670, 0), **A(-20, 85, 0)}, 's'), (1.35, {**z, 'root': (0, 720, 0)}, 'o')]
        if n == 'shoot': return [(0, z), (.5, {body: (-16, 0, 0, 0, 0, -.12), **H(-20, 16), **A(-95, 10, -50)}, 's'), (.6, {body: (10, 0, 0, 0, 0, .12), **H(16, 40), **A(-85, 4, 0)}, 'x'), (.75, {body: (-6, 0, 0)}, 'o'), (1.15, z)]
        if n == 'sweep': return [(0, z), (.42, {body: (0, -55, -8), **H(0, 10), **A(-60, 50, -20)}, 'o'), (.66, {body: (6, 62, 8), **H(0, 30), **A(-70, -20, 0)}, 'x'), (.82, {}), (1.2, z)]
        if n == 'leap': return [(0, z), (.35, {body: (10, 0, 0, 0, -.14, 0)}, 'o'), (.75, {'root': (0, 0, 0, 0, 1.2, .3), body: (-14, 0, 0), **A(-150, 20)}, 'o'), (.95, {'root': Z6, body: (24, 0, 0, 0, -.14, 0), **A(-30, 20)}, 'x'), (1.15, {}), (1.5, z)]
        if n == 'roar': return [(0, z), (.5, {body: (-14, 0, 0), **H(-30, 46), **A(-30, 60)}, 's'), (1.4, {body: (-12, 0, 0), **H(-26, 40), **A(-35, 66)}, 'l'), (1.8, z)]
        if n == 'tail': return [(0, z), (.45, {**{b: (-20, 0, 0) for b in tail}, body: (8, 0, 0)}, 'o'), (.6, {**{b: (16, 0, 0) for b in tail}, body: (12, 0, 0, 0, -.05, .15)}, 'x'), (.8, {}), (1.2, z)]
        if n == 'flail': return [(0, z), (.3, {body: (0, -40, 0), **A(-120, 30)}, 'o'), (.5, {body: (12, 40, 0), **A(-40, 0)}, 'x'), (.7, {body: (0, -40, 0), **A(-120, 30)}, 'o'), (.9, {body: (12, 40, 0), **A(-40, 0)}, 'x'), (1.3, z)]
    return [Clip('idle', length=2. if gait != 'fly' else 1.2, loop=True, fn=idle), Clip('move', length=spd, loop=True, fn=move)] + [Clip(n, style(a), fn=lambda f, a=a: {k: v for k, v in life(f, .8, 2).items() if not (a == 'tail' and k in tail)}) for n, a in zip(('attack1', 'attack2', 'special'), att)]


def B(*b): return [('root', None, (0, 0, 0))] + list(b)
def H_(bones): return {b[0]: V3(*b[2]) for b in bones}
SP = {}
def sp(name, theme, bones, clips):
    def deco(f): SP[name] = (theme, bones, f, clips); return f
    return deco


# ================================================================ Blütenhain
Q1 = B(('hips', 'root', (0, .92, -.50)), ('spine', 'hips', (0, .98, -.10)), ('chest', 'spine', (0, 1.0, .32)), ('neck', 'chest', (0, 1.18, .52)), ('head', 'neck', (0, 1.32, .72)), ('jaw', 'head', (0, 1.24, .80)), ('tail1', 'hips', (0, .98, -.74)), ('tail2', 'tail1', (0, .86, -1.05)), ('tail3', 'tail2', (0, .80, -1.34)), *[x for s, sg in LR for x in (('fu' + s, 'chest', (sg * .22, .86, .38)), ('fl' + s, 'fu' + s, (sg * .23, .48, .32)), ('fp' + s, 'fl' + s, (sg * .23, .12, .36)), ('bu' + s, 'hips', (sg * .20, .86, -.52)), ('bl' + s, 'bu' + s, (sg * .22, .50, -.42)), ('bp' + s, 'bl' + s, (sg * .22, .14, -.60)))])
def quad_legs(g, t, bones, th=.12, col=None, hoof=False, col2=None):
    H = H_(bones); col = col or (t.main, t.main, t.dark)
    for s, sg in LR:
        for u, l, p in (('fu', 'fl', 'fp'), ('bu', 'bl', 'bp')):
            a, b, c = H[u + s], H[l + s], H[p + s]; g.skin = [u + s, l + s, p + s]; g.tube([a + V3(0, .08, 0), (a + b) / 2, b, c], [th * 1.15, th, th * .62, th * .45], col, 10, n=11); g.skin = p + s
            if hoof: g.lathe([(th * .75, -c[1]), (th * .6, -c[1] + .09), (th * .42, .02)], (dark(t.dark), t.dark, col2 or t.metal), 9, c=c)
            else: g.ball(c + V3(0, .06 - c[1], .06), (th * .72, .065, th * 1.05), col2 or t.dark, 10, 6); [g.spike(c + V3((k - 1) * .045, .04 - c[1], .06 + th * .95), (0, -.2, 1), .016, .07, t.bone) for k in range(3)]
@sp('bluetenloewe', 'bluete', Q1, wolf_c)
def _(g, t, el):
    fc = '#f2b867'; g.skin = ['hips', 'spine', 'chest', 'neck']; g.tube([(0, .92, -.76), (0, .95, -.50), (0, .93, -.1), (0, 1.0, .34), (0, 1.18, .56), (0, 1.30, .70)], [.13, .25, .23, .30, .24, .18], (dark(fc, .85), fc, fc), 14, n=16, squash=1.1)
    g.skin = 'neck'
    for ring, (n, L, z, c) in enumerate(((16, .52, .52, t.dark), (14, .46, .60, t.accent), (12, .36, .68, t.light))):   # petal mane
        for k in range(n): a = (k + .5 * ring) * TAU / n; e = V3(S(a), C_(a), .12 * ring - .22); g.leaf(V3(0, 1.28, z) + e * .13, e, (0, 0, 1), L * (1.2 if el else 1), .13, c, lite(c, .35) if ring else t.main, bend=.18, kind=CLOTH, wind=.25)
    g.skin = 'head'; g.tube([(0, 1.32, .64), (0, 1.35, .82), (0, 1.27, 1.0), (0, 1.24, 1.12)], [.17, .19, .125, .07], (fc, lite(fc, .2)), 12, n=9); g.ball((0, 1.29, 1.14), (.05, .035, .04), '#6b3a3a', 8, 6); eyes(g, t, (0, 1.40, .96), .09, .035, 1)
    for s, sg in LR: g.ball((sg * .15, 1.51, .74), (.07, .08, .04), fc, 9, 6); g.skin = 'head'; [g.spike((sg * .06, 1.20, 1.06 - .05 * k), (0, -1, 0), .013, .07, '#fff6ea') for k in range(2)]
    g.skin = 'jaw'; g.tube([(0, 1.21, .80), (0, 1.17, .98), (0, 1.17, 1.07)], [.10, .07, .03], (dark(fc, .8), fc), 9, n=6, squash=.6); quad_legs(g, t, Q1, .125, (fc, fc, dark(fc, .8)), col2=fc)
    g.skin = ['tail1', 'tail2', 'tail3']; g.tube([(0, .96, -.72), (0, .86, -1.05), (0, .80, -1.34), (0, .95, -1.55)], [.05, .04, .035, .03], (fc, t.dark), 7, n=9); g.skin = 'tail3'; blossom(g, (0, .95, -1.55), (0, .7, -.7), .26, t, 7); g.skin = 'spine'; [adorn(g, t, (.05 * (-1) ** k, 1.16, .2 - .26 * k), (0, 1, -.3), .24) for k in range(3)]


RF = B(('body', 'root', (0, .25, 0)), *[x for k, (x, z, h) in enumerate(((0, .1, 1.55), (.55, 0, 1.05), (-.55, 0, 1.15))) for x in ((f'v{k}a', 'body', (x * .35, .45, z * .3)), (f'v{k}b', f'v{k}a', (x * .9, h * .62, z - .1)), (f'v{k}h', f'v{k}b', (x * 1.05, h, z + .15)), (f'v{k}j', f'v{k}h', (x * 1.05, h - .04, z + .2)))])
@sp('rankenfalle', 'bluete', RF, lambda: mixer('float', 'body', 'v0h', 'v0j', tents=[(['v0a', 'v0b'], 1, .3), (['v1a', 'v1b', 'v1h'], .6, 1), (['v2a', 'v2b', 'v2h'], -.6, 1)], att=('lunge', 'sweep', 'shoot'), bob=0))
def _(g, t, el):
    H = H_(RF); g.skin = 'body'; g.ball((0, .22, 0), (.42, .30, .42), (t.wood, t.dark, t.main), 16, 9, amp=.15); [g.leaf((.28 * S(a), .22, .28 * C_(a)), (S(a), .35 - .3 * (k % 2), C_(a)), (0, 1, 0), .75, .22, t.dark, t.main, bend=.45, wind=.3) for k, a in enumerate(np.linspace(0, TAU, 9)[:-1])]
    [g.tube([(.3 * S(a), .15, .3 * C_(a)), (.62 * S(a + .3), .12, .62 * C_(a + .3)), (.85 * S(a + .1), .0, .85 * C_(a + .1))], [.07, .05, .005], (t.wood, t.dark), 7, n=7) for a in (.4, 1.5, 2.6, 3.8, 5.0)]
    for k in range(3):
        a, b, h = H[f'v{k}a'], H[f'v{k}b'], H[f'v{k}h']; g.skin = ['body', f'v{k}a', f'v{k}b', f'v{k}h']; P = [a - V3(0, .2, 0), a, b, h]; g.tube(P, [.11, .08, .06, .075], (t.dark, t.main), 9, n=13); [g.spike(p, (S(j * 2), .3, C_(j * 2)), .022, .12, t.bone) for j, p in enumerate(smooth_path(P, 9)[2:7])]
        s = (1.25 if k == 0 else .85) * (1.2 if el else 1)
        for nm, up in ((f'v{k}h', 1), (f'v{k}j', -1)):
            g.skin = nm; Q = [[h + V3(.21 * s * S(math.pi * u) ** .5 * C_(w) * 1.15, up * .14 * s * abs(S(w)) * S(math.pi * u) ** .6 + up * .015, .02 + .50 * s * u) for w in np.linspace(0, math.pi, 9)] for u in np.linspace(.02, .98, 9)]
            g.surf(Q, (t.accent, t.accent, lite(t.accent, .3)), closed=False); g.surf([[p + (h + V3(0, 0, .25) - p) * .10 for p in r] for r in Q], (dark(t.accent, .55), '#8a1f45'), closed=False)
            for j in range(9): u = .12 + .095 * j; [g.spike(h + V3(sg * .23 * s * S(math.pi * u) ** .5, up * .02, .02 + .50 * s * u), (sg * .5, -up, .1), .014, .10 * s, '#fff3dc') for sg in (-1, 1)]
        g.skin = f'v{k}h'; [g.ball(h + V3(sg * .09 * s, .13 * s, .25 * s), .035 * s, t.glow, 8, 6, kind=GLOW, par=1.) for sg in (-1, 1)]; [g.leaf(h, (S(a), C_(a), -.35), (0, 0, 1), .26 * s, .08, t.dark, t.main, kind=CLOTH, wind=.2) for a in np.linspace(0, TAU, 7)[:-1]]


HU = B(('body', 'root', (0, 1.25, 0)), ('head', 'body', (0, 1.30, .32)), ('abd', 'body', (0, 1.18, -.26)), *[x for s, sg in LR for x in (('w' + s, 'body', (sg * .16, 1.48, .0)), ('v' + s, 'body', (sg * .15, 1.44, -.12)), ('arm' + s, 'body', (sg * .20, 1.18, .18)))])
@sp('hummelritter', 'bluete', HU, lambda: mixer('fly', 'body', 'head', wings=[('wL', None, 1), ('wR', None, -1), ('vL', None, 1), ('vR', None, -1)], tail=['abd'], arms=[('armL', None, 1), ('armR', None, -1)], att=('lunge', 'leap', 'spin'), flap=48, spd=.22, bob=.05))
def _(g, t, el):
    y, k = '#ffcf4a', '#3a2a33'; g.skin = 'body'; g.ball((0, 1.27, .05), (.26, .25, .25), y, 15, 10); fur(g, (0, 1.30, .08), (.26, .25, .23), 260, .12, '#d99a2a', '#ffe79a', .03, (0, -.4, -.2)); g.skin = 'abd'; g.ball((0, 1.16, -.34), (.31, .29, .38), lambda u, v, p: k if int((p[2] + 1) * 8.5) % 2 else y, 18, 15); g.spike((0, 1.06, -.68), (0, -.3, -1), .045, .26, t.metal, kind=METAL)
    g.skin = 'head'; g.ball((0, 1.31, .40), (.19, .18, .16), k, 13, 9); eyes(g, t, (0, 1.33, .51), .095, .055, 0); g.lathe([(.20, 1.36), (.205, 1.42), (.17, 1.52), (.08, 1.58), (.001, 1.60)], (t.metal, lite(t.metal, .3)), 14, c=(0, 0, .37), kind=METAL); [g.leaf((0, 1.58, .36), (S(a) * .3, 1, -.6 + C_(a) * .3), (0, 0, 1), .34, .05, t.accent, t.light, bend=.5, kind=CLOTH, wind=.4) for a in range(4)]
    [g.tube([(sg * .06, 1.44, .52), (sg * .14, 1.60, .64), (sg * .20, 1.60, .74)], [.012, .010, .018], k, 5, n=6) for sg in (-1, 1)]
    for s, sg in LR:
        for nm, L, W, z in (('w', .62, .17, .02), ('v', .42, .13, -.12)): g.skin = nm + s; g.leaf((sg * .14, 1.48, z), (sg, .45, -.25), (0, .3, 1), L, W, '#dff4ff', '#ffffff', bend=0, kind=CRYSTAL, n=6)
        g.skin = 'arm' + s; g.tube([(sg * .20, 1.18, .18), (sg * .30, 1.02, .30), (sg * .22, 1.00, .46)], [.045, .04, .05], k, 7, n=7); g.skin = 'body'; g.tube([(sg * .12, 1.05, .0), (sg * .18, .86, .06), (sg * .14, .74, .0)], [.04, .035, .03], k, 6, n=6)
    g.skin = 'armR'
    with g.push((-.22, 1.0, .46), (1.5, 0, 0)): g.tube([(0, -.35, 0), (0, .55, 0)], .025, t.wood, 7); g.lathe([(.12, .12), (.05, .20), (.03, .24)], t.metal, 12, kind=METAL); g.spike((0, .5, 0), (0, 1, 0), .06, .75 if el else .5, (t.main, t.light), sides=8); blossom(g, (0, .16, .06), (0, .2, 1), .14, t)
    if el: g.skin = 'armL'; g.push((.24, 1.0, .5), (1.4, 0, 0)); g.lathe([(.001, .06), (.18, .03), (.26, 0), (.001, -.02)], (t.metal, t.main, t.dark), 7, flat=True); blossom(g, (0, .05, 0), (0, 1, 0), .2, t, 7); g.stack.pop()


# ================================================================ Frostgipfel
YE = hum(1.0, .50, .12, 1.45, 1.95, 2.0, (.62, 1.78), (.86, 1.15, .08), (.90, .55, .28), .26)
@sp('yeti', 'frost', YE, lambda: hum_c(1.35, stomp=True))
def _(g, t, el):
    H = H_(YE); sk = '#5b7fb5'; w0, w1 = '#a9c6ea', '#ffffff'; g.skin = ['hips', 'chest']; g.loft([(0, .80, 0, .40, .34), (0, 1.1, -.02, .52, .44), (0, 1.5, .0, .66, .50), (0, 1.85, .02, .55, .42), (0, 2.05, .05, .25, .24)], (w0, w1), 16); fur(g, (0, 1.35, -.02), (.62, .62, .48), 700, .30, w0, w1, .05, (0, -1, 0), zone=lambda d: not (d[2] > .5 and -.55 < d[1] < .5 and abs(d[0]) < .55)); g.ball((0, 1.42, .34), (.32, .40, .18), sk, 13, 9)
    g.skin = 'head'; g.ball((0, 2.08, .22), (.27, .27, .25), (w0, w1), 14, 9); g.ball((0, 2.04, .38), (.20, .19, .13), (dark(sk, .85), sk), 13, 9); eyes(g, t, (0, 2.12, .50), .075, .036, 1); g.box((.20, .05, .05), '#2c3a5e', (0, 1.94, .49), .02); [g.spike((sg * .07, 1.92, .51), (0, 1, .1), .018, .11, '#fff') for sg in (-1, 1)]; fur(g, (0, 2.12, .18), (.27, .27, .24), 200, .20, w0, w1, .04, (0, -.4, -.6), zone=lambda d: d[2] < .4)
    [horn(g, t, (sg * .20, 2.24, .16), (sg, .5, .1), .50 if el else .36, .065, sg) for sg in (-1, 1)]
    for s, sg in LR:
        g.skin = ['arm' + s, 'fore' + s, 'hand' + s]; P = [H['arm' + s], H['fore' + s], H['hand' + s]]; g.tube(P, [.22, .19, .20], (w0, w1), 11, n=11); [fur(g, p, .20, 90, .24, w0, w1, .045, (0, -1, 0)) for p in smooth_path(P, 6)[1:5]]
        g.skin = 'hand' + s; h = H['hand' + s]; g.ball(h + V3(0, -.10, .04), (.18, .16, .19), sk, 11, 8); [g.tube([h + V3((k - 1.2) * .10, -.18, .14), h + V3((k - 1.2) * .11, -.32, .20)], [.055, .04], sk, 7) for k in range(3)]; g.skin = 'fore' + s; adorn(g, t, H['fore' + s] + V3(sg * .15, 0, 0), (sg, .5, -.2), .36 if el else .26)
        g.skin = ['leg' + s, 'shin' + s]; g.tube([H['leg' + s], H['shin' + s], H['foot' + s]], [.24, .19, .15], (w0, w1), 10, n=8); fur(g, H['shin' + s], (.19, .25, .19), 90, .20, w0, w1, .04, (0, -1, 0)); g.skin = 'foot' + s; g.ball(H['foot' + s] + V3(0, -.05, .10), (.18, .09, .28), sk, 11, 6)


PG = B(('body', 'root', (0, .45, 0)), ('head', 'body', (0, .92, .04)), ('jaw', 'head', (0, .92, .20)), *[x for s, sg in LR for x in (('w' + s, 'body', (sg * .30, .74, 0)), ('foot' + s, 'root', (sg * .14, .10, .04)))])
@sp('schlitterer', 'frost', PG, lambda: mixer('walk', 'body', 'head', 'jaw', legs=[('footL', None, 0), ('footR', None, .5)], arms=[('wL', None, 1), ('wR', None, -1)], att=('lunge', 'leap', 'spin'), spd=.5))
def _(g, t, el):
    n, b_ = '#2b3b66', '#f4f8ff'; g.skin = 'body'; g.ball((0, .50, 0), (.34, .42, .32), (n, n, dark(n)), 18, 12); g.ball((0, .46, .08), (.27, .35, .27), b_, 15, 10); g.skin = 'head'; g.ball((0, .98, .03), (.24, .22, .22), n, 15, 10); [g.ball((sg * .09, .99, .15), (.10, .12, .10), b_, 10, 7) for sg in (-1, 1)]; eyes(g, t, (0, 1.01, .25), .085, .034, 1 if el else 0); g.spike((0, .945, .20), (0, -.1, 1), .06, .24, '#ffb04a', sides=8, sq=.6); g.skin = 'jaw'; g.spike((0, .905, .19), (0, -.2, 1), .045, .16, '#e8903a', sides=8, sq=.5)
    g.skin = 'head'; [g.crystal((0, 1.17 - abs(k) * .02, -.02 - .07 * k), (0, 1, -.35 * k - .2), .06, (.42 if el else .30) - .05 * abs(k), t.accent) for k in range(-1, 3)]; g.torus(.235, .025, t.metal, (0, 1.05, .02), M=rot(-.25), seg=18, kind=METAL); g.skin = 'body'; g.torus(.25, .055, '#e25565', (0, .80, .02), seg=18); g.leaf((.12, .78, .22), (.3, -1, .4), (0, 0, 1), .34, .06, '#e25565', '#ff9aa0', kind=CLOTH, wind=.5)
    for s, sg in LR: g.skin = 'w' + s; g.leaf((sg * .30, .76, 0), (sg * .55, -1, .05), (sg, .4, 0), .52, .12, n, lite(n, .15), bend=-.15, kind=MATTE); g.crystal((sg * .46, .50, .0), (sg * .8, -.6, 0), .04, .22, t.accent); g.skin = 'foot' + s; g.ball((sg * .14, .05, .10), (.11, .045, .17), '#ffb04a', 10, 6)
    g.skin = 'body'; g.box((.42, .05, .84), (t.accent, t.light), (0, .10, 0), .03, (0, 0, 0), kind=CRYSTAL) if el else None


OW = B(('body', 'root', (0, 1.5, 0)), ('head', 'body', (0, 1.86, .10)), ('tail1', 'body', (0, 1.28, -.22)), *[x for s, sg in LR for x in (('w' + s, 'body', (sg * .24, 1.68, 0)), ('wt' + s, 'w' + s, (sg * .85, 1.78, -.04)), ('leg' + s, 'body', (sg * .13, 1.22, .06)))])

def bird(g, t, bones, c0, c1, c2, beak, L=1.0, span=1.35, owl=False, el=0):
    H = H_(bones); g.skin = 'body'; by = H['body']; g.ball(by + V3(0, -.02, 0), (.27, .36, .27), (c2, c1), 15, 11); fur(g, by + V3(0, .02, 0), (.27, .35, .27), 260, .13, c1, c2, .045, (0, -.9, -.2))
    for s, sg in LR:
        w, wt = H['w' + s], H['wt' + s]; g.skin = ['w' + s, 'wt' + s]; g.tube([w, wt, wt + V3(sg * span * .32, -.02, -.08)], [.09, .06, .02], c0, 8, n=8)
        for k in range(13): q = k / 12; p = w * (1 - q) + (wt + V3(sg * span * .32, -.02, -.08)) * q; g.skin = 'w' + s if q < .5 else 'wt' + s; d = V3(sg * (q ** 2 * 1.4), -.10, -1 + q * .55); g.leaf(p, d, (0, 1, 0), (.46 + .34 * S(q * 2.4)) * L, .10, c0 if k % 2 else c1, c2, bend=.08, cup=.05, kind=CLOTH, wind=.05); g.leaf(p + V3(0, .03, .02), d, (0, 1, 0), .30 * L, .09, c1, lite(c1, .3), bend=.05, cup=.05, kind=CLOTH, wind=0) if k % 2 == 0 else None
        g.skin = 'leg' + s; l = H['leg' + s]; g.tube([l, l + V3(0, -.16, .04), l + V3(0, -.28, .08)], [.07, .045, .03], (c1, beak), 7, n=5); [g.tube([l + V3(0, -.28, .08), l + V3((k - 1) * .06, -.31, .16), l + V3((k - 1) * .08, -.38, .20)], [.022, .018, .003], beak, 5, n=5) for k in range(3)]
    g.skin = 'tail1'; [g.leaf(H['tail1'], (S(a), -.35, -1), (0, 1, 0), .55 * L, .10, c0, c2, bend=.05, kind=CLOTH, wind=.1) for a in np.linspace(-.6, .6, 6)]
def _owl(g, t, el):
    bird(g, t, OW, '#7fa6d9', '#d7e6fa', '#ffffff', '#5a6a8c', el=el); g.skin = 'head'; g.ball((0, 1.92, .12), (.25, .23, .22), ('#d7e6fa', '#ffffff'), 15, 10); [g.lathe([(.001, .03), (.09, .02), (.125, 0), (.13, -.02)], ('#fff', '#bcd4f2', '#8fb2e0'), 14, c=(0, 0, 0)) if False else g.ball((sg * .10, 1.95, .27), (.12, .12, .06), '#c4daf5', 12, 8) for sg in (-1, 1)]; eyes(g, t, (0, 1.95, .335), .10, .062, 0); g.spike((0, 1.90, .32), (0, -.6, 1), .035, .12, '#e8b45a', sides=6)
    for sg in (-1, 1): g.leaf((sg * .15, 2.08, .10), (sg * .5, 1, -.2), (0, 0, 1), .30 if el else .22, .06, '#7fa6d9', '#ffffff', kind=CLOTH, wind=0)
    adorn(g, t, (0, 2.12, .1), (0, 1, -.2), .34 if el else .22); g.skin = 'body'; adorn(g, t, (0, 1.55, .26), (0, 0, 1), .14)
SP['schneeeule'] = SP.get('schneeeule') or ('frost', OW, _owl, lambda: mixer('fly', 'body', 'head', wings=[('wL', 'wtL', 1), ('wR', 'wtR', -1)], tail=['tail1'], legs=[('legL', None, 0), ('legR', None, 0)], att=('lunge', 'shoot', 'roar'), flap=40, spd=.8, bob=.10))


# ================================================================ Glutschlund
SN = B(('body', 'root', (0, .25, -.05)), ('neck', 'body', (0, .34, .55)), ('head', 'neck', (0, .62, .78)), ('jaw', 'head', (0, .56, .90)), ('shell', 'body', (0, .55, -.15)), ('eyeL', 'head', (.10, .78, .84)), ('eyeR', 'head', (-.10, .78, .84)), ('tail1', 'body', (0, .14, -.70)))
@sp('magmaschnecke', 'glut', SN, lambda: mixer('slide', 'body', 'head', 'jaw', tents=[(['eyeL'], 1, .5), (['eyeR'], -1, .5), (['shell'], .2, .2)], tail=['tail1'], att=('lunge', 'shoot', 'slam'), spd=1.2))
def _(g, t, el):
    g.skin = ['tail1', 'body', 'neck', 'head']; g.tube([(0, .04, -1.05), (0, .14, -.70), (0, .20, -.1), (0, .22, .40), (0, .38, .62), (0, .66, .82)], [.03, .20, .30, .26, .19, .17], ('#7a3038', t.main, '#e8643a'), 14, n=17, squash=.85); g.surf([[(x * w * (1 + .10 * S(z * 14)), .02, z) for x in (-1, 0, 1)] for z, w in zip(np.linspace(-1.05, .62, 14), .36 * np.sin(np.linspace(.15, 2.8, 14)))], t.light, closed=False)
    g.skin = 'shell'; m = 26; Q = [V3(0, .62 + (.36 * (1 - q)) * S(-q * 14 + 1.2), -.18 + (.36 * (1 - q)) * C_(-q * 14 + 1.2)) + V3(.30 * q * (1 if q else 0), 0, 0) for q in np.linspace(0, .96, m)]
    for sg in (-1, 1): g.tube([q * V3(sg, 1, 1) for q in Q], np.linspace(.36, .05, m), lambda u, v, p: t.glow if abs(S(v * 60)) < .16 else mix(t.dark, t.steel, u), 11, n=36, kind=MATTE)
    y = 1.32 if el else 1.12; g.lathe([(.40, .72), (.30, .92), (.20, y), (.13, y - .02), (.08, y - .14)], (t.dark, t.steel, t.dark, t.glow, t.glow), 9, c=(0, 0, -.18), flat=True); g.ball((0, y - .04, -.18), (.13, .06, .13), t.glow, 9, 6, kind=GLOW, par=1.); [g.tube([(.13 * S(a), y, -.18 + .13 * C_(a)), (.24 * S(a), y - .22, -.18 + .24 * C_(a)), (.36 * S(a + .2), y - .46, -.18 + .36 * C_(a + .2))], [.04, .03, .012], t.glow, 6, n=7, kind=GLOW, par=.8) for a in (.3, 1.9, 3.5, 5.0)]; [adorn(g, t, (.40 * S(a), .66, -.18 + .40 * C_(a)), (S(a), .6, C_(a)), .26) for a in (1.2, 2.6, 4.3)]
    g.skin = 'head'; g.ball((0, .68, .86), (.17, .15, .17), '#e8643a', 12, 8); g.skin = 'jaw'; g.ball((0, .59, .95), (.13, .06, .13), '#7a3038', 10, 6); [g.spike((x, .61, 1.04 - abs(x) * .3), (0, 1, .1), .016, .07, '#fff3dc') for x in (-.07, 0, .07)]
    for s, sg in LR: g.skin = 'eye' + s; g.tube([(sg * .08, .74, .84), (sg * .12, .94, .90)], [.045, .032], '#e8643a', 7); g.ball((sg * .125, 1.0, .91), .068, '#1b1220', 10, 7); g.ball((sg * .125, 1.005, .945), (.045, .03, .045), t.glow, 9, 6, kind=GLOW, par=1.)


FT = hum(.62, .36, .10, .82, 1.06, 1.14, (.20, 1.0), (.32, .80, .02), (.36, .64, .16), .12); FT += [x for s, sg in LR for x in (('w' + s, 'chest', (sg * .10, 1.0, -.12)), ('wt' + s, 'w' + s, (sg * .52, 1.28, -.22)))] + [('tail1', 'hips', (0, .60, -.14)), ('tail2', 'tail1', (0, .46, -.44)), ('tail3', 'tail2', (0, .60, -.72))]
def wing_sheet(g, s, sg, root, tip, col, edge, rib, n=4, drop=.75, nm=('w', 'wt')):
    g.skin = [nm[0] + s, nm[1] + s]; root, tip = V3(*root), V3(*tip); F = []
    for k in range(n + 1): a = k / n; F.append(tip * (1 - a) + (root + V3(sg * .10, -drop, -.10)) * a + V3(sg * .10 * S(a * math.pi), -drop * .45 * S(a * math.pi) - .0, -.05))
    el_ = root * .45 + tip * .55 + V3(0, abs(tip[0] - root[0]) * .28, 0); g.tube([root, el_, tip], [.05, .035, .012], rib, 7, n=9)
    for k in range(n + 1): g.tube([el_, (el_ + F[k]) / 2 + V3(0, .03, 0), F[k]], [.024, .016, .004], rib, 5, n=5)
    for k in range(n): g.surf([[el_ + (F[k] - el_) * v, el_ + ((F[k] + F[k + 1]) / 2 + (el_ - F[k]) * .12 - el_) * v, el_ + (F[k + 1] - el_) * v] for v in np.linspace(.02, 1, 5)], (col, col, edge), closed=False, kind=CLOTH)
    g.surf([[el_ + (F[-1] - el_) * v, root + (F[-1] - root) * v] for v in np.linspace(.0, 1, 4)], (col, edge), closed=False, kind=CLOTH)
@sp('feuerteufel', 'glut', FT, lambda: [Clip(c.name, None, c.length, loop=c.loop, fn=(lambda f, c=c: {**{b: tuple(v[int(round(f * (len(v) - 1)))]) for b, v in c.tracks.items()}, 'wL': (0, 0, 22 * S(f * TAU * 3)), 'wR': (0, 0, -22 * S(f * TAU * 3)), 'wtL': (0, 0, 16 * S(f * TAU * 3 - .8)), 'wtR': (0, 0, -16 * S(f * TAU * 3 - .8)), 'tail1': (0, 14 * S(f * TAU), 0), 'tail2': (0, 18 * S(f * TAU - .8), 0), 'tail3': (0, 22 * S(f * TAU - 1.6), 0)})) for c in hum_c(.2)])
def _(g, t, el):
    H = H_(FT); r = '#d8412f'; g.skin = ['hips', 'chest']; g.loft([(0, .54, 0, .13, .11), (0, .70, 0, .12, .10), (0, .90, .01, .19, .14), (0, 1.03, 0, .12, .10)], (dark(r), r), 13); g.ball((0, .86, .10), (.12, .13, .06), t.light, 9, 7); g.skin = 'head'; g.ball((0, 1.24, .02), (.22, .20, .20), r, 15, 10, deform=lambda P: P * (1 - .3 * np.clip(-P[..., 1:2] / .2, 0, 1) * [1, 0, 0])); eyes(g, t, (0, 1.27, .185), .085, .046, 0); g.tube([(-.09, 1.16, .17), (0, 1.12, .20), (.09, 1.16, .17)], .014, '#3a1420', 5, n=7); [g.spike((sg * .05, 1.13, .195), (0, -1, .1), .013, .05, '#fff') for sg in (-1, 1)]
    for s, sg in LR:
        horn(g, t, (sg * .13, 1.38, .02), (sg * .7, .8, .1), .42 if el else .30, .05, sg); g.leaf((sg * .20, 1.25, .0), (sg, .25, -.2), (0, 0, 1), .26, .06, dark(r), r, kind=CLOTH, wind=0); g.skin = ['arm' + s, 'fore' + s, 'hand' + s]; g.tube([H['arm' + s], H['fore' + s], H['hand' + s]], [.055, .045, .055], (r, dark(r)), 8, n=8); g.skin = 'hand' + s; [g.spike(H['hand' + s] + V3((k - 1) * .03, -.02, .04), ((k - 1) * .3, -.5, 1), .016, .09, t.dark) for k in range(3)]
        g.skin = ['leg' + s, 'shin' + s]; g.tube([H['leg' + s], H['shin' + s] + V3(0, 0, .05), H['foot' + s]], [.09, .06, .04], (r, t.dark), 8, n=8); g.skin = 'foot' + s; g.lathe([(.07, -.10), (.055, -.02), (.04, .02)], t.dark, 8, c=H['foot' + s]); wing_sheet(g, s, sg, (sg * .10, 1.0, -.12), (sg * (1.15 if el else .95), 1.42, -.30), '#7a2230', t.glow, t.dark)
    g.skin = ['tail1', 'tail2', 'tail3']; g.tube([(0, .62, -.10), (0, .46, -.44), (0, .60, -.72), (0, .82, -.86)], [.05, .035, .028, .02], r, 7, n=10); g.skin = 'tail3'; [g.leaf((0, .82, -.86), (S(a) * .6, 1, C_(a) * .6), (0, 0, 1), .24, .08, t.accent, t.glow, kind=GLOW, wind=0) for a in (0, 2.1, 4.2)]
    g.skin = 'handR'; h = H['handR']; g.push(h, (1.1, 0, 0)); g.tube([(0, -.55, 0), (0, .62, 0)], .02, t.dark, 7); [g.tube([(0, .60, 0), (x, .68, 0), (x * .9, .98 - abs(x) * .5, 0)], [.022, .02, .003], t.glow, 6, n=7, kind=GLOW, par=.8) for x in (-.13, 0, .13)]; g.stack.pop()


RO = B(('body', 'root', (0, .55, 0)))
@sp('lavawalze', 'glut', RO, lambda: mixer('roll', 'body', att=('leap', 'spin', 'slam'), spd=.7))
def _(g, t, el):
    g.skin = 'body'; c = V3(0, .55, 0); g.ball(c, .40, t.glow, 14, 10, kind=GLOW, par=.8)
    for k in range(9):                                           # armour bands wrap the ball
        a = k * TAU / 9; P = [[c + V3(x * (1 - .28 * abs(math.cos(b)) * 0), (.49 + .06 * (1 - (x / .42) ** 2)) * math.cos(a + b) * math.sqrt(max(.02, 1 - (x / .52) ** 2)), (.49 + .06 * (1 - (x / .42) ** 2)) * S(a + b) * math.sqrt(max(.02, 1 - (x / .52) ** 2))) for x in np.linspace(-.46, .46, 9)] for b in np.linspace(-.28, .30, 5)]; g.surf(P, (t.dark, t.steel, t.dark), closed=False); n = V3(0, math.cos(a), S(a))
        for x in (-.26, 0, .26): g.spike(c + V3(x, 0, 0) + n * (.50 - abs(x) * .25), n + V3(x * 1.4, 0, 0), .06, .28 if el or x == 0 else .18, (t.dark, t.bone), sides=5, flat=True)
    for sg in (-1, 1): g.lathe([(.26, -.03), (.24, .06), (.10, .12), (.001, .12)], (t.dark, t.steel, t.metal), 12, c=(0, 0, 0)) if False else g.ball(c + V3(sg * .40, 0, 0), (.10, .22, .22), t.steel, 12, 8); g.push(c + V3(sg * .47, 0, 0), (0, sg * math.pi / 2, 0)); eyes(g, t, (0, .02, .02), .07, .045, 1); g.stack.pop()


# ================================================================ Pilzmoor
FR = B(('body', 'root', (0, .42, -.05)), ('jaw', 'body', (0, .46, .10)), ('tongue', 'jaw', (0, .46, .45)), *[x for s, sg in LR for x in (('bu' + s, 'body', (sg * .38, .36, -.28)), ('bl' + s, 'bu' + s, (sg * .56, .30, .10)), ('fu' + s, 'body', (sg * .34, .30, .30)))])
@sp('sumpfkroete', 'pilz', FR, lambda: mixer('hop', 'body', None, 'jaw', legs=[('buL', 'blL', 0), ('buR', 'blR', 0), ('fuL', None, 0), ('fuR', None, 0)], att=('shoot', 'leap', 'roar'), spd=.7, bob=.16))
def _(g, t, el):
    c, b = '#6f9a4a', '#e9dfae'; g.skin = 'body'; g.ball((0, .52, -.05), (.52, .34, .52), (b, c, dark(c, .85)), 20, 12, amp=.05, freq=4); [g.ball((sg * .24, .86, .22), (.15, .16, .15), c, 12, 8) for sg in (-1, 1)]; [g.ball((sg * .25, .89, .33), (.105, .11, .07), '#1a1426', 11, 8) for sg in (-1, 1)]; [g.ball((sg * .25, .89, .37), (.085, .035, .045), t.glow, 11, 7, kind=GLOW, par=1.) for sg in (-1, 1)]; [g.ball((.42 * S(a), .60 + .12 * C_(a * 2), -.05 + .42 * C_(a)), .055, dark(c, .75), 7, 5) for a in np.linspace(1, 5.3, 9)]
    mushroom(g, (0, .82, -.18), (0, 1, -.15), .75 if el else .55, t.accent, t.light, True, t.glow); mushroom(g, (.26, .76, -.30), (.5, 1, -.3), .42, t.main, t.light); mushroom(g, (-.26, .74, -.34), (-.5, 1, -.4), .36, '#4aa89a', t.light); g.surf([[(x, .60 - .06 * abs(x) * 2, .46 - x * x * .8) for x in np.linspace(-.40, .40, 9)], [(x, .575 - .06 * abs(x) * 2, .475 - x * x * .8) for x in np.linspace(-.40, .40, 9)]], '#3a4a2a', closed=False)
    g.skin = 'jaw'; g.ball((0, .44, .10), (.45, .15, .42), (lite(b, .1), b), 16, 8); g.skin = 'tongue'; g.tube([(0, .50, .30), (0, .50, .50), (.05, .40, .60)], [.08, .06, .07], t.accent, 8, n=6, squash=.5)
    for s, sg in LR:
        g.skin = ['bu' + s, 'bl' + s]; g.tube([(sg * .34, .40, -.30), (sg * .62, .42, -.08), (sg * .56, .10, -.32), (sg * .60, .05, .06)], [.16, .15, .08, .06], (c, dark(c, .85)), 9, n=11); g.skin = 'bl' + s; [g.tube([(sg * .60, .05, .02), (sg * (.60 + .10 * k), .03, .26)], [.04, .05], c, 6) for k in (-1, 0, 1)]; g.skin = 'fu' + s; g.tube([(sg * .32, .36, .28), (sg * .42, .18, .36), (sg * .36, .05, .42)], [.09, .07, .05], c, 8, n=7); [g.ball((sg * .36 + .06 * k, .035, .48), .035, c, 6, 4) for k in (-1, 0, 1)]


TR = B(('body', 'root', (0, 2.05, 0)), *[x for k in range(3) for a in [k * TAU / 3] for x in ((f'l{k}a', 'body', (.18 * S(a), 2.0, .18 * C_(a))), (f'l{k}b', f'l{k}a', (.75 * S(a), 1.55, .75 * C_(a))))], ('lamp', 'body', (0, 1.85, .0)))
@sp('sporenwanderer', 'pilz', TR, lambda: mixer('walk', 'body', legs=[('l0a', 'l0b', 0), ('l1a', 'l1b', .33), ('l2a', 'l2b', .66)], tents=[(['lamp'], 1, 1)], att=('slam', 'shoot', 'spin'), spd=1.3, bob=.16))
def _(g, t, el):
    g.skin = 'body'; k = 1.3 if el else 1.; g.lathe([(.20, 1.90), (.62 * k, 1.92), (.70 * k, 2.0), (.58 * k, 2.22), (.30 * k, 2.42), (.001, 2.50)], [t.glow, t.glow, t.main, t.main, lite(t.main, .15), lite(t.main, .3)], 22, mod=lambda f, a: 1 + .06 * S(a * 9)); [g.ball((.46 * k * S(a), 2.26 - .05 * (j % 2), .46 * k * C_(a)), (.08, .05, .08), t.glow, 8, 5, kind=GLOW, par=.5) for j, a in enumerate(np.linspace(0, TAU, 8)[:-1])]; g.ball((0, 1.96, 0), (.24, .20, .24), t.light, 13, 9); eyes(g, t, (0, 1.94, .24), .09, .042, 3); [g.leaf((.60 * k * S(a), 1.93, .60 * k * C_(a)), (0, -1, 0), (S(a), 0, C_(a)), .34 + .2 * (j % 2), .035, t.accent, t.glow, kind=CLOTH, wind=.6) for j, a in enumerate(np.linspace(0, TAU, 15)[:-1])]
    for j in range(3): a = j * TAU / 3; g.skin = [f'l{j}a', f'l{j}b']; e = V3(S(a), 0, C_(a)); P = [e * .15 + V3(0, 2.0, 0), e * .75 + V3(0, 1.60, 0), e * .85 + V3(0, .7, 0), e * .95]; g.tube(P, [.07, .06, .045, .02], (t.light, dark(t.light, .7)), 7, n=14); g.skin = f'l{j}b'; mushroom(g, e * .80 + V3(0, 1.1, 0), e + V3(0, .6, 0), .24, t.accent, t.light); g.ball(e * .95 + V3(0, .03, 0), (.09, .04, .09), t.wood, 8, 5)
    g.skin = 'lamp'; g.tube([(0, 1.85, 0), (0, 1.55, 0)], .012, t.dark, 5); g.lathe([(.05, 1.30), (.11, 1.34), (.12, 1.46), (.05, 1.56)], t.glow, 9, kind=GLOW, par=1.); [g.torus(.11, .014, t.metal, (0, y, 0), seg=12, kind=METAL) for y in (1.33, 1.47)]


WI = B(('body', 'root', (0, 1.0, 0)), ('head', 'body', (0, 1.55, .04)), ('hat', 'head', (0, 1.80, 0)), ('sk1', 'body', (0, .75, 0)), ('sk2', 'sk1', (0, .40, -.06)), ('pot', 'body', (0, .85, .62)), *[x for s, sg in LR for x in (('arm' + s, 'body', (sg * .18, 1.36, .02)), ('fore' + s, 'arm' + s, (sg * .34, 1.14, .16)))])
@sp('moorhexe', 'pilz', WI, lambda: mixer('float', 'body', 'head', arms=[('armL', 'foreL', 1), ('armR', 'foreR', -1)], tents=[(['sk1', 'sk2'], .5, 1), (['hat'], .4, .4), (['pot'], .3, .3)], att=('shoot', 'sweep', 'slam'), bob=.09))
def _(g, t, el):
    c = '#3f5a55'; g.skin = ['body', 'sk1', 'sk2']; g.lathe([(.05, .10), (.38, .22), (.33, .50), (.22, .80), (.15, 1.02), (.17, 1.22), (.16, 1.38), (.07, 1.46)], (dark(c), c, c, t.main), 18, mod=lambda f, a: 1 + (.12 * (1 - f)) * S(a * 7), kind=CLOTH); g.skin = 'body'; g.torus(.165, .02, t.metal, (0, 1.05, 0), seg=16, kind=METAL); [g.ball((.17 * S(a), 1.0, .17 * C_(a)), .035, t.glow, 7, 5, kind=GLOW, par=.6) for a in (0, .9, -.9)]; g.torus(.17, .05, t.cloth, (0, 1.42, 0), seg=16)
    g.skin = 'head'; sk = '#b9cf9a'; g.ball((0, 1.62, .04), (.15, .17, .15), sk, 13, 9); g.spike((0, 1.61, .17), (0, -.25, 1), .035, .15, sk, sides=6); eyes(g, t, (0, 1.655, .17), .06, .030, 1); [g.tube([(.13 * S(a), 1.72, -.02 + .10 * C_(a)), (.20 * S(a), 1.52, -.05 + .14 * C_(a)), (.17 * S(a + .1), 1.28, -.06 + .15 * C_(a))], [.05, .045, .005], (t.light, t.main), 6, n=8) for a in (1.5, 2.1, 2.7, 3.3, 3.9, 4.6)]
    g.skin = ['head', 'hat']; k = 1.25 if el else 1; g.lathe([(.40 * k, 1.72), (.42 * k, 1.74), (.19, 1.78), (.15, 1.94)], (t.dark, t.dark, t.main), 18, kind=CLOTH); g.tube([(0, 1.80, 0), (0, 2.02, -.02), (.05, 2.22, -.12), (.02, 2.28, -.30)], [.19, .12, .07, .01], (t.main, t.dark), 11, n=10, kind=CLOTH); g.torus(.175, .022, t.accent, (0, 1.83, 0), seg=16); g.skin = 'hat'; mushroom(g, (.13, 1.86, .08), (.6, 1, .3), .22, t.accent, t.light)
    for s, sg in LR: g.skin = ['arm' + s, 'fore' + s]; g.tube([(sg * .15, 1.36, .02), (sg * .34, 1.14, .16), (sg * .28, 1.08, .44)], [.065, .08, .10], (t.main, c), 9, n=9, kind=CLOTH); g.skin = 'fore' + s; g.ball((sg * .28, 1.08, .46), .05, sk, 8, 6); [g.spike((sg * .28 + (q - 1) * .025, 1.08, .49), ((q - 1) * .3, -.2, 1), .013, .09, sk) for q in range(3)]
    g.skin = 'pot'; g.ball((0, .78, .62), (.24, .20, .24), (t.dark, '#4a4a55'), 14, 9, kind=METAL); g.torus(.20, .03, '#4a4a55', (0, .92, .62), seg=16, kind=METAL); g.ball((0, .92, .62), (.185, .035, .185), t.glow, 12, 5, kind=GLOW, par=1.); [g.ball((.08 * S(j * 2), .97 + .07 * j, .62 + .08 * C_(j * 2)), .035 - .006 * j, t.glow, 7, 5, kind=GLOW, par=.8) for j in range(4)]


# ================================================================ Korallenriff
SH = B(('body', 'root', (0, 1.25, .10)), ('head', 'body', (0, 1.27, .55)), ('jaw', 'head', (0, 1.14, .62)), ('tail1', 'body', (0, 1.26, -.45)), ('tail2', 'tail1', (0, 1.28, -.90)), ('tail3', 'tail2', (0, 1.30, -1.25)), ('wL', 'body', (.28, 1.12, .20)), ('wR', 'body', (-.28, 1.12, .20)))
@sp('himmelshai', 'koralle', SH, lambda: mixer('swim', 'body', 'head', 'jaw', wings=[('wL', None, 1), ('wR', None, -1)], tail=['tail1', 'tail2', 'tail3'], att=('lunge', 'spin', 'leap'), flap=12, spd=.9, bob=.08, amp=1.2))
def _(g, t, el):
    top, bel = '#3f7fae', '#f0f8fa'; g.skin = ['tail3', 'tail2', 'tail1', 'body', 'head']; col = lambda u, v, p: bel if u > .52 and u < .98 and p[1] < 1.22 + .02 * S(p[2] * 8) else mix(top, t.main, v * .4)
    g.tube([(0, 1.31, -1.35), (0, 1.29, -.90), (0, 1.26, -.45), (0, 1.25, .10), (0, 1.27, .60), (0, 1.33, 1.02)], [.05, .13, .25, .34, .29, .05], col, 18, n=22, squash=1.05, up=(0, 1, 0)); g.skin = 'body'; g.surf([[(0, 1.55, .30 - .5 * u), (0, 1.60 + .42 * S(u * 2.2), .10 - .55 * u)] for u in np.linspace(0, 1, 6)], (top, dark(top)), closed=False); [g.tube([(sg * .30, 1.32 - .02, .34 - .07 * k), (sg * .31, 1.18, .32 - .07 * k)], .010, dark(top, .6), 4) for sg in (-1, 1) for k in range(3)]
    g.skin = 'head'; eyes(g, t, (0, 1.38, .80), .165, .040, 1); [g.spike((.17 * S(a), 1.17, .66 + .17 * C_(a)), (0, -1, .1), .022, .09, '#fff', sides=4) for a in np.linspace(-1.7, 1.7, 11)]; g.skin = 'jaw'; g.ball((0, 1.08, .66), (.19, .07, .24), (bel, '#a8404f'), 13, 7); [g.spike((.15 * S(a), 1.11, .67 + .19 * C_(a)), (0, 1, .1), .02, .08, '#fff', sides=4) for a in np.linspace(-1.6, 1.6, 9)]
    for s, sg in LR: g.skin = 'w' + s; g.surf([[V3(sg * .26, 1.14, .34) * (1 - v) + V3(sg * .92, .92, -.20) * v, V3(sg * .26, 1.10, -.02) * (1 - v) + V3(sg * .90, .92, -.26) * v] for v in np.linspace(0, 1, 6)], (top, dark(top)), closed=False)
    g.skin = 'tail3'; g.surf([[(0, 1.31, -1.26), (0, 1.31, -1.36)], [(0, 1.62, -1.46), (0, 1.56, -1.60)], [(0, 1.92, -1.72), (0, 1.90, -1.76)]], (top, dark(top)), closed=False); g.surf([[(0, 1.30, -1.26), (0, 1.30, -1.36)], [(0, 1.08, -1.42), (0, 1.12, -1.52)], [(0, .92, -1.60), (0, .94, -1.62)]], (top, dark(top)), closed=False)
    g.skin = 'body'; [adorn(g, t, (sg * .20, 1.52, .02 - .2 * k), (sg * .6, 1, -.2), .30 if el else .20) for sg in (-1, 1) for k in range(2)]; adorn(g, t, (0, 1.98 if False else 1.62, .24), (0, 1, .1), .22) if el else None


PF = B(('body', 'root', (0, 1.2, 0)), ('jaw', 'body', (0, 1.10, .40)), ('tail1', 'body', (0, 1.2, -.46)), ('wL', 'body', (.46, 1.2, .05)), ('wR', 'body', (-.46, 1.2, .05)))
@sp('kugelfisch', 'koralle', PF, lambda: mixer('float', 'body', None, 'jaw', wings=[('wL', None, 1), ('wR', None, -1)], tail=['tail1'], att=('lunge', 'spin', 'slam'), flap=26, bob=.12))
def _(g, t, el):
    c = '#ffb35a'; g.skin = 'body'; g.ball((0, 1.2, 0), (.47, .45, .47), ('#fff6e6', '#fff6e6', c, '#e8803a'), 20, 13); D = norm(np.random.default_rng(3).normal(size=(70, 3))); [g.spike(V3(0, 1.2, 0) + d * .45, d, .035, .26 if el else .17, (c, '#fff'), sides=5) for d in D if d[2] < .72]; [g.ball(V3(sg * .23, 1.32, .37), (.13, .14, .10), '#fff', 11, 8) for sg in (-1, 1)]; [g.ball(V3(sg * .24, 1.32, .445), (.075, .085, .05), t.dark, 10, 7) for sg in (-1, 1)]; [g.ball(V3(sg * .225, 1.36, .485), .02, '#fff', 6, 4, kind=GLOW) for sg in (-1, 1)]; g.torus(.09, .035, t.accent, (0, 1.12, .455), M=look((0, 0, 1)), seg=14)
    [g.ball((.43 * S(a), 1.45, .36 * C_(a) * .9), (.06, .03, .06), '#a8542a', 7, 4) for a in (1.4, 2.2, 3.1, 4.0, 4.9)]; g.skin = 'jaw'; g.ball((0, 1.10, .46), (.055, .04, .03), '#5a1f30', 8, 5)
    for s, sg in LR: g.skin = 'w' + s; [g.leaf((sg * .44, 1.2, .04), (sg, .7 - .45 * k, -.3), (0, 0, 1), .30, .08, t.accent, '#fff0d8', kind=CLOTH, wind=.2) for k in range(4)]
    g.skin = 'tail1'; [g.leaf((0, 1.2, -.42), (0, .7 - .35 * k, -1), (1, 0, 0), .42, .10, t.accent, '#fff0d8', kind=CLOTH, wind=.3) for k in range(5)]; g.skin = 'body'; adorn(g, t, (0, 1.62, -.05), (0, 1, 0), .42 if el else .26)


OC = B(('body', 'root', (0, .75, 0)), ('head', 'body', (0, .95, -.05)), *[x for k in range(8) for a in [k * TAU / 8 + .39] for x in ((f'a{k}0', 'body', (.22 * S(a), .55, .22 * C_(a))), (f'a{k}1', f'a{k}0', (.55 * S(a), .30, .55 * C_(a))), (f'a{k}2', f'a{k}1', (.90 * S(a), .14, .90 * C_(a))))])
@sp('oktopus', 'koralle', OC, lambda: mixer('walk', 'body', 'head', tents=[([f'a{k}0', f'a{k}1', f'a{k}2'], S(k * TAU / 8 + .39), C_(k * TAU / 8 + .39)) for k in range(8)], att=('slam', 'spin', 'shoot'), spd=1., amp=1.6, bob=.1))
def _(g, t, el):
    c = '#d8567a'; g.skin = ['body', 'head']; g.ball((0, .66, 0), (.34, .24, .32), c, 16, 9); g.ball((0, 1.18, -.12), (.42, .48, .46), (c, lite(c, .15)), 18, 12, amp=.06, deform=lambda P: P + np.stack([P[..., 0] * 0, P[..., 0] * 0, -.25 * np.clip(P[..., 1], 0, 1)], -1)); g.skin = 'head'; eyes(g, t, (0, .92, .33), .19, .075, 1); [g.ball((sg * .20, .99, .30), (.13, .05, .10), dark(c, .85), 10, 6, ) for sg in (-1, 1)]; [g.ball((.36 * S(a), 1.3 + .1 * C_(3 * a), -.2 + .36 * C_(a)), (.06, .05, .06), lite(c, .4), 7, 5) for a in np.linspace(1.4, 4.9, 7)]
    g.lathe([(.30, 1.52), (.33, 1.58), (.30, 1.62)], t.metal, 14, c=(0, 0, -.28), kind=METAL); [g.spike((.29 * S(a), 1.60, -.28 + .29 * C_(a)), (S(a) * .3, 1, C_(a) * .3), .05, .30 if el else .18, t.metal, sides=4, kind=METAL) for a in np.linspace(0, TAU, 8)[:-1]]
    for k in range(8):
        a = k * TAU / 8 + .39; e = V3(S(a), 0, C_(a)); g.skin = ['body', f'a{k}0', f'a{k}1', f'a{k}2']; P = [e * .16 + V3(0, .62, 0), e * .55 + V3(0, .32, 0), e * .90 + V3(0, .10, 0), e * 1.18 + V3(0, .14, 0) + V3(C_(a), 0, -S(a)) * .12, e * 1.22 + V3(0, .34, 0) + V3(C_(a), 0, -S(a)) * .05]; g.tube(P, [.14, .10, .07, .045, .012], (c, c, lite(c, .2)), 9, n=17); Q = smooth_path(P, 12); g.skin = f'a{k}2'; [g.ball(Q[j] - V3(0, .05, 0) * (1 - j / 14), .03 - .0015 * j, '#ffd9cf', 6, 4) for j in range(5, 11)]
        if k in (0, 7) and el: g.skin = f'a{k}2'; g.push(P[-1], (.3, a, 0), .8); Wp.schwert(g, t); g.stack.pop()


# ================================================================ Dünenruinen
SK = B(('body', 'root', (0, .42, 0)), ('head', 'body', (0, .42, .42)), *[(f'tail{k + 1}', f'tail{k}' if k else 'body', p) for k, p in enumerate(((0, .52, -.50), (0, .78, -.86), (0, 1.18, -.96), (0, 1.52, -.78), (0, 1.66, -.44)))], *[x for s, sg in LR for x in (('arm' + s, 'body', (sg * .28, .44, .40)), ('fore' + s, 'arm' + s, (sg * .62, .50, .62)), ('pin' + s, 'fore' + s, (sg * .56, .52, .98)), *[y for k in range(4) for y in ((f'l{k}{s}', 'body', (sg * .28, .40, .26 - .18 * k)), (f'm{k}{s}', f'l{k}{s}', (sg * .66, .52, .38 - .27 * k)))])])
def scorp_c():
    c = mixer('crawl', 'body', 'head', legs=[(f'l{k}{s}', f'm{k}{s}', (k % 2) * .5 + (0 if s == 'L' else .5)) for k in range(4) for s in 'LR'], arms=[('armL', 'foreL', 1), ('armR', 'foreR', -1)], tail=['tail1', 'tail2', 'tail3', 'tail4', 'tail5'], att=('tail', 'sweep', 'shoot'), spd=.45, amp=.35); return c
@sp('skorpion', 'duene', SK, scorp_c)
def _(g, t, el):
    H = H_(SK); c, d = '#c98a3f', '#7a4a2a'; g.skin = 'body'; [g.ball((0, .44, .30 - .19 * k), (.34 - .035 * k, .17 - .012 * k, .17), (d, c, lite(c, .15)), 15, 8, kind=METAL if el else MATTE) for k in range(5)]; [g.ball((0, .60 - .02 * k, .24 - .19 * k), (.07, .03, .06), t.accent, 8, 5, kind=CRYSTAL) for k in range(4)]; g.skin = 'head'; g.ball((0, .45, .48), (.24, .14, .16), (d, c), 13, 8); eyes(g, t, (0, .53, .60), .07, .032, 3); [g.spike((sg * .06, .40, .60), (-sg * .2, -.4, 1), .03, .13, d) for sg in (-1, 1)]
    P = [H[f'tail{k}'] for k in range(1, 6)] + [V3(0, 1.62, -.10)]
    for k in range(5): g.skin = f'tail{k + 1}'; m = (P[k] + P[k + 1]) / 2; g.push(m, R=look(P[k + 1] - P[k])); g.ball((0, 0, 0), (.13 - .012 * k, .24 - .01 * k, .13 - .012 * k), (d, c, d), 11, 8, kind=METAL if el else MATTE); g.stack.pop()
    g.skin = 'tail5'; g.ball((0, 1.62, -.10), (.12, .12, .15), t.glow, 10, 7, kind=GLOW, par=.9); g.tube([(0, 1.62, .0), (0, 1.60, .16), (0, 1.42, .24)], [.07, .045, .004], d, 7, n=8)
    for s, sg in LR:
        g.skin = ['arm' + s, 'fore' + s]; g.tube([H['arm' + s], H['fore' + s], H['pin' + s] - V3(0, 0, .16)], [.08, .085, .08], (c, lite(c, .1)), 9, n=8); f = H['pin' + s] - V3(0, 0, .12); g.skin = 'fore' + s; g.ball(f, (.13, .11, .18), c, 12, 8); g.tube([f + V3(sg * .06, 0, .10), f + V3(sg * .10, 0, .34), f + V3(-sg * .03, .02, .50)], [.07, .05, .004], (c, d), 8, n=8); g.skin = 'pin' + s; g.tube([f + V3(-sg * .06, 0, .10), f + V3(-sg * .10, 0, .28), f + V3(-sg * .02, .02, .42)], [.05, .04, .004], (c, d), 8, n=8)
        for k in range(4): g.skin = [f'l{k}{s}', f'm{k}{s}']; a, b = H[f'l{k}{s}'], H[f'm{k}{s}']; g.tube([a, b, V3(sg * .92, 0, b[2] * 1.5)], [.05, .042, .005], (c, d), 7, n=9)


AN = hum(1.05, .56, .10, 1.30, 1.66, 1.76, (.27, 1.58), (.37, 1.28, -.02), (.40, 1.0, .08), .12)
@sp('schakalwaechter', 'duene', AN, lambda: hum_c(.7))
def _(g, t, el):
    H = H_(AN); sk = '#3a3340'; go, bl = t.metal, t.accent; g.skin = ['hips', 'chest']; g.loft([(0, 1.0, 0, .15, .12), (0, 1.15, 0, .13, .10), (0, 1.38, .01, .22, .14), (0, 1.55, 0, .25, .13), (0, 1.68, 0, .08, .08)], (dark(sk), sk), 15); g.skin = 'chest'; [g.torus(.20 + .035 * k, .022, [go, bl, go][k], (0, 1.60 - .035 * k, .01), M=np.diag([1, 1, .66]), seg=20, kind=METAL) for k in range(3)]; g.ball((0, 1.46, .145), (.06, .07, .03), t.glow, 9, 7, kind=GLOW, par=1.)
    g.skin = 'hips'; g.lathe([(.16, 1.08), (.17, 1.0), (.26, .62)], (go, t.cloth, t.light), 16, mod=lambda f, a: 1 + .05 * S(a * 12), kind=CLOTH, caps=(0, 0)); g.torus(.165, .025, go, (0, 1.07, 0), seg=16, kind=METAL); g.leaf((0, 1.05, .16), (0, -1, .15), (0, 0, 1), .52, .085, bl, go, bend=0, kind=CLOTH, wind=.3)
    g.skin = 'head'; g.ball((0, 1.84, .02), (.13, .14, .14), sk, 13, 9); g.tube([(0, 1.85, .08), (0, 1.80, .26), (0, 1.77, .38)], [.10, .06, .03], (sk, lite(sk, .1)), 10, n=7); g.ball((0, 1.785, .39), .028, '#15101c', 7, 5); eyes(g, t, (0, 1.875, .14), .06, .026, 0); [g.surf([[(sg * (.13 + .03 * v), 1.90 - .42 * v, .03 + .08 * u) for u in (-1, 0, 1)] for v in np.linspace(0, 1, 7)], lambda u, v, p: go if int(v * 9) % 2 else bl, closed=False) for sg in (-1, 1)]; g.torus(.135, .02, go, (0, 1.93, .02), M=rot(-.2), seg=16, kind=METAL)
    for s, sg in LR:
        g.leaf((sg * .08, 1.94, -.01), (sg * .22, 1, -.08), (0, 0, 1), .42 if el else .34, .062, sk, dark(sk), bend=0, kind=MATTE); g.skin = 'arm' + s; g.ball(H['arm' + s] + V3(sg * .03, .02, 0), (.11, .09, .11), go, 11, 7, kind=METAL); g.skin = ['arm' + s, 'fore' + s, 'hand' + s]; g.tube([H['arm' + s], H['fore' + s], H['hand' + s]], [.065, .05, .045], sk, 9, n=9); g.skin = 'fore' + s; g.torus(.055, .02, go, H['fore' + s] * .3 + H['hand' + s] * .7, seg=10, kind=METAL); g.skin = 'hand' + s; g.ball(H['hand' + s], .055, sk, 8, 6)
        g.skin = ['leg' + s, 'shin' + s]; g.tube([H['leg' + s], H['shin' + s], H['foot' + s]], [.095, .065, .05], sk, 9, n=9); g.skin = 'shin' + s; g.lathe([(.07, .16), (.078, .40), (.06, .52)], go, 10, c=(H['shin' + s][0], 0, 0), kind=METAL); g.skin = 'foot' + s; g.ball(H['foot' + s] + V3(0, -.05, .06), (.06, .05, .14), sk, 9, 6)
    g.skin = 'handR'; g.push(H['handR'], (1.2, 0, 0)); (Wp.sense if el else Wp.speer)(g, t); g.stack.pop()


SW = B(*[(f's{k}', f's{k - 1}' if k else 'root', (0, .35 + .38 * k, -.02 * k * k + .05 * k)) for k in range(6)], *[(f'm{k}', 's5', (.30 * S(k * TAU / 5), 2.45, .30 * C_(k * TAU / 5) - .15)) for k in range(5)])
@sp('sandwurm', 'duene', SW, lambda: mixer('float', 's0', 's4', None, tents=[(['s1', 's2', 's3', 's4'], .7, 1)] + [([f'm{k}'], S(k * TAU / 5), C_(k * TAU / 5)) for k in range(5)], att=('lunge', 'slam', 'spin'), bob=.0, amp=.8, spd=1.1))
def _(g, t, el):
    c, d = '#d99a5a', '#8a4a3a'; g.skin = [f's{k}' for k in range(6)]; g.tube([(0, -.5, -.02)] + [(0, .35 + .38 * k, -.02 * k * k + .05 * k) for k in range(6)] + [(0, 2.5, -.18)], np.array([.44, .46, .43, .40, .37, .35, .36, .38]), lambda u, v, p: mix(c, d, .85) if (v * 13) % 1 < .22 else mix(t.light, c, min(1, abs(u - .25) * 4)), 18, n=34, up=(0, 0, 1)); Q = smooth_path([(0, .35 + .38 * k, -.02 * k * k + .05 * k) for k in range(6)], 9)
    for q in Q[1:8]: [g.spike(q + V3(S(a), 0, C_(a)) * .36, (S(a), .5, C_(a)), .055, .22 if el else .14, (d, t.bone), sides=5) for a in (1.6, 2.6, 3.7, 4.7)]
    g.skin = 's5'; g.ball((0, 2.50, -.16), (.30, .08, .30), '#3a1420', 14, 6); [g.spike((.27 * S(a), 2.52, -.16 + .27 * C_(a)), (-S(a) * .6, 1, -C_(a) * .6), .03, .13, '#fff', sides=4) for a in np.linspace(0, TAU, 15)[:-1]]; g.ball((0, 2.48, -.16), (.14, .10, .14), t.glow, 10, 6, kind=GLOW, par=.8)
    for k in range(5): a = k * TAU / 5; e = V3(S(a), 0, C_(a)); g.skin = f'm{k}'; b = V3(0, 2.44, -.16) + e * .32; g.tube([b, b + e * .18 + V3(0, .26, 0), b - e * .02 + V3(0, .56, 0)], [.15, .11, .006], (c, d), 9, n=9, squash=.6, up=e); [g.spike(b + e * .10 + V3(0, .16 + .11 * j, 0) - e * .07, -e + V3(0, .3, 0), .025, .10, '#fff', sides=4) for j in range(3)]


# ================================================================ Sturmklippen
TB = B(('body', 'root', (0, 1.7, 0)), ('head', 'body', (0, 2.05, .26)), ('jaw', 'head', (0, 2.06, .42)), ('tail1', 'body', (0, 1.48, -.26)), *[x for s, sg in LR for x in (('w' + s, 'body', (sg * .26, 1.88, 0)), ('wt' + s, 'w' + s, (sg * 1.15, 2.10, -.04)), ('leg' + s, 'body', (sg * .15, 1.40, .08)))])
@sp('donnervogel', 'sturm', TB, lambda: mixer('fly', 'body', 'head', 'jaw', wings=[('wL', 'wtL', 1), ('wR', 'wtR', -1)], tail=['tail1'], legs=[('legL', None, 0), ('legR', None, 0)], att=('lunge', 'roar', 'spin'), flap=36, spd=.75, bob=.14))
def _(g, t, el):
    bird(g, t, TB, '#2d3a66', '#4f66a3', t.accent, '#ffd06a', 1.45, 1.9); g.skin = ['body', 'head']; g.tube([(0, 1.86, .10), (0, 2.02, .22), (0, 2.12, .32)], [.20, .15, .14], ('#4f66a3', '#eef2ff'), 11, n=7); fur(g, (0, 1.98, .18), (.18, .18, .18), 130, .20, '#dfe7ff', '#ffffff', .04, (0, -.8, -.3)); g.skin = 'head'; g.ball((0, 2.14, .34), (.15, .14, .17), '#eef2ff', 13, 9); eyes(g, t, (0, 2.18, .45), .095, .034, 1); g.tube([(0, 2.14, .46), (0, 2.13, .64), (0, 2.03, .72)], [.08, .055, .004], '#ffd06a', 8, n=8); g.skin = 'jaw'; g.tube([(0, 2.08, .44), (0, 2.05, .60)], [.05, .008], '#e8a840', 7)
    g.skin = 'head'; [g.leaf((0, 2.24 - .03 * abs(k), .28 - .03 * abs(k)), (k * .22, .8, -.8), (0, 0, 1), (.55 if el else .40) - .05 * abs(k), .055, '#4f66a3', t.accent, bend=.2, kind=CLOTH, wind=.2) for k in range(-2, 3)]
    for s, sg in LR: g.skin = 'wt' + s; z = [(sg * 1.2, 2.14, .02), (sg * 1.36, 2.30, .02), (sg * 1.33, 2.16, .02), (sg * 1.56, 2.34, .02)]; g.tube(z, [.022, .018, .015, .003], t.glow, 5, n=4, kind=GLOW, par=1.)


RA = B(*[(n, p, tuple(np.array(h) * [1.1, 1.0, 1.0])) for n, p, h in Q1[1:]])
@sp('sturmwidder', 'sturm', RA, wolf_c)
def _(g, t, el):
    c = '#8c99bd'; g.skin = ['hips', 'spine', 'chest', 'neck']; g.tube([(0, .95, -.78), (0, .98, -.50), (0, .97, -.05), (0, 1.02, .36), (0, 1.16, .58), (0, 1.26, .72)], [.18, .32, .33, .36, .25, .18], (c, lite(c, .1)), 14, n=15)
    rnd = np.random.default_rng(4)                               # cloud wool
    for _ in range(46): d = norm(rnd.normal(size=3)); q = rnd.uniform(-.70, .52); g.ball((d[0] * .34, 1.04 + abs(d[1]) * .26 - .06, q), rnd.uniform(.12, .21), ('#aab6d6', '#f2f5ff'), 8, 6)
    g.skin = 'head'; g.tube([(0, 1.30, .66), (0, 1.34, .82), (0, 1.20, 1.04), (0, 1.13, 1.12)], [.15, .165, .10, .07], ('#4a5378', '#5c678f'), 12, n=9); eyes(g, t, (0, 1.35, .95), .105, .034, 1); g.box((.22, .18, .05), t.metal, (0, 1.42, .90), .03, (-.6, 0, 0), kind=METAL)
    k_ = 1.25 if el else 1.
    for s, sg in LR:
        P = [V3(sg * .10, 1.44, .74) + V3(sg * (.10 + .34 * q), .26 * k_ * S(q * 6.6 + .9) * (1 - .35 * q) - .10, -.26 * k_ * C_(q * 6.6 + .9) * (1 - .35 * q) - .02) for q in np.linspace(0, 1, 12)]; g.tube(P, np.linspace(.13, .02, 12) * k_, lambda u, v, p: t.glow if (v * 11) % 1 < .16 else mix(t.metal, t.steel, v), 10, n=30, kind=METAL); g.leaf((sg * .15, 1.34, .72), (sg, -.3, -.2), (0, 0, 1), .22, .05, '#4a5378', '#8c99bd', kind=CLOTH, wind=0)
    g.skin = 'jaw'; g.tube([(0, 1.18, .84), (0, 1.08, 1.02)], [.08, .05], '#4a5378', 8); quad_legs(g, t, RA, .11, ('#5c678f', '#4a5378', '#39405f'), hoof=True); g.skin = 'tail1'; [g.ball((0, 1.02 - .04 * k, -.84 - .10 * k), .12 - .02 * k, '#f2f5ff', 8, 6) for k in range(3)]


DJ = B(('body', 'root', (0, 1.55, 0)), ('head', 'body', (0, 2.02, .04)), ('t1', 'body', (0, 1.15, 0)), ('t2', 't1', (0, .72, 0)), ('t3', 't2', (0, .32, 0)), *[x for s, sg in LR for x in (('arm' + s, 'body', (sg * .40, 1.84, 0)), ('fore' + s, 'arm' + s, (sg * .62, 1.46, .08)), ('hand' + s, 'fore' + s, (sg * .56, 1.20, .36)))])
def djinn_c():
    c = mixer('float', 'body', 'head', arms=[('armL', 'foreL', 1), ('armR', 'foreR', -1)], tents=[(['t1', 't2', 't3'], 1, .6)], att=('flail', 'spin', 'shoot'), bob=.1)
    for x in c:
        n = len(x.times)
        for k, b in enumerate(('t1', 't2', 't3')): v = x.tracks.setdefault(b, np.zeros((n, 6))); v[:, 1] += np.linspace(0, 360 * round(max(1, x.length * (1.2 + .6 * k))), n)
    return c
@sp('wolkendschinn', 'sturm', DJ, djinn_c)
def _(g, t, el):
    H = H_(DJ); c = '#7f93d6'; g.skin = ['body', 't1']; g.loft([(0, 1.18, 0, .22, .18), (0, 1.36, 0, .24, .18), (0, 1.62, .01, .40, .25), (0, 1.86, 0, .38, .22), (0, 2.0, 0, .12, .11)], ('#5a6cb0', c, lite(c, .1)), 16); g.torus(.235, .05, t.accent, (0, 1.30, 0), M=np.diag([1, 1, .8]), seg=18, kind=METAL); g.skin = 'body'; adorn(g, t, (0, 1.68, .24), (0, 0, 1), .20); [g.surf([[(sg * (.14 + .22 * u), 1.94 - .5 * v + .06 * u, .20 * C_(u * 1.4) + .06) for u in np.linspace(0, 1, 5)] for v in np.linspace(0, 1, 5)], (t.dark, t.main), closed=False, kind=CLOTH) for sg in (-1, 1)]
    for k, (y0, y1, r0, r1) in enumerate(((1.24, .82, .24, .34), (.90, .45, .34, .26), (.50, .0, .27, .05))):   # tornado
        g.skin = f't{k + 1}'; g.lathe([(r0 * .8, y0), (r0, y0 - .08), ((r0 + r1) / 2 * 1.08, (y0 + y1) / 2), (r1, y1)], ('#c9d5f7', '#8fa3dc', '#eef2ff'), 18, mod=lambda f, a, k=k: 1 + .10 * S(a * 3 + f * 6 + k), kind=CLOTH); [g.tube([(r * S(a + q), y0 + (y1 - y0) * (.2 + .2 * j) - .06 * q, r * C_(a + q)) for q in np.linspace(0, 3.4, 9) for r in [((r0 * (1 - .25 * j) + r1 * .25 * j) * 1.22)]], [.004, .04, .004], '#ffffff', 5, n=14) for j, a in enumerate((0, 2.1, 4.2))]
    g.skin = 'head'; g.ball((0, 2.14, .04), (.17, .19, .17), (c, lite(c, .12)), 14, 10); eyes(g, t, (0, 2.17, .185), .07, .034, 1); g.tube([(-.10, 2.06, .17), (0, 2.04, .20), (.10, 2.06, .17)], [.004, .03, .004], '#eef2ff', 6, n=7); g.spike((0, 2.02, .15), (0, -1, .3), .06, .26, '#eef2ff', sides=7); [g.ball((.15 * S(a), 2.30 + .05 * C_(a * 2), .02 + .15 * C_(a)), .11, '#eef2ff', 9, 6) for a in np.linspace(0, TAU, 7)[:-1]]; g.lathe([(.12, 2.36), (.15, 2.46), (.05, 2.60), (.001, 2.66)], t.metal, 12, kind=METAL); [horn(g, t, (sg * .14, 2.28, .04), (sg, .6, 0), .36, .04, sg) for sg in (-1, 1)] if el else None
    for s, sg in LR: g.skin = ['arm' + s, 'fore' + s, 'hand' + s]; g.tube([H['arm' + s], H['fore' + s], H['hand' + s]], [.15, .12, .10], (c, lite(c, .1)), 11, n=9); g.skin = 'fore' + s; g.torus(.115, .035, t.metal, H['fore' + s] * .35 + H['hand' + s] * .65, M=look(H['hand' + s] - H['fore' + s]), seg=13, kind=METAL); g.skin = 'hand' + s; g.ball(H['hand' + s] + V3(0, 0, .04), .12, c, 10, 7); [g.ball(H['hand' + s] + V3((k - 1) * .06, .02, .14), .045, lite(c, .1), 7, 5) for k in range(3)]; g.ball(H['hand' + s] + V3(0, .16, .10), .07, t.glow, 8, 6, kind=GLOW, par=1.)


# ================================================================ Uhrwerkstadt
CS = B(('body', 'root', (0, .95, 0)), ('gun', 'body', (0, 1.30, 0)), ('key', 'body', (0, 1.15, -.42)), *[x for i, (sx, sz) in enumerate(((1, 1), (-1, 1), (1, -1), (-1, -1))) for x in ((f'l{i}a', 'body', (sx * .30, .95, sz * .26)), (f'l{i}b', f'l{i}a', (sx * .72, 1.20, sz * .60)))])
def cspider_c():
    c = mixer('walk', 'body', 'gun', legs=[(f'l{i}a', f'l{i}b', [0, .5, .5, 0][i]) for i in range(4)], att=('shoot', 'spin', 'leap'), spd=.7)
    for x in c: x.tracks['key'] = np.stack([np.zeros(len(x.times)), np.zeros(len(x.times)), np.linspace(0, 360 * max(1, round(x.length * 1.5)), len(x.times)), *np.zeros((3, len(x.times)))], 1)
    return c
@sp('uhrwerkspinne', 'uhrwerk', CS, cspider_c)
def _(g, t, el):
    m, s_ = t.metal, t.steel; g.skin = 'body'; g.lathe([(.18, .72), (.38, .80), (.44, .95), (.40, 1.10), (.20, 1.20)], (dark(m, .7), m, lite(m, .15)), 12, flat=True, kind=METAL); g.torus(.44, .035, t.dark, (0, .95, 0), seg=20, kind=METAL); [g.ball((.445 * S(a), .95, .445 * C_(a)), .035, s_, 7, 5, kind=METAL) for a in np.linspace(0, TAU, 9)[:-1]]; g.gear((0, .95, .43), .20, .03, s_, 10, M=look((0, 0, 1))); g.ball((0, .95, .46), .075, t.glow, 10, 7, kind=GLOW, par=1.)
    g.skin = 'gun'; g.ball((0, 1.30, 0), (.24, .17, .24), (m, lite(m, .2)), 13, 8, kind=METAL); eyes(g, t, (0, 1.36, .20), .09, .038, 4 if el else 0)
    for x in ((-.11, .11) if el else (0,)): g.tube([(x, 1.30, .15), (x, 1.33, .62)], [.075, .065], t.dark, 11, kind=METAL); [g.torus(.078, .018, m, (x, 1.30 + .03 * q, .15 + .47 * q), M=look((0, .06, 1)), seg=12, kind=METAL) for q in (.2, .6, 1.)]; g.ball((x, 1.335, .62), (.05, .05, .02), t.glow, 8, 5, kind=GLOW, par=1.)
    g.tube([(.12, 1.42, -.10), (.12, 1.66, -.12)], [.04, .05], t.dark, 8, kind=METAL); g.skin = 'key'; g.tube([(0, 1.12, -.38), (0, 1.12, -.60)], .03, m, 7, kind=METAL); [g.torus(.10, .028, m, (sg * .11, 1.12, -.64), M=look((0, 0, 1)), seg=14, kind=METAL) for sg in (-1, 1)]
    for i, (sx, sz) in enumerate(((1, 1), (-1, 1), (1, -1), (-1, -1))): a, b, e = V3(sx * .30, .95, sz * .26), V3(sx * .72, 1.20, sz * .60), V3(sx * 1.0, .0, sz * .86); g.skin = f'l{i}a'; g.tube([a, b], [.06, .045], m, 6, flat=True, kind=METAL); g.ball(b, .085, s_, 9, 6, kind=METAL); g.gear(b + V3(0, 0, sz * .07), .10, .015, t.dark, 7, M=look((0, 0, 1))); g.skin = f'l{i}b'; g.tube([b, b * .35 + e * .65], [.055, .07], t.dark, 6, flat=True, kind=METAL); g.spike(b * .35 + e * .65, e - b, .065, .47, s_, sides=5, kind=METAL, flat=True)


KW = B(('body', 'root', (0, .55, 0)), ('gun', 'body', (0, .98, -.05)), ('barrel', 'gun', (0, 1.10, .20)), ('whL', 'root', (.52, .42, .0)), ('whR', 'root', (-.52, .42, .0)), ('whB', 'root', (0, .22, -.62)))
@sp('kanonenwagen', 'uhrwerk', KW, lambda: mixer('wheel', 'body', 'gun', wheels=['whL', 'whR', 'whB'], arms=[('barrel', None, 0)], att=('shoot', 'lunge', 'slam'), spd=.9))
def _(g, t, el):
    m, s_, w = t.metal, t.steel, t.wood; g.skin = 'body'; g.box((.72, .34, .98), (dark(w, .8), w), (0, .58, -.10), .05); [g.box((.78, .07, .10), m, (0, y, z), .02, kind=METAL) for y, z in ((.44, .32), (.72, .32), (.44, -.52), (.72, -.52))]; g.box((.60, .20, .12), s_, (0, .52, .44), .04, kind=METAL); [g.spike((x, .50, .48), (0, 0, 1), .06, .26 if el else .18, s_, sides=5, kind=METAL, flat=True) for x in (-.22, 0, .22)]; g.tube([(.24, .74, -.46), (.24, 1.20, -.52)], [.07, .09], t.dark, 9, kind=METAL); g.torus(.095, .022, m, (.24, 1.20, -.52), seg=12, kind=METAL)
    g.skin = 'gun'; g.lathe([(.30, .76), (.32, .88), (.26, 1.02)], (t.dark, m), 14, kind=METAL); [g.box((.07, .40, .30), m, (sg * .22, 1.05, .0), .03, kind=METAL) for sg in (-1, 1)]; g.skin = 'barrel'; k = 1.2 if el else 1; g.push((0, 1.12, -.08), R=look((0, .14, 1))); g.lathe([(.10, -.28), (.21 * k, -.18), (.22 * k, .06), (.17 * k, .34), (.15 * k, .72), (.20 * k, .76), (.20 * k, .84), (.12, .84), (.11, .60)], (t.dark, m, m, lite(m, .1), m, t.dark, t.dark, t.glow, t.glow), 16, kind=METAL); [g.torus(q[0] * k, .02, s_, (0, q[1], 0), seg=16, kind=METAL) for q in ((.225, -.05), (.19, .28))]; [g.ball((sg * .10, .12, .19 * k), (.06, .05, .03), '#fff3dc', 8, 6) for sg in (-1, 1)]; [g.ball((sg * .10, .13, .215 * k), (.03, .035, .02), t.glow, 7, 5, kind=GLOW, par=1.) for sg in (-1, 1)]; g.stack.pop()
    for nm, c, r, th in (('whL', (.52, .42, 0), .42, .06), ('whR', (-.52, .42, 0), .42, .06), ('whB', (0, .22, -.62), .22, .05)): g.skin = nm; M = look((1, 0, 0)); g.torus(r - .05, .055, w, c, M=M, seg=22); g.torus(r - .01, .022, s_, c, M=M, seg=22, kind=METAL); g.ball(c, .09, m, 9, 6, kind=METAL); [g.tube([c, V3(*c) + V3(0, S(a), C_(a)) * (r - .06)], .028, w, 5) for a in np.linspace(0, TAU, 9)[:-1]]


BA = B(('body', 'root', (0, 1.15, 0)), ('head', 'body', (0, 1.62, 0)), ('skirt', 'body', (0, 1.05, 0)), ('leg', 'body', (0, 1.0, 0)), ('kick', 'body', (.06, 1.0, 0)), *[x for s, sg in LR for x in (('arm' + s, 'body', (sg * .16, 1.46, 0)), ('fore' + s, 'arm' + s, (sg * .44, 1.52, .10)))])
def balle_c():
    c = mixer('float', 'body', 'head', arms=[('armL', 'foreL', 1), ('armR', 'foreR', -1)], tents=[(['skirt'], .3, .3)], att=('spin', 'sweep', 'leap'), bob=.03, spd=.8); m = c[1]; m.tracks['root'] = np.stack([np.zeros(len(m.times)), np.linspace(0, 360, len(m.times)), *np.zeros((4, len(m.times)))], 1); m.tracks['body'][:] = 0; return c
@sp('ballerina', 'uhrwerk', BA, balle_c)
def _(g, t, el):
    H = H_(BA); p, r = '#fbeee2', '#d8566a'; g.skin = 'body'; g.lathe([(.10, 1.05), (.085, 1.14), (.13, 1.34), (.12, 1.44), (.045, 1.50), (.04, 1.56)], (r, r, r, p, p), 13); g.ball((0, 1.14, 0), .095, t.metal, 10, 7, kind=METAL); g.gear((0, 1.30, -.13), .10, .02, t.metal, 8, M=look((0, 0, 1))); g.tube([(0, 1.30, -.12), (0, 1.30, -.26)], .018, t.metal, 6, kind=METAL); [g.torus(.06, .016, t.metal, (sg * .065, 1.30, -.28), M=look((0, 0, 1)), seg=12, kind=METAL) for sg in (-1, 1)]
    g.skin = 'skirt'; [g.lathe([(.09, 1.10 - .02 * k), (.36 + .10 * k, 1.05 - .05 * k), (.40 + .10 * k, 1.0 - .05 * k)], (r, lite(r, .3 + .2 * k), '#fff'), 24, mod=lambda f, a, k=k: 1 + .06 * f * S(a * 12 + k), caps=(0, 0), kind=CLOTH) for k in range(3)]; n = 12 if el else 8; [g.blade(.24, .03, .007, t.steel, lite(t.steel, .5), base=(0, 0, 0)) if False else g.spike((.58 * S(a), .92, .58 * C_(a)), (S(a), -.05, C_(a)), .04, .26, t.steel, sides=4, sq=.25, kind=METAL) for a in np.linspace(0, TAU, n + 1)[:-1]]
    g.skin = 'head'; g.ball((0, 1.72, .0), (.135, .15, .135), p, 14, 10); eyes(g, t, (0, 1.735, .125), .055, .028, 0); [g.ball((sg * .08, 1.69, .115), (.025, .018, .01), '#f08a8a', 7, 4) for sg in (-1, 1)]; g.ball((0, 1.66, .13), (.018, .012, .008), '#c03a4a', 7, 4); g.ball((0, 1.77, -.03), (.15, .14, .145), '#5a3340', 13, 9); g.ball((0, 1.95, -.05), .075, '#5a3340', 9, 7); g.lathe([(.075, 1.88), (.08, 1.92)], t.metal, 11, c=(0, 0, -.05), kind=METAL); [g.spike((.08 * S(a), 1.90, -.05 + .08 * C_(a)), (S(a) * .3, 1, C_(a) * .3), .018, .09, t.metal, sides=4, kind=METAL) for a in np.linspace(0, TAU, 6)[:-1]]; g.tube([(.0, 1.50, .06), (.0, 1.52, .065)], .05, t.metal, 10)
    for s, sg in LR: g.skin = ['arm' + s, 'fore' + s]; q = V3(sg * .62, 1.68, .20); g.tube([H['arm' + s], H['fore' + s], q], [.038, .032, .028], p, 8, n=8); g.ball(H['fore' + s], .042, t.metal, 8, 6, kind=METAL); g.skin = 'fore' + s; g.push(q, (.3, 0, -sg * .5), .9); Wp.doppelklingen(g, t); g.stack.pop()
    for nm, P in (('leg', [(0, 1.0, 0), (0, .55, .02), (0, .10, 0), (0, -.0, 0)]), ('kick', [(.06, 1.0, 0), (.30, .78, -.05), (.06, .56, .04), (.02, .46, .05)])): g.skin = nm; g.tube(P, [.055, .042, .032, .012], (p, p, r), 8, n=10); g.ball(P[1], .046, t.metal, 8, 6, kind=METAL)


# ================================================================ Sternenfeld
MR = B(('body', 'root', (0, 1.6, 0)), ('tail1', 'body', (0, 1.58, -.50)), ('tail2', 'tail1', (0, 1.56, -.95)), ('tail3', 'tail2', (0, 1.54, -1.4)), *[x for s, sg in LR for x in (('w' + s, 'body', (sg * .25, 1.62, 0)), ('wt' + s, 'w' + s, (sg * .80, 1.62, -.08)))])
@sp('sternenrochen', 'stern', MR, lambda: mixer('fly', 'body', wings=[('wL', 'wtL', 1), ('wR', 'wtR', -1)], tail=['tail1', 'tail2', 'tail3'], att=('lunge', 'spin', 'shoot'), flap=24, spd=1.6, bob=.12))
def _(g, t, el):
    rnd = random.Random(2); top = lambda u, v, p: mix(t.dark, t.main, .3 + .5 * v) if rnd.random() > .10 else '#ffffff'; g.skin = 'body'; g.ball((0, 1.62, .02), (.30, .15, .55), (t.light, t.main, t.dark), 16, 9)
    for s, sg in LR:
        g.skin = ['w' + s, 'wt' + s]; X = np.linspace(0, 1, 10); ch = lambda x: .52 * (1 - x) ** .75 + .02; P = [[(sg * (.12 + 1.35 * x), 1.62 + .08 * S(x * 3) * (1 - abs(u)) + .03, u * ch(x) - .42 * x * x + .02) for u in np.linspace(-1, 1, 9)] for x in X]; g.surf(P, top, closed=False); g.surf([[V3(*p) - V3(0, .05 * (1 - x) + .004, 0) for p in r] for x, r in zip(X, P)], (t.light, t.accent), closed=False); g.tube([P[k][8] for k in range(0, 10)], [.03, .02, .006], t.glow, 5, n=12, kind=GLOW, par=.7); g.skin = 'wt' + s; g.crystal(P[-1][4], (sg, .1, -.6), .04, .26 if el else .16, t.accent)
        g.skin = 'body'; g.tube([(sg * .12, 1.60, .50), (sg * .17, 1.58, .70), (sg * .10, 1.55, .80)], [.06, .045, .01], t.main, 8, n=7)
    eyes(g, t, (0, 1.66, .47), .16, .038, 0); [g.crystal((0, 1.74, .26 - .22 * k), (0, 1, -.6), .05, .22 - .03 * k, t.accent) for k in range(4)]; halo(g, t, (0, 1.86, -.05), .30, (0, 1, .2)) if el else None
    g.skin = ['tail1', 'tail2', 'tail3']; g.tube([(0, 1.60, -.45), (0, 1.56, -.95), (0, 1.54, -1.4), (0, 1.56, -1.75)], [.07, .035, .025, .02], (t.main, t.dark), 7, n=11); g.skin = 'tail3'; adorn(g, t, (0, 1.56, -1.75), (0, .1, -1), .26)


AS = B(('body', 'root', (0, 1.5, 0)), ('eye', 'body', (0, 1.5, 0)), ('r1', 'body', (0, 1.5, 0)), ('r2', 'body', (0, 1.5, 0)), ('r3', 'body', (0, 1.5, 0)), ('sat', 'body', (0, 1.5, 0)))
def astro_c():
    c = mixer('float', 'body', 'eye', att=('shoot', 'spin', 'slam'), bob=.12, spd=1.2)
    for x in c:
        n = len(x.times); f = np.linspace(0, 1, n); q = max(1, round(x.length * .8)); o = np.zeros(n); x.tracks['r1'] = np.stack([360 * q * f, o, o, o, o, o], 1); x.tracks['r2'] = np.stack([o, o, 360 * q * f, o, o, o], 1); x.tracks['r3'] = np.stack([o, -360 * q * f, o, o, o, o], 1); x.tracks['sat'] = np.stack([o, 360 * q * f, o, o, o, o], 1)
    return c
@sp('astrolabium', 'stern', AS, astro_c)
def _(g, t, el):
    c = V3(0, 1.5, 0); g.skin = 'body'; g.ball(c, .25, (t.dark, t.main), 16, 11, kind=CRYSTAL); g.skin = 'eye'; g.ball(c + V3(0, 0, .17), (.17, .17, .12), '#fff8ff', 14, 10); g.ball(c + V3(0, 0, .25), (.10, .10, .055), t.accent, 12, 8, kind=GLOW, par=.6); g.ball(c + V3(0, 0, .295), (.035, .075, .02), '#150f2a', 9, 7)
    for nm, R, w, d in (('r1', .46, .030, (0, 0, 1)), ('r2', .60, .026, (0, 1, 0)), ('r3', .74, .022, (1, 0, 0))):
        g.skin = nm; g.torus(R, w, t.metal, c, M=look(d), seg=34, sq=1.6, kind=METAL); f_, a, b = frame(d)
        for k in range(12): q = k * TAU / 12; e = a * math.cos(q) + b * S(q); (g.crystal(c + e * R, e, .035, .16 if el else .10, t.accent, sides=4) if k % 3 == 0 else g.ball(c + e * R * 1.02, .022, t.glow, 6, 4, kind=GLOW, par=1.))
    g.skin = 'sat'
    for k, (cl, r) in enumerate((('#ffb35a', .10), ('#6fd0ff', .08), ('#ff7a9a', .07), ('#a6f08a', .06))): q = k * TAU / 4; p = c + V3(S(q) * (.92 + .05 * k), .10 * (-1) ** k, C_(q) * (.92 + .05 * k)); g.ball(p, r, (dark(cl), cl), 10, 7); g.torus(r * 1.6, .010, t.light, p, M=rot(.4, 0, .3), seg=14, kind=METAL) if k % 2 == 0 else None


ZE = B(*[(n, p, (h[0], h[1], h[2] - .12)) for n, p, h in Q1[1:] if n not in ('jaw', 'neck', 'head')], ('neck', 'chest', (0, 1.35, .36)), ('head', 'neck', (0, 1.92, .40)), ('jaw', 'head', (0, 1.9, .45)), *[x for s, sg in LR for x in (('arm' + s, 'neck', (sg * .24, 1.76, .36)), ('fore' + s, 'arm' + s, (sg * .36, 1.52, .50)), ('hand' + s, 'fore' + s, (sg * .24, 1.56, .78)))])
def centaur_c():
    c = wolf_c()[:2]; z = {k: Z6 for k in ('neck', 'chest', 'armL', 'armR', 'foreL', 'foreR', 'root', 'fuL', 'fuR', 'flL', 'flR', 'hips')}
    for x in c: x.tracks['neck'] = x.tracks['neck'] * .4; x.tracks['armL'] = np.zeros((len(x.times), 6)); x.tracks['armR'] = np.zeros((len(x.times), 6))
    return c + [Clip('attack1', [(0, z), (.5, {'neck': (0, -42, 0), 'armL': (-14, 40, 0), 'armR': (0, 70, 0), 'foreR': (0, 60, 0)}, 's'), (.72, {'foreR': (0, 74, 0)}, 'l'), (.78, {'armR': (0, 40, -20), 'foreR': (0, 0, 0)}, 'o'), (1.2, z)]), Clip('attack2', [(0, z), (.45, {'chest': (-34, 0, 0, 0, .15, 0), 'root': (-14, 0, 0, 0, .2, 0), 'fuL': (-60, 0, 0), 'fuR': (-50, 0, 0), 'flL': (60, 0, 0), 'flR': (70, 0, 0)}, 'o'), (.65, {'chest': (8, 0, 0), 'root': Z6, 'fuL': (-10, 0, 0), 'fuR': (-10, 0, 0), 'flL': Z6, 'flR': Z6}, 'x'), (1.1, z)]), Clip('special', [(0, z), (.6, {'neck': (-26, -42, 0), 'armL': (-50, 40, 0), 'armR': (-40, 70, 0), 'foreR': (0, 70, 0)}, 's'), (1.0, {}), (1.08, {'armR': (0, 30, -20)}, 'o'), (1.5, z)])]
@sp('sternenzentaur', 'stern', ZE, centaur_c)
def _(g, t, el):
    H = H_(ZE); c = t.main; g.skin = ['hips', 'spine', 'chest']; g.tube([(0, .92, -.90), (0, .95, -.62), (0, .93, -.2), (0, .99, .20), (0, 1.12, .36)], [.15, .25, .23, .26, .20], (t.dark, c, c), 14, n=13); [g.ball((.22 * S(a) * 1.02, .98 + .22 * C_(a), z), .018, '#fff', 5, 4, kind=GLOW, par=1.) for a, z in ((1, -.6), (.6, -.4), (1.3, -.2), (-1, -.55), (-.7, -.25), (-1.2, 0), (.9, .05))]; quad_legs(g, t, ZE, .10, (c, t.dark, t.dark), hoof=True)
    g.skin = ['chest', 'neck']; g.loft([(0, 1.08, .28, .19, .17), (0, 1.30, .34, .15, .12), (0, 1.58, .37, .21, .13), (0, 1.76, .37, .20, .11), (0, 1.84, .38, .07, .07)], (c, t.light, t.light), 14); g.skin = 'neck'; g.loft([(0, 1.40, .355, .17, .135), (0, 1.60, .37, .225, .145), (0, 1.74, .37, .19, .12)], t.metal, 14, kind=METAL, caps=(0, 0)); g.ball((0, 1.62, .51), .045, t.glow, 8, 6, kind=GLOW, par=1.)
    g.skin = 'head'; g.ball((0, 2.0, .42), (.12, .15, .13), t.light, 13, 9); eyes(g, t, (0, 2.02, .535), .05, .026, 1); [g.tube([(.08 * S(a), 2.12, .38 + .06 * C_(a)), (.16 * S(a), 2.0, .26 + .1 * C_(a)), (.20 * S(a), 1.70, .10 + .06 * C_(a))], [.05, .05, .004], (t.accent, t.light), 6, n=8) for a in (1.4, 2.0, 2.6, 3.2, 3.8, 4.4, 4.9)]; [horn(g, t, (sg * .08, 2.12, .40), (sg * .6, .8, 0), .30 if el else .20, .025, sg) for sg in (-1, 1)]
    for s, sg in LR: g.skin = ['arm' + s, 'fore' + s, 'hand' + s]; g.tube([H['arm' + s], H['fore' + s], H['hand' + s]], [.06, .045, .04], t.light, 8, n=9); g.skin = 'arm' + s; adorn(g, t, H['arm' + s] + V3(sg * .04, .05, 0), (sg, .7, 0), .16); g.skin = 'fore' + s; g.torus(.055, .016, t.metal, H['fore' + s] * .5 + H['hand' + s] * .5, M=look(H['hand' + s] - H['fore' + s]), seg=10, kind=METAL)
    g.skin = 'handL'; g.push(H['handL'], (0, math.pi, 0), 1.15); Wp.bogen(g, t); g.stack.pop(); g.skin = ['tail1', 'tail2', 'tail3']; [g.tube([(0, 1.0, -.86), (sg * .06, .92, -1.17), (sg * .12, .62, -1.40), (sg * .08, .36, -1.46)], [.05, .08, .06, .004], (t.main, t.accent, t.light), 7, n=11, kind=CLOTH) for sg in (-1, 0, 1)]


# ================================================================ Nebelkern
WR = B(('body', 'root', (0, 1.2, 0)), ('head', 'body', (0, 1.78, .06)), ('sk1', 'body', (0, .95, -.02)), ('sk2', 'sk1', (0, .55, -.10)), ('sk3', 'sk2', (0, .22, -.22)), *[x for s, sg in LR for x in (('arm' + s, 'body', (sg * .22, 1.58, .02)), ('fore' + s, 'arm' + s, (sg * .44, 1.32, .16)))])
@sp('seelenschnitter', 'nebel', WR, lambda: mixer('float', 'body', 'head', arms=[('armL', 'foreL', 1), ('armR', 'foreR', -1)], tents=[(['sk1', 'sk2', 'sk3'], .4, 1)], att=('sweep', 'spin', 'slam'), bob=.12))
def _(g, t, el):
    c0, c1 = '#1d1b36', '#4a3f78'; g.skin = ['body', 'sk1', 'sk2', 'sk3']; g.loft([(0, .06, -.34, .10, .08), (0, .30, -.20, .26, .20), (0, .70, -.08, .30, .24), (0, 1.10, 0, .23, .19), (0, 1.45, 0, .28, .20), (0, 1.66, .02, .20, .16), (0, 1.76, .04, .09, .09)], (t.accent, c1, c0, c0, c1), 20, mod=lambda f, a: 1 + (.20 * (1 - f) ** 1.5) * S(a * 7), kind=CLOTH)
    for k in range(11): a = k * TAU / 11; g.skin = ['sk1', 'sk2', 'sk3']; g.tube([(.26 * S(a), .60, -.10 + .20 * C_(a)), (.32 * S(a), .32, -.20 + .24 * C_(a)), (.24 * S(a + .4), .04, -.38 + .2 * C_(a))], [.06, .05, .003], (c0, c1, t.accent), 5, n=7, kind=CLOTH)
    g.skin = 'head'; g.ball((0, 1.90, .06), (.12, .15, .11), t.bone, 13, 9); [g.ball((sg * .048, 1.925, .15), (.036, .042, .025), '#0e0b18', 9, 7) for sg in (-1, 1)]; [g.ball((sg * .048, 1.92, .168), .018, t.glow, 7, 5, kind=GLOW, par=1.) for sg in (-1, 1)]; g.spike((0, 1.875, .165), (0, 1, .1), .014, .04, '#0e0b18', sides=3); [g.box((.012, .035, .012), '#0e0b18', (x, 1.815, .155), .003) for x in (-.03, -.01, .01, .03)]
    P = [[V3((.20 + .02 * S(v * 9)) * S(a) * S(math.pi * (.25 + .72 * v)) ** .6, 1.70 + .46 * v, .02 + .19 * C_(a) * S(math.pi * (.25 + .7 * v)) ** .6 - .10 * v * v) for a in np.linspace(.75, TAU - .75, 15)] for v in np.linspace(0, 1, 8)]; g.surf(P, (c1, c0, c1), closed=False, kind=CLOTH); g.surf([[q * .96 + V3(0, 1.9, .06) * .04 for q in r] for r in P], '#0e0b18', closed=False); [horn(g, t, (sg * .12, 2.05, .02), (sg * .8, .6, 0), .34, .04, sg) for sg in (-1, 1)] if el else None
    for s, sg in LR: g.skin = ['arm' + s, 'fore' + s]; h = V3(sg * .36, 1.18, .44); g.tube([(sg * .20, 1.58, .02), (sg * .44, 1.32, .16), h * .7 + V3(sg * .44, 1.32, .16) * .3], [.08, .10, .13], (c1, c0), 10, n=8, kind=CLOTH); g.skin = 'fore' + s; g.tube([(sg * .42, 1.28, .22), h], [.025, .022], t.bone, 6); [g.tube([h, h + V3((k - 1.5) * .03, -.02, .06), h + V3((k - 1.5) * .035, -.07, .08)], [.014, .011, .004], t.bone, 5, n=4) for k in range(4)]
    g.skin = 'foreR'; g.push((-.36, 1.18, .46), (.25, 0, .35), 1.15); Wp.sense(g, t); g.stack.pop()


MI = B(('body', 'root', (0, .35, 0)), ('lid', 'body', (0, .66, -.30)), ('tongue1', 'body', (0, .62, .10)), ('tongue2', 'tongue1', (.05, .72, .50)), ('tongue3', 'tongue2', (.10, .60, .85)), *[(f'l{k}', 'root', (sx * .34, .16, sz * .22)) for k, (sx, sz) in enumerate(((1, 1), (-1, 1), (1, -1), (-1, -1)))])
@sp('mimik', 'nebel', MI, lambda: [Clip(c.name, None, c.length, loop=c.loop, fn=lambda f, c=c, k=[14, 26, 50, 34, 60][i]: {**{b: tuple(v[int(round(f * (len(v) - 1)))]) for b, v in c.tracks.items()}, 'lid': (-10 - k * abs(S(f * TAU * (1 if c.name == 'idle' else 1.5))), 0, 0)}) for i, c in enumerate(mixer('hop', 'body', legs=[(f'l{k}', None, 0) for k in range(4)], tents=[(['tongue1', 'tongue2', 'tongue3'], .5, 1)], att=('lunge', 'spin', 'leap'), spd=.55, bob=.09, amp=1.5))])
def _(g, t, el):
    w, m = '#7a4a3a', '#e0b04a'; g.skin = 'body'; g.box((.98, .50, .66), (dark(w, .75), w), (0, .42, 0), .04); g.box((.86, .06, .54), '#2a1024', (0, .665, 0), .02); [g.box((.10, .54, .70), m, (x, .42, 0), .02, kind=METAL) for x in (-.36, .36)]; g.box((1.02, .08, .70), m, (0, .64, 0), .02, kind=METAL); g.box((.20, .22, .06), m, (0, .52, .34), .02, kind=METAL); g.ball((0, .54, .37), (.05, .06, .03), t.glow, 9, 7, kind=GLOW, par=1.)
    [g.spike((x, .68, .30), (0, 1, .15), .045, .20 if el else .15, '#fff3e0', sides=5) for x in np.linspace(-.40, .40, 8)]; [g.spike((sg * .46, .68, z), (0, 1, 0), .04, .12, '#fff3e0', sides=5) for sg in (-1, 1) for z in (.14, 0, -.14)]
    g.skin = 'lid'; P = [[(x, .70 + .30 * S(a), -.33 * C_(a)) for a in np.linspace(0, math.pi, 9)] for x in np.linspace(-.49, .49, 5)]; g.surf(P, (w, lite(w, .1), w), closed=False); g.surf([[V3(*q) * V3(.97, 1, .93) - V3(0, .03, 0) for q in r] for r in P], '#3a1430', closed=False); [g.surf([[(x + d, .71 + .32 * S(a), -.36 * C_(a)) for a in np.linspace(0, math.pi, 9)] for d in (-.05, .05)], m, closed=False, kind=METAL) for x in (-.40, .40, 0)]; [g.surf([[(x, .70, 0), (x, .70, 0)], [(x, .70, -.33), (x, .70, .33)], [(x, .88, -.27), (x, .88, .27)], [(x, 1.0, 0), (x, 1.0, 0)]], w, closed=False) for x in (-.49, .49)]
    [g.spike((x, .72, .31), (0, -1, .15), .045, .17, '#fff3e0', sides=5) for x in np.linspace(-.36, .36, 7)]; eyes(g, t, (0, .92, .20), .20, .075, 0); eyes(g, t, (0, 1.00, .06), .07, .045, 0) if el else None
    g.skin = ['tongue1', 'tongue2', 'tongue3']; g.tube([(0, .64, -.10), (0, .72, .20), (.05, .76, .50), (.10, .60, .85), (.05, .42, 1.0)], [.13, .14, .12, .10, .03], ('#a02a50', '#ff6f93'), 9, n=14, squash=.4, up=(1, 0, 0) if False else (0, 1, 0))
    for k, (sx, sz) in enumerate(((1, 1), (-1, 1), (1, -1), (-1, -1))): g.skin = f'l{k}'; p = V3(sx * .34, .20, sz * .22); g.tube([p, p + V3(sx * .10, -.08, sz * .06), p + V3(sx * .12, -.18, sz * .12)], [.08, .06, .07], (t.dark, t.main), 8, n=6); [g.spike(p + V3(sx * .12 + (q - 1) * .04, -.17, sz * .12 + .05), (0, -.2, 1), .018, .08, t.bone) for q in range(3)]


HD = B(('body', 'root', (0, 1.05, -.10)), ('eye', 'body', (0, 1.42, .10)), *[x for k in range(5) for (x0, z0, x1, z1) in [((.36, .12, .74, .36), (.20, .40, .40, .86), (0, .46, 0, .98), (-.20, .40, -.40, .86), (-.38, .16, -.76, .42))[k]] for x in ((f'f{k}a', 'body', (x0, 1.02, z0)), (f'f{k}b', f'f{k}a', (x1, 1.20 if k not in (0,) else .92, z1)))])
@sp('schattenhand', 'nebel', HD, lambda: mixer('walk', 'body', 'eye', legs=[(f'f{k}a', f'f{k}b', k * .4) for k in range(5)], att=('slam', 'sweep', 'leap'), spd=.8, bob=.12))
def _(g, t, el):
    c0, c1 = '#2a2650', '#6a5aa8'; g.skin = 'body'; g.ball((0, 1.05, -.05), (.50, .26, .52), (c0, c1), 18, 11, amp=.06); g.tube([(0, 1.05, -.42), (0, 1.22, -.72), (0, 1.62, -.88), (0, 2.0, -.86)], [.30, .24, .20, .02], (c1, c0, t.accent), 13, n=12, kind=CLOTH); [g.tube([(.18 * S(a), 1.5, -.86 + .18 * C_(a)), (.26 * S(a), 1.85, -.88 + .26 * C_(a)), (.16 * S(a + .6), 2.2, -.90 + .16 * C_(a))], [.07, .05, .003], (c0, t.accent), 5, n=7, kind=CLOTH) for a in np.linspace(0, TAU, 6)[:-1]]; [g.torus(.26 - .012 * k, .035, t.metal, (0, 1.16 + .10 * k, -.64 - .07 * k), M=look((0, 1, -.7)), seg=16, kind=METAL) for k in range(2)]
    g.skin = 'eye'; g.ball((0, 1.27, .06), (.25, .14, .25), t.bone, 14, 9); g.ball((0, 1.36, .13), (.15, .08, .15), t.accent, 12, 8, kind=GLOW, par=.5); g.ball((0, 1.415, .17), (.035, .04, .10), '#120e1e', 9, 6); [g.leaf((.24 * S(a), 1.26, .06 + .24 * C_(a)), (S(a), .7, C_(a)), (0, 1, 0), .16, .035, c0, c1, kind=CLOTH, wind=0) for a in np.linspace(0, TAU, 13)[:-1]]
    H = H_(HD)
    for k in range(5): a, b = H[f'f{k}a'], H[f'f{k}b']; e = V3(b[0] * 1.18, .0, b[2] + .16); g.skin = ['body', f'f{k}a', f'f{k}b']; g.tube([a * .7 + V3(0, .30, 0), a, b, b * .4 + e * .6 + V3(0, .04, .06), e + V3(0, .10, 0)], [.14, .15, .13, .11, .08], (c1, c0, c0), 10, n=14); g.skin = f'f{k}b'; g.ball(b + V3(0, .07, 0), (.10, .06, .10), c1, 8, 5); g.spike(e + V3(0, .16, .02), (b[0] * .2, -.8, .7), .07, .30 if el else .20, (t.bone, '#fff'), sides=6, sq=.6); g.skin = f'f{k}a'; (g.torus(.165, .035, t.metal, a * .5 + b * .5, M=look(b - a), seg=14, kind=METAL), adorn(g, t, a * .5 + b * .5 + V3(0, .16, 0), (0, 1, 0), .18)) if k in (1, 3) else None


# ================================================================ grand bosses
DR = B(('hips', 'root', (0, 1.25, -.70)), ('spine', 'hips', (0, 1.40, -.15)), ('chest', 'spine', (0, 1.50, .45)), ('neck', 'chest', (0, 1.95, .90)), ('neck2', 'neck', (0, 2.50, 1.10)), ('head', 'neck2', (0, 2.90, 1.35)), ('jaw', 'head', (0, 2.80, 1.45)), ('tail1', 'hips', (0, 1.20, -1.15)), ('tail2', 'tail1', (0, 1.0, -1.80)), ('tail3', 'tail2', (0, .85, -2.45)), *[x for s, sg in LR for x in (('fu' + s, 'chest', (sg * .38, 1.30, .50)), ('fl' + s, 'fu' + s, (sg * .44, .72, .42)), ('fp' + s, 'fl' + s, (sg * .44, .18, .52)), ('bu' + s, 'hips', (sg * .38, 1.15, -.72)), ('bl' + s, 'bu' + s, (sg * .46, .68, -.50)), ('bp' + s, 'bl' + s, (sg * .46, .20, -.80)), ('w' + s, 'chest', (sg * .28, 1.85, .25)), ('wt' + s, 'w' + s, (sg * 1.7, 2.7, .0)))])
def dragon_c():
    c = wolf_c()
    for x in c:
        f = np.linspace(0, 1, len(x.times)); n = max(1, round(x.length * (1.6 if x.name == 'special' else .9))); a = 30 if x.name in ('special', 'attack1') else 14
        for s, sg in LR: x.tracks['w' + s] = np.stack([f * 0, f * 0, sg * (a * np.sin(f * TAU * n) + 6), f * 0, f * 0, f * 0], 1); x.tracks['wt' + s] = np.stack([f * 0, f * 0, sg * a * .7 * np.sin(f * TAU * n - .9), f * 0, f * 0, f * 0], 1)
        x.tracks['neck2'] = x.tracks.get('neck', np.zeros((len(f), 6))) * .7
        if x.name in ('move',): x.times = x.times * 1.8; x.length *= 1.8
        elif not x.loop: x.times = x.times * 1.35; x.length *= 1.35
    return c
def drache(g, t, el):
    a, b = t.dark, t.main; bel = t.light; g.skin = ['tail3', 'tail2', 'tail1', 'hips', 'spine', 'chest', 'neck', 'neck2', 'head']; col = lambda u, v, p: mix(bel, t.accent, .3 + .3 * ((v * 40) % 1 < .3)) if .60 < u < .90 else mix(a, b, .25 + .75 * ((v * 46 + u * 6) % 1)) if u < .6 else mix(a, b, .5)
    P = [(0, .95, -3.1), (0, .85, -2.45), (0, 1.0, -1.80), (0, 1.20, -1.15), (0, 1.25, -.70), (0, 1.38, -.10), (0, 1.52, .45), (0, 1.95, .90), (0, 2.50, 1.10), (0, 2.86, 1.30)]; g.tube(P, [.02, .10, .19, .31, .46, .50, .54, .33, .22, .20], col, 18, n=48, up=(0, 1, 0)); Q = smooth_path(P, 48)
    for j in range(3, 46, 2): d = norm(Q[j + 1] - Q[j - 1]); n_ = norm(V3(0, 1, 0) - d * d[1]) if abs(d[1]) < .9 else V3(0, 0, -1); r = np.interp(j / 47, np.linspace(0, 1, 10), [.02, .10, .19, .31, .46, .50, .54, .33, .22, .20]); (adorn(g, t, Q[j] + n_ * r * .92, n_ - d * .5, .30 + r * .5, .7) if j % 6 == 3 else g.spike(Q[j] + n_ * r * .92, n_ - d * .6, .06, .18 + r * .4, (t.dark, t.bone), sides=5, flat=True))
    g.skin = 'head'; g.tube([(0, 2.88, 1.20), (0, 3.0, 1.42), (0, 2.92, 1.75), (0, 2.82, 2.02)], [.20, .27, .18, .10], (b, lite(b, .1)), 13, n=12); eyes(g, t, (0, 3.10, 1.62), .17, .06, 1); [g.ball((sg * .06, 2.90, 2.06), .03, a, 6, 5) for sg in (-1, 1)]; [g.spike((sg * (.10 - .012 * k), 2.80, 1.98 - .10 * k), (0, -1, 0), .026, .13, '#fff', sides=5) for sg in (-1, 1) for k in range(4)]
    for s, sg in LR: horn(g, t, (sg * .16, 3.18, 1.36), (sg * .5, .6, -.8), .95, .09, sg); [g.spike((sg * .22, 2.98 - .10 * k, 1.36), (sg, .25 - .3 * k, -.7), .06, .34 - .06 * k, (b, t.bone), sides=5) for k in range(3)]
    g.skin = 'jaw'; g.tube([(0, 2.80, 1.36), (0, 2.70, 1.70), (0, 2.70, 1.96)], [.17, .11, .05], (a, bel), 10, n=8, squash=.6); [g.spike((sg * .06, 2.73, 1.90 - .10 * k), (0, 1, 0), .022, .10, '#fff', sides=5) for sg in (-1, 1) for k in range(3)]; g.ball((0, 2.80, 1.60), (.08, .04, .22), t.glow, 9, 6, kind=GLOW, par=.8)
    quad_legs(g, t, DR, .22, (b, a, a)); [wing_sheet(g, s, sg, (sg * .26, 1.88, .25), (sg * 3.0, 3.25, -.25), mix(t.accent, b, .35), t.glow if t.key != 'nebel' else t.accent, a, 5, 1.7) for s, sg in LR]; g.skin = 'tail3'; adorn(g, t, (0, .95, -3.05), (0, .3, -1), .7); g.skin = 'chest'; g.ball((0, 1.36, .94), (.16, .18, .08), t.glow, 11, 8, kind=GLOW, par=1.)
SP['drache'] = ('glut', DR, drache, dragon_c)


NH = B(*[(n, p, tuple(np.array(h) * 1.75)) for n, p, h in Q1[1:]])
def nebelhirsch(g, t, el):
    k = 1.75; dk, vi = '#1c1a40', '#7a68cf'; g.skin = ['hips', 'spine', 'chest', 'neck']; g.tube([V3(*p) * k for p in ((0, .95, -.74), (0, .98, -.50), (0, .98, -.1), (0, 1.02, .34), (0, 1.30, .56), (0, 1.62, .70))], np.array([.14, .25, .24, .30, .21, .15]) * k, (dk, '#2f2b66'), 15, n=17)
    for c, r, n, L in (((0, 1.05, .34), (.29, .34, .30), 900, .75), ((0, 1.36, .56), (.20, .30, .20), 700, .65), ((0, 1.0, -.30), (.25, .25, .46), 700, .42)): fur(g, V3(*c) * k, np.array(r) * k, n, L, dk, vi, .06, (0, -.75, -.55))
    g.skin = 'head'; f = V3(0, 1.72, .84) * k; V = []; m = 20
    for z, y, rx, ry in ((-.34, .16, .16, .18), (-.16, .16, .30, .27), (.10, .06, .33, .27), (.40, -.10, .23, .22), (.72, -.30, .155, .17), (.98, -.44, .12, .12), (1.08, -.50, .04, .05)): V.append([f + V3(rx * math.cos(a), y + ry * S(a), z) for a in np.linspace(0, TAU, m, False)])
    g.surf(V, ('#cfc4dc', '#fbf5fb', '#fbf5fb', '#e6dbea'), kind=MATTE)
    for s, sg in LR:
        g.ball(f + V3(sg * .27, .20, .16), (.10, .13, .13), '#120e26', 11, 8); g.ball(f + V3(sg * .325, .21, .20), (.045, .075, .085), '#7ff4ff', 10, 7, kind=GLOW, par=1.); g.tube([f + V3(sg * .24, .36, .10), f + V3(sg * .30, .02, .40), f + V3(sg * .16, -.24, .78)], [.004, .03, .004], '#7ff4ff', 5, n=8, kind=GLOW, par=.9); g.ball(f + V3(sg * .06, -.40, 1.0), (.025, .04, .03), '#120e26', 7, 5)
        A = lambda *P, w=.10: g.tube([f + V3(sg * x, y, z) for x, y, z in P], [w, w * .8, w * .55, w * .1], ('#a99fd0', '#efe8ff'), 8, n=12)
        A((.16, .34, -.10), (.55, .85, -.25), (1.10, 1.25, -.30), (1.45, 2.1, -.35), w=.12); A((.55, .85, -.25), (.52, 1.35, -.10), (.36, 1.9, -.05), w=.08); A((1.05, 1.22, -.30), (1.0, 1.75, -.2), (.82, 2.3, -.15), w=.075); A((1.25, 1.5, -.32), (1.75, 1.75, -.35), (2.1, 2.25, -.40), w=.07); A((.80, 1.05, -.28), (1.30, .95, -.2), (1.65, 1.15, -.1), w=.06)
        [g.ball(f + V3(sg * x, y, z), .06, '#8ff2ff', 9, 7, kind=GLOW, par=1.) for x, y, z in ((1.45, 2.14, -.35), (.36, 1.94, -.05), (.82, 2.34, -.15), (2.1, 2.29, -.40), (1.65, 1.18, -.1))]; g.leaf(f + V3(sg * .22, .20, -.16), (sg, .15, -.4), (0, 0, 1), .42, .10, dk, vi, kind=CLOTH, wind=0)
    g.crystal(f + V3(0, .38, .06), (0, 1, .3), .09, .42, '#7ff4ff', glow=True); g.torus(1.15, .022, '#7ff4ff', f + V3(0, 1.15, -.35), M=look((0, 0, 1)), seg=40, kind=GLOW, par=.9); g.torus(1.28, .014, '#7ff4ff', f + V3(0, 1.15, -.35), M=look((0, 0, 1)), seg=40, kind=GLOW, par=.7)
    g.skin = 'jaw'; g.tube([f + V3(0, -.20, .30), f + V3(0, -.44, .66), f + V3(0, -.54, .90)], [.13, .09, .04], ('#8d83a8', '#e6dbea'), 9, n=6); quad_legs(g, t, NH, .19, ('#2f2b66', dk, dk), hoof=True, col2='#7ff4ff'); g.skin = ['tail1', 'tail2', 'tail3']; [g.tube([V3(0, .98, -.72) * k, V3(sg * .10, .90, -1.05) * k, V3(sg * .2, .70, -1.34) * k, V3(sg * .16, .50, -1.6) * k], [.10, .13, .09, .005], (dk, vi, '#7ff4ff'), 7, n=11, kind=CLOTH) for sg in (-1, 0, 1)]
def nh_c():
    c = wolf_c()
    for x in c: x.times = x.times * 1.5; x.length *= 1.5
    return c
SP['nebelhirsch'] = ('nebel', NH, nebelhirsch, nh_c)
TYPES = SP
if __name__ == '__main__':
    for n in sys.argv[2:]:
        th, Bn, f, c = SP[n]; M = []
        for el, nm in ((0, 'base'), (1, 'elite')) if n not in ('drache', 'nebelhirsch') else ((0, 'base'),):
            g = Geo(f'{n}_{nm}', 17 + el); f(g, TH[th], el); M.append(g.bake(ao=.5, bones=Bn))
        if n == 'drache': M = [m for m in M]; [M.append((lambda g: (f(g, t, 0), g.bake(ao=.5, bones=Bn))[1])(Geo(f'drache_{t.key}', t.i))) for t in THEMES if t.key != 'glut']
        write_glb(f'{sys.argv[1]}/b_{n}.glb', M, Bn, c() + common(Bn))
