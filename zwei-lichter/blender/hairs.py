"""16 hair styles, white with painted roots; every style is built from many pointed strands that follow the scalp."""
from figure import *
N = 16
RT, MD = '#c9c0d2', '#ffffff'
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def chain(v, y0=1.50, off=0.):
    y = v[1]; a = 1 - sm(CH + .01, CH + .12, y); b = 1 - sm(1.22, 1.36, y); c = 1 - sm(.96, 1.12, y); return [(n, w) for n, w in (('head', 1 - a), ('hair1', a * (1 - b)), ('hair2', a * b * (1 - c)), ('hair3', a * b * c)) if w > .004]
def sidew(s): return lambda v: [(n, w) for n, w in (('head', sm(CH - .05, CH + .10, v[1])), ('hair' + s, 1 - sm(CH - .05, CH + .10, v[1]))) if w > .004]
def tailw(s): return lambda v: [('hair' + s, 1.)]
SEC = [(-1, 0), (-.80, .46), (-.42, .86), (0, 1), (.42, .86), (.80, .46), (1, 0), (0, -.30)]
EDG = (.74, .90, 1., 1., 1., .90, .74, .62)
def fp(a, y, off):
    """like hp, but hangs straight down below the cheekbone"""
    p = hp(a, max(y, .088), off); return p if y >= .088 else V3(p[0], CH + y * HS, p[2] + .10 * (.088 - y))
def strand(g, P, w, sk=None, th=.34, n=None, up=None, prof=(.52, .88, 1., .98, .88, .72, .52, .30, .12, .01), grad=(0., 1.), root=RT, kind=HAIR, twist=0., col=MD, soft=.74):
    """one lock: broad smooth body, rounded outside, long sharp point"""
    Q = smooth_path(P, max(n or 0, 11)); n = len(Q); t = np.linspace(0, 1, n); W = interp(prof, t) * w; T = norm(np.gradient(Q, axis=0)); c = np.stack([Q[:, 0] * 0, np.clip(Q[:, 1], CH + .02, CH + .16) * (Q[:, 1] > CH + .02) + Q[:, 1] * (Q[:, 1] <= CH + .02), np.full(n, -.012)], 1); O = Q - c if up is None else np.tile(np.asarray(up, float), (n, 1)); O = norm(O - T * (O * T).sum(1, keepdims=True)); X = norm(np.cross(T, O))
    if twist: a = twist * t; O, X = O * np.cos(a)[:, None] + X * np.sin(a)[:, None], X * np.cos(a)[:, None] - O * np.sin(a)[:, None]
    R = [[Q[i] + X[i] * a * W[i] + O[i] * b * W[i] * th for a, b in SEC] for i in range(n)]; par = np.repeat((grad[0] + (grad[1] - grad[0]) * t)[:, None], 9, 1); g.skin = sk or 'head'; L = np.linalg.norm(np.diff(Q, axis=0), axis=1).sum(); r0 = g.rnd.random(); tone = .93 + .07 * g.rnd.random()
    rc, cc = rgb(root), rgb(col); grid(g, R, lambda u, v, p: (rc + (cc - rc) * min(1, .15 + v * 2.2)) * tone * V3(EDG[int(u * 8 + .5) % 8], EDG[int(u * 8 + .5) % 8] ** 1.12, EDG[int(u * 8 + .5) % 8] ** .85), (max(.12, w * 7.), L * .5, r0, 0), 48, True, kind=kind, par=par)
    q = g.parts[-1]; A, _ = g.stack[-1]; q['TL'] = np.clip((q['V'][:, 1] - CH) / .36 * 250 + 1, 1, 251); q['N'] = norm(q['N'] * (1 - soft) + np.repeat((O @ A.T), 9, 0) * soft)
def cap(g, front=.205, nape=.035, off=.031):
    A = ANG(36); f = np.cos(A); hl = np.where(f > 0, .135 + (front - .135) * np.clip(f, 0, 1) ** .6, .135 + (nape - .135) * np.clip(-f * 1.6, 0, 1) ** .8); P = [hp(A, hl + (.246 - hl) * k, off * min(1.3, .20 + j * .22)) for j, k in enumerate((0, .12, .3, .5, .68, .84, .95, 1))]; g.skin = 'head'; grid(g, P[::-1], (MD, MD, MD, mix(RT, MD, .55)), (4, 1), 48, True, kind=HAIR)
