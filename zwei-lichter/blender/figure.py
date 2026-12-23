"""Body, face and hands of the heroes: one signed distance field describes the body, skin and tight clothing are wrapped onto it by ray marching.
Front = +Z, a = angle around Y with 0 at the front. kind 8 = painted face front (UV2 = metres on the face, origin = chin)."""
from kit import *
from themes import *
from scipy.interpolate import PchipInterpolator as Pch
S, C_ = math.sin, math.cos
LR = (('L', 1), ('R', -1)); FACE = 8
SKD = ('F', 'FL', 'L', 'BL', 'B', 'BR', 'R', 'FR')                                  # skirt chains, 45 degrees apart
CH, HS = 1.428, 1.07                                                                # chin height, head scale
BONES = [('root', None, (0, 0, 0)), ('hips', 'root', (0, .93, 0)), ('spine', 'hips', (0, 1.02, 0)), ('chest', 'spine', (0, 1.14, -.002)), ('neck', 'chest', (0, 1.375, -.018)), ('head', 'neck', (0, 1.44, -.006)),
         *[x for s, g in LR for x in (('arm' + s, 'chest', (g * .119, 1.306, -.014)), ('fore' + s, 'arm' + s, (g * .168, 1.070, -.018)), ('hand' + s, 'fore' + s, (g * .200, .848, .004)), ('fin' + s, 'hand' + s, (g * .206, .768, .010)), ('leg' + s, 'hips', (g * .074, .895, -.004)), ('shin' + s, 'leg' + s, (g * .080, .488, .006)), ('foot' + s, 'shin' + s, (g * .084, .088, -.022)), ('hair' + s, 'head', (g * .09, 1.53, .03)))],
         ('hair1', 'head', (0, 1.50, -.10)), ('hair2', 'hair1', (0, 1.28, -.14)), ('hair3', 'hair2', (0, 1.04, -.15)), ('cape1', 'chest', (0, 1.31, -.10)), ('cape2', 'cape1', (0, .98, -.16)), ('cape3', 'cape2', (0, .65, -.20)),
         *[(f'sk{i}{n}', 'hips' if i == 1 else f'sk1{n}', (S(k * TAU / 8) * (.10 if i == 1 else .17), .955 if i == 1 else .66, C_(k * TAU / 8) * (.075 if i == 1 else .14) - .004)) for i in (1, 2) for k, n in enumerate(SKD)]]
H = {b[0]: V3(*b[2]) for b in BONES}

# ---------------------------------------------------------------- body field
_ty = [.82, .855, .89, .93, .98, 1.03, 1.08, 1.13, 1.19, 1.25, 1.30, 1.335, 1.36, 1.385]
_T = dict(rx=[.070, .118, .1345, .131, .114, .0975, .0935, .102, .1100, .1100, .1010, .083, .061, .038], rz=[.040, .070, .0870, .090, .078, .0695, .0675, .073, .079, .078, .068, .056, .046, .036], cz=[-.012, -.014, -.013, -.010, -.004, .001, .003, .003, .001, -.004, -.010, -.014, -.016, -.016])
_TI = {k: Pch(_ty, v) for k, v in _T.items()}
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def seg_sdf(p, Q, R):
    """distance to a polyline with varying radius"""
    a, b = Q[:-1], Q[1:]; ab = b - a; t = np.clip(((p[..., None, :] - a) * ab).sum(-1) / (ab * ab).sum(-1), 0, 1); c = a + t[..., None] * ab; return (np.linalg.norm(p[..., None, :] - c, axis=-1) - (R[:-1] + (R[1:] - R[:-1]) * t)).min(-1)
