"""10 species with own rigs + clips; each species file holds 10 theme variants and one boss body on the same skeleton."""
import sys
from kit import *
from themes import *
S, C_ = math.sin, math.cos
LR = (('L', 1), ('R', -1))


def fur(g, c, rad, n, L, cd, cl, wid=.03, flow=(0, -.8, -.3), zone=None, up=.65):
    rnd = np.random.default_rng(g.rnd.randrange(1 << 30)); c, rad = np.asarray(c, float), np.broadcast_to(np.asarray(rad, float), (3,)); flow = np.asarray(flow, float); V, F, C, P = [], [], [], []
    for d in norm(rnd.normal(size=(n, 3))):
        if zone and not zone(d): continue
        p = c + d * rad * .96; q = norm(d * up + flow * .75); l = L * rnd.uniform(.65, 1.3); w = wid * rnd.uniform(.7, 1.3); u = norm(np.cross(q, d)); j = rnd.uniform(-.12, .12); i = len(V)
        V += [p - u * w, p + d * w * .8, p + u * w, p + q * l * .55 - u * w * .6 + d * l * .18, p + q * l * .55 + d * l * .28, p + q * l * .55 + u * w * .6 + d * l * .18, p + q * l]; C += [mix(cd, cl, np.clip(x + j, 0, 1)) for x in (.05, .15, .05, .45, .6, .45, 1.)]; P += [0, 0, 0, .3, .3, .3, .8]
        F += [(i, i + 1, i + 4, i + 3), (i + 1, i + 2, i + 5, i + 4), (i + 3, i + 4, i + 6), (i + 4, i + 5, i + 6)]
    if V: g.add(V, F, np.array(C), kind=CLOTH, par=P)


def eyes(g, t, p, w, r, style=0, d=(0, 0, 1)):
    """glowing eyes; style changes the number and the shape"""
    p = np.asarray(p, float); E = [[(w, 0, 1, .35)], [(w, 0, 1, -.25)], [(w, 0, 1.15, .1), (w * .45, r * 1.6, .55, 0)], [(w, 0, .9, .5), (w * 1.7, r * .9, .55, .5)], [(0, 0, 1.7, 0)]][style % 5]
    for x, y, k, a in E:
        for sg in ((1, -1) if x else (1,)):
            with g.push(p + V3(sg * x, y, -abs(x) * .25), (0, sg * .35 if x else 0, sg * a)): g.ball((0, 0, -r * .25), (r * 1.45 * k, r * 1.05 * k, r * .6), '#171225', 10, 6); g.ball((0, 0, r * .1), (r * k, r * .62 * k, r * .45), t.glow, 10, 6, kind=GLOW, par=1.)


def halo(g, t, p, R, d=(0, 0, 1)):
    g.torus(R, R * .035, t.glow, p, M=look(d), seg=28, kind=GLOW, par=.8); g.torus(R * 1.14, R * .02, t.metal, p, M=look(d), seg=28, kind=METAL); f, a, b = frame(d)
    for i in range(8): q = i * TAU / 8; u = a * math.cos(q) + b * math.sin(q); g.spike(np.asarray(p) + u * R * 1.1, u, R * .05, R * (.34 if i % 2 else .2), t.metal, sides=4, kind=METAL)


# ---------------------------------------------------------------- 1 Nebling: horned mist imp
N_B = [('root', None, (0, 0, 0)), ('body', 'root', (0, .22, 0)), ('top', 'body', (0, .50, 0)), ('armL', 'body', (.34, .42, .06)), ('armR', 'body', (-.34, .42, .06)), ('footL', 'root', (.17, .12, .02)), ('footR', 'root', (-.17, .12, .02))]
def nebling(g, t, boss):
    i = t.i; w = [1, 1.12, .95, 1.1, 1, .9, .86, 1.05, .95, 1.08][i]; h = [1, .92, 1.1, .85, 1, 1.12, 1.18, .95, 1.1, 1.05][i]; g.skin = ['body', 'top']; bd = (t.dark, t.main, lite(t.main, .12))
    g.ball((0, .46, 0), (.40 * w, .40 * h, .37 * w), bd, 20, 13, amp=.06, seed=i, deform=lambda P: P * np.where(P[..., 1:2] < 0, 1.08, 1 - .22 * np.clip(P[..., 1:2] / .4, 0, 1)), kind=CLOTH)
    if i in (0, 1, 3, 9): fur(g, (0, .46, 0), (.40 * w, .40 * h, .37 * w), 230, .20, t.dark, lite(t.main, .2), .035, zone=lambda d: d[2] < .45 or d[1] < -.35)
    if i in (2, 5, 7): [g.box((.24, .15, .05), (t.steel, lite(t.steel, .2)), (.36 * w * S(a), .46 + .02 * k, .36 * w * C_(a)), .02, (0, a, 0), kind=METAL) for k, a in enumerate((1.2, 2.0, 2.8, 3.6, 4.4, 5.1))]
    if i in (4, 6, 8): [adorn(g, t, (.30 * w * S(a), .62, .30 * w * C_(a)), (S(a), .8, C_(a)), .2) for a in (2.2, 3.14, 4.1)]
    g.skin = 'top'; g.ball((0, .53, .21 * w), (.25, .235, .16), (dark(t.bone, .85), t.bone, lite(t.bone, .4)), 18, 11, deform=lambda P: P + np.stack([P[..., 0] * 0, -.05 * np.exp(-(P[..., 0] / .06) ** 2) * (P[..., 1] < 0), P[..., 0] * 0], -1)); eyes(g, t, (0, .55, .365 * w), .095, .05, i)
    for k in range(3): g.spike(((k - 1) * .05, .40, .335 * w), (0, -1, .15), .016, .055, t.bone)
    for s, sg in LR: horn(g, t, (sg * .20, .76 * h - .02, .02), (sg * .75, .7, -.05), .34 if not boss else .55, .055, sg)
    if i % 3 == 0: adorn(g, t, (0, .84 * h, 0), (0, 1, -.1), .22)
    for s, sg in LR:
        g.skin = 'arm' + s; g.tube([(sg * .33, .42, .06), (sg * .45, .32, .12), (sg * .45, .22, .20)], [.075, .06, .075], bd, 8, n=7); [g.spike((sg * .45 + (k - 1) * .035, .20, .23), ((k - 1) * .3, -.6, 1), .018, .085, t.bone) for k in range(3)]
        g.skin = 'foot' + s; g.ball((sg * .17, .075, .06), (.11, .085, .16), (dark(t.dark), t.dark), 10, 7); [g.spike((sg * .17 + (k - 1) * .055, .05, .19), (0, -.1, 1), .02, .06, t.bone) for k in range(3)]
    if boss: g.skin = 'top'; halo(g, t, (0, .95, -.25), .42); [adorn(g, t, (S(a) * .3, .72, C_(a) * .3), (S(a), .9, C_(a)), .3) for a in (1.9, 2.7, 3.6, 4.4)]
def nebling_c():
    hop = lambda f, k=1.: {'root': (0, 0, 0, 0, max(0, S(f * TAU)) * .22 * k, 0), 'body': (10 * C_(f * TAU), 0, 4 * S(f * TAU / 1)), 'top': (-12 * C_(f * TAU + .5), 0, 0), 'armL': (-30 * S(f * TAU), 0, 25 + 25 * max(0, S(f * TAU))), 'armR': (-30 * S(f * TAU), 0, -25 - 25 * max(0, S(f * TAU))), 'footL': (30 * S(f * TAU), 0, 0), 'footR': (30 * S(f * TAU), 0, 0)}
    return [Clip('idle', length=1.6, loop=True, fn=lambda f: {'body': (0, 4 * S(f * TAU), 2 * S(f * TAU), 0, .025 * S(f * TAU * 2), 0), 'top': (3 * S(f * TAU * 2 + 1), 9 * S(f * TAU), 0), 'armL': (8 * S(f * TAU * 2), 0, 8), 'armR': (8 * S(f * TAU * 2 + 1), 0, -8)}),
            Clip('move', length=.55, loop=True, fn=hop),
            Clip('attack1', [(0, {'body': (0, 0, 0), 'root': (0,) * 6}), (.35, {'body': (-32, 0, 0, 0, .05, -.15), 'top': (-14, 0, 0), 'armL': (-150, 0, 20), 'armR': (-150, 0, -20)}, 'o'), (.5, {'body': (-36, 0, 0, 0, .05, -.18)}), (.62, {'body': (42, 0, 0, 0, .08, .35), 'top': (22, 0, 0), 'armL': (-20, 0, -15), 'armR': (-20, 0, 15)}, 'x'), (.78, {}), (1.1, {'body': (0, 0, 0), 'top': (0, 0, 0), 'armL': (0, 0, 0), 'armR': (0, 0, 0)})]),
            Clip('attack2', [(0, {'body': (0,) * 6}), (.4, {'body': (0, -60, 0), 'armL': (-40, 0, 80), 'armR': (-40, 0, -80)}, 'o'), (.8, {'body': (0, 660, 0)}, 's'), (1.1, {'body': (0, 720, 0), 'armL': (0, 0, 0), 'armR': (0, 0, 0)}, 'o')]),
            Clip('special', [(0, {'root': (0,) * 6}), (.4, {'root': (0, 0, 0, 0, -.02, 0), 'body': (20, 0, 0, 0, -.1, 0)}, 'o'), (.75, {'root': (0, 0, 0, 0, 1.1, 0), 'body': (-20, 0, 0), 'armL': (0, 0, 120), 'armR': (0, 0, -120)}, 'o'), (1.0, {'root': (0,) * 6, 'body': (25, 0, 0, 0, -.12, 0), 'armL': (0, 0, 60), 'armR': (0, 0, -60)}, 'x'), (1.5, {'body': (0,) * 6, 'armL': (0, 0, 0), 'armR': (0, 0, 0)})])]


