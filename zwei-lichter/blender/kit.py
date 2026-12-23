"""Geometry kit for Zwei Lichter: numpy primitives with vertex colours, skinning, baked AO and a small GLB writer.
Everything is Y-up, facing +Z, metres. No textures: COLOR_0 = sRGB albedo * AO, TEXCOORD_0 = (kind/8, param).
kinds: 0 matte  1 metal  2 glow  3 foliage(wind=param)  4 skin  5 crystal  6 fur/cloth  7 hair"""
import numpy as np, json, struct, math, random
MATTE, METAL, GLOW, LEAF, SKIN, CRYSTAL, CLOTH, HAIR = range(8)
TAU = math.tau
V3 = lambda *a: np.array(a, float)


def rgb(c):
    if isinstance(c, str):
        c = c.lstrip('#'); c = ''.join(x * 2 for x in c) if len(c) == 3 else c; return np.array([int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.asarray(c, float)
def is_ramp(c): return isinstance(c, (tuple, list)) and not isinstance(c[0], (int, float))
def mix(a, b, t): return rgb(a) * (1 - t) + rgb(b) * t
def dark(c, k=.7): return np.clip(rgb(c) * np.array([k, k * .96, k * 1.04]), 0, 1)
def lite(c, k=.25): return mix(c, '#ffffff', k)
def norm(v): v = np.asarray(v, float); return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)


def rot(rx=0, ry=0, rz=0):
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]); Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]); Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Y @ X @ Z
def look(d, up=(0, 1, 0)):
    """rotation whose +Y points along d"""
    y = norm(d); u = np.asarray(up, float)
    if abs(y @ norm(u)) > .97: u = V3(0, 0, 1) if abs(y[2]) < .9 else V3(1, 0, 0)
    x = norm(np.cross(u, y)); z = np.cross(x, y); return np.stack([x, y, z], 1)
def smooth_path(P, n):
    P = np.asarray(P, float)
    if len(P) == 2: return P[0] + (P[1] - P[0]) * np.linspace(0, 1, n)[:, None]
    out = []
    for i in range(n):
        t = i / (n - 1) * (len(P) - 1); k = min(int(t), len(P) - 2); f = t - k; a, b, c, d = P[max(k - 1, 0)], P[k], P[k + 1], P[min(k + 2, len(P) - 1)]
        out.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)
def interp(vals, t): return np.interp(t, np.linspace(0, 1, len(vals)), vals)


_r = np.random.default_rng(5); _PERM = _r.random((64, 64, 64))
def vnoise(p):
    """value noise -1..1, p (...,3)"""
    p = np.asarray(p, float) + 100; i = np.floor(p).astype(int); f = p - i; f = f * f * (3 - 2 * f); out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                out = out + w * _PERM[(i[..., 0] + dx) % 64, (i[..., 1] + dy) % 64, (i[..., 2] + dz) % 64]
    return out * 2 - 1