def limb_axis(n, s):
    g = 1 if s == 'L' else -1; A = [H[b + s] for b in (('arm', 'fore', 'hand') if n == 'arm' else ('leg', 'shin', 'foot'))]
    if n == 'arm': P = [A[0], A[0] * .5 + A[1] * .5, A[1], A[1] * .62 + A[2] * .38 + V3(g * .003, 0, .002), A[2]]; R = Pch([0, .10, .26, .42, .5, .60, .70, .88, 1], [.0375, .0375, .0335, .0292, .0278, .0296, .0280, .0205, .0180])
    else: P = [A[0], A[0] * .5 + A[1] * .5 + V3(g * .006, 0, .010), A[1], A[1] * .66 + A[2] * .34 + V3(g * .004, 0, -.016), A[2]]; R = Pch([0, .12, .27, .40, .5, .58, .67, .80, .93, 1], [.0790, .0770, .0665, .0530, .0445, .0445, .0485, .0390, .0270, .0265])
    return smooth_path(P, 25), R(np.linspace(0, 1, 25)), R
LIMB = {(n, s): limb_axis(n, s) for n in ('arm', 'leg') for s, _ in LR}
def torso_sdf(p):
    y = np.clip(p[..., 1], _ty[0], _ty[-1]); rx, rz, cz = (_TI[k](y) for k in ('rx', 'rz', 'cz')); x, z = p[..., 0], p[..., 2] - cz; k0 = np.sqrt((x / rx) ** 2 + (z / rz) ** 2) + 1e-6; k1 = np.sqrt((x / rx ** 2) ** 2 + (z / rz ** 2) ** 2) + 1e-6; d = k0 * (k0 - 1) / k1
    return np.where(k0 < .3, -np.minimum(rx, rz) * (1 - k0), d) + np.maximum(np.maximum(_ty[0] - p[..., 1], p[..., 1] - _ty[-1]), 0)