# ---------------------------------------------------------------- 2 Nebelwolf
W_B = [('root', None, (0, 0, 0)), ('hips', 'root', (0, .72, -.38)), ('spine', 'hips', (0, .76, -.08)), ('chest', 'spine', (0, .80, .24)), ('neck', 'chest', (0, .92, .46)), ('head', 'neck', (0, 1.06, .62)), ('jaw', 'head', (0, 1.00, .70)), ('tail1', 'hips', (0, .78, -.56)), ('tail2', 'tail1', (0, .80, -.82)), ('tail3', 'tail2', (0, .86, -1.06))]
for s, sg in LR: W_B += [('fu' + s, 'chest', (sg * .16, .70, .30)), ('fl' + s, 'fu' + s, (sg * .17, .38, .24)), ('fp' + s, 'fl' + s, (sg * .17, .09, .27)), ('bu' + s, 'hips', (sg * .15, .68, -.40)), ('bl' + s, 'bu' + s, (sg * .16, .40, -.32)), ('bp' + s, 'bl' + s, (sg * .16, .12, -.50))]
def wolf(g, t, boss):
    i = t.i; bk = [1, 1.18, 1.1, .95, .92, .85, .82, 1.1, .9, 1.05][i]; bd = (t.dark, t.main); g.skin = ['hips', 'spine', 'chest', 'neck']
    g.tube([(0, .70, -.60), (0, .72, -.40), (0, .72, -.05), (0, .76, .26), (0, .92, .46), (0, 1.02, .60)], np.array([.09, .17, .17, .23, .17, .13]) * bk, bd, 14, n=16, squash=1.12, kind=CLOTH)
    if i in (0, 1, 2, 3, 8, 9): fur(g, (0, .86, .36), (.21 * bk, .24 * bk, .26), 300, .30, t.dark, lite(t.main, .25), .035, (0, -.35, -1)); fur(g, (0, .72, -.30), (.17 * bk, .17 * bk, .32), 150, .18, t.dark, t.main, .03, (0, -.4, -1))
    else: [g.box((.30 * bk - .02 * k, .07, .20), (t.steel, lite(t.metal, .1)), (0, .955 + .01 * (k == 0) - .035 * k, .30 - k * .19), .03, (-.1, 0, 0), kind=METAL) for k in range(5)]
    for k in range(4): g.skin = ['chest', 'chest', 'spine', 'hips'][k]; adorn(g, t, (0, .93 - .03 * k, .34 - .24 * k), (0, 1, -.45), (.26 - .03 * k) * (1.5 if boss else 1), .7)
    g.skin = 'head'; hd = (t.main, lite(t.main, .15)); g.tube([(0, 1.05, .52), (0, 1.09, .68), (0, 1.03, .86), (0, .995, 1.02)], [.12, .135, .085, .05], hd, 12, n=10, squash=.95); g.ball((0, 1.005, 1.03), (.035, .028, .03), '#1c1626', 8, 6)
    g.surf([[(x * w, 1.045 + dy + .02 * (1 - abs(x)), z) for x in (-1, -.5, 0, .5, 1)] for w, dy, z in ((.02, .14, .60), (.115, .10, .72), (.075, .05, .86), (.045, .01, 1.0))], (t.bone, lite(t.bone, .3)), closed=False); eyes(g, t, (0, 1.105, .79), .075, .030, [0, 0, 3, 2, 0, 0, 1, 4, 2, 3][i])
    for k in range(4): [g.spike((sg * (.05 - .006 * k), .985, .85 + .045 * k), (0, -1, 0), .011, .05, '#fff6ea') for sg in (-1, 1)]
    g.skin = 'jaw'; g.tube([(0, .985, .68), (0, .955, .85), (0, .955, .97)], [.07, .05, .025], (dark(t.main), t.main), 8, n=6, squash=.6); [g.spike((sg * .035, .965, .93 - .05 * k), (0, 1, 0), .010, .04, '#fff6ea') for sg in (-1, 1) for k in range(2)]
    g.skin = 'head'
    for s, sg in LR:
        if i in (4, 5, 7): horn(g, t, (sg * .09, 1.17, .62), (sg * .55, .8, -.45), .30 * (1.6 if boss else 1), .035, sg)
        else: g.leaf((sg * .085, 1.15, .62), (sg * .35, 1, -.15), (0, .1, 1), .25, .065, t.dark, t.main, bend=-.05, kind=CLOTH, wind=0); g.leaf((sg * .085, 1.16, .635), (sg * .35, 1, -.15), (0, .1, 1), .19, .038, t.accent, t.light, bend=-.05, kind=CLOTH, wind=0)
    g.skin = ['tail1', 'tail2', 'tail3']
    if i % 3 == 0: g.tube([(0, .76, -.55), (0, .79, -.82), (0, .88, -1.08), (0, .95, -1.28)], [.06, .12, .10, .005], (t.dark, t.main, t.light), 9, n=10, kind=CLOTH); fur(g, (0, .82, -.92), (.10, .10, .26), 110, .22, t.main, t.light, .035, (0, .1, -1))
    elif i % 3 == 1: g.tube([(0, .76, -.55), (0, .79, -.82), (0, .88, -1.08), (0, 1.05, -1.30)], [.055, .05, .035, .02], bd, 8, n=10); g.skin = 'tail3'; adorn(g, t, (0, 1.05, -1.30), (0, .9, -.5), .32)
    else: [g.tube([(0, .76, -.55), (sg * .10, .84, -.82), (sg * .22, .98, -1.06), (sg * .26, 1.14, -1.22)], [.045, .06, .045, .004], (t.dark, t.main, t.accent), 7, n=9, kind=CLOTH) for sg in (-1, 0, 1)]
    for s, sg in LR:
        for u, l, p, th in (('fu', 'fl', 'fp', .095), ('bu', 'bl', 'bp', .115)):
            H = {b[0]: V3(*b[2]) for b in W_B}; a, b, c = H[u + s], H[l + s], H[p + s]; g.skin = [u + s, l + s, p + s]; g.tube([a + V3(0, .06, 0), a * .5 + b * .5, b, c, c + V3(0, -.04, .02)], [th * 1.1 * bk, th * .9, .058, .040, .05], (t.main, t.main, t.dark), 9, n=11)
            g.skin = p + s; g.ball(c + V3(0, -.045, .05), (.065, .05, .10), (dark(t.dark), t.dark), 9, 6); [g.spike(c + V3((k - 1) * .035, -.065, .13), (0, -.2, 1), .014, .06, t.bone) for k in range(3)]
    if boss: g.skin = 'neck'; halo(g, t, (0, 1.10, .28), .52); g.skin = 'head'; [horn(g, t, (sg * .07, 1.2, .56), (sg * .8, .75, -.3), .55, .045, sg) for sg in (-1, 1)]
def gait(f, up, lo, pw, ph, a=34, k=38): return {up: (a * S((f + ph) * TAU), 0, 0), lo: (-k * max(0, C_((f + ph) * TAU)) if up[0] == 'b' else k * max(0, C_((f + ph) * TAU)), 0, 0), pw: (20 * S((f + ph) * TAU + 1), 0, 0)}
def wolf_c():
    def run(f): return {'root': (0, 0, 0, 0, .06 * S(f * TAU), 0), 'hips': (9 * S(f * TAU + 2.4), 0, 0), 'spine': (-12 * S(f * TAU + 2.4), 0, 0), 'chest': (7 * S(f * TAU + 2.2), 0, 0), 'neck': (-6 * S(f * TAU + 2), 0, 0), 'head': (4 * S(f * TAU), 0, 0), 'tail1': (12 * S(f * TAU), 8 * S(f * TAU), 0), 'tail2': (14 * S(f * TAU - .8), 0, 0), 'tail3': (16 * S(f * TAU - 1.6), 0, 0), **gait(f, 'fuL', 'flL', 'fpL', 0, 44, 60), **gait(f, 'fuR', 'flR', 'fpR', .12, 44, 60), **gait(f, 'buL', 'blL', 'bpL', .5, 40, 45), **gait(f, 'buR', 'blR', 'bpR', .62, 40, 45)}
    z = lambda *n: {k: (0,) * 6 for k in n}
    A = ('hips', 'spine', 'chest', 'neck', 'head', 'jaw', 'root', 'fuL', 'fuR', 'flL', 'flR', 'buL', 'buR', 'blL', 'blR')
    return [Clip('idle', length=2.4, loop=True, fn=lambda f: {'chest': (1.5 * S(f * TAU * 2), 0, 0, 0, .008 * S(f * TAU * 2), 0), 'neck': (4 + 3 * S(f * TAU), 10 * S(f * TAU), 0), 'head': (3 * S(f * TAU * 2), 8 * S(f * TAU + .5), 0), 'jaw': (5 + 4 * S(f * TAU * 4), 0, 0), 'tail1': (0, 18 * S(f * TAU * 2), 0), 'tail2': (0, 20 * S(f * TAU * 2 - .8), 0), 'tail3': (0, 22 * S(f * TAU * 2 - 1.6), 0)}),
            Clip('move', length=.5, loop=True, fn=run),
            Clip('attack1', [(0, z(*A)), (.38, {'root': (0, 0, 0, 0, -.12, -.2), 'neck': (-22, 0, 0), 'head': (-10, 0, 0), 'jaw': (34, 0, 0), 'fuL': (-30, 0, 0), 'fuR': (-30, 0, 0), 'flL': (40, 0, 0), 'flR': (40, 0, 0), 'buL': (20, 0, 0), 'buR': (20, 0, 0)}, 'o'), (.52, {}), (.66, {'root': (-8, 0, 0, 0, .25, .75), 'neck': (22, 0, 0), 'head': (12, 0, 0), 'jaw': (0, 0, 0), 'fuL': (-70, 0, 0), 'fuR': (-62, 0, 0), 'flL': (10, 0, 0), 'flR': (10, 0, 0), 'buL': (45, 0, 0), 'buR': (45, 0, 0)}, 'x'), (.82, {'root': (0, 0, 0, 0, 0, .5)}), (1.2, z(*A))]),
            Clip('attack2', [(0, z(*A)), (.35, {'chest': (-12, 25, 0), 'neck': (0, 30, 0), 'fuR': (-95, 0, -10), 'flR': (30, 0, 0), 'root': (0, 10, 0, 0, .05, 0)}, 'o'), (.55, {'chest': (10, -30, 0), 'neck': (0, -25, 0), 'fuR': (-20, 0, 15), 'flR': (0, 0, 0), 'root': (0, -15, 0, 0, 0, .25)}, 'x'), (.75, {'chest': (-12, -28, 0), 'fuL': (-95, 0, 10), 'fuR': (0, 0, 0)}, 'o'), (.92, {'chest': (10, 25, 0), 'neck': (0, 20, 0), 'fuL': (-10, 0, -15)}, 'x'), (1.3, z(*A))]),
            Clip('special', [(0, z(*A)), (.5, {'neck': (-50, 0, 0), 'head': (-35, 0, 0), 'jaw': (30, 0, 0), 'chest': (-8, 0, 0)}, 's'), (1.5, {'neck': (-55, 0, 0), 'head': (-30, 0, 0), 'jaw': (38, 0, 0)}, 'l'), (2., z(*A))])]