class Geo:
    def __init__(s, name='m', seed=0):
        s.name, s.parts, s.stack, s.skin = name, [], [(np.eye(3), np.zeros(3))], None
        s.rnd = random.Random(seed)
    # -- transform stack
    def push(s, t=(0, 0, 0), r=(0, 0, 0), k=1.0, R=None):
        A, b = s.stack[-1]; M = (rot(*r) if R is None else R) * (np.asarray(k, float) if np.ndim(k) else k); s.stack.append((A @ M, A @ np.asarray(t, float) + b)); return s
    def __enter__(s): return s
    def __exit__(s, *a): s.stack.pop()
    # -- raw add
    def add(s, V, F, C, N=None, kind=MATTE, par=0., flat=False, fix=False, bone=None, uv2=None, tile=0, weld=False):
        V = np.asarray(V, float).reshape(-1, 3); F = [tuple(f) for f in F]; T = []
        for f in F:
            for i in range(1, len(f) - 1): T.append((f[0], f[i], f[i + 1]))
        T = np.array(T, int); C = np.asarray(C, float)
        C = np.broadcast_to(C, V.shape).copy() if C.ndim == 1 else C.reshape(-1, 3).copy()
        par = np.broadcast_to(np.asarray(par, float).reshape(-1), (len(V),)).copy()
        a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]; fn = np.cross(b - a, c - a); area = np.linalg.norm(fn, axis=1); ok = area > 1e-12; T, fn = T[ok], fn[ok]
        if fix:
            m = V.mean(0)
            if ((V[T[:, 0]] - m) * fn).sum() < 0: T = T[:, ::-1]; fn = -fn
        U2 = np.zeros((len(V), 2)) if uv2 is None else np.asarray(uv2, float).reshape(-1, 2)
        if N is None:
            if flat:
                V, C, par, U2 = V[T.reshape(-1)], C[T.reshape(-1)], par[T.reshape(-1)], U2[T.reshape(-1)]; N = np.repeat(norm(fn), 3, 0); T = np.arange(len(V)).reshape(-1, 3)
            else:
                N = np.zeros_like(V)
                for k in range(3): np.add.at(N, T[:, k], fn)
                N = norm(N)
        A, t = s.stack[-1]; Vw = V @ A.T + t; Nw = norm(np.asarray(N, float) @ np.linalg.inv(A)); 
        if np.linalg.det(A) < 0: T = T[:, ::-1]
        sk = bone if bone is not None else s.skin
        key = np.round(Vw * 4000).astype(np.int64); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.reshape(-1); acc = np.zeros((inv.max() + 1, 3)); fw = np.cross(Vw[T[:, 1]] - Vw[T[:, 0]], Vw[T[:, 2]] - Vw[T[:, 0]])
        for k in range(3): np.add.at(acc, inv[T[:, k]], fw)      # smooth hull normal for outlines
        H = norm(acc)[inv]; H[np.linalg.norm(acc, axis=1)[inv] < 1e-12] = Nw[np.linalg.norm(acc, axis=1)[inv] < 1e-12]
        if weld: Nw = H.copy()
        s.parts.append(dict(U2=U2, TL=np.full(len(Vw), tile), H=H, V=Vw, N=Nw, T=T, C=np.clip(C, 0, 1), K=np.full(len(Vw), kind / 8.), P=par, S=sk)); return s
    # -- surfaces
    def surf(s, P, col, closed=True, caps=(1, 1), **kw):
        P = np.asarray(P, float); nv, nu = P.shape[:2]; F = []; V = P.reshape(-1, 3); m = nu if closed else nu - 1
        for j in range(nv - 1):
            for i in range(m): F.append((j * nu + i, j * nu + (i + 1) % nu, (j + 1) * nu + (i + 1) % nu, (j + 1) * nu + i))
        C = s.color(col, P); par = kw.pop('par', 0.); par = np.broadcast_to(np.asarray(par, float).reshape(-1, 1) if np.ndim(par) else par, (nv, nu)).reshape(-1)
        V, C, par = [V], [C.reshape(-1, 3)], [par]; n = nv * nu
        if closed:
            for end, row in ((0, 0), (1, nv - 1)):
                if caps[end] and np.ptp(P[row], axis=0).max() > 1e-5:
                    V.append(P[row].mean(0)[None]); C.append(C[0].reshape(nv, nu, 3)[row].mean(0)[None]); par.append(par[0].reshape(nv, nu)[row][:1]); F += [(row * nu + (i + 1) % nu, row * nu + i, n) if end == 0 else (row * nu + i, row * nu + (i + 1) % nu, n) for i in range(nu)]; n += 1
        return s.add(np.concatenate(V), F, np.concatenate(C), par=np.concatenate(par), fix=closed, **kw)
    def color(s, col, P):
        nv, nu = P.shape[:2]
        if callable(col): return np.array([[rgb(col(i / nu, j / max(1, nv - 1), P[j, i])) for i in range(nu)] for j in range(nv)])
        if is_ramp(col):
            c = np.array([rgb(x) for x in col]); t = np.linspace(0, 1, nv); return np.repeat(np.stack([np.interp(t, np.linspace(0, 1, len(c)), c[:, k]) for k in range(3)], 1)[:, None], nu, 1)
        return np.broadcast_to(rgb(col), (nv, nu, 3)).copy()
    def tube(s, P, rad, col, sides=8, n=None, squash=1., up=(0, 0, 1), caps=(1, 1), twist=0., **kw):
        n = n or max(2, (len(P) - 1) * 4 + 1 if len(P) > 2 else 2 if np.isscalar(rad) or len(rad) == 2 else 5); Q = smooth_path(P, n); rad = np.full(n, rad) if np.isscalar(rad) else interp(rad, np.linspace(0, 1, n))
        d = norm(np.gradient(Q, axis=0)); u = np.asarray(up, float); R = []
        for i in range(n):
            x = np.cross(d[i], u); x = norm(x) if np.linalg.norm(x) > 1e-4 else norm(np.cross(d[i], (1, .01, 0))); u = np.cross(x, d[i])
            a = np.linspace(0, TAU, sides, False) + twist * i / n; R.append(Q[i] + rad[i] * (np.cos(a)[:, None] * x + np.sin(a)[:, None] * u * squash))
        return s.surf(R, col, caps=caps, **kw)
    def ball(s, c, r, col, seg=14, rows=9, amp=0., freq=2., seed=0, deform=None, **kw):
        r = np.broadcast_to(np.asarray(r, float), (3,)); th = np.linspace(1e-3, math.pi - 1e-3, rows); ph = np.linspace(0, TAU, seg, False)
        D = np.stack([np.sin(th)[:, None] * np.cos(ph), np.repeat(-np.cos(th)[:, None], seg, 1), np.sin(th)[:, None] * np.sin(ph)], -1); k = 1.
        if amp: k = (1 + amp * vnoise(D * freq + seed * 3.1))[..., None]
        P = D * k * r
        if deform: P = deform(P)
        return s.surf(P + np.asarray(c, float), col, **kw)
    def lathe(s, prof, col, sides=16, c=(0, 0, 0), sq=(1, 1), mod=None, **kw):
        """prof: [(radius, y)...]"""
        a = np.linspace(0, TAU, sides, False); P = []
        for j, (r, y) in enumerate(prof):
            m = np.array([mod(j / max(1, len(prof) - 1), x) for x in a]) if mod else 1.
            P.append(np.stack([np.cos(a) * r * m * sq[0] + c[0], np.full(sides, y + c[1]), np.sin(a) * r * m * sq[1] + c[2]], 1))
        return s.surf(P, col, **kw)
    def loft(s, rings, col, sides=16, mod=None, pw=2., **kw):
        """rings: (x,y,z,rx,rz); pw>2 gives squarer sections"""
        a = np.linspace(0, TAU, sides, False); P = []; q = 2 / pw; sg = lambda v: np.sign(v) * np.abs(v) ** q
        for j, (x, y, z, rx, rz) in enumerate(rings):
            m = np.array([mod(j / (len(rings) - 1), t) for t in a]) if mod else 1.
            P.append(np.stack([x + sg(np.cos(a)) * rx * m, np.full(sides, y, float), z + sg(np.sin(a)) * rz * m], 1))
        return s.surf(P, col, **kw)
    def box(s, size, col, c=(0, 0, 0), bev=.03, r=(0, 0, 0), top=1., **kw):
        """chamfered box with face-weighted normals; top<1 tapers upwards; col may be (bottom, top)"""
        h = np.asarray(size, float) / 2; b = min(bev, h.min() * .9); V, N, F = [], [], []; idx = {}
        for ax in range(3):
            for sg in (-1, 1):
                n = np.zeros(3); n[ax] = sg; o1, o2 = (ax + 1) % 3, (ax + 2) % 3; f = []
                for q1, q2 in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = np.zeros(3); p[ax] = sg * h[ax]; p[o1] = q1 * (h[o1] - b); p[o2] = q2 * (h[o2] - b); sig = np.zeros(3, int); sig[ax], sig[o1], sig[o2] = sg, q1, q2
                    idx[(ax, *sig)] = len(V); f.append(len(V)); V.append(p); N.append(n)
                F.append(f if sg > 0 else f[::-1])
        T = []
        for ax in range(3):                                      # edges
            o1, o2 = (ax + 1) % 3, (ax + 2) % 3
            for q1 in (-1, 1):
                for q2 in (-1, 1):
                    e = []
                    for q in (-1, 1): sg = np.zeros(3, int); sg[ax], sg[o1], sg[o2] = q, q1, q2; e.append((idx[(o1, *sg)], idx[(o2, *sg)]))
                    T.append((e[0][0], e[1][0], e[1][1], e[0][1]))
        for q in np.ndindex(2, 2, 2): sg = np.array(q) * 2 - 1; T.append(tuple(idx[(ax, *sg)] for ax in range(3)))
        V = np.array(V)
        for f in T:
            a, b_, c_ = V[f[0]], V[f[1]], V[f[2]]; F.append(f if np.cross(b_ - a, c_ - a) @ V[list(f)].mean(0) > 0 else f[::-1])
        t = (V[:, 1] / h[1] + 1) / 2; k = 1 + (top - 1) * t; V[:, 0] *= k; V[:, 2] *= k
        C = np.array([mix(col[0], col[1], x) for x in t]) if is_ramp(col) else rgb(col)
        with s.push(c, r): s.add(V, F, C, N=np.array(N), **kw)
        return s
    def torus(s, R, r, col, c=(0, 0, 0), M=None, seg=20, sides=6, arc=1., sq=1., **kw):
        n = seg if arc == 1 else seg + 1; a = np.arange(n) / seg * TAU * arc; P = []
        b = np.linspace(0, TAU, sides, False)
        for t in a: P.append(np.stack([(R + r * np.cos(b)) * math.cos(t), r * np.sin(b) * sq, (R + r * np.cos(b)) * math.sin(t)], 1))
        if arc == 1: P.append(P[0])
        with s.push(c, R=np.eye(3) if M is None else M): s.surf(P, col, caps=(arc < 1, arc < 1), **kw)
        return s
    def crystal(s, c, d, r, h, col, glow=False, sides=6, tip=.35, **kw):
        a = np.linspace(0, TAU, sides, False) + s.rnd.random(); P = [np.stack([np.cos(a) * r * k, np.full(sides, y * h), np.sin(a) * r * k], 1) for k, y in ((.62, 0), (1, .25 + s.rnd.random() * .1), (.86, 1 - tip), (.02, 1))]
        with s.push(c, R=look(d)): s.surf(P, (dark(col, .72), col, lite(col, .35), lite(col, .6)), flat=True, kind=GLOW if glow else CRYSTAL, par=.8, caps=(1, 0), **kw)
        return s
    def spike(s, p, d, r, L, col, bend=(0, 0, 0), sides=6, sq=1., n=5, **kw):
        p, d = np.asarray(p, float), norm(d); return s.tube([p, p + d * L * .5 + np.asarray(bend) * L * .3, p + d * L + np.asarray(bend) * L], [r, r * .62, r * .04], col, sides=sides, n=n, squash=sq, **kw)
    def leaf(s, p, d, up, L, W, col, col2=None, bend=.25, kind=LEAF, wind=.5, n=4, cup=.18, **kw):
        """double sided pointed leaf / petal / feather"""
        p, d, up = np.asarray(p, float), norm(d), np.asarray(up, float); x = norm(np.cross(d, up)); up = np.cross(x, d); V, C, W_ = [], [], []; c2 = rgb(col2 if col2 is not None else lite(col, .2))
        for i in range(n + 1):
            t = i / n; w = W * math.sin(math.pi * min(.98, t * .9 + .08)) ** .8; q = p + d * L * t - up * bend * L * t * t
            for k in (-1, 0, 1): V.append(q + x * w * k + up * cup * W * abs(k)); C.append(mix(col, c2, t * (.8 if k else 1))); W_.append(wind * t)
        F = [(i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3) for i in range(n) for k in (0, 1)]
        return s.add(V, F, np.array(C), kind=kind, par=W_, **kw)
    def blade(s, L, W, th, col, edge, c=None, w=None, n=14, ridge=None, glow=None, gw=.12, base=(0, 0, 0), kind=METAL, g0=.05, g1=.8, **kw):
        """diamond-section blade along +Y, width along X. c(t) centre offset, w(t) half width (fractions of W)"""
        c = c or (lambda t: 0.); w = w or (lambda t: 1 - t ** 3); ts = np.linspace(0, 1, n); V, C, F = [], [], []; col, edge = rgb(col), rgb(edge); b = np.asarray(base, float)
        for t in ts:
            ww = max(.002, W * w(t)); cc = W * c(t); tt = th * (1 - .75 * t) if ridge is None else th * ridge(t); y = L * t
            for x, z, k in ((-1, 0, 1), (-.62, .8, 0), (0, 1, 0), (.62, .8, 0), (1, 0, 1), (.62, -.8, 0), (0, -1, 0), (-.62, -.8, 0)): V.append(b + (cc + ww * x, y, tt * z)); C.append(edge if k else mix(dark(col, .8), col, t))
        for i in range(n - 1):
            for k in range(8): F.append((i * 8 + k, i * 8 + (k + 1) % 8, (i + 1) * 8 + (k + 1) % 8, (i + 1) * 8 + k))
        F += [tuple(range(8)), tuple(reversed(range((n - 1) * 8, n * 8)))]; s.add(V, F, np.array(C), flat=True, fix=True, kind=kind, **kw)
        if glow is not None:
            for sg in (-1, 1):
                P = []
                for t in np.linspace(g0, g1, n): ww = W * w(t) * gw * math.sin(math.pi * min(1, .1 + .9 * (1 - (t - g0) / (g1 - g0)))) ** .5; tt = (th * (1 - .75 * t) if ridge is None else th * ridge(t)) * 1.03 + .0015; P.append([b + (W * c(t) - ww, L * t, sg * tt), b + (W * c(t) + ww, L * t, sg * tt)])
                P = np.array(P); s.surf(P if sg < 0 else P[:, ::-1], glow, closed=False, kind=GLOW, par=1., **kw)
        return s
    def gear(s, c, R, th, col, teeth=9, M=None, hub=None, kind=METAL, **kw):
        n = teeth * 4; a = np.arange(n) / n * TAU; r = np.array([R if i % 4 in (0, 1) else R * .80 for i in range(n)]); ri = R * .42
        ring = lambda q, z: np.stack([np.cos(a) * q, np.full(n, z), np.sin(a) * q], 1)
        with s.push(c, R=np.eye(3) if M is None else M):
            s.surf([ring(ri, -th), ring(r, -th), ring(r, th), ring(ri, th), ring(ri, -th)], col, caps=(0, 0), flat=True, kind=kind, **kw)
            s.lathe([(R * .16, -th * 1.5), (R * .16, th * 1.5)], hub if hub is not None else dark(col), sides=8, kind=kind, **kw)
            for k in range(3): s.tube([(0, 0, 0), (math.cos(k * TAU / 3) * ri * 1.05, 0, math.sin(k * TAU / 3) * ri * 1.05)], R * .08, dark(col, .85), sides=4, kind=kind, **kw)
        return s
    def foliage(s, blobs, n, size, cd, cl, wind=1., core=True, tip=None, shape='leaf', **kw):
        """fluffy leaf-card crown with spherical normals. blobs: [(centre, radius)]"""
        rnd = np.random.default_rng(s.rnd.randrange(1 << 30)); B = [(np.asarray(c, float), np.broadcast_to(np.asarray(r, float), (3,))) for c, r in blobs]; vol = np.array([r.prod() ** (2 / 3) for _, r in B]); cen = sum(c * v for (c, _), v in zip(B, vol)) / vol.sum()
        ylo, yhi = min(c[1] - r[1] for c, r in B), max(c[1] + r[1] for c, r in B); V, N, C, F, P = [], [], [], [], []; cd, cl = rgb(cd), rgb(cl)
        for (c, r), v in zip(B, vol):
            k = max(6, int(n * v / vol.sum())); d = norm(rnd.normal(size=(k, 3))); p = c + d * r * rnd.uniform(.88, 1.06, (k, 1)) * (1 + .12 * vnoise(d * 2.5 + c))[:, None]
            for i in range(k):
                if any((((p[i] - c2) / r2) ** 2).sum() < .62 for c2, r2 in B if c2 is not c): continue
                nn = norm(d[i] + rnd.normal(size=3) * .45); t1 = norm(np.cross(nn, rnd.normal(size=3))); t2 = np.cross(nn, t1); l = size * rnd.uniform(.7, 1.35); i0 = len(V)
                sh = [(-1, 0, 0), (-.1, .55, .1), (1, 0, 0), (-.1, -.55, .1)] if shape == 'leaf' else [(-.7, -.5, 0), (-.5, .6, .1), (.7, .5, 0), (.5, -.6, .1)] if shape == 'round' else [(-1, 0, 0), (0, .16, .05), (1.2, 0, 0), (0, -.16, .05)]
                V += [p[i] + (t1 * a + t2 * b + nn * q) * l for a, b, q in sh]; sn = norm(d[i] * .75 + norm(p[i] - cen) * .45); N += [sn] * 4; j = rnd.random()
                h = np.clip((p[i][1] - ylo) / (yhi - ylo) * .65 + .35 * (d[i][1] * .5 + .5) + (j - .5) * .35, 0, 1); q = cd * (1 - h) + cl * h
                if tip is not None and j > .86: q = rgb(tip)
                C += [q] * 4; P += [wind * (p[i][1] - ylo + .3) / (yhi - ylo + .3)] * 4; F.append((i0, i0 + 1, i0 + 2, i0 + 3))
        if core:
            for c, r in B: s.ball(c, r * .84, dark(cd, .78), seg=9, rows=6, kind=LEAF, par=.3 * wind, **kw)
        return s.add(V, F, np.array(C), N=np.array(N), kind=LEAF, par=P, **kw)
    # -- finish
    def bake(s, ao=.55, dist=None, rays=14, bones=None, occ_=None, noao=()):
        V = np.concatenate([p['V'] for p in s.parts]); o = 0; T = []
        for p in s.parts: T.append(p['T'] + o); o += len(p['V'])
        T = np.concatenate(T); N = np.concatenate([p['N'] for p in s.parts]); C = np.concatenate([p['C'] for p in s.parts]); K = np.concatenate([p['K'] for p in s.parts]); P = np.concatenate([p['P'] for p in s.parts])
        if ao:
            import bpy  # Blender's python module provides mathutils
            from mathutils.bvhtree import BVHTree
            from mathutils import Vector
            size = np.ptp(V, axis=0).max(); dist = dist or size * .16; bv = BVHTree.FromPolygons(V.tolist() + (occ_[0].tolist() if occ_ else []), T.tolist() + ((occ_[1] + len(V)).tolist() if occ_ else [])); g = np.random.default_rng(1); D = norm(g.normal(size=(rays, 3))); occ = np.zeros(len(V)); cache = {}
            for i in range(len(V)):
                if K[i] in (GLOW / 8., LEAF / 8., *noao): continue
                key = (round(V[i][0], 3), round(V[i][1], 3), round(V[i][2], 3), round(N[i][0], 1), round(N[i][1], 1), round(N[i][2], 1))
                if key not in cache:
                    d = D * np.sign(D @ N[i])[:, None]; d = norm(d + N[i] * .5); o_ = Vector(V[i] + N[i] * size * .004); h = 0.
                    for q in d:
                        hit = bv.ray_cast(o_, Vector(q), dist)[3]
                        if hit is not None: h += 1 - hit / dist * .6
                    cache[key] = h / rays
                occ[i] = cache[key]
            m = 1 - ao * np.where((K == SKIN / 8.) | (K == 1.), .45, 1.) * np.clip(occ * 1.25, 0, 1); C = C * np.stack([m, m ** 1.12, m ** .92], 1)
        out = dict(U2=np.concatenate([p['U2'] for p in s.parts]), TL=np.concatenate([p['TL'] for p in s.parts]), name=s.name, H=np.concatenate([p['H'] for p in s.parts]), V=V, N=N, T=T, C=np.clip(C, 0, 1), UV=np.stack([K, P], 1))
        if bones is not None:
            idx = {b[0]: i for i, b in enumerate(bones)}; heads = {b[0]: np.asarray(b[2], float) for b in bones}; kids = {}
            for b in bones: kids.setdefault(b[1], []).append(b[0])
            J, W = [], []
            for p in s.parts:
                sk = p['S'] or bones[0][0]
                if isinstance(sk, str): J.append(np.tile([idx[sk], 0, 0, 0], (len(p['V']), 1))); W.append(np.tile([1., 0, 0, 0], (len(p['V']), 1))); continue
                if callable(sk):
                    j, w = np.zeros((len(p['V']), 4), int), np.zeros((len(p['V']), 4))
                    for i, v in enumerate(p['V']):
                        for k, (b, x) in enumerate(sk(v)[:4]): j[i, k], w[i, k] = idx[b], x
                    J.append(j); W.append(w / w.sum(1, keepdims=True)); continue
                names = list(sk); d = []                         # auto weights: distance to bone segments
                for b in names:
                    a = heads[b]; ch = [heads[c] for c in kids.get(b, []) if c in names] or [a + (a - heads[[x for x in bones if x[0] == b][0][1]] if [x for x in bones if x[0] == b][0][1] else V3(0, .1, 0)) * .8]
                    best = None
                    for e in ch: ab = e - a; t = np.clip(((p['V'] - a) @ ab) / (ab @ ab + 1e-9), 0, 1); q = np.linalg.norm(p['V'] - a - t[:, None] * ab, axis=1); best = q if best is None else np.minimum(best, q)
                    d.append(best)
                d = np.stack(d, 1); w = 1 / (d + .012) ** 4; o4 = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, o4, 1)
                if ww.shape[1] < 4: pad = 4 - ww.shape[1]; ww = np.pad(ww, ((0, 0), (0, pad))); o4 = np.pad(o4, ((0, 0), (0, pad)))
                ww /= ww.sum(1, keepdims=True); ww[ww < .04] = 0; ww /= ww.sum(1, keepdims=True); J.append(np.array([idx[b] for b in names])[o4] * (ww > 0)); W.append(ww)
            out['J'], out['W'] = np.concatenate(J), np.concatenate(W)
        return out


