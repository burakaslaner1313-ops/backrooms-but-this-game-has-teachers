"""canavar.glb: çenesi yerinden çıkmış, bir deri bir kemik yaratık.
Gövde, kafa ve eller SDF (mesafe alanı) ile "yontulur": yumuşak birleşim, göz
çukuru / ağız oyma, kaburgalar. Kirlenme ve gölge köşe rengine boyanır.
Animasyonlar: walk, idle (çene titremesi dahil).
Gerekenler: pip install bpy scikit-image scipy
Çalıştır:   python3 blender/canavar.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402
from scipy.ndimage import map_coordinates, zoom  # noqa: E402
from skimage.measure import marching_cubes  # noqa: E402
from ortak import *  # noqa: E402,F403
from ortak import _bitir, PARCALAR  # noqa: E402

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
random.seed(13)
RNG = np.random.default_rng(13)
yeni_sahne()


# ================================================================ SDF yontma
class Alan:
    def __init__(self, lo, hi, h):
        self.lo, self.h = np.array(lo, float), h
        self.n = np.ceil((np.array(hi) - self.lo) / h).astype(int) + 1
        self.d = np.full(self.n, 1.0, np.float32)

    def _dilim(self, lo, hi):
        a = np.clip(np.floor((np.array(lo) - self.lo) / self.h).astype(int), 0, self.n)
        b = np.clip(np.ceil((np.array(hi) - self.lo) / self.h).astype(int) + 1, 0, self.n)
        if np.any(b <= a):
            return None, None
        sl = tuple(slice(i, j) for i, j in zip(a, b))
        eks = [(self.lo[k] + np.arange(a[k], b[k]) * self.h).astype(np.float32) for k in range(3)]
        return sl, np.meshgrid(*eks, indexing="ij", sparse=True)

    def _uygula(self, sl, e, k, oy):
        d = self.d[sl]
        if oy:                                  # yumuşak çıkarma
            e = -e
            t = np.clip(0.5 + 0.5 * (e - d) / k, 0, 1)
            self.d[sl] = d + (e - d) * t + k * t * (1 - t)
        else:                                   # yumuşak birleşim
            t = np.clip(0.5 + 0.5 * (d - e) / k, 0, 1)
            self.d[sl] = d + (e - d) * t - k * t * (1 - t)

    def kapsul(self, a, b, r1, r2=None, k=0.02, oy=False):
        a, b = np.array(a, float), np.array(b, float)
        r2 = r1 if r2 is None else r2
        m = max(r1, r2) + 0.09
        sl, g = self._dilim(np.minimum(a, b) - m, np.maximum(a, b) + m)
        if sl is None:
            return
        ab = b - a
        t = sum((g[i] - a[i]) * ab[i] for i in range(3)) / max(ab @ ab, 1e-9)
        t = np.clip(t, 0, 1)
        q = sum((g[i] - a[i] - ab[i] * t) ** 2 for i in range(3))
        self._uygula(sl, np.sqrt(q) - (r1 + (r2 - r1) * t), k, oy)

    def zincir(self, pts, r1, r2=None, k=0.012):
        r2 = r1 if r2 is None else r2
        n = len(pts) - 1
        for i in range(n):
            self.kapsul(pts[i], pts[i + 1], r1 + (r2 - r1) * i / n, r1 + (r2 - r1) * (i + 1) / n, k)

    def elips(self, c, r, k=0.03, oy=False, don=0.0, yat=0.0):
        """don: X ekseni etrafında, yat: Y ekseni etrafında dönüş (radyan)."""
        c, r = np.array(c, float), np.array(r, float)
        m = r.max() + 0.09
        sl, g = self._dilim(c - m, c + m)
        if sl is None:
            return
        x, y, z = (g[i] - c[i] for i in range(3))
        cs, sn = math.cos(don), math.sin(don)
        y, z = y * cs + z * sn, -y * sn + z * cs
        cs, sn = math.cos(yat), math.sin(yat)
        x, z = x * cs + z * sn, -x * sn + z * cs
        q0 = np.sqrt((x / r[0]) ** 2 + (y / r[1]) ** 2 + (z / r[2]) ** 2)
        q1 = np.sqrt((x / r[0] ** 2) ** 2 + (y / r[1] ** 2) ** 2 + (z / r[2] ** 2) ** 2)
        self._uygula(sl, (q0 * (q0 - 1) / np.maximum(q1, 1e-6)).astype(np.float32), k, oy)

    def puruz(self, guc, boyut):
        """Yüzeye buruşukluk: rastgele ızgarayı yumuşatıp ekler."""
        kn = np.maximum((self.n * self.h / boyut).astype(int) + 3, 4)
        g = RNG.standard_normal(kn).astype(np.float32)
        z = zoom(g, self.n / kn, order=2)[:self.n[0], :self.n[1], :self.n[2]]
        self.d += guc * z

    def oku(self, p):
        return map_coordinates(self.d, ((p - self.lo) / self.h).T, order=1, mode="nearest")

    def mesh(self, ad, hedef, renk_fn, malzeme, kemik, donusum=None):
        v, f, _n, _ = marching_cubes(self.d, 0.0)
        v = v * self.h + self.lo
        me = bpy.data.meshes.new(ad)
        me.from_pydata(v.tolist(), [], f[:, ::-1].tolist())
        ob = bpy.data.objects.new(ad, me)
        bpy.context.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        if len(f) > hedef:
            md = ob.modifiers.new("dec", "DECIMATE")
            md.ratio = hedef / len(f)
            bpy.ops.object.modifier_apply(modifier="dec")
        me = ob.data
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        nv = len(me.vertices)
        co = np.empty(nv * 3)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        no = np.empty(nv * 3)
        me.vertices.foreach_get("normal", no)
        no = no.reshape(-1, 3)
        # oyuklarda koyulaşan gölge (AO) doğrudan mesafe alanından
        ao = np.zeros(nv)
        for i, s_ in enumerate((0.01, 0.02, 0.04, 0.07)):
            ao += np.clip(s_ - self.oku(co + no * s_), 0, None) / s_ * (0.38, 0.3, 0.22, 0.16)[i]
        ao = np.clip(1 - ao, 0.04, 1) ** 1.3
        c = np.ones((nv, 4), np.float32)
        c[:, :3] = np.clip(renk_fn(co, no, ao), 0.002, 1)
        me.color_attributes.new("Renk", "FLOAT_COLOR", "POINT").data.foreach_set("color", c.ravel())
        if donusum is not None:
            me.transform(donusum)
        _bitir(ob, malzeme, kemik)
        print(ad, "üçgen", len(f), "->", len(me.polygons))
        return ob


def gurultu(p, boyut, tohum=0):
    r = np.random.default_rng(tohum).random((32, 32, 32)).astype(np.float32)
    return map_coordinates(r, (p / boyut).T, order=1, mode="wrap")


def karis(a, b, t):
    t = np.clip(t, 0, 1)[:, None]
    return np.asarray(a) * (1 - t) + np.asarray(b) * t


def yumusak(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ================================================================ malzemeler
def kose_malzeme(ad, puruz):
    m = bpy.data.materials.new(ad)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = puruz
    ca = m.node_tree.nodes.new("ShaderNodeVertexColor")
    ca.layer_name = "Renk"
    m.node_tree.links.new(ca.outputs["Color"], b.inputs["Base Color"])
    return m


DERI = kose_malzeme("deri", 0.58)
DIS = mat("dis", srgb("#9c8a5e"), 0.3)
PENCE = mat("pence", srgb("#0b0908"), 0.25)
SAC = mat("sac", srgb("#050404"), 0.35)
GOZ = mat("goz", (1, 1, 1), 0.2, isik=(1.0, 0.93, 0.8), isik_guc=6.0)

SOLUK, KOMUR = np.array(srgb("#a89c8e")), np.array(srgb("#3a3330"))
KAN, SIYAH = np.array(srgb("#3d0a08")), np.array((0.004, 0.003, 0.003))


def X(p, x):
    return (p[0] * x, p[1], p[2])


def ara(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


OMUZ, DIRSEK, BILEK = (0.27, -0.36, 2.06), (0.4, -0.27, 1.46), (0.42, -0.47, 0.92)
KALCA, DIZ, AYAK_B = (0.12, 0.0, 1.28), (0.17, -0.15, 0.72), (0.17, 0.08, 0.13)

# ================================================================ gövde
G = Alan((-0.62, -0.72, -0.02), (0.62, 0.32, 2.36), 0.007)
bel, gog = np.array((0, -0.08, 1.52)), np.array((0, -0.33, 2.02))
eks = (gog - bel) / np.linalg.norm(gog - bel)
on = np.array((0, -eks[2], eks[1]))             # göğsün baktığı yön
yan = np.array((1.0, 0, 0))
G.elips((0, 0.0, 1.31), (0.115, 0.085, 0.085), 0.04)
G.kapsul((0, 0.03, 1.33), (0, -0.04, 1.6), 0.055, 0.05, 0.05)          # içe çökmüş karın
G.elips((0, -0.225, 1.84), (0.15, 0.108, 0.22), 0.05, don=0.48)
G.elips((0, -0.13, 1.68), (0.105, 0.08, 0.12), 0.05, don=0.4)
G.elips((0, -0.25, 2.06), (0.17, 0.1, 0.09), 0.05, don=0.5)
for x in (1, -1):
    G.kapsul((0.07 * x, -0.06, 1.36), (0.15 * x, -0.03, 1.4), 0.022, 0.018, 0.025)   # leğen kemiği
    for i in range(8):                                                             # kaburgalar
        t = 0.12 + 0.8 * i / 7
        c0 = bel + (gog - bel) * t
        rx = 0.088 + 0.08 * math.sin(math.pi * min(t * 0.72 + 0.12, 1))
        ry = 0.066 + 0.055 * math.sin(math.pi * min(t * 0.75 + 0.1, 1))
        pts = []
        for a in np.linspace(math.radians(166), math.radians(22 + 22 * (1 - t)), 9):
            pts.append(c0 + yan * x * rx * math.sin(a) + on * ry * math.cos(a) - eks * 0.055 * (math.cos(a) + 1) / 2)
        G.zincir(pts, 0.0105, 0.008, 0.009)
    G.kapsul((0.02 * x, -0.43, 2.05), X(OMUZ, x), 0.013, 0.017, 0.015)              # köprücük
    G.kapsul((0.07 * x, -0.12, 2.08), (0.15 * x, -0.09, 1.86), 0.02, 0.012, 0.02)    # kürek kemiği
    G.kapsul((0.07 * x, -0.12, 2.1), X(OMUZ, x), 0.024, 0.022, 0.03)
    G.elips(X(OMUZ, x), (0.052, 0.052, 0.055), 0.03)
    G.kapsul(X(OMUZ, x), X(DIRSEK, x), 0.031, 0.021, 0.02)
    G.elips(X(ara(OMUZ, DIRSEK, 0.35), x), (0.034, 0.036, 0.11), 0.03)
    G.elips(X(DIRSEK, x), (0.032, 0.036, 0.036), 0.012)
    G.kapsul(X(DIRSEK, x), X(BILEK, x), 0.024, 0.016, 0.015)
    G.kapsul(X((DIRSEK[0] + 0.018, DIRSEK[1] + 0.01, DIRSEK[2] - 0.03), x), X(BILEK, x), 0.014, 0.011, 0.01)
    G.elips(X(KALCA, x), (0.062, 0.065, 0.07), 0.03)
    G.kapsul(X(KALCA, x), X(DIZ, x), 0.046, 0.028, 0.025)
    G.elips(X(ara(KALCA, DIZ, 0.35), x), (0.048, 0.052, 0.14), 0.03)
    G.elips(X(DIZ, x), (0.042, 0.046, 0.046), 0.014)
    G.kapsul(X(DIZ, x), X(AYAK_B, x), 0.027, 0.018, 0.015)
    G.elips(X(ara((DIZ[0], DIZ[1] + 0.03, DIZ[2]), AYAK_B, 0.3), x), (0.03, 0.033, 0.1), 0.025)
    G.elips(X((0.17, 0.09, 0.07), x), (0.03, 0.045, 0.05), 0.02)
    for j, dx in enumerate((-0.045, -0.015, 0.015, 0.042)):
        G.zincir([X((0.17, 0.05, 0.09), x), X((0.17 + dx * 0.8, -0.08, 0.055), x),
                  X((0.17 + dx * 1.3, -0.17, 0.045), x), X((0.17 + dx * 1.6, -0.23, 0.02), x)], 0.02, 0.01, 0.012)
for i in range(15):                                                                # omurga
    t = i / 14
    p = (1 - t) ** 2 * np.array((0, 0.085, 1.34)) + 2 * t * (1 - t) * np.array((0, 0.1, 1.86)) + t * t * np.array((0, -0.3, 2.2))
    G.elips(p, (0.014, 0.022, 0.014), 0.014)
G.zincir([(0, -0.24, 2.1), (0, -0.4, 2.19), (0, -0.56, 2.2), (0, -0.66, 2.16)], 0.05, 0.042, 0.03)
for x in (1, -1):
    G.kapsul((0.03 * x, -0.42, 2.07), (0.045 * x, -0.62, 2.14), 0.011, 0.01, 0.012)  # boyun kirişi
G.puruz(0.0022, 0.022)
G.puruz(0.003, 0.07)


def govde_renk(p, n, ao):
    a, b, c = gurultu(p, 0.09, 1), gurultu(p, 0.022, 2), gurultu(p, 0.24, 3)
    col = karis(KOMUR, SOLUK, 0.12 + 0.55 * (a - 0.35))
    col = karis(col, KAN, 1.5 * (c - 0.58) + 0.3 * (b - 0.5))
    col = karis(col, SOLUK * 0.8, yumusak(-0.5, -0.64, p[:, 1]) * yumusak(1.9, 2.05, p[:, 2]))
    uc = np.maximum(yumusak(0.5, 0.05, p[:, 2]), yumusak(1.35, 0.95, p[:, 2]) * (np.abs(p[:, 0]) > 0.33))
    col = karis(col, SIYAH * 3, uc * 0.75)
    damar = np.abs(gurultu(p, 0.05, 5) - 0.5) < 0.02
    col[damar] *= 0.45
    return col * (0.75 + 0.5 * b)[:, None] * ao[:, None]


G.mesh("govde", 17000, govde_renk, DERI, None)

# ================================================================ kafa (yerel: x sağ, y öne, z yukarı)
from mathutils import Matrix  # noqa: E402

KAFA_M = (Matrix.Translation((0, -0.735, 2.1)) @ Euler((0.2, 0.13, 0.06)).to_matrix().to_4x4()
          @ Matrix.Rotation(math.pi, 4, "Z"))
K = Alan((-0.17, -0.19, -0.36), (0.17, 0.2, 0.27), 0.0032)
K.elips((0, -0.02, 0.1), (0.098, 0.125, 0.12), 0.03)
K.elips((0, 0.035, 0.0), (0.077, 0.085, 0.11), 0.035)
K.kapsul((0, -0.03, 0.03), (0, -0.09, -0.06), 0.055, 0.045, 0.04)
for x in (1, -1):
    K.kapsul((0.012 * x, 0.112, 0.078), (0.07 * x, 0.078, 0.092), 0.014, 0.013, 0.014)   # kaş kemeri
    K.kapsul((0.05 * x, 0.098, 0.0), (0.085 * x, 0.03, 0.016), 0.013, 0.012, 0.012)      # elmacık
    K.kapsul((0.076 * x, 0.0, 0.0), (0.07 * x, 0.0, -0.13), 0.013, 0.012, 0.014)         # çene kolu
    K.zincir([(0.07 * x, 0.0, -0.13), (0.056 * x, 0.05, -0.215), (0.024 * x, 0.1, -0.262)], 0.014, 0.015, 0.014)
    K.elips((0.082 * x, -0.09, 0.07), (0.02, 0.05, 0.05), 0.02, oy=True)                 # şakak çökük
K.kapsul((-0.024, 0.1, -0.262), (0.024, 0.1, -0.262), 0.017, k=0.015)
K.kapsul((0, 0.115, 0.075), (0, 0.128, 0.03), 0.009, 0.006, 0.012)                       # burun kemiği
K.elips((0, 0.075, -0.142), (0.05, 0.115, 0.1), 0.014, oy=True)                          # ağız oyuğu
for x in (1, -1):
    K.elips((0.041 * x, 0.108, 0.04), (0.031, 0.06, 0.034), 0.012, oy=True, yat=0.35 * x)
    K.elips((0.011 * x, 0.13, -0.006), (0.0075, 0.04, 0.019), 0.005, oy=True, yat=-0.25 * x)
    for (x1, y1, z1), (x2, y2, z2), r in [                                               # yanakta gerilmiş deri lifleri
        ((0.052, 0.09, -0.02), (0.05, 0.07, -0.225), 0.0038), ((0.062, 0.068, -0.02), (0.058, 0.045, -0.2), 0.0055),
        ((0.07, 0.04, -0.01), (0.065, 0.02, -0.165), 0.0075)]:
        orta = ((x1 + x2) / 2 - 0.007, (y1 + y2) / 2 - 0.012, (z1 + z2) / 2)
        K.zincir([(x1 * x, y1, z1), (orta[0] * x, orta[1], orta[2]), (x2 * x, y2, z2)], r, r, 0.009)
for i in range(5):                                                                       # alın kırışıkları
    z = 0.108 + 0.014 * i
    K.zincir([(-0.055, 0.075 - 0.004 * i, z + 0.004), (0, 0.108 - 0.006 * i, z - 0.004), (0.055, 0.075 - 0.004 * i, z + 0.004)],
             0.0035, 0.0035, 0.006)
K.puruz(0.0011, 0.009)
K.puruz(0.002, 0.03)


def kafa_renk(p, n, ao):
    a, b = gurultu(p, 0.035, 7), gurultu(p, 0.009, 8)
    col = karis(SOLUK, SOLUK * np.array((0.55, 0.45, 0.42)), 1.4 * (a - 0.4))
    for x in (1, -1):                                   # göz çevresi morarmış ve siyah
        r = np.sqrt(((p[:, 0] - 0.041 * x) / 1.0) ** 2 + (p[:, 2] - 0.036) ** 2)
        on_ = p[:, 1] > 0.02
        col = karis(col, KAN * 0.6, yumusak(0.062, 0.03, r) * on_)
        col = karis(col, SIYAH, yumusak(0.036, 0.022, r) * on_)
        akinti = (np.abs(p[:, 0] - 0.043 * x + 0.004 * np.sin(p[:, 2] * 90)) < 0.0075) & (p[:, 2] < 0.03) & (p[:, 2] > -0.05) & (p[:, 1] > 0.05)
        col[akinti] *= 0.18
    ag = np.sqrt((p[:, 0] / 0.05) ** 2 + ((p[:, 2] + 0.142) / 0.1) ** 2)
    ic = (p[:, 1] < 0.09) & (p[:, 1] > -0.07)
    col = karis(col, KAN, yumusak(1.45, 1.0, ag) * (p[:, 1] > 0.0) * 0.85)
    col = karis(col, SIYAH, yumusak(1.03, 0.9, ag) * ic * yumusak(0.085, 0.03, p[:, 1]))
    burun = (np.abs(p[:, 0]) < 0.018) & (np.abs(p[:, 2] + 0.006) < 0.02) & (n[:, 1] < 0.6) & (p[:, 1] > 0.05)
    col[burun] *= 0.08
    damar = np.abs(gurultu(p, 0.024, 9) - 0.5) < 0.022
    col[damar] = col[damar] * np.array((0.5, 0.42, 0.45))
    return col * (0.75 + 0.45 * b)[:, None] * ao[:, None]


KAFA_TERS = KAFA_M.inverted()


def kafa_agirlik(ob, _arm):
    h, j = ob.vertex_groups.new(name="head"), ob.vertex_groups.new(name="jaw")
    for v in ob.data.vertices:
        z = (KAFA_TERS @ v.co).z
        w = float(yumusak(-0.03, -0.2, np.array(z)))
        h.add([v.index], 1 - w, "REPLACE")
        j.add([v.index], w, "REPLACE")


K.mesh("kafa", 13000, kafa_renk, DERI, kafa_agirlik, KAFA_M)


def kf(x, y, z):
    return tuple(KAFA_M @ Vector((x, y, z)))


for x in (1, -1):                                       # çukurun dibinde iğne ucu gözler
    kure(f"goz{x}", kf(0.039 * x, 0.076, 0.038), (0.0125, 0.0125, 0.0125), GOZ, "head", seg=8, hal=6)
for sira, (kayma, boy0) in enumerate(((0.0, 0.036), (0.018, 0.026))):   # iki sıra iğne diş
    n = 15 - 2 * sira
    for i in range(n):
        u = (i - (n - 1) / 2) / ((n - 1) / 2) + random.uniform(-0.03, 0.03)
        a = u * 1.25
        dx, dy = 0.05 * math.sin(a), 0.088 * math.cos(a) - kayma + 0.012
        boy = boy0 * random.uniform(0.55, 1.35) * (1.25 if abs(abs(u) - 0.45) < 0.1 else 1)
        silindir(f"du{sira}{i}", kf(dx, dy, -0.036 - 0.02 * abs(u)),
                 kf(dx * 0.93 + random.uniform(-0.004, 0.004), dy + 0.004, -0.045 - 0.02 * abs(u) - boy),
                 0.0052, 0.0003, DIS, "head", seg=6)
        boy = boy0 * random.uniform(0.5, 1.3)
        silindir(f"da{sira}{i}", kf(dx * 0.72, dy * 0.95 + 0.005, -0.252 + 0.05 * abs(u)),
                 kf(dx * 0.72 + random.uniform(-0.004, 0.004), dy * 0.95 + 0.01, -0.238 + 0.05 * abs(u) + boy),
                 0.0048, 0.0003, DIS, "jaw", seg=6)

# seyrek, ıslak saç telleri
for i in range(70):
    a = random.uniform(-2.5, 2.5) + math.pi
    e = random.uniform(0.35, 1.0)
    p = [0.1 * math.sin(a) * math.sin(e), -0.02 - 0.128 * math.cos(a + math.pi) * -1 * math.sin(e) * 1.0, 0.1 + 0.122 * math.cos(e)]
    if p[1] > 0.075:
        continue
    d = Vector((p[0], p[1] + 0.02, 0)).normalized()
    uz, onceki = random.uniform(0.16, 0.42), Vector(kf(*p))
    disa = Vector(kf(*(Vector(p) + d))) - onceki
    for j in range(5):
        t = (j + 1) / 5
        yeni = onceki + disa * (0.03 * (1 - t)) + Vector((random.uniform(-0.007, 0.007), random.uniform(-0.007, 0.007), -uz / 5 * (0.5 + 0.6 * t)))
        silindir(f"sac{i}_{j}", onceki, yeni, 0.0032 * (1.1 - t * 0.8) + 0.0005, 0.0032 * (1.1 - (t + 0.2) * 0.8) + 0.0005, SAC, "head", seg=4)
        onceki = yeni

# ================================================================ eller: uzun boğumlu parmaklar
H = Alan((0.28, -0.66, 0.2), (0.58, -0.34, 1.0), 0.0045)
H.kapsul(BILEK, (0.43, -0.49, 0.83), 0.017, 0.022, 0.015)
H.elips((0.43, -0.495, 0.8), (0.035, 0.02, 0.05), 0.02)
UCLAR = []
for j, (dx, uz) in enumerate(((-0.034, 0.9), (-0.011, 1.05), (0.013, 1.0), (0.035, 0.82))):
    p0, p1 = (0.43 + dx, -0.5, 0.765), (0.43 + dx * 1.7, -0.535, 0.765 - 0.15 * uz)
    p2, p3 = (0.43 + dx * 2.0, -0.53, 0.765 - 0.28 * uz), (0.43 + dx * 1.9, -0.49, 0.765 - 0.38 * uz)
    H.zincir([p0, p1, p2, p3], 0.0105, 0.0065, 0.006)
    for q, r in ((p0, 0.0135), (p1, 0.0135), (p2, 0.0115)):
        H.elips(q, (r, r, r), 0.006)
    UCLAR.append((p3, (p3[0], p3[1] + 0.03, p3[2] - 0.085)))
H.zincir([(0.405, -0.5, 0.82), (0.37, -0.54, 0.75), (0.365, -0.565, 0.66)], 0.012, 0.007, 0.01)
UCLAR.append(((0.365, -0.565, 0.66), (0.37, -0.56, 0.59)))
H.puruz(0.0012, 0.012)


def el_renk(p, n, ao):
    b = gurultu(p, 0.015, 11)
    col = karis(KOMUR * 0.55, SIYAH * 2, yumusak(0.85, 0.5, p[:, 2]))
    col = karis(col, KAN, 1.2 * (gurultu(p, 0.06, 12) - 0.6))
    return col * (0.6 + 0.8 * b)[:, None] * ao[:, None]


for T, x in (("L", 1), ("R", -1)):
    H.mesh(f"el.{T}", 3000, el_renk, DERI, f"hand.{T}", None if x == 1 else Matrix.Diagonal((-1, 1, 1, 1)))
    if x == -1:
        PARCALAR[-1][0].data.flip_normals()
    for j, (a, b) in enumerate(UCLAR):
        silindir(f"pence{j}.{T}", X(a, x), X(b, x), 0.0075, 0.0004, PENCE, f"hand.{T}", seg=7)
    for j, dx in enumerate((-0.045, -0.015, 0.015, 0.042)):
        silindir(f"tirnak{j}.{T}", X((0.17 + dx * 1.6, -0.225, 0.022), x), X((0.17 + dx * 1.7, -0.295, 0.004), x),
                 0.009, 0.0005, PENCE, f"foot.{T}", seg=6)

# ================================================================ iskelet
KEMIK = [
    ("hips", (0, 0, 1.3), (0, -0.04, 1.5), None),
    ("spine", (0, -0.04, 1.5), (0, -0.18, 1.78), "hips"),
    ("chest", (0, -0.18, 1.78), (0, -0.33, 2.1), "spine"),
    ("neck", (0, -0.38, 2.17), (0, -0.62, 2.17), "chest"),
    ("head", (0, -0.64, 2.16), (0, -0.74, 2.34), "neck"),
    ("jaw", kf(0, 0.0, -0.02), kf(0, 0.1, -0.26), "head"),
]
for T, x in (("L", 1), ("R", -1)):
    KEMIK += [
        (f"upperarm.{T}", X(OMUZ, x), X(DIRSEK, x), "chest"),
        (f"forearm.{T}", X(DIRSEK, x), X(BILEK, x), f"upperarm.{T}"),
        (f"hand.{T}", X(BILEK, x), X((0.43, -0.5, 0.4), x), f"forearm.{T}"),
        (f"thigh.{T}", X(KALCA, x), X(DIZ, x), "hips"),
        (f"shin.{T}", X(DIZ, x), X(AYAK_B, x), f"thigh.{T}"),
        (f"foot.{T}", X(AYAK_B, x), X((0.17, -0.25, 0.03), x), f"shin.{T}"),
    ]
arm = iskelet(KEMIK)
govde = birlestir_ve_bagla(arm, "Canavar")
sg = isaretler(arm)


def ileri(k, a):
    return (sg[k] * a, 0, 0)


def titre(t, hiz, tohum=0.0):
    """Döngüsel ama düzensiz seğirme (tam katlar -> kusursuz döngü)."""
    return (math.sin(2 * math.pi * hiz * t + tohum) + 0.6 * math.sin(2 * math.pi * (hiz * 2 + 1) * t + tohum * 2.3)) / 1.6


def yuru(t):
    p = {}
    for T, faz in (("L", 0.0), ("R", 0.5)):
        u, sal = s(t + faz), max(0.0, c(t + faz))
        p[f"thigh.{T}"] = {"rot": ileri(f"thigh.{T}", 0.1 + 0.5 * u)}
        p[f"shin.{T}"] = {"rot": ileri(f"shin.{T}", -(0.15 + 0.8 * sal))}
        p[f"foot.{T}"] = {"rot": ileri(f"foot.{T}", 0.12 * u)}
        # kollar kurbana uzanır, pençeler seğirir
        p[f"upperarm.{T}"] = {"rot": ileri(f"upperarm.{T}", 0.62 - 0.28 * u)}
        p[f"forearm.{T}"] = {"rot": ileri(f"forearm.{T}", 0.35 + 0.15 * max(0.0, -u))}
        p[f"hand.{T}"] = {"rot": ileri(f"hand.{T}", 0.2 + 0.12 * titre(t, 3, faz * 5))}
    y = s(t)
    p["hips"] = {"loc": (0, 0.045 * (1 - abs(y)) - 0.02, 0), "rot": (0, 0.1 * y, 0.06 * y)}
    p["spine"] = {"rot": (ileri("spine", 0.08)[0], 0, -0.05 * y)}
    p["chest"] = {"rot": (ileri("chest", 0.08 + 0.04 * abs(y))[0], -0.13 * y, -0.07 * y)}
    p["neck"] = {"rot": (ileri("neck", -0.12)[0], 0, 0.05 * titre(t, 2))}
    p["head"] = {"rot": (ileri("head", -0.08 + 0.05 * titre(t, 3, 1))[0], 0.08 * titre(t, 4, 2), 0.1 * titre(t, 2, 0.7))}
    p["jaw"] = {"rot": ileri("jaw", 0.05 + 0.1 * titre(t, 5, 0.4))}
    return p


def bekle(t):
    nefes = s(2 * t)
    sg1 = 1.0 if 0.40 < t < 0.44 or 0.47 < t < 0.49 else 0.0       # boyun kırılır gibi ani seğirme
    p = {
        "hips": {"loc": (0, -0.012 + 0.01 * nefes, 0)},
        "spine": {"rot": ileri("spine", 0.03 * nefes)},
        "chest": {"rot": (ileri("chest", 0.05 * nefes)[0], 0.04 * s(t), 0)},
        "neck": {"rot": (ileri("neck", -0.05)[0], 0, 0.1 * sg1)},
        "head": {"rot": (ileri("head", -0.05 + 0.1 * sg1)[0], 0.35 * sg1, 0.28 * s(t) - 0.3 * sg1)},
        "jaw": {"rot": ileri("jaw", 0.04 + 0.05 * nefes + 0.05 * titre(t, 11))},
    }
    for T, faz in (("L", 0.0), ("R", 0.37)):
        p[f"upperarm.{T}"] = {"rot": ileri(f"upperarm.{T}", 0.08 + 0.05 * s(t + faz))}
        p[f"forearm.{T}"] = {"rot": ileri(f"forearm.{T}", 0.15 + 0.05 * s(t + faz + 0.2))}
        p[f"hand.{T}"] = {"rot": ileri(f"hand.{T}", 0.1 * titre(t, 6, faz * 7))}
        p[f"thigh.{T}"] = {"rot": ileri(f"thigh.{T}", 0.06)}
        p[f"shin.{T}"] = {"rot": ileri(f"shin.{T}", -0.1)}
    return p


a_walk = aksiyon(arm, "walk", 26, yuru)
a_idle = aksiyon(arm, "idle", 96, bekle)
nla_hazirla(arm, [a_walk, a_idle])

if __name__ == "__main__":
    cikti = sys.argv[1] if len(sys.argv) > 1 else os.path.join(KOK, "oyun", "modeller", "canavar.glb")
    disa_aktar(cikti, os.path.join(KOK, "blender", "canavar.blend"))
    print("yazildi:", cikti, "üçgen:", sum(len(p.vertices) - 2 for p in govde.data.polygons))