class Body:
    """bust: 0..1, shape of the chest"""
    def __init__(s, bust=.8): s.bust = bust
    def sdf(s, p, parts=('torso', 'neck', 'armL', 'armR', 'legL', 'legR')):
        p = np.asarray(p, float); d = None
        if 'torso' in parts:
            d = torso_sdf(p); b = s.bust
            for g in (1, -1):
                c = V3(g * (.047 - .004 * b), 1.212 - .008 * b, .040 + .010 * b); r = V3(.050, .050 - .006 * (1 - b), .034 + .016 * b); q = (p - c) / r; k0 = np.linalg.norm(q, axis=-1) + 1e-6; k1 = np.linalg.norm(q / r, axis=-1) + 1e-6; d = smin(d, k0 * (k0 - 1) / k1, .030)
        for n in parts:
            if n == 'neck': e = seg_sdf(p, np.array([(0, 1.32, -.022), (0, 1.40, -.014), (0, 1.47, .0)]), np.array([.041, .0305, .0325])); d = e if d is None else smin(d, e, .035)
            if n[:3] in ('arm', 'leg'): Q, R, _ = LIMB[(n[:3], n[3])]; e = seg_sdf(p, Q, R); d = e if d is None else (smin(d, e, .050) if n[:3] == 'arm' else np.where(p[..., 1] > .80, smin(d, e, .02), smin(d, e, .02)))
        return d
    def grad(s, p, **k): e = 1e-3; return norm(np.stack([s.sdf(p + np.eye(3)[i] * e, **k) - s.sdf(p - np.eye(3)[i] * e, **k) for i in range(3)], -1))
    def trace(s, o, d, off=0., rmax=.2, parts=('torso', 'neck', 'armL', 'armR', 'legL', 'legR')):
        t = np.full(d.shape[:-1], .008); off = np.asarray(off, float)
        for _ in range(26): t = np.clip(t + (off - s.sdf(o + d * t[..., None], parts)) * .85, 0, rmax)
        return o + d * t[..., None]
    def torso(s, ys, A, off=0., rmax=.140, parts=('torso', 'neck'), xl=None):
        """grid of points around the trunk: rows ys (scalars or functions of the angle), columns A"""
        Y = np.array([[y(a) if callable(y) else y for a in A] for y in ys]); O = np.stack([np.zeros_like(Y), Y, _TI['cz'](np.clip(Y, _ty[0], _ty[-1]))], -1); D = np.array([[(S(a), 0, C_(a)) for a in A]] * len(ys)); off = np.asarray(off, float); off = off[:, None] if off.ndim == 1 else off
        rm = rmax if xl is None else np.minimum(rmax, (_TI['rx'](np.clip(Y, _ty[0], _ty[-1])) + off + .004 + np.clip((Y - 1.25) / .06, 0, 1) * np.maximum(0, xl + .004 - _TI['rx'](np.clip(Y, _ty[0], _ty[-1])))) / (np.abs(D[..., 0]) + 1e-6)); return s.trace(O, D, np.broadcast_to(off, Y.shape), rm, parts)
    def limb(s, n, sd, ts, A, off=0., rmax=.12, parts=None, xc=None):
        """rows ts in 0..1 along the arm / leg (.5 = elbow / knee); angle 0 = front"""
        Q = smooth_path(LIMB[(n, sd)][0], 101); ts = np.asarray(ts, float); c = np.stack([np.interp(np.clip(ts, 0, 1), np.linspace(0, 1, 101), Q[:, k]) for k in range(3)], 1); dq = norm(np.gradient(Q, axis=0)); t = norm(np.stack([np.interp(np.clip(ts, 0, 1), np.linspace(0, 1, 101), dq[:, k]) for k in range(3)], 1)); c = c + t * np.where(ts > 1, ts - 1, np.where(ts < 0, ts, 0))[:, None] * .45
        f = norm(V3(0, 0, 1) - t * t[:, 2:3]); ph = np.clip(-ts, 0, .1) * math.pi * 5; c = np.where(ts[:, None] < 0, Q[0], c)   # ts -.1..0 = rounded cap over the joint
        x = np.cross(-t, f); D = np.sin(A)[None, :, None] * x[:, None] + np.cos(A)[None, :, None] * f[:, None]; D = D * np.cos(ph)[:, None, None] - t[:, None] * np.sin(ph)[:, None, None]; O = np.repeat(c[:, None], len(A), 1); off = np.asarray(off, float); off = off[:, None] if off.ndim == 1 else off
        g = 1 if sd == 'L' else -1; rm = rmax if xc is None else np.clip(np.where(D[..., 0] * g < -1e-4, (O[..., 0] * g - xc) / np.maximum(1e-4, -D[..., 0] * g), rmax), .004, rmax); return s.trace(O, D, np.broadcast_to(off, D.shape[:2]), rm, parts or (n + sd,))


# ---------------------------------------------------------------- surfaces with pattern coordinates
def grid(g, P, col, uv=None, tile=0, closed=False, out=None, flip=False, **kw):
    """textured sheet, rows top to bottom. uv = (repeat_u, repeat_v, u0, v0). out: centre to face away from, or 'none'"""
    P = np.asarray(P, float); C = g.color(col, P)
    if closed: P = np.concatenate([P, P[:, :1]], 1); C = np.concatenate([C, C[:, :1]], 1)
    nv, nu = P.shape[:2]; F = np.array([(j * nu + i, (j + 1) * nu + i, (j + 1) * nu + i + 1, j * nu + i + 1) for j in range(nv - 1) for i in range(nu - 1)]); V = P.reshape(-1, 3)
    if out is not None or closed:
        c = V.mean(0) if out is None else np.asarray(out, float); m = V[F].mean(1); fn = np.cross(V[F[:, 2]] - V[F[:, 0]], V[F[:, 3]] - V[F[:, 1]]); flip ^= (fn * (m - c) * V3(1, .2 if closed else 1, 1)).sum() < 0
    if flip: F = F[:, ::-1]
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv)); q = uv or (1, 1); U = np.stack([u * q[0] + (q[2] if len(q) > 2 else 0), v * q[1] + (q[3] if len(q) > 3 else 0)], -1); par = kw.pop('par', 0.); par = par.reshape(-1) if np.ndim(par) == 2 else par
    return g.add(V, F, C.reshape(-1, 3), uv2=U.reshape(-1, 2), tile=tile, weld=True, par=par, **kw)