def fringe(g, spec, part=0., root=.240, lift=.038, th=.34):
    """spec: (root angle, end angle, end height, width); big locks that rise from the parting, bow outwards and hook in at the point, thin ones on top"""
    for k, (a0, a1, y1, w) in enumerate(spec):
        thin = w < .013; o = lift * (1.22 if thin else 1.0 + .10 * (k % 2)); m = max(y1 + .035, .160); sg = 1 if a1 > part else -1; bow_ = sg * (.085 if not thin else .05); hook = -sg * (.020 if not thin else -.05)
        strand(g, [hp(part + (a0 - part) * .28, root, .030), hp(part + (a0 - part) * .70, .222, o * 1.16), hp(a0 + bow_ * .5, (.212 + m) / 2, o * 1.16), fp(a0 * .45 + a1 * .55 + bow_, (m + y1) / 2 + .008, o * .92), fp(a1 + bow_ * .45, y1 + .014, o * .68), fp(a1 + hook, y1 - .010, o * .50)], w * (1.18 if not thin else 1.), th=th * .8 if not thin else .6, n=17 if not thin else 11, prof=(.40, .78, .96, 1., .95, .82, .62, .40, .18, .01))
def flow(g, spec, crown=(math.pi, .236), sk=None, th=.34, lift=.034, **kw):
    """locks that start at the crown and run over the head: (angle, end point or (angle, y, off), width[, bulge])"""
    for a, e, w, *q in spec: b = q[0] if q else 0.; E_ = np.asarray(e, float) if len(e) == 3 and abs(e[1]) > .6 else hp(*e); d = a; y1 = .155; strand(g, [hp(crown[0] + (d - crown[0]) * .3, crown[1] + .004, .031), hp(d, .212, lift * 1.16), hp(d, y1, lift + b), (hp(d, .10, lift + b) + E_) / 2 + V3(S(d), 0, C_(d)) * b, E_], w, sk or chain, th=th, **kw)
def fall(g, n, y1, w, a0=1.52, r0=.038, r1=.07, jag=.05, wave=0., sk=None, seed=0, zc=-.015, rows=2, th=.32, curl=0., flat=.62):
    """curtain of hair behind the head, down to height y1"""
    R = random.Random(seed)
    for r_ in range(rows):
        for k in range(n):
            u = (k + .5 * (r_ % 2) + .25 - n / 2) / n * 2; a = math.pi + u * a0; y_e = y1 + jag * R.uniform(-.2, 1) + .03 * r_ + .03 * u * u; q = [hp(math.pi + (a - math.pi) * .55, .238, .032), hp(a, .190, r0 * 1.02 - .003 * r_), hp(a, .095, r0 - .004 * r_)]; Lh = max(.02, CH + .05 - y_e); m = max(3, int(Lh / .09)); ph = R.random() * TAU
            for i in range(1, m + 1):
                t = i / m; yy = CH + .05 - Lh * t; rad = .098 + r1 * min(1, t * Lh / .3) ** .8 - .012 * r_; wv = wave * .8 * S(t * Lh * 17 + ph) * min(1, t * 2); x = S(a) * (rad + wv) * (1 + .25 * t) + wave * .7 * C_(t * Lh * 19 + ph); z = zc + min(-.02, C_(a) * (rad + wv)) * (.9 + .35 * t * min(1, Lh / .3)) * (flat + .38) - (0 if yy > 1.40 else .02); q.append(V3(x, yy, z if abs(C_(a)) > .25 else z - .02))
            q[-1] += V3(S(a), 0, C_(a)) * curl; strand(g, q, w * ((1.30 if k % 3 else .8) if not wave else 1.05) * R.uniform(.9, 1.15), sk or chain, th=th, n=6 + len(q) + (20 if wave else 4), soft=.74 if not wave else .92, prof=(.55, .85, .95, 1., 1., 1., .98, .92, .76, .46, .02) if not wave else (.55, .85, .95, 1., 1., .95, .85, .70, .50, .26, .01))