# ---------------------------------------------------------------- 3 Käfer
K_B = [('root', None, (0, 0, 0)), ('body', 'root', (0, .42, 0)), ('head', 'body', (0, .42, .40)), ('jawL', 'head', (.08, .38, .62)), ('jawR', 'head', (-.08, .38, .62)), ('shellL', 'body', (.05, .70, .22)), ('shellR', 'body', (-.05, .70, .22))]
for s, sg in LR:
    for k, z in enumerate((.28, 0, -.28)): K_B += [(f'leg{k}{s}', 'body', (sg * .28, .36, z)), (f'shin{k}{s}', f'leg{k}{s}', (sg * .58, .46, z * 1.35))]
def kaefer(g, t, boss):
    i = t.i; H = {b[0]: V3(*b[2]) for b in K_B}; w = [1, 1.05, 1.1, 1.15, 1, 1.05, .82, 1, .95, 1.1][i]; L = [1, 1, 1.05, .9, 1, 1, 1.2, 1, 1.1, 1][i]
    g.skin = 'body'; g.ball((0, .40, -.05), (.33 * w, .20, .46 * L), (dark(t.dark), t.dark), 16, 9); g.skin = 'head'; g.ball((0, .42, .46), (.20, .16, .20), (t.dark, t.main), 14, 9); eyes(g, t, (0, .47, .62), .10, .042, [3, 0, 2, 3, 0, 1, 2, 4, 3, 2][i])
    hk = (lambda f, a: 1 + (.06 * abs(S(a * 6)) if i in (4, 7) else 0))
    for s, sg in LR:                                             # wing cases
        g.skin = 'shell' + s; P = []
        for a in np.linspace(0, math.pi * .62, 8): P.append([(sg * (.015 + .37 * w * S(a) * max(.02, S(math.pi * v) ** .55)), .40 + .33 * C_(a) * max(.02, S(math.pi * v) ** .6) * (1.12 if i in (1, 3) else 1), .30 * L - v * .86 * L) for v in np.linspace(.03, .985, 11)])
        g.surf(P, (lite(t.main, .3), t.main, t.dark), closed=False, kind=CRYSTAL if i in (1, 8) else METAL if i in (5, 7) else MATTE)
        for k in range(3): p = V3(sg * .20 * w, .66 - .05 * k, .12 - .26 * k); [lambda: adorn(g, t, p, (sg * .5, 1, -.2), .17 * (1.6 if boss else 1), .7), lambda: g.ball(p, (.07, .03, .08), t.accent, 9, 6), lambda: g.spike(p, (sg * .5, 1, -.5), .04, .20, t.bone)][(i + k) % 3]()
        g.skin = 'jaw' + s; g.tube([(sg * .08, .38, .60), (sg * .20, .36, .74), (sg * .16, .36, .90), (sg * .02, .37, .97)], [.04, .035, .025, .004], (t.dark, t.bone), 7, n=9)
        for k in range(3):
            g.skin = [f'leg{k}{s}', f'shin{k}{s}']; a, b = H[f'leg{k}{s}'], H[f'shin{k}{s}']; e = V3(sg * .74, 0, a[2] * 1.7); g.tube([a, b, b * .35 + e * .65, e], [.055, .05, .035, .006], (t.dark, t.main, t.dark), 7, n=10); g.spike(b, (sg, .8, 0), .025, .09, t.bone)
    g.skin = 'head'                                             # front horn: 5 designs
    k = i % 5
    if k == 0: g.tube([(0, .52, .56), (0, .72, .74), (0, .98, .72)], [.06, .045, .004], (t.dark, t.bone), 8, n=8)
    elif k == 1: [horn(g, t, (sg * .08, .55, .52), (sg * .4, .8, .5), .34, .04, sg) for sg in (-1, 1)]
    elif k == 2: g.tube([(0, .50, .60), (0, .60, .86), (0, .78, 1.02)], [.06, .05, .03], (t.dark, t.bone), 8, n=8); [g.tube([(0, .74, 1.0), (sg * .10, .84, 1.06), (sg * .14, .96, 1.02)], [.03, .025, .003], t.bone, 6, n=6) for sg in (-1, 1)]
    elif k == 3: adorn(g, t, (0, .56, .50), (0, .9, .5), .36)
    else: [g.tube([(sg * .07, .53, .58), (sg * .22, .74, .74), (sg * .30, .78, .98)], [.018, .014, .010], t.dark, 6, n=8) for sg in (-1, 1)]; [g.ball((sg * .30, .78, 1.0), .04, t.glow, 8, 6, kind=GLOW, par=1.) for sg in (-1, 1)]
    if boss: g.skin = 'body'; halo(g, t, (0, .95, -.3), .45, (0, .5, 1)); g.skin = 'head'; [horn(g, t, (sg * .12, .54, .46), (sg * .7, .8, .3), .5, .05, sg) for sg in (-1, 1)]
def kaefer_c():
    def legs(f, a=26, l=22):
        o = {}
        for s, sg in LR:
            for k in range(3): ph = f * TAU + (k % 2) * math.pi + (0 if sg > 0 else math.pi); o[f'leg{k}{s}'] = (0, a * S(ph) * 1., sg * max(0, C_(ph)) * l); o[f'shin{k}{s}'] = (0, 0, -sg * max(0, C_(ph)) * l * .5)
        return o
    z = {k: (0,) * 6 for k in ('body', 'head', 'jawL', 'jawR', 'shellL', 'shellR', 'root')}
    return [Clip('idle', length=1.8, loop=True, fn=lambda f: {'body': (0, 0, 0, 0, .012 * S(f * TAU * 2), 0), 'head': (4 * S(f * TAU), 6 * S(f * TAU * 2), 0), 'jawL': (0, 8 * S(f * TAU * 4), 0), 'jawR': (0, -8 * S(f * TAU * 4), 0), 'shellL': (0, 0, 2 + 2 * S(f * TAU * 2)), 'shellR': (0, 0, -2 - 2 * S(f * TAU * 2))}),
            Clip('move', length=.42, loop=True, fn=lambda f: {'body': (0, 3 * S(f * TAU), 3 * S(f * TAU), 0, .02 * S(f * TAU * 2), 0), 'head': (0, -4 * S(f * TAU), 0), **legs(f)}),
            Clip('attack1', [(0, z), (.4, {'body': (-24, 0, 0, 0, .08, -.15), 'head': (-20, 0, 0), 'jawL': (0, 35, 0), 'jawR': (0, -35, 0)}, 'o'), (.58, {'body': (14, 0, 0, 0, .02, .45), 'head': (25, 0, 0), 'jawL': (0, -14, 0), 'jawR': (0, 14, 0)}, 'x'), (.75, {}), (1.1, z)]),
            Clip('attack2', [(0, z), (.6, {'body': (10, 0, 0, 0, -.08, -.3), 'head': (18, 0, 0)}, 'o'), (.75, {'body': (6, 0, 0, 0, 0, .3)}, 'x'), (1.3, {'body': (6, 0, 0, 0, 0, .3)}, 'l'), (1.6, z)], fn=lambda f: legs(f * 5, 30) if .35 < f < .85 else {}),
            Clip('special', [(0, z), (.35, {'shellL': (0, 25, 60), 'shellR': (0, -25, -60), 'body': (-12, 0, 0, 0, .3, 0)}, 'o'), (1.1, {'body': (-6, 0, 0, 0, .7, 0)}, 's'), (1.35, {'body': (12, 0, 0, 0, -.05, 0), 'shellL': (0, 0, 0), 'shellR': (0, 0, 0)}, 'x'), (1.7, z)], fn=lambda f: {'shellL': (0, 0, 14 * S(f * TAU * 14)), 'shellR': (0, 0, -14 * S(f * TAU * 14))} if .2 < f < .72 else {})]


# ---------------------------------------------------------------- humanoid rig (Pilzling, Ritter, Golem share the clip builder)
def hum(hip, kn, an, ch, nk, hd, sh, el, ha, lw):
    B = [('root', None, (0, 0, 0)), ('hips', 'root', (0, hip, 0)), ('chest', 'hips', (0, ch, 0)), ('head', 'chest', (0, nk, 0))]
    for s, sg in LR: B += [('arm' + s, 'chest', (sg * sh[0], sh[1], 0)), ('fore' + s, 'arm' + s, (sg * el[0], el[1], el[2])), ('hand' + s, 'fore' + s, (sg * ha[0], ha[1], ha[2])), ('leg' + s, 'hips', (sg * lw, hip - .02, 0)), ('shin' + s, 'leg' + s, (sg * lw * 1.05, kn, .01)), ('foot' + s, 'shin' + s, (sg * lw * 1.08, an, -.01))]
    return B