def gnorm(P, closed=False):
    P = np.asarray(P, float); Q = np.concatenate([P[:, -1:], P, P[:, :1]], 1) if closed else P; n = np.cross(np.gradient(Q, axis=0), np.gradient(Q, axis=1)); n = norm(n); return n[:, 1:-1] if closed else n
def slab(g, P, col, lin, th=.004, closed=False, out=None, uv=None, tile=0, edge=None, ltile=0, **kw):
    """cloth with thickness: outer side, lining, closed rims"""
    P = np.asarray(P, float); n = gnorm(P, closed); c = P.reshape(-1, 3).mean(0) if out is None else np.asarray(out, float)
    if (n * (P - c)).sum() < 0: n = -n
    if closed: ra = P - P.mean(1, keepdims=True); n = np.where((n * ra).sum(-1, keepdims=True) < 0, -n, n); n = norm(n + .35 * norm(ra))
    I = P - n * th; grid(g, P, col, uv, tile, closed, c, **kw); fl = kw.copy(); fl.pop('par', None); grid(g, I[:, ::-1], lin, uv, ltile, closed, None if closed else c, flip=not closed and False, **fl) if not closed else _inner(g, I, lin, uv, ltile, c, **fl)
    ec = edge if edge is not None else col; ek = {k: v for k, v in kw.items() if k != 'par'}; ecol = lambda j: g.color(ec, P)[j]
    for j in (0, -1): R = np.stack([P[j], I[j]]); grid(g, R, ecol(j).mean(0), closed=closed, **ek)
    if not closed:
        for i in (0, -1): R = np.stack([P[:, i], I[:, i]]); grid(g, R, g.color(ec, P)[:, i].mean(0), **ek)
    return I
def _inner(g, I, col, uv, tile, c, **kw):
    P = np.concatenate([I, I[:, :1]], 1); nv, nu = P.shape[:2]; V = P.reshape(-1, 3); F = np.array([(j * nu + i, (j + 1) * nu + i, (j + 1) * nu + i + 1, j * nu + i + 1) for j in range(nv - 1) for i in range(nu - 1)]); m = V[F].mean(1); fn = np.cross(V[F[:, 2]] - V[F[:, 0]], V[F[:, 3]] - V[F[:, 1]])
    if (fn * (m - V.mean(0))).sum() > 0: F = F[:, ::-1]
    C = g.color(col, I); C = np.concatenate([C, C[:, :1]], 1); u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv)); q = uv or (1, 1); g.add(V, F, C.reshape(-1, 3), uv2=np.stack([u * q[0], v * q[1]], -1).reshape(-1, 2), tile=tile, weld=True, **kw)
def pipe(g, P, r, col, closed=False, sides=5, n=None, kind=METAL, sq=1., **kw):
    """cord / metal trim along a polyline"""
    P = np.asarray(P, float); P = np.concatenate([P, P[:1]]) if closed else P; g.tube(P, r, col, sides=sides, n=n or len(P), squash=sq, kind=kind, **kw)
ANG = lambda n, a0=0., a1=TAU: np.linspace(a0, a1, n, False) if a1 - a0 > 6.28 else np.linspace(a0, a1, n)