def side(g, L, w=.017, x=.082, z=.062, wave=0., n=2, a=1.08, sides=LR, curl=0.):
    """locks that frame the face: out over the cheek, in at the jaw, flicked at the end"""
    for s, sg in sides:
        for k in range(n + 1):
            l = L * (1, .72, 1.12, .55)[k]; q = (1., .52, .72, .4)[k]; dz = (0, .014, -.026, .006)[k]; sw = .012 + .045 * min(l, .3) + wave; e = V3(sg * (x + curl + sw * (.55, -.2, .9, .2)[k]), CH + .06 - l, z + dz + .024 * min(1, l / .3))
            strand(g, [hp(sg * (a - .1 * k) * .42, .238, .031), hp(sg * (a + (0, -.16, .22, -.2)[k]), .200, .043), hp(sg * (a + (.04, -.10, .26, -.1)[k]), .125, .037), V3(sg * (x + .016), CH + .06 - l * .30, z + .008 + dz), V3(sg * (x - sw * .35), CH + .06 - l * .62, z + .024 + dz), V3(sg * (x - sw * .25), CH + .06 - l * .84, z + .026 + dz), e], w * 1.42 * q, sidew(s), th=.42, n=16, prof=(.45, .85, 1., 1., .95, .86, .68, .40, .02))
def tie(g, p, d, r, col='#ffffff', sk=None, kind=CLOTH):
    g.skin = sk or 'head'; g.torus(r, r * .30, col, p, M=look(d), seg=16, sides=6, kind=kind); g.torus(r * 1.02, r * .12, '#f0c66a', np.asarray(p, float) + norm(d) * r * .34, M=look(d), seg=16, sides=5, kind=METAL)
def bow(g, p, d, s, col, sk, up=(0, 1, 0)):
    f, a, b = frame(d); g.skin = sk
    with g.push(p, R=np.stack([a, b, f], 1)):
        for q in (-1, 1): P = [[(q * (.004 + s * t), (.16 + .55 * t - .15 * t ** 3) * s * v, .30 * s * S(t * math.pi) * (1 - abs(v) * .4) + .01 * s) for v in np.linspace(-1, 1, 7)] for t in np.linspace(0, 1, 7)]; slab(g, P, lambda u, v, p: mix(dark(col, .72), col, .35 + .65 * v) if abs(u - .5) > .12 else dark(col, .8), dark(col, .6), .004, kind=CLOTH)
        g.ball((0, 0, .010 * s / .05), (s * .17, s * .22, s * .16), dark(col, .92), 9, 7, kind=CLOTH)
def tails(g, base, dirs, w, sk, th=.6, n=13):
    for e in dirs: strand(g, [base, *[np.asarray(base) + V3(*q) for q in e]], w, sk, th=th, n=n, up=(0, 0, 1) if sk is not chain else None, prof=(.35, .9, 1., .95, .8, .5, .02))