# ---------------------------------------------------------------- quaternions + animation
def quat(rx, ry, rz):
    """euler (radians) in the same order as rot()"""
    cx, sx, cy, sy, cz, sz = math.cos(rx / 2), math.sin(rx / 2), math.cos(ry / 2), math.sin(ry / 2), math.cos(rz / 2), math.sin(rz / 2)
    def mul(a, b): return (a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1], a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0], a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3], a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2])
    return mul(mul((0, sy, 0, cy), (sx, 0, 0, cx)), (0, 0, sz, cz))


EASE = {'l': lambda t: t, 's': lambda t: t * t * (3 - 2 * t), 'i': lambda t: t ** 2.4, 'o': lambda t: 1 - (1 - t) ** 2.6, 'b': lambda t: 1 + 2.2 * (t - 1) ** 3 + 1.2 * (t - 1) ** 2, 'x': lambda t: t ** 3.5}
class Clip:
    """keys: [(time, {bone: (rx,ry,rz) deg | (rx,ry,rz,tx,ty,tz)}, ease)]; missing bones hold the previous key. fn(t01)->pose adds procedural motion"""
    def __init__(s, name, keys=None, length=None, fn=None, loop=False, fps=24):
        s.name, s.loop = name, loop; keys = keys or [(0, {}, 's')]; s.length = length or keys[-1][0]; n = max(2, int(round(s.length * fps)) + 1); s.times = np.linspace(0, s.length, n)
        full, cur = [], {}
        names = {b for k in keys for b in k[1]}
        for k in keys: cur = {**{b: (0,) * 6 for b in names}, **cur, **{b: tuple(v) + (0,) * (6 - len(v)) for b, v in k[1].items()}}; full.append((k[0], cur, k[2] if len(k) > 2 else 's'))
        s.tracks = {}
        for i, t in enumerate(s.times):
            j = max([q for q, k in enumerate(full) if k[0] <= t + 1e-6] or [0]); a = full[j]; b = full[min(j + 1, len(full) - 1)]; f = 0 if b[0] <= a[0] else EASE[b[2]](min(1, max(0, (t - a[0]) / (b[0] - a[0]))))
            pose = {n_: np.array(a[1][n_]) * (1 - f) + np.array(b[1][n_]) * f for n_ in names}
            if fn:
                for n_, v in fn(t / s.length).items(): v = np.array(tuple(v) + (0,) * (6 - len(v)), float); pose[n_] = pose.get(n_, 0) + v
            for n_, v in pose.items(): s.tracks.setdefault(n_, np.zeros((n, 6)))[i] = v