# ---------------------------------------------------------------- head
_hy = [0, .005, .013, .025, .039, .055, .078, .106, .138, .170, .202, .227, .242, .247]
_W = Pch(_hy, [.003, .0185, .0345, .0515, .0655, .0755, .0822, .0846, .0860, .0840, .0735, .0540, .0275, .002])
_ZF = Pch(_hy, [.0745, .0810, .0845, .0850, .0845, .0850, .0850, .0875, .0895, .0870, .0740, .0500, .0190, -.008])
_ZB = Pch(_hy, [.0690, .0540, .0300, -.002, -.030, -.055, -.082, -.099, -.106, -.104, -.090, -.066, -.036, -.012])
_ZC = Pch(_hy, [.0720, .0640, .0500, .030, .016, .006, .0, -.004, -.006, -.008, -.010, -.010, -.010, -.010])
def hp(a, y, off=0.):
    """point on the head, y above the chin"""
    a, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(y, float)); yc = np.clip(y, 0, .247); W, F, B, Z = _W(yc), _ZF(yc), _ZB(yc), _ZC(yc); s, c = np.sin(a), np.cos(a); f = c > 0; e = .80
    x = np.sign(s) * np.abs(s) ** np.where(f, .92, 1.) * W; z = Z + np.where(f, (F - Z) * np.abs(c) ** e, -(Z - B) * np.abs(c) ** .92); P = np.stack([x * HS, CH + y * HS, z * HS], -1)
    if np.ndim(off) or off: n = norm(np.stack([x / .0855 ** 2, (y - .125) / .15 ** 2 * (y > .1), (z + .006) / .095 ** 2], -1)); P = P + n * np.asarray(off, float)[..., None] if np.ndim(off) else P + n * off
    return P
def head(g):
    sk = rgb('#fff7f3'); g.skin = 'head'; A = np.concatenate([np.linspace(0, .62, 13), np.linspace(.70, 1.5, 9), np.linspace(1.72, math.pi, 7)]); A = np.concatenate([-A[:0:-1], A[:-1]]); Y = np.concatenate([[0, .003, .008, .014, .021], np.linspace(.028, .078, 15), np.linspace(.088, .19, 11), [.205, .22, .232, .241, .247]])[::-1]
    P = (hp(A[None], Y[:, None]) - V3(0, CH, 0)) / HS; x, y = P[..., 0], P[..., 1]; fr = P[..., 2] > .03; G = lambda u, m, s: np.exp(-((u - m) / s) ** 2)
    nose = .0125 * np.exp(-np.abs(x / .0062) ** 1.7) * np.where(y > .0525, G(y, .0525, .0140), G(y, .0525, .0045)) + .0034 * G(x, 0, .0085) * G(y, .080, .020); lips = .0016 * G(x, 0, .014) * (G(y, .0350, .0032) + 1.2 * G(y, .0270, .0036)) - .0010 * G(x, 0, .012) * G(y, .0200, .004) - .0008 * G(x, 0, .02) * G(y, .0310, .002)
    eye = -.0045 * G(np.abs(x), .037, .020) * G(y, .090, .016) + .0020 * G(np.abs(x), .046, .018) * G(y, .055, .014); P[..., 2] += (nose + lips + eye) * fr
    n = norm(np.stack([P[..., 0] / .0855 ** 2, (y - .105) / .20 ** 2, (P[..., 2] + .012) / .105 ** 2], -1)); nv, nu = P.shape[:2]; V = P.reshape(-1, 3) * HS + V3(0, CH, 0); F = np.array([(j * nu + i, (j + 1) * nu + i, (j + 1) * nu + (i + 1) % nu, j * nu + (i + 1) % nu) for j in range(nv - 1) for i in range(nu)]); front = (np.abs(np.repeat(A[None], nv, 0)) < 1.45).reshape(-1)
    real = gnorm(P, True); real = real if (real * n).sum() > 0 else -real; n = norm(n * .80 + real * .20)
    for m, k in ((front, FACE), (~front, SKIN)):                     # split so the face front has its own kind
        ff = F[(m[F].all(1)) if k == FACE else (~(front[F].all(1)))]; g.add(V, ff, sk, N=n.reshape(-1, 3), kind=k, uv2=np.stack([x, y], -1).reshape(-1, 2) if k == FACE else None)
    for s, sg in LR:                                                 # ears
        c = V3(sg * .0880, CH + .094, -.014); M = rot(0, sg * -.50, sg * -.12) * .86; th = np.linspace(0, TAU, 14, False)
        ring = lambda k, d, sx=1.: np.stack([np.full(14, sg * d), np.sin(th) * .0245 * k * (1 + .18 * np.sin(th)), np.cos(th) * .0150 * k * (1 + .25 * np.sin(th))], 1)
        with g.push(c, R=M): g.surf([ring(.6, -.006), ring(.95, .002), ring(1., .0055), ring(.86, .0070), ring(.62, .0030), ring(.25, .0010)], (sk, sk, sk, sk, '#fbd9cf', '#f3c4b8'), kind=SKIN)
    B = Body(); g.skin = ['chest', 'neck', 'head']; A = ANG(20); O = np.array([(0, yy, zz) for yy, zz in ((1.462, .004), (1.445, -.002), (1.425, -.008), (1.40, -.013), (1.38, -.017), (1.36, -.02), (1.335, -.02))]); D = np.array([(S(a), 0, C_(a)) for a in A]); P = B.trace(np.repeat(O[:, None], 20, 1), np.repeat(D[None], 7, 0), 0., .085, ('torso', 'neck')); grid(g, P, sk, closed=True, kind=SKIN)


