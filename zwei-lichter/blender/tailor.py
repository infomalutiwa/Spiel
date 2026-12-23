"""Tailor's kit: every garment piece wraps the body field of figure.py. Angles: 0 = front, + = the figure's left. Rows run from top to bottom."""
from hairs import *
BAND, BROC, EMB = 1, 17, 33                                              # + theme index: hem band, brocade, emblem (tile + 1)
LACE, STRAP, CHAIN, RIB, ZIG, WEAVE, KNIT, LEATH, QUILT, SCALE, STRIPE, LACING, BUTTON, BONE, FEATH, FUR, NET, STARS, WRAP, DIAM = 12, 13, 14, 15, 16, 27, 28, 29, 30, 31, 32, 43, 44, 45, 46, 47, 49, 50, 51, 11
SKC = '#fff7f3'
def skw(v):
    a = math.atan2(v[0], v[2]) / (TAU / 8) % 8; k = int(a); f = a - k; h = float(sm(.90, .975, v[1])); lo = float(1 - sm(.58, .74, v[1])); o = [('hips', h)]
    for i, w in ((k % 8, 1 - f), ((k + 1) % 8, f)): o += [(f'sk1{SKD[i]}', w * (1 - h) * (1 - lo)), (f'sk2{SKD[i]}', w * (1 - h) * lo)]
    return sorted([x for x in o if x[1] > .01], key=lambda x: -x[1])[:4]
def capew(v):
    y = v[1]; a, b, c = float(1 - sm(1.20, 1.31, y)), float(1 - sm(.90, 1.06, y)), float(1 - sm(.58, .74, y)); return [x for x in (('chest', 1 - a), ('cape1', a * (1 - b)), ('cape2', a * b * (1 - c)), ('cape3', a * b * c)) if x[1] > .01]
TW = ['hips', 'spine', 'chest']
def shade(c0, c1=None, k=.25):
    """painted gradient: a little darker towards the lower edge"""
    a, b = rgb(c0), rgb(c1) if c1 is not None else dark(c0, 1 - k); return lambda u, v, p: a + (b - a) * v ** 1.5