def hum_c(weight=1., weapon=True, stomp=False):
    w = weight; z = {k: (0,) * 6 for k in ('root', 'hips', 'chest', 'head', 'armL', 'armR', 'foreL', 'foreR', 'handR', 'legL', 'legR', 'shinL', 'shinR')}
    def walk(f): s, c = S(f * TAU), C_(f * TAU); return {'root': (0, 0, 0, 0, .03 * abs(s) * w, 0), 'hips': (4, 7 * s, 3 * c), 'chest': (6, -10 * s, -3 * c), 'head': (-4, 4 * s, 0), 'legL': (-34 * s, 0, 0), 'legR': (34 * s, 0, 0), 'shinL': (42 * max(0, c), 0, 0), 'shinR': (42 * max(0, -c), 0, 0), 'armL': (30 * s, 0, 9), 'armR': (-30 * s, 0, -9), 'foreL': (-25, 0, 0), 'foreR': (-25, 0, 0)}
    T_ = lambda a: a * (.75 + .35 * w)
    return [Clip('idle', length=2.2, loop=True, fn=lambda f: {'hips': (0, 0, 0, 0, -.012 * w + .012 * w * S(f * TAU), 0), 'chest': (2 * S(f * TAU + .5), 0, 1.5 * S(f * TAU)), 'head': (2 * S(f * TAU), 7 * S(f * TAU + 1), 0), 'armL': (4 * S(f * TAU), 0, 9 + 2 * S(f * TAU)), 'armR': (4 * S(f * TAU + 1), 0, -9 - 2 * S(f * TAU)), 'foreL': (-16, 0, 0), 'foreR': (-24, 0, 0)}),
            Clip('move', length=T_(.72), loop=True, fn=walk),
            Clip('attack1', [(0, z), (T_(.42), {'chest': (-16, -28, 0), 'armR': (-165, 0, -18), 'foreR': (-60, 0, 0), 'armL': (-35, 0, 25), 'hips': (0, -12, 0), 'legL': (-22, 0, 0), 'legR': (16, 0, 0)}, 'o'), (T_(.54), {}), (T_(.66), {'chest': (36, 20, 0), 'armR': (-40, 0, 8), 'foreR': (-6, 0, 0), 'armL': (20, 0, 20), 'root': (0, 0, 0, 0, -.05, .25), 'legL': (-34, 0, 0), 'shinL': (26, 0, 0)}, 'x'), (T_(.9), {}), (T_(1.25), z)]),
            Clip('attack2', [(0, z), (T_(.38), {'hips': (0, -35, 0), 'chest': (6, -48, 0), 'armR': (-75, -60, -30), 'foreR': (-40, 0, 0), 'armL': (-30, 0, 30)}, 'o'), (T_(.62), {'hips': (0, 30, 0), 'chest': (10, 55, 0), 'armR': (-80, 45, 10), 'foreR': (-5, 0, 0), 'root': (0, 0, 0, 0, 0, .2)}, 'x'), (T_(.80), {}), (T_(1.02), {'hips': (0, -20, 0), 'chest': (10, -40, 0), 'armR': (-85, -50, -30)}, 'x'), (T_(1.4), z)]),
            Clip('special', [(0, z), (T_(.45), {'chest': (-24, 0, 0), 'head': (-14, 0, 0), 'armL': (-170, 0, 14), 'armR': (-170, 0, -14), 'foreL': (-30, 0, 0), 'foreR': (-30, 0, 0), 'root': (0, 0, 0, 0, .10 + .25 * (not stomp), 0), 'legL': (-12, 0, 0), 'legR': (-12, 0, 0), 'shinL': (30, 0, 0), 'shinR': (30, 0, 0)}, 'o'), (T_(.62), {}), (T_(.74), {'chest': (48, 0, 0), 'head': (-20, 0, 0), 'armL': (-55, 0, 10), 'armR': (-55, 0, -10), 'foreL': (0, 0, 0), 'foreR': (0, 0, 0), 'root': (0, 0, 0, 0, -.12, .1), 'legL': (-40, 0, 0), 'legR': (-40, 0, 0), 'shinL': (55, 0, 0), 'shinR': (55, 0, 0)}, 'x'), (T_(1.05), {}), (T_(1.5), z)])]


# ---------------------------------------------------------------- 4 Pilzling / Waldgeist: big hat, small body
P_B = hum(.36, .20, .06, .52, .72, .80, (.17, .66), (.30, .50, .03), (.36, .34, .10), .10)
def pilzling(g, t, boss):
    i = t.i; H = {b[0]: V3(*b[2]) for b in P_B}; g.skin = ['hips', 'chest']; skin_ = lite(t.bone, .1); g.lathe([(.10, .26), (.20, .30), (.215, .42), (.17, .60), (.13, .74)], (t.main, t.main, skin_, skin_), 14); g.torus(.205, .022, t.wood, (0, .42, 0), seg=16); adorn(g, t, (.0, .43, .20), (0, .1, 1), .13)
    for k in range(9): a = k * TAU / 9; g.leaf((.19 * S(a), .42, .19 * C_(a)), (S(a) * .5, -1, C_(a) * .5), (S(a), 0, C_(a)), .20, .07, t.dark, t.main, kind=CLOTH, wind=.4)
    g.skin = 'head'; g.ball((0, .83, .02), (.20, .17, .19), (dark(skin_, .85), skin_), 16, 10); eyes(g, t, (0, .84, .195), .075, .036, [1, 0, 0, 2, 1, 0, 3, 4, 1, 3][i]); g.ball((0, .775, .205), (.028, .014, .01), '#3a2430', 8, 5)
    hat = [[(.13, .88), (.46, .86), (.50, .92), (.40, 1.06), (.22, 1.17), (.001, 1.21)], [(.13, .90), (.34, .84), (.36, .92), (.28, 1.12), (.14, 1.36), (.001, 1.58)], [(.13, .88), (.42, .98), (.50, 1.10), (.44, 1.14), (.2, 1.06), (.001, 1.04)], [(.13, .90), (.60, .80), (.62, .85), (.46, 1.0), (.2, 1.10), (.001, 1.13)], [(.13, .88), (.30, .82), (.40, .92), (.42, 1.08), (.30, 1.24), (.001, 1.32)]][[0, 1, 2, 3, 4, 3, 1, 0, 4, 2][i]]
    if boss: hat = [(r * 1.35, .88 + (y - .88) * 1.5) for r, y in hat]
    cap = [t.accent, t.accent, t.steel, t.accent, t.main, t.main, t.dark, t.metal, t.main, t.dark][i]; g.lathe(hat, [lite(t.light, .1), t.glow if i in (3, 8, 9) else lite(t.light, .1), cap, cap, lite(cap, .12), lite(cap, .25)], 22, mod=(lambda f, a: 1 + .07 * S(a * [5, 6, 5, 3, 8, 4, 5, 12, 5, 7][i])) if i not in (0,) else None, kind=METAL if i == 7 else MATTE)
    y = max(p[1] for p in hat); [g.ball((.30 * S(a) * (1.3 if boss else 1), y - .13 - .03 * (k % 2), .30 * C_(a) * (1.3 if boss else 1)), (.055, .035, .055), t.light if k % 2 else t.glow, 8, 5, kind=MATTE if k % 2 else GLOW, par=.4) for k, a in enumerate(np.linspace(0, TAU, 8)[:-1])]; adorn(g, t, (0, y - .02, 0), (.1, 1, 0), .28 * (1.6 if boss else 1))
    for s, sg in LR:
        g.skin = ['arm' + s, 'fore' + s, 'hand' + s]; g.tube([H['arm' + s], H['fore' + s], H['hand' + s]], [.05, .042, .05], (t.main, skin_), 8, n=9); g.skin = 'hand' + s; g.ball(H['hand' + s], .062, skin_, 9, 7)
        g.skin = ['leg' + s, 'shin' + s]; g.tube([H['leg' + s] + V3(0, .03, 0), H['shin' + s], H['foot' + s]], [.065, .055, .055], (t.main, t.dark), 8, n=8); g.skin = 'foot' + s; g.ball(H['foot' + s] + V3(0, -.01, .035), (.07, .055, .11), t.wood, 9, 6)
    g.skin = 'handR'; h = H['handR']                                # five kinds of arms
    k = i % 5
    if k in (0, 3): g.tube([h - V3(0, .32, 0), h + V3(0, .42, 0)], .020, t.wood, 7); adorn(g, t, h + V3(0, .42, 0), (0, 1, 0), .26); g.ball(h + V3(0, .50, .02), .05, t.glow, 9, 7, kind=GLOW, par=1.)
    elif k == 1: g.tube([h - V3(0, .05, 0), h + V3(0, .30, .05), h + V3(0, .50, .10)], [.022, .05, .09], (t.wood, lite(t.wood, .2)), 8, n=8); [g.spike(h + V3(.07 * S(a), .44, .09 + .07 * C_(a)), (S(a), .3, C_(a)), .02, .08, t.bone) for a in (0, 1.6, 3.1, 4.7)]
    elif k == 2: g.push(h, (.2, 0, 0)); c, w, n = __import__('weapons').SHAPE[t.key]; g.blade(.62, .05, .013, t.steel, lite(t.steel, .4), c, w, n, glow=t.glow, base=(0, .05, 0)); g.stack.pop()
    else: g.gear(h + V3(0, .02, .05), .17, .02, t.metal, 9, M=look((1, 0, 0))) if i == 7 else [g.crystal(h + V3(0, .04, 0), (S(a) * .5, 1, C_(a) * .5), .035, .30, t.accent) for a in (0, 2, 4)]
    if boss: g.skin = 'chest'; halo(g, t, (0, .95, -.35), .55); [adorn(g, t, (sg * .20, .68, -.05), (sg, .6, -.2), .3) for sg in (-1, 1)]