# ---------------------------------------------------------------- hands (relaxed; bone fin* closes the fingers)
def hand(g, s, col='#fff7f3', kind=SKIN, k=0., tile=0, tips=None):
    sg = 1 if s == 'L' else -1; h = H['hand' + s]; d = norm(V3(sg * .10, -1, .07)); f = norm(V3(0, .07, 1)); f = norm(f - d * (f @ d)); o = np.cross(d, f) * (1 if np.cross(d, f)[0] * sg > 0 else -1)   # d down, f forward (thumb side), o = back of the hand
    pt = lambda a, b, c: h + d * a + f * b + o * c; th = np.linspace(0, TAU, 12, False); g.skin = 'hand' + s
    P = [[pt(a, zc + C_(t) * rz, xc + S(t) * rx) for t in th] for a, zc, rz, xc, rx in ((-.012, 0, .0178 + k, 0, .0155 + k), (.006, .001, .0180 + k, 0, .0140 + k), (.024, .002, .0250 + k, .001, .0135 + k), (.046, .001, .0292 + k, .002, .0125 + k), (.066, -.001, .0292 + k, .002, .0108 + k), (.077, -.002, .0262 + k, .001, .0085 + k), (.083, -.002, .019, .0, .0045))]; grid(g, P, col, (3, 1), tile, True, kind=kind)
    for i, (z, L, r) in enumerate(((.0215, .064, .0070), (.0072, .071, .0072), (-.0072, .066, .0069), (-.0208, .052, .0061))):
        sp = (1.5 - i) * .10; b_ = .8 + .28 * i; q = [pt(.058, z * .9, .002), pt(.074, z, .001), pt(.074 + L * .44, z + sp * L * .42, -.007 * b_), pt(.074 + L * (.76 - .05 * i), z + sp * L * .55, -.021 * b_), pt(.074 + L * (.94 - .11 * i), z + sp * L * .5, -.037 * b_)]; g.skin = lambda v, y=h[1]: [('fin' + s, 1.)] if v[1] < y - .080 else [('hand' + s, .5), ('fin' + s, .5)] if v[1] < y - .068 else [('hand' + s, 1.)]
        g.tube(q, [r + k, r * 1.02 + k, r * .98 + k, r * .90 + k, r * .55 + k], (col, col, col, col, tips or col), 7, n=9, kind=kind, up=o)
    g.skin = 'hand' + s; g.tube([pt(.010, .012, -.004), pt(.032, .026, -.010), pt(.054, .034, -.019), pt(.071, .033, -.028), pt(.082, .029, -.034)], [.0100 + k, .0104 + k, .0080 + k, .0072 + k, .0038 + k], (col, col, col, tips or col), 7, n=9, kind=kind, up=o)