# ---------------------------------------------------------------- GLB writer
def write_glb(path, meshes, bones=None, clips=()):
    """bones: [(name, parent|None, head xyz)] with identity rest rotation"""
    buf, views, accs, nodes, gm = bytearray(), [], [], [], []
    def acc(a, ct, ty, target=None, norm_=False, mm=False):
        while len(buf) % 4: buf.append(0)
        b = a.tobytes(); v = dict(buffer=0, byteOffset=len(buf), byteLength=len(b))
        if target: v['target'] = target
        views.append(v); buf.extend(b); d = dict(bufferView=len(views) - 1, componentType=ct, count=len(a), type=ty)
        if norm_: d['normalized'] = True
        if mm: d['min'], d['max'] = np.atleast_1d(a.min(0)).tolist(), np.atleast_1d(a.max(0)).tolist()
        accs.append(d); return len(accs) - 1
    g = dict(asset=dict(version='2.0', generator='zwei-lichter kit'), scene=0, materials=[dict(name='toon', pbrMetallicRoughness=dict(metallicFactor=0., roughnessFactor=1.))])
    bi = {}
    if bones:
        for b in bones: bi[b[0]] = len(nodes); nodes.append(dict(name=b[0]))
        H = {b[0]: np.asarray(b[2], float) for b in bones}
        for b in bones: nodes[bi[b[0]]]['translation'] = (H[b[0]] - (H[b[1]] if b[1] else 0)).tolist()
        for b in bones:
            if b[1]: nodes[bi[b[1]]].setdefault('children', []).append(bi[b[0]])
        ibm = np.tile(np.eye(4, dtype=np.float32), (len(bones), 1, 1))
        for i, b in enumerate(bones): ibm[i, 3, :3] = -H[b[0]]
        g['skins'] = [dict(name='skin', joints=[bi[b[0]] for b in bones], inverseBindMatrices=acc(ibm.reshape(len(bones), 16).astype(np.float32), 5126, 'MAT4'), skeleton=bi[bones[0][0]])]
    roots = [bi[b[0]] for b in bones if not b[1]] if bones else []; tris = 0
    for m in meshes:
        at = dict(POSITION=acc(m['V'].astype(np.float32), 5126, 'VEC3', 34962, mm=True), NORMAL=acc(m['N'].astype(np.float32), 5126, 'VEC3', 34962), TEXCOORD_0=acc(np.round(np.clip(m['UV'], 0, 1) * 65535).astype(np.uint16), 5123, 'VEC2', 34962, norm_=True))
        at['TANGENT'] = acc(np.concatenate([m['H'], np.ones((len(m['V']), 1))], 1).astype(np.float32), 5126, 'VEC4', 34962)
        uv2 = 'TL' in m and (m['TL'].any() or np.abs(m['U2']).max() > 0)
        if uv2: at['TEXCOORD_1'] = acc(m['U2'].astype(np.float32), 5126, 'VEC2', 34962)
        at['COLOR_0'] = acc(np.concatenate([np.round(m['C'] * 255), m['TL'][:, None] if uv2 else np.full((len(m['V']), 1), 255)], 1).astype(np.uint8), 5121, 'VEC4', 34962, norm_=True)
        if bones and 'J' in m: at['JOINTS_0'] = acc(m['J'].astype(np.uint8), 5121, 'VEC4', 34962); w8 = np.round(m['W'] * 255).astype(int); w8[np.arange(len(w8)), w8.argmax(1)] += 255 - w8.sum(1); at['WEIGHTS_0'] = acc(w8.astype(np.uint8), 5121, 'VEC4', 34962, norm_=True)
        big = len(m['V']) > 65000; gm.append(dict(name=m['name'], primitives=[dict(attributes=at, indices=acc(m['T'].reshape(-1).astype(np.uint32 if big else np.uint16), 5125 if big else 5123, 'SCALAR', 34963), material=0)]))
        nd = dict(name=m['name'], mesh=len(gm) - 1); tris += len(m['T'])
        if bones and 'J' in m: nd['skin'] = 0
        roots.append(len(nodes)); nodes.append(nd)
    an = []
    for c in clips:
        t = acc(c.times.astype(np.float32), 5126, 'SCALAR', mm=True); ch, sm = [], []
        for b, v in c.tracks.items():
            if b not in bi: continue
            q = np.array([quat(*np.radians(x[:3])) for x in v], np.float32)
            for i in range(1, len(q)):
                if q[i] @ q[i - 1] < 0: q[i] = -q[i]
            sm.append(dict(input=t, output=acc(q, 5126, 'VEC4'))); ch.append(dict(sampler=len(sm) - 1, target=dict(node=bi[b], path='rotation')))
            if np.abs(v[:, 3:]).max() > 1e-6: sm.append(dict(input=t, output=acc((v[:, 3:] + np.array(nodes[bi[b]]['translation'])).astype(np.float32), 5126, 'VEC3'))); ch.append(dict(sampler=len(sm) - 1, target=dict(node=bi[b], path='translation')))
        if ch: an.append(dict(name=c.name, channels=ch, samplers=sm))
    g.update(nodes=nodes, meshes=gm, accessors=accs, bufferViews=views, scenes=[dict(nodes=roots)], buffers=[dict(byteLength=len(buf))])
    if an: g['animations'] = an
    js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); bb = bytes(buf) + b'\0' * (-len(buf) % 4)
    open(path, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(bb)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(bb), 0x004E4942) + bb)
    print(f"{path.split('/')[-1]:26s} {len(meshes):3d} meshes {tris:7d} tris {len(an):3d} clips {(28 + len(js) + len(bb)) / 1024:8.0f} KB", flush=True)