# ---------------------------------------------------------------- 5 Golem
G_B = hum(.95, .52, .14, 1.35, 1.95, 2.1, (.62, 1.78), (.82, 1.25, .04), (.88, .72, .14), .27)
def golem(g, t, boss):
    i = t.i; H = {b[0]: V3(*b[2]) for b in G_B}; a_, b_ = t.main, lite(t.main, .22); rd = i in (0, 3, 4, 9); knd = CRYSTAL if i in (1, 8) else METAL if i == 7 else MATTE
    def chunk(c, s, r=(0, 0, 0), top=1., col=None):
        col = col or (dark(a_, .75), b_); s = np.asarray(s, float)
        if rd: g.ball(c, s * .56, col, 13, 8, amp=.22, freq=1.7, seed=g.rnd.random() * 50, kind=knd)
        elif i in (1, 2, 6, 8): g.ball(c, s * .60, col, 7, 5, amp=.30, freq=1.6, seed=g.rnd.random() * 50, flat=True, kind=knd)
        else: g.box(s, col, c, .07, r, top, kind=knd)
    g.skin = 'chest'; chunk((0, 1.62, 0), (1.15, .78, .72), top=1.12); chunk((0, 1.95, -.12), (.80, .34, .55)); g.skin = 'hips'; chunk((0, 1.08, 0), (.70, .42, .50)); g.ball((0, 1.27, 0), (.26, .16, .22), t.dark, 10, 7)
    g.skin = 'chest'; g.ball((0, 1.62, .36), (.17, .17, .10), t.glow, 12, 8, kind=GLOW, par=1.); g.torus(.20, .035, t.metal, (0, 1.62, .37), M=look((0, 0, 1)), seg=16, kind=METAL)
    for k in range(6): q = k * TAU / 6 + .4; e = V3(C_(q), S(q), 0); g.tube([V3(0, 1.62, .40) + e * .2, V3(0, 1.62, .385) + e * .33 + V3(.03, .02, 0), V3(0, 1.62, .34) + e * (.44 + .08 * (k % 2))], [.018, .012, .004], t.glow, 5, n=5, kind=GLOW, par=.7)
    g.skin = 'head'; chunk((0, 2.12, .16), (.42, .36, .40), top=.9); chunk((0, 2.02, .28), (.34, .16, .25), col=(dark(a_, .6), a_)); eyes(g, t, (0, 2.15, .39), .10, .045, [1, 0, 0, 4, 2, 4, 0, 4, 2, 3][i])
    if i % 2: [horn(g, t, (sg * .18, 2.25, .12), (sg * .8, .6, 0), .38 * (1.5 if boss else 1), .06, sg) for sg in (-1, 1)]
    else: adorn(g, t, (0, 2.28, .1), (0, 1, -.1), .36 * (1.5 if boss else 1))
    g.skin = 'chest'
    for sg in (-1, 1): adorn(g, t, (sg * .50, 2.02, -.05), (sg * .5, 1, -.2), .42 * (1.5 if boss else 1)); adorn(g, t, (sg * .25, 1.9, -.36), (sg * .3, .7, -1), .34)
    for s, sg in LR:
        g.skin = 'arm' + s; chunk(H['arm' + s] + V3(sg * .06, .02, 0), (.44, .44, .44)); chunk((H['arm' + s] + H['fore' + s]) / 2 + V3(0, -.08, 0), (.28, .34, .28), col=(dark(a_, .6), a_)); g.skin = 'fore' + s; chunk(H['fore' + s] + V3(0, -.20, .04), (.40, .56, .40), top=.8); g.torus(.20, .03, t.glow if i in (2, 7) else t.metal, H['fore' + s] + V3(0, -.10, .03), seg=14, kind=GLOW if i in (2, 7) else METAL)
        g.skin = 'hand' + s; chunk(H['hand' + s] + V3(0, -.08, .02), (.42, .34, .42)); [chunk(H['hand' + s] + V3(sg * -.02 + (k - 1) * .13, -.26, .10), (.13, .18, .16), col=(dark(a_, .6), a_)) for k in range(3)]
        g.skin = 'leg' + s; chunk(H['leg' + s] + V3(0, -.18, 0), (.36, .46, .36), top=1.1); g.skin = 'shin' + s; chunk(H['shin' + s] + V3(0, -.18, 0), (.38, .42, .38), top=.85); g.skin = 'foot' + s; chunk(H['foot' + s] + V3(0, -.03, .07), (.42, .22, .56), top=.85)
    if boss: g.skin = 'chest'; halo(g, t, (0, 2.45, -.55), .95)


# ---------------------------------------------------------------- 6 Falter
F_B = [('root', None, (0, 0, 0)), ('body', 'root', (0, 1.45, 0)), ('head', 'body', (0, 1.55, .20)), ('abd1', 'body', (0, 1.36, -.16)), ('abd2', 'abd1', (0, 1.20, -.36))]
for s, sg in LR: F_B += [('w' + s, 'body', (sg * .09, 1.52, .04)), ('wt' + s, 'w' + s, (sg * .55, 1.62, .06)), ('v' + s, 'body', (sg * .08, 1.42, -.06)), ('vt' + s, 'v' + s, (sg * .42, 1.20, -.16))]
def falter(g, t, boss):
    i = t.i; bd = (t.dark, t.main, t.light); g.skin = 'body'; g.ball((0, 1.47, .02), (.13, .15, .17), bd, 14, 9); fur(g, (0, 1.54, .08), (.13, .10, .12), 120, .11, t.light, lite(t.light, .4), .025, (0, -.4, .4))
    g.skin = ['abd1', 'abd2']; g.tube([(0, 1.42, -.08), (0, 1.34, -.22), (0, 1.20, -.38), (0, 1.02, -.46)], [.10, .115, .085, .012], [t.main, t.dark, t.main, t.dark, t.accent], 10, n=12); g.skin = 'abd2'
    if i in (2, 5, 6, 9): g.spike((0, 1.05, -.45), (0, -.8, -.3), .03, .22, t.bone)
    else: g.ball((0, 1.05, -.45), .055, t.glow, 10, 7, kind=GLOW, par=1.)
    g.skin = 'head'; g.ball((0, 1.58, .27), (.12, .11, .11), (t.main, t.light), 13, 9); eyes(g, t, (0, 1.59, .36), .065, .034, [1, 1, 3, 2, 1, 0, 3, 4, 2, 3][i])
    for sg in (-1, 1): g.tube([(sg * .05, 1.67, .30), (sg * .16, 1.82, .36), (sg * .28, 1.86, .30)], [.012, .010, .008], t.dark, 5, n=7); [g.leaf((sg * (.10 + .05 * k), 1.76 + .03 * k, .34), (sg * .3, .9 - .3 * k, .2), (0, 0, 1), .11, .022, t.accent, kind=CLOTH, wind=0) for k in range(3)]
    if boss: [horn(g, t, (sg * .07, 1.67, .24), (sg * .5, .9, -.1), .34, .035, sg) for sg in (-1, 1)]; g.skin = 'body'; halo(g, t, (0, 1.72, -.22), .42)
    e_ = [.06, .10, .16, .05, .12, .04, .18, .10, .13, .20][i]; fq = [5, 7, 9, 3, 11, 4, 6, 14, 5, 8][i]
    for s, sg in LR:                                             # wings as patterned sheets
        for nm, base, d1, L, W, top in (('w', (sg * .08, 1.52, .05), V3(sg, .42, .10), .98, .50, 1), ('v', (sg * .07, 1.42, -.05), V3(sg * .85, -.62, -.18), .72, .40, 0)):
            g.skin = [nm + s, nm + 't' + s]; d = norm(d1); up = norm(np.cross(d, (0, .25, 1)) * -sg); up = up if up[1] > 0 else -up; nrm_ = norm(np.cross(d, up)); P = []; nu, nv = 9, 9; col = lambda u, v, p: t.glow if (abs((u - .5) ** 2 * 3.4 + (v - .62) ** 2 * 5 - .10) < .035) else mix(t.accent if i % 2 else t.light, t.light if i % 2 else t.accent, v) if v > .84 or u < .1 or u > .78 else mix(t.main, t.dark, abs(S(u * fq + v * 3)) * .7 + .3 * (1 - v))
            for v in np.linspace(0, 1, nv):
                w = W * (.10 + S(min(1, v * .78 + .1) * math.pi) ** .7) * (1 + e_ * S(v * fq * 2)); P.append([np.array(base) + d * L * v * (1 + e_ * abs(S(u * fq)) * (v > .6)) + up * w * (u - (.38 if top else .62)) + nrm_ * .05 * S(v * 3) * (u - .5) for u in np.linspace(0, 1, nu)])
            g.surf(P, col, closed=False, kind=CLOTH); g.tube([P[j][0 if not top else -1] for j in range(0, nv, 2)], [.018, .010, .003], t.dark, 5, n=9)
        g.skin = 'w' + s; adorn(g, t, (sg * .16, 1.56, .10), (sg * .5, .5, 1), .13)
        g.skin = 'body'; [g.tube([(sg * .07, 1.38, .08 - .08 * k), (sg * .16, 1.24, .12 - .1 * k), (sg * .12, 1.10, .16 - .1 * k)], [.016, .012, .004], t.dark, 5, n=6) for k in range(3)]
def falter_c():
    def flap(f, k=1., n=1, a=38): q = f * TAU * n; return {'root': (0, 0, 0, 0, -.05 * S(q) * k, 0), 'wL': (0, 0, a * S(q)), 'wR': (0, 0, -a * S(q)), 'wtL': (0, 0, a * .7 * S(q - .9)), 'wtR': (0, 0, -a * .7 * S(q - .9)), 'vL': (0, 0, a * .7 * S(q - .5)), 'vR': (0, 0, -a * .7 * S(q - .5)), 'vtL': (0, 0, 14 * S(q - 1.4)), 'vtR': (0, 0, -14 * S(q - 1.4)), 'abd1': (8 * S(q + 1), 0, 0), 'abd2': (12 * S(q), 0, 0)}
    z = {k: (0,) * 6 for k in ('body', 'head', 'abd1', 'abd2', 'root')}
    return [Clip('idle', length=1., loop=True, fn=lambda f: flap(f, 1.2, 2, 30)), Clip('move', length=.6, loop=True, fn=lambda f: {**flap(f, 1, 2, 42), 'body': (18, 0, 0)}),
            Clip('attack1', [(0, z), (.4, {'body': (-35, 0, 0, 0, .35, -.3)}, 'o'), (.62, {'body': (45, 0, 0, 0, -.75, .7)}, 'x'), (.8, {}), (1.2, z)], fn=lambda f: flap(f, .3, 5, 45)),
            Clip('attack2', [(0, z), (.45, {'abd1': (-40, 0, 0), 'abd2': (-60, 0, 0), 'body': (-20, 0, 0)}, 'o'), (.6, {'abd1': (20, 0, 0), 'body': (12, 0, 0)}, 'x'), (1., z)], fn=lambda f: flap(f, .3, 4, 25)),
            Clip('special', [(0, z), (.5, {'root': (0, 0, 0, 0, .5, 0)}, 'o'), (1.3, {'root': (0, 1080, 0, 0, .5, 0)}, 's'), (1.7, {'root': (0, 1080, 0)}, 's')], fn=lambda f: flap(f, .3, 8, 34))]