FA = [(.06, -.04, .090, .019), (-.12, -.34, .108, .027), (-.44, -.70, .090, .028), (-.76, -1.02, .056, .025), (-1.06, -1.22, .012, .021), (.26, .40, .112, .027), (.56, .80, .092, .028), (.86, 1.06, .052, .024), (1.10, 1.24, .010, .020), (-.02, .13, .100, .009), (-.26, -.18, .098, .009), (.42, .26, .104, .008), (-.62, -.52, .092, .008)]
FB = [(.34, .66, .108, .030), (.08, .24, .112, .026), (.66, .96, .078, .028), (.92, 1.16, .036, .023), (-.10, -.14, .092, .021), (-.32, -.52, .106, .028), (-.62, -.88, .084, .028), (-.92, -1.16, .036, .023), (1.12, 1.26, .004, .019), (-1.12, -1.26, .004, .019), (.20, .46, .098, .010), (-.22, -.32, .100, .009), (.02, .06, .098, .008)]    # parted at the side
FC = [(a, a * 1.04, .1120 - .004 * (i % 2) - .012 * abs(a), .0225) for i, a in enumerate(np.linspace(-.92, .92, 8))] + [(-1.10, -1.20, .020, .018), (1.10, 1.20, .020, .018), (.06, .02, .100, .008), (-.42, -.50, .098, .008), (.52, .58, .098, .008)]    # straight fringe
FD = [(-.88, -1.12, .052, .025), (-.52, -.88, .088, .028), (-.18, -.56, .106, .029), (.06, -.24, .112, .028), (.28, .06, .090, .026), (.50, .36, .062, .027), (.72, .66, .042, .027), (.94, .94, .034, .023), (1.10, 1.18, .012, .019), (.36, .22, .070, .010), (.60, .52, .038, .009), (-.10, -.36, .098, .009)]    # sweeps over one eye
FS = [(-.03, -.14, .094, .023), (.20, .36, .108, .026), (-.34, -.60, .108, .028), (.50, .78, .100, .029), (-.70, -1.0, .078, .027), (.82, 1.06, .070, .026), (-1.04, -1.24, .034, .022), (1.08, 1.26, .030, .021), (.08, .14, .098, .010), (-.24, -.40, .094, .010), (.36, .52, .098, .009)]
def short(g, R, n=26, L=.05, y0=.03, y1=.17, flick=.03, w=.021, a0=1.15, up=0.):
    for k in range(n): f = (k + .5) / n; a = math.pi + (2 * ((k * .618) % 1) - 1) * (math.pi - a0); y = y0 + (y1 - y0) * f; o = flick * R.uniform(.5, 1.4); d = V3(S(a), 0, C_(a)); e = hp(a + R.uniform(-.12, .12), y, .020) + d * o + V3(0, -L * .35 * (1 - f) + up * f * L, 0); strand(g, [hp(math.pi + (a - math.pi) * .4, .238, .020), hp(a, min(.222, y + .10), .037), hp(a, y + .045, .042), e], w * 1.25 * R.uniform(.85, 1.2), th=.42, n=13)