class Fit:
    def __init__(s, t, cut, bust):
        s.t, s.g, s.B = t, Geo(f'outfit_{t.key}_{"ab"[cut]}', cut), Body(bust); s.w, s.m, s.d, s.a, s.me, s.l = t.cloth, t.main, t.dark, t.accent, t.metal, t.light; s.i = t.i
    # ---- trunk
    def torso(s, top, bot, col, off=.006, tile=0, uv=(6, 3), a0=0, a1=TAU, rows=16, seg=48, trim=(0, 0), kind=CLOTH, tr=.0030, sk=None, arms=True, lin=None, rmax=.143, fold=0.):
        g = s.g; cl = a1 - a0 > 6.2; A = ANG(seg, a0, a1); f = [(lambda a, v=v: (top(a) if callable(top) else top) * (1 - v) + (bot(a) if callable(bot) else bot) * v) for v in np.linspace(0, 1, rows)]; O = np.full((rows, len(A)), off) if not callable(off) else np.array([[off(v, a) for a in A] for v in np.linspace(0, 1, rows)])
        if fold: O = O + fold * np.array([[max(0, S(v * 21 + 2.2 * S(a * 2))) for a in A] for v in np.linspace(0, 1, rows)])
        P = s.B.torso(f, A, O, rmax, ('torso', 'neck', 'armL', 'armR') if arms else ('torso', 'neck'), xl=.114 if arms and kind != SKIN else None); g.skin = sk or TW; grid(g, P, col, uv, tile, cl, (0, P[..., 1].mean(), 0), kind=kind)
        for e, j in zip(trim, (0, -1)):
            if e: s.pipe(P[j], tr, closed=cl)
        return P
    def pipe(s, P, r=.0032, col=None, closed=False, kind=METAL, sides=5, **kw): pipe(s.g, P, r, col if col is not None else s.me, closed, sides, kind=kind, **kw)
    def skin_top(s, bot=1.16): s.torso(1.372, bot, SKC, 0., kind=SKIN, rows=12, rmax=.150)
    def belt(s, y, h=.028, col=None, off=.013, tilt=0., tile=STRAP, buckle=True, uv=8, n=0., gem=None):
        yy = lambda a, d: y + d + tilt * S(a + n); P = s.torso(lambda a: yy(a, h / 2), lambda a: yy(a, -h / 2), col if col is not None else s.d, off, tile, (uv, 1), rows=3, arms=False, sk=['hips', 'spine', 'chest'] if y > .99 else 'hips')
        for j in (0, -1): s.pipe(P[j], .0018, dark(col if col is not None else s.d, .6), True, CLOTH, 4)
        c = P[1][0]
        if buckle: s.buckle(c + V3(0, 0, .003), h * 1.25, gem)
        return c
    def buckle(s, c, h, gem=None, d=(0, 0, 1)):
        g = s.g
        with g.push(c, R=look(d) @ rot(-math.pi / 2)):
            k = h * .62; g.tube([(-k, -k, 0), (k, -k, 0), (k, k, 0), (-k, k, 0), (-k, -k, 0)][0:5], h * .11, s.me, 5, n=17, kind=METAL) if gem is None else None
            if gem is not None: s.gem((0, 0, 0), (0, 0, 1), h * .62, gem)
    def gem(s, p, d, r, col=None, glow=False):
        """cut stone in a metal setting"""
        g = s.g; f, a, b = frame(d)
        with g.push(p, R=np.stack([a, f, -b], 1)): g.lathe([(r * 1.30, -.2 * r), (r * 1.36, .10 * r), (r * 1.16, .36 * r), (r * 1.0, .30 * r)], s.me, 14, caps=(0, 0), kind=METAL); g.lathe([(r * 1.02, .2 * r), (r * .82, .58 * r), (r * .40, .74 * r), (.0005, .76 * r)], (dark(col if col is not None else s.t.glow, .55), col if col is not None else s.t.glow, lite(col if col is not None else s.t.glow, .45)), 9, flat=True, caps=(0, 0), kind=GLOW if glow else CRYSTAL, par=.6)
    def seal(s, p, d, r, sk):
        """the light seal: theme emblem in a gold ring with a hanging drop"""
        g = s.g; f, a, b = frame(d); up = norm(V3(0, 1, 0) - f * f[1]); a = np.cross(up, f); g.skin = sk
        with g.push(p, R=np.stack([a, up, f], 1)):
            T_ = np.linspace(0, TAU, 21); grid(g, [[(C_(x) * r * k, S(x) * r * k, .0040 - .0025 * k * k) for x in T_] for k in (1, .55, .001)], s.d, None, s.i + EMB, out=(0, 0, -1)); U = np.array([[.5 + C_(x) * .5 * k, .5 - S(x) * .5 * k] for k in (1, .55, .001) for x in T_]); g.parts[-1]['U2'] = U
            pipe(g, [(C_(x) * r * 1.02, S(x) * r * 1.02, .002) for x in T_[:-1]], r * .13, s.me, True, 6); [g.spike((C_(x) * r, S(x) * r, .001), (C_(x), S(x), 0), r * .20, r * .42, s.me, sides=5, n=3, kind=METAL) for x in (0, math.pi / 2, math.pi)]; g.ball((0, -r * 1.38, .002), (r * .17, r * .27, r * .15), s.t.glow, 8, 6, kind=GLOW, par=.7)
    def buttons(s, x, y0, y1, n, r=.0065, d=1, off=.010, sk='chest', col=None):
        for y in np.linspace(y0, y1, n):
            for sg in ((1,) if x == 0 else (-1, 1)): a = math.atan2(sg * x, .09); q = s.B.torso([y], [a], off, parts=('torso',))[0][0]; s.g.skin = sk if y > 1.06 else 'spine' if y > .98 else 'hips'; f = norm(q - V3(0, q[1], -.02)); s.g.ball(q, (r, r, r * .7), col if col is not None else s.me, 9, 6, kind=METAL)
    def lapel(s, top, bot, w, col, open_=.18, off=.013, tile=0, tilt=.0):
        """open jacket front: two folded collars"""
        for _, sg in LR:
            P = []
            for v in np.linspace(0, 1, 12): y = top + (bot - top) * v; a_ = sg * (open_ * (1 - v) ** 1.2 + .02); ww = w * (S(math.pi * min(1, .18 + v * .82)) ** .7 if v < .98 else .02) * (1.25 if .32 < v < .42 else .9 if v < .32 else 1.05); A = a_ + sg * np.linspace(0, 1, 5) * ww; P.append(s.B.torso([y], A, off, parts=('torso', 'neck'))[0] + np.array([V3(0, .012 * k * (1 - v), .004 * S(k * 3.1)) for k in np.linspace(0, 1, 5)]))
            s.g.skin = TW; slab(s.g, P, col, dark(col if not callable(col) else s.d, .7), .0035, out=(0, 1.1, -.1), tile=tile, uv=(2, 4), kind=CLOTH); s.pipe([r[-1] for r in P], .0024)
    # ---- collars
    def collar(s, y0=1.345, h=.055, col=None, flare=.0, gap=.12, off=.007, tile=0, lin=None, back=.0):
        g = s.g; A = np.linspace(gap, TAU - gap, 30); P = []
        for v in np.linspace(1, 0, 6): y = y0 + h * v; q = s.B.torso([min(y, 1.40)], A, off + flare * v ** 1.6, parts=('torso', 'neck'))[0].copy(); q[:, 1] = [y0 + h * v * (1 + back * (.5 - .5 * C_(a))) + .012 * (1 - C_(a)) * (1 - v) for a in A]; P.append(q)
        g.skin = ['chest', 'neck']; c = col if col is not None else s.d; slab(g, P, c, lin if lin is not None else dark(c, .75), .004, out=(0, y0, -.015), tile=tile, uv=(6, 1), kind=CLOTH); s.pipe(P[0], .0026); s.pipe([r[0] for r in P], .0024); s.pipe([r[-1] for r in P], .0024); return P
    def jabot(s, y=1.335, col=None, n=3, w=.036, gem=None):
        g = s.g; c = col if col is not None else '#ffffff'; g.skin = 'chest'
        for k in range(n): y1 = y - .010 - .028 * k; z = s.B.torso([y1], [0.], .014, parts=('torso', 'neck'))[0][0][2]; P = [[V3((u + .10 * S(u * 9 + k)) * w * (.35 + .75 * v) * (1 - .10 * k), y1 - .050 * v - .008 * abs(S(u * 7)) * v, z + .004 + .009 * v + .0065 * C_(u * 11 + k) * v + .003 * (n - k)) for u in np.linspace(-1, 1, 15)] for v in np.linspace(0, 1, 5)]; slab(g, P, lambda u, v, p: mix(dark(c, .74), c, .5 + .5 * C_((u * 2 - 1) * 11 + k)) if v > .2 else dark(c, .8), dark(c, .7), .002, out=(0, y1, -.1), kind=CLOTH)
        z = s.B.torso([y - .006], [0.], .022, parts=('torso', 'neck'))[0][0]; s.gem(z + V3(0, 0, .004), (0, .1, 1), .0125, gem)
    def ruffle(s, P, d, w, col, n=22, tile=LACE, amp=.18, sk=None):
        """gathered lace strip along a curve, d = outward direction(s)"""
        P = np.asarray(P, float); m = n * 2 + 1; Q = smooth_path(P, m); d = np.broadcast_to(np.asarray(d, float), Q.shape) if np.ndim(d) == 1 else smooth_path(d, m); T = norm(np.gradient(Q, axis=0)); up = norm(np.cross(T, norm(d))); L = np.linalg.norm(np.diff(Q, axis=0), axis=1).sum()
        if sk: s.g.skin = sk
        R = [[Q[i] + norm(d[i]) * w * v + up[i] * w * amp * v * (1 if i % 2 else -1) for i in range(m)] for v in np.linspace(0, 1, 4)]; c = col; grid(s.g, R, lambda u, v, p: mix(dark(c, .78), c, .35 + .65 * v), (L / .05, 1), tile, out='none' and None, kind=CLOTH)
    def fur(s, P, r, col='#ffffff', n=40, sk='chest', closed=False, lay=.6):
        g = s.g; n = int(n * 1.15); Q = smooth_path(P, n); T = norm(np.gradient(Q, axis=0)); g.skin = sk; g.tube(P, r * .85, dark(col, .86), 8, n=n, kind=CLOTH); R = g.rnd
        for i in range(n):
            f, a, b = frame(T[i])
            for k in range(8): x = (k + .5 * (i % 2)) * TAU / 8 + R.uniform(-.25, .25); d = a * C_(x) + b * S(x); l = r * R.uniform(.75, 1.25); g.tube([Q[i] + d * r * .55, Q[i] + d * r * .95 + T[i] * l * lay * .5 + V3(0, -.10 * l, 0), Q[i] + d * r * 1.15 + T[i] * l * lay * 1.3 + V3(0, -.35 * l, 0)], [r * .34, r * .25, .0005], (dark(col, .80), col, col), 4, n=4, kind=CLOTH)
    # ---- limbs
    def wrap(s, n, sd, t0, t1, off, col, tile=0, uv=(4, 3), rows=16, seg=24, folds=(0, 0), trim=(0, 0), kind=CLOTH, tr=.0030, sk=None, parts=None, cap_=False, a0=0, a1=TAU, rmax=.125, lin=None):
        g = s.g; ts = np.linspace(t0, t1, rows); ts = np.concatenate([[-.1, -.085, -.065, -.04, -.018], ts[ts > -.001]]) if cap_ else ts; cl = a1 - a0 > 6.2; A = ANG(seg, a0, a1); v = np.linspace(0, 1, len(ts)); o = np.interp(v, np.linspace(0, 1, len(off)), off) if np.ndim(off) else np.full(len(ts), off); O = np.repeat(o[:, None], len(A), 1)
        if folds[1]: O = O + folds[1] * np.array([[max(0, S(folds[0] * x * TAU + 1.6 * S(a + x * 9) + a)) ** 1.5 * min(1, x * 7) * min(1, (1 - x) * 7) for a in A] for x in v])
        sl = cap_ and kind != SKIN
        if sl: O = O + .0045 * np.clip(1 - ts / .30, 0, 1)[:, None]
        if kind == SKIN and cap_: rmax = np.interp(ts, [.02, .09, .16], [.075, .055, .038])[:, None]
        P = s.B.limb(n, sd, ts, A, O, rmax, xc=.097 if sl else None, parts=parts or ((n + sd, 'torso') if n == 'arm' and t0 < .12 else (n + sd,))); J = ('arm', 'fore', 'hand') if n == 'arm' else ('leg', 'shin', 'foot'); base = 'chest' if n == 'arm' else 'hips'; g.skin = sk or [base] + [j + sd for j in J]        # same bones for every layer, so skin and cloth move together
        out = None if cl else P.reshape(-1, 3).mean(0) - norm(P.reshape(-1, 3).mean(0) - s.B.limb(n, sd, [np.clip((t0 + t1) / 2, 0, 1)], [0.], 0.0, .0001)[0][0]) * .2
        if folds[1] and not callable(col): c = rgb(col); fo = folds; mx = O.max() + 1e-9; col = lambda u, vv, p, c=c: c * (1 - .10 * vv)
        if n == 'arm' and cl and kind == CLOTH and o.max() > .025:              # wide sleeve: hangs lower at the back, soft folds at the mouth
            q_ = np.clip(o - .014, 0, None)[:, None] * np.clip((ts - .4) / .3, 0, 1)[:, None]; dn = norm(H['hand' + sd] - H['fore' + sd]); w_ = (.5 - .5 * np.cos(A))[None]; P = P + dn * (q_ * w_ * 1.7)[..., None]; c_ = P.mean(1, keepdims=True); P = c_ + (P - c_) * (1 + 1.3 * q_ * np.sin(A * 7 + 1)[None] + .7 * q_ * np.sin(A * 3)[None])[..., None]
        if lin is not None and cl:                                             # lining only where one can look in
            h_ = len(ts) // 2; c_ = P.mean(1, keepdims=True); I = P - norm(P - c_) * np.minimum(.007, .3 * np.linalg.norm(P - c_, axis=-1, keepdims=True)); from figure import _inner; _inner(g, I[h_:], lin, uv, 0, c_.mean((0, 1)), kind=kind); grid(g, np.stack([P[-1], I[-1]]), g.color(col, P)[-1].mean(0), closed=True, kind=kind)
        (slab(g, P, col, lin, .003, cl, out, uv, tile, kind=kind) if lin is not None and not cl else grid(g, P, col, uv, tile, cl, out, kind=kind))
        for e, j in zip(trim, (0, -1)):
            if e: s.pipe(P[j], tr, closed=cl)
        return P
    def arm_skin(s, sd, t1=1.0): s.wrap('arm', sd, 0, t1, 0., SKC, rows=max(5, int(16 * t1)), kind=SKIN, cap_=True, parts=('torso', 'neck', 'arm' + sd), rmax=.075)
    def leg_skin(s, sd, t0=.0, t1=.6): s.wrap('leg', sd, t0, t1, 0., SKC, rows=max(5, int(20 * (t1 - t0))), kind=SKIN)
    def glove(s, sd, col, t0=.74, cuff=None, tile=0, off=.003, tips=None): s.wrap('arm', sd, t0, 1.0, off, col, tile, (2, 2), rows=6, trim=(1, 0)); hand(s.g, sd, col, CLOTH, .0012, 0, tips)
    def cuff(s, sd, t0, t1, col, o0=.008, o1=.022, tile=0, lin=None, kind=CLOTH, uv=(4, 1), trim=(1, 1), n='arm'): return s.wrap(n, sd, t0, t1, [o0, (o0 + o1) / 2 * .92, o1], col, tile, uv, rows=5, seg=18, trim=trim, lin=lin if lin is not None else dark(col, .7), kind=kind)
    def puff(s, sd, col, t1=.30, r=.030, tile=0, n=9):
        g = s.g; ts = np.concatenate([[-.1, -.075, -.045, -.015], np.linspace(.02, t1, 9)]); A = ANG(28); v = np.linspace(0, 1, len(ts)); O = np.array([[.004 + r * S(min(1, x * 1.02) * math.pi) ** .6 * (1 + .16 * S(a * n) * (.4 + .6 * abs(2 * x - 1))) for a in A] for x in v]); P = s.B.limb('arm', sd, ts, A, O, .13, ('arm' + sd, 'torso'), xc=.092); g.skin = ['chest', 'arm' + sd]; c = rgb(col); grid(g, P, lambda u, x, p: c * (1 - .20 * (.5 - .5 * S(u * TAU * n)) * abs(2 * x - 1)) , (3, 2), tile, True, kind=CLOTH); s.cuff(sd, t1 - .008, t1 + .035, s.me if 0 else col, .006, .007, tile=s.i + BAND)
    def plate(s, sd, t0, t1, a, span, off, col=None, n='arm', kind=METAL, tile=0, seg=9, rows=6, tip=0., trim=True, sk=None):
        """curved armour plate centred on angle a"""
        g = s.g; A = np.linspace(a - span, a + span, seg); P = np.stack([s.B.limb(n, sd, [t0 + (t1 + tip * (1 - abs(x - a) / span) - t0) * v for v in np.linspace(0, 1, rows)] if 1 else 0, [x], np.interp(np.linspace(0, 1, rows), np.linspace(0, 1, len(off)), off) if np.ndim(off) else off, .13, (n + sd, 'torso') if t0 < .12 else (n + sd,))[:, 0] for x in A], 1)
        J = ('arm', 'fore', 'hand') if n == 'arm' else ('leg', 'shin', 'foot'); mid = (t0 + t1) / 2; g.skin = sk or (J[0] if mid < .5 else J[1]) + sd; c = s.B.limb(n, sd, [np.clip(mid, 0, 1)], [0.], 0., .0001)[0][0]; cc = col if col is not None else s.me; slab(g, P, shade(lite(cc, .1), dark(cc, .8)) if not callable(cc) else cc, dark(s.d, .6), .003, out=c, tile=tile, uv=(1, 1), kind=kind)
        if trim: s.pipe(np.concatenate([P[0], P[1:, -1], P[-1][::-1][1:], P[1:-1, 0][::-1]]), .0024, None, True)
        return P
    def spaulder(s, sd, col=None, k=3, tile=0, kind=METAL, spike=False):
        a = (1 if sd == 'L' else -1) * math.pi / 2
        for j in reversed(range(k)): s.plate(sd, -.085 + .055 * j if j else -.092, .015 + .052 * j, a, 1.25 - .10 * j, .022 - .003 * j + .004 * (j == 0), col, tile=tile, kind=kind, tip=.03, sk=['chest', 'arm' + sd] if 0 else 'arm' + sd)
    # ---- feet
    def shoe(s, sd, col, heel=.032, sole=None, tile=0, cap_=None, w=1.):
        g = s.g; sg = 1 if sd == 'L' else -1; f = H['foot' + sd]; zs = [-.050, -.044, -.030, -.008, .018, .045, .075, .104, .128, .144, .150]; hw = [.010, .024, .0315, .0335, .0315, .0320, .0350, .0345, .0265, .0140, .003]; tp = [.070, .104, .122, .126, .112, .082, .058, .046, .036, .027, .018]; bt = [heel * k + .010 for k in (1.15, 1.1, 1.05, .95, .72, .40, .12, .0, .0, .03, .10)]; th = np.linspace(0, TAU, 15, False); yaw = sg * .14; g.skin = ['shin' + sd, 'foot' + sd]
        ring = lambda i, k=1., o=0.: np.array([(hw[i] * w * k * math.copysign(abs(C_(x)) ** .8, C_(x)), (tp[i] + bt[i]) / 2 + (tp[i] - bt[i]) / 2 * math.copysign(abs(S(x)) ** (.7 if S(x) < 0 else 1.), S(x)) + o, zs[i] * k) for x in th])
        with g.push((f[0], 0, f[2]), (0, yaw, 0)):
            g.skin = 'foot' + sd; P = [ring(i) for i in range(len(zs))]; c = rgb(col); grid(g, P, lambda u, v, p: c * (.78 + .22 * min(1, max(0, p[1] / .09))), (2, 3), tile, True, kind=CLOTH); sc = sole if sole is not None else dark(col, .42)
            O = [[(math.copysign(1, x) * (hw[i] * w + .0035) if abs(x) else 0, bt[i] + dy, zs[i] * 1.03) for x in (-1, 1)] for dy in (.004, -.009) for i in range(len(zs))]; n = len(zs); L_ = [(-(hw[i] * w + .003), bt[i], zs[i] * 1.02) for i in range(n)] + [((hw[i] * w + .003), bt[i], zs[i] * 1.02) for i in reversed(range(n))]; up = np.array(L_) + V3(0, .005, 0); lo = np.array(L_) - V3(0, .009, 0); g.surf([lo, up], sc, kind=MATTE)
            if heel > .02: k = [i for i in range(n) if zs[i] < -.001]; H_ = [(-(hw[i] * w), 0, zs[i]) for i in k] + [((hw[i] * w), 0, zs[i]) for i in reversed(k)]; H_ = np.array(H_); hi = H_.copy(); hi[:, 1] = heel + .006; lo = H_ * V3(.80, 1, .84) - V3(0, 0, .004); g.surf([lo, hi], (sc, dark(sc, .8)), kind=MATTE); pipe(g, hi * V3(1.03, 1, 1.03) - V3(0, .004, 0), .0022, s.me, True, 4)
            if cap_ is not None: P2 = [ring(i, 1.05, .0008) for i in range(8, n)]; grid(g, P2, shade(cap_, dark(cap_, .8)), (2, 1), 0, True, kind=METAL); pipe(g, P2[0], .0025, s.me, True, 4)
    def boot(s, sd, col, t0=.62, off=(.012, .006, .006), heel=.032, tile=LEATH, folds=(5, .0035), turn=None, cap_=None, laces=False, straps=(), sole=None, top=True, uv=(3, 5)):
        s.shoe(sd, col, heel, sole, tile, cap_); P = s.wrap('leg', sd, t0, .985, off, shade(col, None, .2), tile, uv, rows=14, seg=18, folds=folds, trim=(1 if top and turn is None else 0, 0), sk=(['leg' + sd] if t0 < .5 else []) + ['shin' + sd, 'foot' + sd])
        if turn is not None: s.cuff(sd, t0 - .012, t0 + .085, turn, off[0] + .004, off[0] + .012, tile=s.i + BAND, uv=(5, 1), n='leg')
        if laces: A = np.linspace(-.42, .42, 5); Q = s.B.limb('leg', sd, np.linspace(t0 + .03, .955, 12), A, np.interp(np.linspace(0, 1, 12), (0, .5, 1), np.array(off) + .0045), .13); s.g.skin = ['shin' + sd, 'foot' + sd]; grid(s.g, Q, col, (1, max(2, int((1 - t0) * 9))), LACING, out=s.B.limb('leg', sd, [.75], [0.], 0, .0001)[0][0], kind=CLOTH)
        for x in straps:
            s.wrap('leg', sd, x, x + .038, np.interp((x - t0) / (1 - t0), (0, .5, 1), off) + .0055, dark(col, .62), STRAP, (4, 1), rows=3, seg=18); q = s.B.limb('leg', sd, [x + .019], [(1 if sd == 'L' else -1) * .9], np.interp((x - t0) / (1 - t0), (0, .5, 1), off) + .009)[0][0]; c = s.B.limb('leg', sd, [x + .019], [0.], 0, .0001)[0][0]; s.buckle(q, .022, None, q - c)
    # ---- skirts, tails, capes
    def skirt(s, y0, length, flare, col, a0=0, a1=TAU, pleats=(0, 0), tile=0, band=.055, bcol=None, lin=None, off=.012, seg=None, rows=9, p=.8, uvr=1., trim=True, sharp=False, sk=skw, side_=True, wav=0., btile=None, rz=.86, r0=None, sag=0.):
        """length, flare: number or f(angle); pleats (count, depth)"""
        g = s.g; cl = a1 - a0 > 6.2; n = seg or max(60 if a1 - a0 > 4 else 36, pleats[0] * 4); fr = 1.7; A = ANG(n, a0, a1); W = s.B.torso([y0], A, off, parts=('torso',))[0]; lf = length if callable(length) else (lambda a: length); ff = flare if callable(flare) else (lambda a: flare); g.skin = sk
        def pt(v, i):
            a = A[i]; q = W[i]; L = lf(a); d = norm(V3(q[0], 0, q[2] + .01)); x = (a * pleats[0] / TAU) % 1 if pleats[0] else 0; pl = pleats[1] * ((1 - abs(2 * x - 1) if not sharp else (1 - x)) - .5) * (.25 + .75 * v) if pleats[0] else 0; r = ff(a) * v ** p + pl + (wav * S(a * 5 + 1) + (0 if pleats[0] else .013 * (S(a * 11 + fr) + .6 * S(a * 7 + 2 * fr)))) * v ** 1.3; return V3(q[0] + d[0] * r, q[1] - L * v + (sag * v * abs(S(a * 3))), q[2] + d[2] * r * (rz if d[2] > 0 else 1.))
        def cc(c):
            c = rgb(c); return lambda u, v, p: c * (1 - (.30 * (1 - (1 - abs(2 * ((a0 + (a1 - a0) * u) * pleats[0] / TAU % 1) - 1) if not sharp else 1 - (a0 + (a1 - a0) * u) * pleats[0] / TAU % 1)) if pleats[0] else 0)) * (1 - .16 * v) * (1 if pleats[0] else 1 - .13 * v * (.5 - .5 * S((a0 + (a1 - a0) * u) * 11 + fr)))
        Lm = max(lf(a) for a in A); vb = 1 - band / Lm if band else 1.; li = lin if lin is not None else dark(col, .62); per = sum(np.linalg.norm(pt(1, i) - pt(1, (i + 1) % len(A))) for i in range(len(A) - (0 if cl else 1))); R1 = [[pt(v, i) for i in range(len(A))] for v in np.linspace(0, vb, rows)]; slab(g, R1, cc(col), li, .0035, cl, (0, y0, 0) if 1 else None, (max(2, round(per / .11 * uvr)), max(1, Lm / .11 * uvr)), tile, kind=CLOTH)
        if band: R2 = [[pt(v, i) for i in range(len(A))] for v in np.linspace(vb, 1, 3)]; slab(g, R2, cc(bcol if bcol is not None else col), li, .0035, cl, (0, y0, 0), (max(2, round(per / band * .8)), 1), btile or s.i + BAND, kind=CLOTH)
        last = [pt(1, i) for i in range(len(A))]
        if trim:
            s.pipe(last, .0026, closed=cl)
            if not cl and side_: [s.pipe([pt(v, i) for v in np.linspace(0, 1, rows)], .0026) for i in (0, len(A) - 1)]
        return pt, A
    def cape(s, y1, col, span=1.45, tile=0, lin=None, band=.06, w=1., folds=(5, .014), y0=1.352, jag=None, seg=30, rows=16, bcol=None, collar=False, z=0., sk=capew, uvr=1.):
        """cloak hanging from the shoulders; span = half angle measured from the back"""
        g = s.g; A = np.linspace(math.pi - span, math.pi + span, seg); Y = [1.372, 1.352, 1.325, 1.28, 1.20, 1.05, .90, .60, .25]; RX = [.060, .098, .142, .172, .180, .186, .196, .225, .26]; RZ = [.046, .066, .086, .104, .122, .152, .178, .218, .25]; g.skin = sk
        def pt(v, i):
            a = A[i]; e = (jag(a) if jag else 0.); y = y0 + (y1 + e - y0) * v; rx, rz = np.interp(-y, [-q for q in Y], RX) * (1 + (w - 1) * v), np.interp(-y, [-q for q in Y], RZ); f = folds[1] * S(folds[0] * (a - math.pi) * 2 + .6) * min(1, max(0, (1.27 - y) / .35)); return V3(S(a) * (rx + f), y, C_(a) * (rz + f) - .012 - z)
        c = rgb(col); cf = lambda q: (lambda u, v, p: rgb(q) * (1 - .24 * (.5 - .5 * S(folds[0] * (2 * u - 1) * span * 2 + .6)) * min(1, max(0, (1.27 - p[1]) / .3)))); L = y0 - y1; vb = 1 - band / L if band else 1.; li = lin if lin is not None else dark(col, .65); slab(g, [[pt(v, i) for i in range(seg)] for v in np.linspace(0, vb, rows)], cf(col), li, .004, out=(0, y0 - L / 2, .05), uv=(round(span * 2 * .2 / .11 * uvr), L / .11 * uvr), tile=tile, kind=CLOTH); per = span * 2 * .22
        if band: slab(g, [[pt(v, i) for i in range(seg)] for v in np.linspace(vb, 1, 4)], cf(bcol if bcol is not None else col), li, .004, out=(0, y1, .05), uv=(max(2, round(per / band * .8)), 1), tile=s.i + BAND, kind=CLOTH)
        s.pipe([pt(1, i) for i in range(seg)], .0030); [s.pipe([pt(v, i) for v in np.linspace(0, 1, rows)], .0030) for i in (0, seg - 1)]; return pt, A
    def sash(s, x, y, L, w, col, sk, d=(0, -1, 0), tile=0, z=.0, bend=.03, tip='fork', band=True):
        """hanging ribbon / tabard starting at (x, y, z)"""
        d = norm(d); c = rgb(col); n = 10; ax = norm(np.cross(d, (0, 0, 1))) * -1; P = [[V3(x, y, z) + d * L * v + ax * u * w * (1 + .18 * v) + V3(0, 0, bend * S(v * 4.) * .5 + bend * v) - d * (.10 * L * (1 - abs(u)) * max(0, v - .85) / .15 if tip == 'fork' else -.08 * L * (1 - abs(u)) * max(0, v - .85) / .15 if tip == 'point' else 0) for u in np.linspace(-1, 1, 5)] for v in np.linspace(0, 1, n)]
        s.g.skin = sk; slab(s.g, P, lambda u, v, p: c * (1 - .15 * v), dark(col, .7), .003, out=(x, y - L / 2, z - .3 if z >= 0 else z + .3), uv=(1, L / (2 * w)), tile=tile, kind=CLOTH); s.pipe(P[-1], .0022); [s.pipe([r[i] for r in P], .0018) for i in (0, -1)]; return P[-1]
    def chain(s, P, r=.0065, sk=None, drop=None):
        g = s.g; L = np.linalg.norm(np.diff(np.asarray(smooth_path(P, 40)), axis=0), axis=1).sum(); n = max(3, int(L / (r * 1.7))); Q = smooth_path(P, n + 1)
        if sk: g.skin = sk
        for i in range(n): d = norm(Q[i + 1] - Q[i]); f, a, b = frame(d); q = a if i % 2 else b; M = np.stack([f, q, np.cross(f, q)], 1); g.torus(r, r * .26, s.me, (Q[i] + Q[i + 1]) / 2, M=M @ np.diag([1.25, 1, .8]), seg=8, sides=4, kind=METAL)
    def tassel(s, p, L, col, sk, r=.009):
        g = s.g; g.skin = sk; p = np.asarray(p, float); g.ball(p, r, s.me, 9, 7, kind=METAL); g.lathe([(r * .55, -r * .6), (r * .95, -r * 1.6), (r * .8, -r * 2.2)], s.me, 9, c=p, kind=METAL); g.lathe([(r * .80, -r * 2.1), (r * 1.15, -L * .6), (r * 1.35, -L)], (dark(col, .8), col, lite(col, .2)), 12, c=p, mod=lambda v, a: 1 + .16 * S(a * 6), kind=CLOTH)
    def pouch(s, a, y, col, w=.036, off=.018, sk='hips'):
        q = s.B.torso([y], [a], off, parts=('torso',))[0][0]; d = norm(V3(S(a), 0, C_(a))); g = s.g; g.skin = sk
        with g.push(q, R=np.stack([np.cross((0, 1, 0), d), V3(0, 1, 0), d], 1)): g.box((w * 1.9, w * 1.7, w * .95), (dark(col, .75), col), (0, -w * .4, w * .2), w * .28, kind=CLOTH); g.box((w * 2.05, w * .85, w * 1.10), dark(col, .85), (0, .0, w * .24), w * .22, kind=CLOTH); g.ball((0, -w * .42, w * .82), w * .17, s.me, 8, 6, kind=METAL)
    # ---- head pieces (sit on the hair)
    def headpos(s, a, y, off=.040): q = hp(a, y, off); return q, norm(q - V3(0, CH + .13, -.012))
    def minihat(s, a, y, r, col, band, sk='head', tall=1., brim=1.6):
        g = s.g; q, d = s.headpos(a, y, .030); d = norm(d + V3(0, .55, 0)); g.skin = sk
        with g.push(q, R=look(d)): g.lathe([(r * .92, .002), (r * 1.0, r * .7 * tall), (r * 1.10, r * 1.55 * tall), (r * 1.02, r * 1.60 * tall), (.001, r * 1.56 * tall)], (dark(col, .85), col, col, lite(col, .1), col), 22, caps=(0, 0), kind=CLOTH); T_ = ANG(28); slab(g, [[(C_(x) * r * k, .10 * r * (k - 1) ** 2 * 2.2 * (1 + 1.2 * abs(C_(x)) ** 3), S(x) * r * k) for x in T_] for k in (.9, 1.25, brim)], col, dark(col, .7), .0035, True, (0, -.3, 0), kind=CLOTH); pipe(g, [(C_(x) * r * brim, .10 * r * (brim - 1) ** 2 * 2.2 * (1 + 1.2 * abs(C_(x)) ** 3), S(x) * r * brim) for x in T_], .0028, s.me, True); grid(g, [[(C_(x) * r * k, yy, S(x) * r * k) for x in T_] for k, yy in ((1.035, r * .52), (1.0, r * .06))], band, (8, 1), s.i + BAND, True, kind=CLOTH)
        return q, d
    def crown(s, col=None, n=9, r=.080, h=.05, y=.214, tilt=-.18, sk='head'):
        g = s.g; g.skin = sk; c = V3(0, CH + y * HS + .030, -.020)
        with g.push(c, (tilt, 0, 0)):
            T_ = ANG(36); pipe(g, [(S(x) * r, 0, C_(x) * r) for x in T_], .0045, s.me, True, 6)
            for k in range(n): x = (k - (n - 1) / 2) * .33; hh = h * (1 - .55 * abs(x) / 1.6); g.tube([(S(x) * r, 0, C_(x) * r), (S(x) * r * 1.02, hh * .6, C_(x) * r * 1.02), (S(x) * r * 1.0, hh, C_(x) * r * 1.0)], [.006, .004, .0008], s.me, 5, n=5, kind=METAL); (s.gem((S(x) * r * 1.03, hh * .36, C_(x) * r * 1.03), (S(x), .1, C_(x)), .0065 if k % 2 else .009, col) if k % 2 == 0 else None)
    def wreath(s, n=13, r=.092, y=.196, tilt=-.10, span=3.0):
        g = s.g; g.skin = 'head'
        with g.push((0, CH + y * HS + .018, -.012), (tilt, 0, 0)):
            for k in range(n):
                x = (k - (n - 1) / 2) / n * span * 2; p = V3(S(x) * r, .006 * S(k * 3), C_(x) * r * 1.05); d = norm(V3(S(x), .6, C_(x))); (blossom(g, p, d, .021 + .006 * (k % 3 == 0), s.t, 5, [s.a, '#ffffff', s.l][k % 3]) if k % 2 == 0 else [g.leaf(p, norm(d + V3(C_(x) * q, .1, -S(x) * q)), d, .036, .011, s.d, s.m, wind=0, kind=CLOTH) for q in (-1, 1)])
    def make(s): return s.g.bake(ao=.30, dist=.07, rays=14, bones=BONES)