# ---------------------------------------------------------------- 7 Wyrm: coiled serpent
Y_B = [('root', None, (0, 0, 0))]; YP = [(-.10, .16, -.78), (.42, .16, -.50), (.46, .17, .02), (.05, .20, .26), (-.24, .34, .02), (-.10, .72, -.22), (.0, 1.12, -.20), (0, 1.46, -.04), (0, 1.72, .16)]
for k, p in enumerate(YP): Y_B.append((f's{k}', f's{k - 1}' if k else 'root', p))
Y_B += [('head', 's8', (0, 1.86, .30)), ('jaw', 'head', (0, 1.80, .36)), ('frL', 'head', (.12, 1.90, .28)), ('frR', 'head', (-.12, 1.90, .28)), ('tail', 'root', (-.55, .13, -.80))]
def wyrm(g, t, boss):
    i = t.i; g.skin = ['tail'] + [f's{k}' for k in range(9)] + ['head']; k_ = [1, 1.1, 1.05, 1.15, .95, 1, .85, 1, .9, 1.1][i]
    pat = lambda u, v, p: mix(t.light, t.bone, .5) if .60 < u < .90 else mix(t.main, t.dark, .9 if int(v * [26, 34, 18, 22, 30, 24, 40, 28, 20, 16][i]) % 2 else .15)
    g.tube([(-1.05, .06, -.62), (-.55, .13, -.80)] + YP + [(0, 1.84, .28)], np.array([.012, .09, .15, .18, .19, .20, .20, .19, .17, .15, .13, .12]) * k_, pat, 14, n=46, up=(0, 1, .2)); Q = smooth_path([(-1.05, .06, -.62), (-.55, .13, -.80)] + YP + [(0, 1.84, .28)], 46)
    for j in range(5, 43, 3):                                    # back crest follows the spine
        d = norm(Q[j + 1] - Q[j - 1]); b = V3(0, 1, 0) if j < 26 else V3(0, .25, -1); b = norm(b - d * (b @ d)); s_ = (.12 + .10 * S(j / 46 * math.pi)) * (1.5 if boss else 1); p = Q[j] + b * .15 * k_; m = i % 5
        if m == 0: g.leaf(p, b - d * .4, d, s_ * 1.5, s_ * .45, t.dark, t.accent, kind=CLOTH, wind=.1)
        elif m == 1: g.crystal(p, b - d * .3, s_ * .22, s_ * 1.3, t.accent)
        elif m == 2: g.spike(p, b - d * .5, s_ * .3, s_ * 1.3, (t.dark, t.bone), sides=5, flat=True)
        elif m == 3 and j % 2: adorn(g, t, p, b, s_ * 1.2, .6)
        else: g.box((.05, s_ * .8, .13), (t.main, t.metal), p, .015, kind=METAL)
    g.skin = 'head'; g.tube([(0, 1.83, .22), (0, 1.90, .38), (0, 1.86, .60), (0, 1.80, .76)], [.12, .155, .11, .05], (t.main, lite(t.main, .15)), 12, n=10, squash=.72); eyes(g, t, (0, 1.95, .53), .095, .038, [0, 0, 3, 2, 0, 0, 1, 4, 2, 3][i]); [g.spike((sg * .055, 1.80, .70), (0, -1, .1), .016, .13, '#fff6ea') for sg in (-1, 1)]
    for s, sg in LR: horn(g, t, (sg * .09, 1.99, .36), (sg * .45, .6, -.75), .42 * (1.5 if boss else 1), .045, sg)
    g.skin = 'jaw'; g.tube([(0, 1.79, .34), (0, 1.74, .55), (0, 1.74, .71)], [.10, .075, .03], (t.dark, t.bone), 9, n=7, squash=.5); g.tube([(0, 1.77, .55), (0, 1.77, .82), (.03, 1.74, .92)], [.012, .010, .003], t.accent, 5, n=6)
    for s, sg in LR:
        g.skin = 'fr' + s
        for k in range(5): a = .9 - k * .42; e = V3(sg * C_(a), S(a), -.35); g.leaf((sg * .10, 1.90 - .02 * k, .28), e, (0, .1, 1), .38 * (1.3 if boss else 1), .085, t.main, t.accent, bend=-.1, kind=CLOTH, wind=.15)
    if boss: g.skin = 's8'; halo(g, t, (0, 2.02, -.05), .55)
def wyrm_c():
    sway = lambda f, a=1., n=1: {f's{k}': (3 * a * S(f * TAU * n + k * .6), 5 * a * S(f * TAU * n + k * .8), 0) for k in range(4, 9)}
    z = {k: (0,) * 6 for k in ['head', 'jaw', 'frL', 'frR', 'root'] + [f's{k}' for k in range(9)]}
    return [Clip('idle', length=2.6, loop=True, fn=lambda f: {**sway(f), 'head': (-4 * S(f * TAU), -14 * S(f * TAU + 1), 0), 'jaw': (6 + 6 * S(f * TAU * 2), 0, 0), 'frL': (0, 0, 6 * S(f * TAU * 2)), 'frR': (0, 0, -6 * S(f * TAU * 2)), 'tail': (0, 14 * S(f * TAU * 2), 0)}),
            Clip('move', length=1., loop=True, fn=lambda f: {**sway(f, 1.6), 's1': (0, 6 * S(f * TAU), 0), 's2': (0, 6 * S(f * TAU + 1), 0), 'root': (0, 6 * S(f * TAU), 0, .05 * S(f * TAU), .03 * abs(S(f * TAU)), 0), 'tail': (0, 24 * S(f * TAU), 0)}),
            Clip('attack1', [(0, z), (.45, {'s5': (-14, 0, 0), 's6': (-16, 0, 0), 's7': (-18, 0, 0), 's8': (-16, 0, 0), 'head': (30, 0, 0), 'jaw': (42, 0, 0), 'frL': (0, 25, 15), 'frR': (0, -25, -15)}, 'o'), (.6, {'s5': (26, 0, 0), 's6': (28, 0, 0), 's7': (30, 0, 0), 's8': (10, 0, 0), 'head': (-40, 0, 0), 'jaw': (0, 0, 0), 'root': (0, 0, 0, 0, 0, .35)}, 'x'), (.8, {}), (1.25, z)]),
            Clip('attack2', [(0, z), (.5, {'root': (0, -70, 0), 's6': (10, 0, 0)}, 'o'), (.8, {'root': (0, 290, 0), 's6': (30, 0, 0)}, 'x'), (1.3, {**z, 'root': (0, 360, 0)}, 'o')]),
            Clip('special', [(0, z), (.5, {'s6': (-14, 0, 0), 's7': (-20, 0, 0), 'head': (-20, 0, 0), 'jaw': (10, 0, 0), 'frL': (0, 30, 20), 'frR': (0, -30, -20)}, 'o'), (.7, {'s6': (12, 0, 0), 's7': (18, 0, 0), 'head': (0, 0, 0), 'jaw': (46, 0, 0)}, 'x'), (1.5, {}), (2., z)], fn=lambda f: {'head': (0, 30 * S((f - .35) * 9), 0)} if .35 < f < .75 else {})]


# ---------------------------------------------------------------- 8 Hohlritter
R_B = hum(.98, .54, .10, 1.18, 1.52, 1.64, (.23, 1.44), (.31, 1.18, -.02), (.34, .92, .08), .11)
def ritter(g, t, boss):
    i = t.i; H = {b[0]: V3(*b[2]) for b in R_B}; m1, m2 = t.steel, t.metal; ar = (dark(m1, .75), m1, lite(m1, .2)); kM = CRYSTAL if i in (1, 8) else METAL
    g.skin = 'chest'; g.loft([(0, 1.10, 0, .13, .10), (0, 1.22, .01, .17, .13), (0, 1.38, .015, .22, .155), (0, 1.47, 0, .19, .13), (0, 1.53, 0, .09, .08)], ar, 16, pw=2.4, kind=kM); g.torus(.215, .014, m2, (0, 1.40, .012), seg=18, sq=1, M=np.diag([1, 1, .72]), kind=METAL); g.ball((0, 1.36, .155), .040, t.glow, 9, 7, kind=GLOW, par=1.); adorn(g, t, (0, 1.30, .14), (0, -.2, 1), .10)
    g.skin = 'hips'; g.loft([(0, .92, 0, .15, .12), (0, 1.02, 0, .14, .105), (0, 1.12, 0, .12, .09)], (t.dark, t.main), 14); g.torus(.142, .018, m2, (0, 1.03, 0), M=np.diag([1, 1, .78]), seg=16, kind=METAL)
    for k in range(7): a = k * TAU / 7; L = [.42, .30, .50, .26, .38, .46, .34, .28, .44, .62][i]; g.leaf((.13 * S(a), 1.0, .10 * C_(a)), (S(a) * .30, -1, C_(a) * .30), (S(a), 0, C_(a)), L * (1 + .2 * (k % 2)), .085, t.cloth, t.main, bend=0, kind=CLOTH, wind=.6)
    g.skin = 'chest'; P = [[(u * (.20 + .16 * v), 1.46 - v * [.9, .7, 1.05, .6, .8, 1.0, .75, .55, 1.0, 1.15][i] * (1 + .06 * S(u * 9)), -.13 - .16 * v - .03 * C_(u * 6)) for u in np.linspace(-1, 1, 9)] for v in np.linspace(0, 1, 7)]; g.surf(P, (t.main, t.main, t.dark), closed=False, kind=CLOTH, par=np.linspace(0, .8, 7))
    g.skin = 'head'; g.ball((0, 1.66, .01), (.115, .14, .125), '#120e1e', 12, 8); k = i % 5
    if k == 0: g.lathe([(.125, 1.55), (.14, 1.62), (.135, 1.74), (.09, 1.84), (.001, 1.88)], ar, 14, c=(0, 0, -.01), kind=kM); g.box((.24, .035, .06), '#120e1e', (0, 1.69, .115), .01)
    elif k == 1: g.lathe([(.12, 1.54), (.135, 1.66), (.12, 1.78), (.05, 1.92), (.001, 2.02)], ar, 6, flat=True, kind=kM); g.box((.05, .20, .06), '#120e1e', (0, 1.64, .115), .01)
    elif k == 2: g.ball((0, 1.70, -.01), (.145, .15, .15), ar, 14, 9, deform=lambda P: np.where(P[..., 2:3] > .09, P * [1, 1, .72], P), kind=kM); g.box((.22, .06, .04), '#120e1e', (0, 1.68, .105), .01)
    elif k == 3: g.lathe([(.11, 1.54), (.14, 1.60), (.145, 1.80), (.15, 1.82), (.001, 1.83)], ar, 8, flat=True, kind=kM); g.box((.22, .03, .05), '#120e1e', (0, 1.70, .13), .008)
    else: g.ball((0, 1.68, .02), (.12, .15, .12), (t.bone, lite(t.bone, .3)), 13, 9); g.lathe([(.16, 1.58), (.17, 1.72), (.12, 1.86), (.001, 1.92)], (t.dark, t.main), 14, c=(0, 0, -.04), kind=CLOTH)
    eyes(g, t, (0, 1.69, .135), .048, .024, [1, 4, 0, 1, 0, 1, 4, 0, 0, 2][i])
    if i in (0, 2, 5, 6, 9) or boss: [horn(g, t, (sg * .10, 1.80, 0), (sg * .75, .6, -.1), .26 * (1.7 if boss else 1), .032, sg) for sg in (-1, 1)]
    else: adorn(g, t, (0, 1.87, -.02), (0, 1, -.35), .24)
    for s, sg in LR:
        g.skin = 'arm' + s; g.ball(H['arm' + s] + V3(sg * .05, .02, 0), (.115, .10, .115), ar, 12, 8, kind=kM); adorn(g, t, H['arm' + s] + V3(sg * .08, .08, 0), (sg * .8, 1, 0), .16 * (1.7 if boss else 1), .8); g.skin = ['arm' + s, 'fore' + s]; g.tube([H['arm' + s], H['fore' + s], H['hand' + s]], [.055, .045, .045], t.dark, 8, n=8)
        g.skin = 'fore' + s; q = H['fore' + s] * .35 + H['hand' + s] * .65; g.tube([H['fore' + s] * .8 + H['hand' + s] * .2, H['hand' + s]], [.068, .055], ar, 9, kind=kM); g.ball(H['fore' + s], .06, m2, 9, 6, kind=METAL); g.skin = 'hand' + s; g.ball(H['hand' + s] + V3(0, -.03, .01), (.05, .06, .055), ar, 9, 7, kind=kM)
        g.skin = ['leg' + s, 'shin' + s]; g.tube([H['leg' + s], H['shin' + s], H['foot' + s]], [.08, .06, .05], t.dark, 8, n=8); g.skin = 'leg' + s; g.tube([H['leg' + s] - V3(0, .10, 0), H['shin' + s] + V3(0, .06, 0)], [.092, .075], ar, 9, kind=kM); g.skin = 'shin' + s; g.tube([H['shin' + s] + V3(0, .02, .01), H['foot' + s] + V3(0, .02, 0)], [.076, .062], ar, 9, kind=kM); g.ball(H['shin' + s] + V3(0, 0, .05), .05, m2, 8, 6, kind=METAL); g.skin = 'foot' + s; g.ball(H['foot' + s] + V3(0, -.045, .06), (.062, .055, .135), ar, 9, 6, kind=kM)
    import weapons as Wp; h = H['handR'] + V3(0, -.03, .02); g.skin = 'handR'; f = [Wp.schwert, Wp.speer, Wp.grossschwert, Wp.sense, Wp.speer, Wp.schwert, Wp.doppelklingen, Wp.hammer, Wp.stab, Wp.sense][i]
    with g.push(h, (1.25, 0, 0), 1.0): f(g, t)
    if i in (0, 1, 5, 7) or boss:                                # shield
        g.skin = 'foreL'
        with g.push((H['foreL'] + H['handL']) / 2 + V3(.09, 0, .02), R=look((1, 0, .25))):
            sh = {0: 16, 1: 6, 5: 16, 7: 12}.get(i, 5); g.lathe([(.001, .05), (.16, .035), (.27, 0), (.29, -.02), (.001, -.03)], (m2, t.main, t.main, m2, t.dark), sh, flat=sh < 9, kind=METAL); adorn(g, t, (0, .04, 0), (0, 1, 0), .16)
    elif i == 6:
        g.skin = 'handL'
        with g.push(H['handL'] + V3(0, -.03, .02), (1.25, 0, 0)): f(g, t)
    if boss: g.skin = 'chest'; halo(g, t, (0, 1.78, -.28), .48)