def style(g, i):
    R = random.Random(i + 3)
    if i == 0: cap(g); fringe(g, FA); side(g, .27, wave=.004); fall(g, 9, .86, .030, r1=.045, jag=.10, seed=1, curl=.02); strand(g, [hp(.2, .244, .02), V3(.012, CH + .312, .012), V3(.040, CH + .326, .024), V3(.070, CH + .300, .036)], .010, th=.5)                          # long
    if i == 1: cap(g, nape=.05); fringe(g, FS); side(g, .10, .017, .088, .045, n=2); short(g, R, 34, flick=.030)                                                   # wild short
    if i == 2:                                                                                                                                                 # twin tails
        cap(g); fringe(g, FC); side(g, .16); flow(g, [(a, (sg * 1.75, .185, .030), .026) for sg in (-1, 1) for a in (sg * 1.3, sg * 1.7, sg * 2.1)], sk='head'); flow(g, [(a, (sg * 1.9, .17, .028), .028) for sg in (-1, 1) for a in (sg * 2.5, sg * 2.8, sg * 3.05)], sk='head')
        for s, sg in LR:
            b = V3(sg * .118, CH + .195, -.038); tie(g, b, (sg, .25, -.2), .020); bow(g, b + V3(sg * .010, .012, .024), (sg * .7, .2, .7), .046, '#ffffff', 'head')
            for k in range(6): a = k * TAU / 6; o = V3(.024 * C_(a), 0, .026 * S(a)); m = .82 + .18 * (k % 2); strand(g, [b, b + V3(sg * .055, .030, 0) + o, b + V3(sg * .100, -.05, -.01) + o * 1.5, b + V3(sg * .105, -.22, -.015) + o * 1.9, b + V3(sg * .075, -.40 * m, .0) + o * 1.6, b + V3(sg * (.115 + .02 * C_(a)), -.60 * m, .02) + o * 1.0], .026, tailw(s), th=.55, n=15, up=(C_(a) * .8 + sg * .4, .1, S(a)))
    if i == 3:                                                                                                                                                 # high ponytail
        cap(g); fringe(g, FB, .25); side(g, .24, wave=.006); b = V3(0, CH + .215, -.118); flow(g, [(a, tuple(b + V3(S(a) * .014, -.01, .006)), .027) for a in np.linspace(1.25, TAU - 1.25, 13)], (0, .236), 'head'); tie(g, b, (0, .55, -1), .021); bow(g, b + V3(0, .012, -.018), (0, .4, -1), .062, '#ffffff', 'head')
        for k in range(9): a = k * TAU / 9; r_ = .030 * (1 if k < 7 else .3); o = V3(C_(a) * r_, 0, S(a) * r_ * .7); m = .85 + .15 * ((k * 3) % 4) / 3; strand(g, [b, b + V3(0, .055, -.055) + o, b + V3(0, .010, -.120) + o * 1.4, b + V3(0, -.17, -.125) + o * 2.0, b + V3(0, -.36 * m, -.085) + o * 2.0, b + V3(.02 * C_(a), -.58 * m, -.115) + o * 1.4], .030, lambda v: [('hair1', 1.)] if v[1] > 1.45 else [('hair1', .4), ('hair2', .6)] if v[1] > 1.25 else [('hair2', .5), ('hair3', .5)], th=.5, n=15, up=(C_(a), 0, S(a) - .5))
    if i == 4: cap(g); fringe(g, FC); fall(g, 13, CH + .018, .025, 2.05, .034, .020, .012, rows=2, seed=4, curl=-.035, flat=.70); side(g, .125, .021, .086, .050, n=2, curl=-.016)                                                                                # bob
    if i == 5:                                                                                                                                                 # buns
        cap(g); fringe(g, FA); side(g, .20, .013, wave=.008); fall(g, 9, CH + .02, .022, 1.35, .026, .0, .01, seed=5, rows=1)
        for s, sg in LR:
            c = V3(sg * .085, CH + .285, -.030); [strand(g, [hp(a, .16, .018), hp(a * .9, .215, .026), c + V3(0, -.03, 0)], .024) for a in (sg * .9, sg * 1.5, sg * 2.1, sg * 2.7)]; g.skin = 'head'
            for k in range(9): a = k * TAU / 9; strand(g, [c + V3(C_(a) * .030, -.034, S(a) * .030), c + V3(C_(a + .5) * .046, -.006, S(a + .5) * .046), c + V3(C_(a + 1.1) * .036, .030, S(a + 1.1) * .036), c + V3(C_(a + 1.7) * .010, .042, S(a + 1.7) * .010)], .021, 'head', th=.7, up=(C_(a + .6), .3, S(a + .6)), prof=(.5, 1, 1, .6, .1))
            g.ball(c, (.036, .034, .036), RT, 10, 8, kind=HAIR); tie(g, c + V3(0, -.036, 0), (sg * .3, 1, 0), .033); [strand(g, [c + V3(sg * .02, -.03, -.02), c + V3(sg * .055, -.10, -.02 - .02 * k), c + V3(sg * .045, -.22, -.03 - .02 * k), c + V3(sg * .07, -.34 + .05 * k, -.01)], .012, tailw(s), th=.5) for k in range(2)]
    if i == 6:                                                                                                                                                 # braid
        cap(g); fringe(g, FB, .3); side(g, .25, .013, wave=.01); flow(g, [(a, (math.pi + (a - math.pi) * .25, .045, .032), .028) for a in np.linspace(1.35, TAU - 1.35, 13)], (0, .238), 'head'); g.skin = chain
        for k in range(26): t = k / 25; sg = (-1) ** k; y = CH + .045 - .60 * t; w = .043 * (1 - .42 * t); z = -.118 - .060 * S(min(1, t * 1.6) * 1.57); strand(g, [(sg * w * .55, y + .034, z + .016), (sg * w * 1.0, y + .010, z - .002), (sg * w * .55, y - .022, z - .022), (-sg * w * .30, y - .046, z - .012)], w * .66, chain, th=.9, n=8, up=(sg * .45, .1, -1), prof=(.5, 1, 1, .45), grad=(t, t), root='#b8aecb', soft=.35)
        tie(g, (0, CH - .60, -.180), (0, -1, 0), .017, sk='hair3'); [strand(g, [(0, CH - .60, -.18), (.022 * k, CH - .66, -.19), (.014 * k, CH - .77 + .015 * abs(k), -.17)], .018, 'hair3', th=.7, grad=(.8, 1)) for k in (-1, 0, 1)]
    if i == 7:                                                                                                                                                 # hero spikes
        cap(g, nape=.05); fringe(g, [(-.95, -1.25, .110, .022), (-.55, -.95, .118, .024), (-.15, -.55, .124, .024), (.10, -.10, .104, .020), (.38, .42, .122, .024), (.68, .88, .114, .024), (1.0, 1.25, .100, .021), (.22, .16, .114, .012)]); side(g, .11, .018, .088, .04)
        for k in range(30): f = k / 29; a = k * 2.399; y = .06 + .185 * f; a = a if C_(a) < .25 or y > .20 else a + math.pi; d = norm(V3(S(a) * .9, .30 + .9 * f + R.uniform(-.1, .1), C_(a) * .8 - .45)); q = hp(a, y, .004); l = .115 * R.uniform(.8, 1.25); strand(g, [q - d * .015, q + d * l * .45 + V3(0, .006, 0), q + d * l * .85, q + d * l * 1.15 + V3(0, -.018, 0)], .029, 'head', th=.55, n=8, up=norm(V3(S(a), .5, C_(a)) + d * .01), prof=(.7, 1, .8, .45, .02))
        fall(g, 7, CH - .06, .020, 1.0, .026, .015, .04, seed=7, rows=1)
    if i == 8: cap(g); fringe(g, FB, .1); side(g, .36, .018, wave=.020, n=3); fall(g, 9, .93, .032, 1.45, .036, .065, .10, wave=.018, seed=8, curl=.035)          # long waves
    if i == 9: cap(g, nape=.05); fringe(g, FD, -.35); side(g, .12, .016, .088, .045, sides=LR[1:]); short(g, R, 30, flick=.018, w=.022, y0=.035); [strand(g, [hp(2.2 + .2 * k, .19, .02), hp(2.0 + .2 * k, .06, .03), V3(.095 - .01 * k, CH - .05, -.03), V3(.105, CH - .16, .055 - .02 * k), V3(.090 + .01 * k, CH - .32 - .04 * k, .085 - .02 * k)], .015, sidew('L'), th=.5, n=13) for k in range(3)]; tie(g, (.103, CH - .155, .045), (0, -1, .2), .012, sk='hairL')      # swept over one eye
    if i == 10: cap(g); fringe(g, FC, lift=.027); fall(g, 13, .72, .026, 1.42, .030, .030, .015, seed=10, th=.26); [strand(g, [hp(sg * .55, .226, .01), hp(sg * (1.0 + .10 * k), .18, .030), hp(sg * (1.02 + .10 * k), .10, .028), V3(sg * (.090 + .003 * k), CH + .050, .062 - .013 * k), V3(sg * (.089 + .003 * k), CH - .012, .060 - .013 * k)], .017, 'head', th=.4, prof=(.6, 1, 1, 1, 1, .85)) for sg in (-1, 1) for k in range(3)]; side(g, .44, .012, x=.088, z=.052)     # straight cut
    if i == 11:                                                                                                                                                # low tail
        cap(g); fringe(g, FD[::-1], -.3) if 0 else fringe(g, FB, .3); side(g, .17, .014, wave=.006); flow(g, [(a, (math.pi + (a - math.pi) * .18, .030, .030), .027) for a in np.linspace(1.4, TAU - 1.4, 12)], (.3, .238), 'head'); b = V3(0, CH + .03, -.128); tie(g, b, (0, -1, -.35), .020, sk='hair1'); bow(g, b + V3(0, .0, -.022), (0, 0, -1), .040, '#ffffff', 'hair1'); [strand(g, [b, b + V3(.018 * k, -.07, -.035), b + V3(.022 * k, -.24, -.045), b + V3(.010 * k, -.42 + .03 * abs(k), -.03), b + V3(.02 * k, -.53 + .05 * abs(k), -.05)], .022, chain, th=.6, n=13) for k in (-2, -1, 0, 1, 2)]
    if i == 12:                                                                                                                                                # wolf cut with ear tufts
        cap(g, nape=.04); fringe(g, FS); side(g, .17, .018, .092, .045, n=3, curl=.012); short(g, R, 26, flick=.034, w=.023, y0=.07); fall(g, 9, CH - .13, .022, 1.35, .026, .030, .06, seed=12, curl=.03)
        for sg in (-1, 1): [strand(g, [hp(sg * (.75 + .5 * k), .205, .010), hp(sg * (.95 + .3 * k), .236, .028), V3(sg * (.098 - .004 * k), CH + .345 - .012 * abs(k - 1), -.012 * k)], .030 - .004 * abs(k - 1), 'head', th=.55, up=(0, .1, 1), prof=(.8, 1, .75, .35, .02)) for k in range(3)]
    if i == 13:                                                                                                                                                # half up with ringlets
        cap(g); fringe(g, FA); fall(g, 9, 1.20, .024, 1.25, .026, .02, .05, seed=13, rows=1); b = V3(0, CH + .185, -.128); flow(g, [(a, tuple(b), .026) for a in np.linspace(1.5, TAU - 1.5, 11)], (.0, .238), 'head'); bow(g, b + V3(0, .01, -.012), (0, .15, -1), .078, '#ffffff', 'head')
        for s, sg in LR:
            for j, (x, z, L) in enumerate(((.112, .010, .40), (.122, -.055, .46), (.085, .062, .30))):
                Q = [V3(sg * (x + .020 * C_(q * 5.4 + j)), CH + .10 - L * q, z + .020 * S(q * 5.4 * sg + j)) for q in np.linspace(0, 1, 15) for q in [q * (1 + .0)]]; Q = [V3(sg * x + .021 * C_(q * 26 + j) * min(1, q * 4) * (1 - .35 * q), CH + .11 - L * q, z + .021 * S(q * 26 + j) * min(1, q * 4) * (1 - .35 * q)) for q in np.linspace(0, 1, 30)]; strand(g, [hp(sg * (1.1 + .5 * j if j < 2 else .95), .19, .018), *Q], .0165, sidew(s), th=.55, n=46, prof=(.6, 1, 1, 1, 1, .9, .5, .05))
    if i == 14:                                                                                                                                                # soft curls
        cap(g, nape=.04); short(g, R, 24, flick=.010, w=.023, y0=.05)
        for k in range(40): f = (k * .618) % 1; a = (f * 2 - 1) * math.pi; c = C_(a); L = (.082 if c > .35 else .15 + .05 * (k % 3)) * R.uniform(.85, 1.1); top = .205 if k % 2 else .185; r_ = .0125 + .003 * (k % 2); ph = R.random() * TAU; q0 = hp(a, top, .030); y_ = lambda t: CH + top * HS - L * t; base = lambda t: hp(a, max(.10 if c > .35 else .055, top - L * t), .036 + .008 * (k % 2)) * V3(1, 0, 1) + V3(0, y_(t), 0); e1 = V3(C_(a), 0, -S(a)); e2 = V3(S(a), 0, C_(a)); strand(g, [hp(a * .6 if c > 0 else math.pi + (a % TAU - math.pi) * .6, .232, .020), *[base(t) + (e1 * C_(ph + t * L * 95) + e2 * S(ph + t * L * 95)) * r_ * min(1, t * 3) * (1 - .3 * t) for t in np.linspace(.05, 1, 15)]], .0165, 'head' if c > .2 else chain, th=.6, n=26, prof=(.7, 1, 1, 1, .9, .6, .06), root=mix(RT, MD, .3))
    if i == 15:                                                                                                                                                # long tail over the shoulder
        cap(g); fringe(g, FB, .2); side(g, .22, .014, wave=.006, sides=LR[1:]); b = V3(.082, CH + .035, -.070); flow(g, [(a, tuple(b), .027) for a in np.linspace(1.3, TAU - 1.3, 13)], (-.4, .238), 'head'); tie(g, b, (.5, -1, .2), .020); bow(g, b + V3(.02, .0, .010), (1, 0, .5), .044, '#ffffff', 'head')
        for k in range(6): a = k * TAU / 6; o = V3(C_(a) * .016, 0, S(a) * .015); strand(g, [b, b + V3(.040, -.055, .035) + o, b + V3(.030, -.16, .125) + o * 1.4, b + V3(.018, -.30, .175) + o * 1.6, b + V3(.026, -.46 + .02 * (k % 3), .165) + o * 1.4, b + V3(.045, -.62 + .04 * (k % 3), .185) + o * .6], .023, sidew('L'), th=.6, n=15, up=(C_(a) + .3, 0, S(a) + .3))
def make(i): g = Geo(f'hair_{i}', i); style(g, i); return g.bake(ao=.50, dist=.05, rays=10, bones=BONES)
if __name__ == '__main__': pass