# ---------------------------------------------------------------- 9 Himmelsqualle
Q_B = [('root', None, (0, 0, 0)), ('bell', 'root', (0, 1.55, 0)), ('top', 'bell', (0, 1.80, 0))]
for k in range(6): a = k * TAU / 6; Q_B += [(f't{k}a', 'bell', (.24 * S(a), 1.48, .24 * C_(a))), (f't{k}b', f't{k}a', (.27 * S(a), 1.12, .27 * C_(a))), (f't{k}c', f't{k}b', (.24 * S(a), .76, .24 * C_(a)))]
def qualle(g, t, boss):
    i = t.i; H = {b[0]: V3(*b[2]) for b in Q_B}; n = [8, 6, 5, 10, 12, 8, 4, 12, 5, 7][i]; f = [1, .85, 1.1, .8, 1.05, .9, 1.25, 1., 1.15, 1.1][i]; g.skin = ['bell', 'top']; kd = CRYSTAL if i != 7 else METAL
    g.lathe([(.05, 1.52), (.30, 1.47), (.44, 1.50), (.47, 1.60), (.40, 1.60 + .20 * f), (.24, 1.60 + .36 * f), (.001, 1.60 + .42 * f)], [t.dark, t.accent, t.accent, t.main, t.main, lite(t.main, .25), lite(t.main, .4)], 26, mod=lambda v, a: 1 + (.09 if v < .55 else .03) * C_(a * n), kind=kd)
    for k in range(n): a = k * TAU / n; g.ball((.45 * S(a), 1.55, .45 * C_(a)), .034, t.glow, 7, 5, kind=GLOW, par=1.); g.leaf((.42 * S(a), 1.50, .42 * C_(a)), (S(a) * .4, -1, C_(a) * .4), (S(a), 0, C_(a)), .20, .09, t.accent, t.light, kind=CLOTH, wind=.4)
    g.skin = 'bell'; g.ball((0, 1.58, 0), (.17, .16, .17), t.glow, 12, 8, kind=GLOW, par=.8); g.ball((0, 1.55, .40), (.16, .12, .08), (dark(t.bone, .85), t.bone), 13, 8); eyes(g, t, (0, 1.565, .475), .062, .030, [1, 0, 0, 2, 1, 4, 0, 4, 2, 3][i])
    g.skin = 'top'; adorn(g, t, (0, 1.58 + .42 * f, 0), (0, 1, 0), .34 * (1.6 if boss else 1)); [adorn(g, t, (.33 * S(a), 1.60 + .26 * f, .33 * C_(a)), (S(a), .9, C_(a)), .20) for a in (.9, 2.4, 3.9, 5.4)] if i % 2 or boss else None
    for k in range(6):
        g.skin = [f't{k}a', f't{k}b', f't{k}c']; a = k * TAU / 6; p = [H[f't{k}{c}'] for c in 'abc']; e = p[2] + V3(.03 * S(a + 1), -.36, .03 * C_(a + 1))
        if k % 2 or i in (1, 7): g.tube([p[0], p[1], p[2], e], [.045, .038, .028, .004], (t.main, t.accent, t.light), 7, n=13); [g.ball(p[j] * .5 + (p[j + 1] if j < 2 else e) * .5 + V3(S(a), 0, C_(a)) * .03, .022, t.glow, 6, 4, kind=GLOW, par=.6) for j in range(3)]
        else: P = [[q + V3(C_(a), 0, -S(a)) * w * u + V3(S(a), 0, C_(a)) * .03 * S(j * 1.1) for u in (-1, 0, 1)] for j, (q, w) in enumerate(zip(smooth_path([p[0], p[1], p[2], e], 13), np.linspace(.09, .02, 13) * (1 + .25 * np.sin(np.arange(13) * 1.7))))]; g.surf(P, (t.accent, t.light, t.main), closed=False, kind=CLOTH, par=np.linspace(0, .5, 13))
    if boss: g.skin = 'bell'; halo(g, t, (0, 1.72, -.45), .62); [horn(g, t, (sg * .34, 1.72, .1), (sg, .55, 0), .46, .045, sg) for sg in (-1, 1)]
def qualle_c():
    def drift(f, n=1, a=1.):
        q = f * TAU * n; o = {'root': (0, 0, 0, 0, .10 * S(q), 0), 'bell': (4 * S(q), 0, 4 * C_(q)), 'top': (0, 0, 0, 0, .04 * S(q + 1), 0)}
        for k in range(6):
            b = k * TAU / 6
            for j, c in enumerate('abc'): m = (10 + 6 * j) * a * S(q - j * .9 + .5 * (k % 2)) + 5; o[f't{k}{c}'] = (-m * C_(b), 0, m * S(b))
        return o
    z = {k: (0,) * 6 for k in ('bell', 'root', 'top')}; arms = lambda v: {f't{k}{c}': (-v * C_(k * TAU / 6), 0, v * S(k * TAU / 6)) for k in range(6) for c in 'ab'}
    return [Clip('idle', length=2.4, loop=True, fn=drift), Clip('move', length=1.2, loop=True, fn=lambda f: {**drift(f, 1, 1.5), 'bell': (18, 0, 0)}),
            Clip('attack1', [(0, {**z, **arms(0)}), (.45, {'bell': (-25, 0, 0, 0, .15, -.1), **arms(45)}, 'o'), (.6, {'bell': (30, 0, 0, 0, -.1, .3), **arms(-20)}, 'x'), (.8, {}), (1.2, {**z, **arms(0)})]),
            Clip('attack2', [(0, {**z, **arms(0)}), (.4, {**arms(55), 'root': (0, 0, 0)}, 'o'), (1.0, {'root': (0, 720, 0), **arms(62)}, 's'), (1.4, {'root': (0, 720, 0), **arms(0)}, 's')]),
            Clip('special', [(0, z), (.7, {'bell': (0, 0, 0, 0, .35, 0), 'top': (0, 0, 0, 0, .10, 0)}, 'o'), (.9, {'bell': (0, 0, 0, 0, -.05, 0), 'top': (0, 0, 0, 0, -.06, 0)}, 'x'), (1.5, z)], fn=lambda f: drift(f, 2, .6))]


# ---------------------------------------------------------------- 10 Panzerkrabbe
C_B = [('root', None, (0, 0, 0)), ('body', 'root', (0, .48, 0)), ('eyeL', 'body', (.14, .66, .30)), ('eyeR', 'body', (-.14, .66, .30))]
for s, sg in LR:
    C_B += [('arm' + s, 'body', (sg * .46, .50, .22)), ('fore' + s, 'arm' + s, (sg * .74, .60, .42)), ('claw' + s, 'fore' + s, (sg * .66, .62, .74)), ('pin' + s, 'claw' + s, (sg * .60, .72, .90))]
    for k, z in enumerate((.16, -.08, -.30)): C_B += [(f'leg{k}{s}', 'body', (sg * .44, .42, z)), (f'shin{k}{s}', f'leg{k}{s}', (sg * .80, .54, z * 1.5))]
def krabbe(g, t, boss):
    i = t.i; H = {b[0]: V3(*b[2]) for b in C_B}; g.skin = 'body'; g.ball((0, .50, -.02), (.56, .24, .42), (t.bone, t.main, lite(t.main, .2)), 22, 11, deform=lambda P: P * (1 + .05 * np.cos(np.arctan2(P[..., 2:3], P[..., 0:1]) * 9)))
    k = i % 5; z = 1.35 if boss else 1                              # what it carries on its back
    if k == 0: g.lathe([(.44, .56), (.46, .64), (.36, .82 * z), (.18, .96 * z), (.001, 1.0 * z)], (t.dark, t.main, t.main, lite(t.main, .2)), 18, mod=lambda f, a: 1 + .06 * S(a * 7)); [adorn(g, t, (.28 * S(a), .84 * z, .28 * C_(a)), (S(a) * .6, 1, C_(a) * .6), .30) for a in (.6, 2.2, 3.9, 5.3)]
    elif k == 1: [g.crystal((.22 * S(a), .60, .20 * C_(a) - .05), (S(a) * .5, 1, C_(a) * .5), .12, (.55 + .12 * (j % 2)) * z, t.accent if j % 2 else t.main) for j, a in enumerate(np.linspace(0, TAU, 7)[:-1])]; g.crystal((0, .62, -.05), (0, 1, 0), .16, .80 * z, t.light)
    elif k == 2: g.lathe([(.36, .60), (.40, .68), (.36, .74), (.30, .78), (.32, .86 * z), (.24, .94 * z), (.25, 1.02 * z), (.12, 1.12 * z), (.001, 1.2 * z)], (t.dark, t.steel, t.glow, t.steel, t.steel, t.steel), 9, flat=True); g.ball((0, 1.1 * z, 0), .11, t.glow, 9, 7, kind=GLOW, par=1.); [adorn(g, t, (.32 * S(a), .74, .32 * C_(a)), (S(a), .8, C_(a)), .26) for a in (1.5, 3.1, 4.7)]
    elif k == 3:
        Q = [(.34 * (1 - q) * S(q * 13), .66 + .50 * z * q, .34 * (1 - q) * C_(q * 13) - .05) for q in np.linspace(0, 1, 18)]; g.tube(Q, np.linspace(.22, .03, 18), lambda u, v, p: mix(t.light, t.accent, .5 + .5 * S(v * 44)), 10, n=30, up=(0, 1, 0)); adorn(g, t, (.26, .82, .1), (.8, .8, .2), .26); adorn(g, t, (-.24, .78, -.2), (-.8, .8, -.4), .24)
    else: g.box((.62, .34 * z, .46), (t.wood, lite(t.wood, .25)), (0, .80, -.06), .06); [g.box((.66, .06, .50), t.metal, (0, y, -.06), .02, kind=METAL) for y in (.70, .92)]; g.ball((0, .84, .18), .07, t.glow, 9, 7, kind=GLOW, par=1.); adorn(g, t, (0, .94 * z, -.06), (0, 1, 0), .34)
    for s, sg in LR:
        g.skin = 'eye' + s; g.tube([(sg * .14, .62, .30), (sg * .15, .80, .38)], [.03, .022], t.main, 7); g.ball((sg * .15, .84, .39), .055, '#171225', 9, 7); g.ball((sg * .15, .845, .415), (.036, .036, .034), t.glow, 9, 6, kind=GLOW, par=1.)
        for k2 in range(3): g.skin = [f'leg{k2}{s}', f'shin{k2}{s}']; a, b = H[f'leg{k2}{s}'], H[f'shin{k2}{s}']; g.tube([a, b, V3(sg * 1.0, .24, b[2] * 1.1), V3(sg * 1.02, 0, b[2] * 1.2)], [.06, .055, .038, .005], (t.main, lite(t.main, .1), t.dark), 7, n=11)
        big = 1.25 if (sg > 0) == (i % 2 == 0) else .92; big *= 1.15 if boss else 1; g.skin = ['arm' + s, 'fore' + s]; g.tube([H['arm' + s], H['fore' + s], H['claw' + s]], [.07, .075, .065], (t.main, lite(t.main, .1)), 9, n=9); c = H['claw' + s]
        g.skin = 'claw' + s; g.ball(c + V3(0, 0, .10), np.array([.13, .14, .19]) * big, (t.main, t.accent), 13, 9); g.tube([c + V3(sg * .04, -.03, .20), c + V3(sg * .07, -.05, .42 * big), c + V3(-sg * .02, .0, .58 * big)], [.075 * big, .05 * big, .006], (t.accent, t.bone), 8, n=8); [g.ball(c + V3(0, .02, .30 + .07 * q), .02, t.bone, 6, 4) for q in range(3)]; adorn(g, t, c + V3(sg * .10, .08, .05), (sg, .8, -.2), .16)
        g.skin = 'pin' + s; g.tube([c + V3(-sg * .02, .09, .18), c + V3(0, .16, .36 * big), c + V3(-sg * .03, .07, .56 * big)], [.06 * big, .042 * big, .005], (t.accent, t.bone), 8, n=8)
    if boss: g.skin = 'body'; halo(g, t, (0, 1.25, -.40), .60)
def krabbe_c():
    def legs(f, a=1.):
        o = {}
        for s, sg in LR:
            for k in range(3): p = f * TAU + (k % 2) * math.pi + (0 if sg > 0 else math.pi); o[f'leg{k}{s}'] = (0, 16 * a * S(p), sg * 20 * a * max(0, C_(p))); o[f'shin{k}{s}'] = (0, 0, -sg * 14 * a * max(0, C_(p)))
        return o
    z = {k + s: (0,) * 6 for k in ('arm', 'fore', 'claw', 'pin') for s in 'LR'}; z.update(body=(0,) * 6, root=(0,) * 6)
    return [Clip('idle', length=2., loop=True, fn=lambda f: {'body': (0, 0, 2 * S(f * TAU), 0, .02 * S(f * TAU * 2), 0), 'armL': (0, 6 * S(f * TAU), 6 * S(f * TAU * 2)), 'armR': (0, 6 * S(f * TAU), -6 * S(f * TAU * 2 + 1)), 'pinL': (-14 - 14 * S(f * TAU * 2), 0, 0), 'pinR': (-14 - 14 * S(f * TAU * 2 + 2), 0, 0), 'eyeL': (10 * S(f * TAU), 0, 8 * S(f * TAU * 2)), 'eyeR': (10 * S(f * TAU + 1), 0, 8 * S(f * TAU * 2))}),
            Clip('move', length=.5, loop=True, fn=lambda f: {**legs(f), 'body': (0, 0, 4 * S(f * TAU), 0, .025 * abs(S(f * TAU)), 0), 'armL': (0, 8 * S(f * TAU), 0), 'armR': (0, 8 * S(f * TAU), 0)}),
            Clip('attack1', [(0, z), (.42, {'armL': (-20, 45, 20), 'foreL': (0, 20, 0), 'pinL': (-45, 0, 0), 'body': (0, 22, 0)}, 'o'), (.58, {'armL': (0, -45, 0), 'foreL': (0, -25, 0), 'pinL': (6, 0, 0), 'body': (0, -20, 0, 0, 0, .25)}, 'x'), (.75, {}), (1.1, z)]),
            Clip('attack2', [(0, z), (.45, {'armL': (-70, 0, 0), 'armR': (-70, 0, 0), 'pinL': (-40, 0, 0), 'pinR': (-40, 0, 0), 'body': (-18, 0, 0, 0, .12, 0)}, 'o'), (.62, {'armL': (28, 0, 0), 'armR': (28, 0, 0), 'pinL': (0, 0, 0), 'pinR': (0, 0, 0), 'body': (16, 0, 0, 0, -.12, .15)}, 'x'), (.85, {}), (1.3, z)]),
            Clip('special', [(0, z), (.4, {'body': (0, 0, 0, 0, -.28, 0), 'armL': (0, -30, 0), 'armR': (0, 30, 0)}, 'o'), (1.3, {'root': (0, 1080, 0)}, 's'), (1.7, {**z, 'root': (0, 1080, 0)}, 'o')])]


SP = dict(nebling=(N_B, nebling, nebling_c), wolf=(W_B, wolf, wolf_c), kaefer=(K_B, kaefer, kaefer_c), pilzling=(P_B, pilzling, lambda: hum_c(.35)), golem=(G_B, golem, lambda: hum_c(1.6, stomp=True)), falter=(F_B, falter, falter_c), wyrm=(Y_B, wyrm, wyrm_c), ritter=(R_B, ritter, lambda: hum_c(.8)), qualle=(Q_B, qualle, qualle_c), krabbe=(C_B, krabbe, krabbe_c))
# boss species per biome
BOSS = dict(nebling=9, wolf=1, kaefer=8, pilzling=3, golem=2, falter=0, wyrm=5, ritter=7, qualle=6, krabbe=4)
TYPES = SP
def common(B):
    """hit / stun / die / spawn work on every rig: they only use the root and the first body bone"""
    b = B[1][0]; hv = B[1][2][1]
    return [Clip('hit', [(0, {b: (0,) * 6}), (.07, {b: (-16, 8, 5, 0, 0, -.10)}, 'o'), (.32, {b: (0,) * 6}, 's')]), Clip('stun', length=1.2, loop=True, fn=lambda f: {b: (10 + 5 * S(f * TAU), 0, 9 * C_(f * TAU), 0, -.05 * hv, 0)}),
            Clip('die', [(0, {'root': (0,) * 6}), (.18, {'root': (-14, 0, 0, 0, .15, -.1)}, 'o'), (.65, {'root': (-82, 14, 0, 0, .12, -.2)}, 'i'), (.78, {'root': (-76, 14, 0, 0, .17, -.2)}, 'o'), (.95, {'root': (-84, 14, 0, 0, .12, -.2)}, 'i')]),
            Clip('spawn', [(0, {'root': (0, -260, 0, 0, -1.3 * max(hv, .6), 0)}), (.55, {'root': (0, 0, 0, 0, .25, 0)}, 'o'), (.75, {'root': (0,) * 6}, 'i')])]
if __name__ == '__main__':
    for n in sys.argv[2:]:
        B, f, c = SP[n]; M = []
        for t in THEMES: g = Geo(f'{n}_{t.key}', t.i * 13 + 5); f(g, t, False); M.append(g.bake(ao=.55, bones=B))
        t = THEMES[BOSS[n]]; g = Geo(f'{n}_boss', 99); f(g, t, True); M.append(g.bake(ao=.55, bones=B)); write_glb(f'{sys.argv[1]}/e_{n}.glb', M, B, c() + common(B))
