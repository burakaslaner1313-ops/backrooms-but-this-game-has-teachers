"""karakter.bin (Tahir ve sınıf arkadaşları) ile elif.bin: SDF ile yontulmuş öğrenciler. Yüzler uydurmadır.
Animasyonlar: walk, idle, kos, otur ve hareket çarkındaki el hareketleri.
Çalıştır:  python3 blender/karakter.py         (Tahir)
           python3 blender/karakter.py elif
"""
import os
import sys
YOL = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, YOL)
import numpy as np
ELIF = "elif" in sys.argv[1:]
src = open(os.path.join(YOL, "canavar.py"), encoding="utf-8").read()
exec(compile(src[:src.index("SOLUK, KOMUR =")], "sdf", "exec"))
from mathutils import Matrix, Vector  # noqa: E402
KUMAS, KOTM, TENM, CANTAM, SACM = (kose_malzeme(a, r) for a, r in (("sweatshirt", 0.9), ("alt", 0.85), ("ten", 0.5), ("canta", 0.7), ("sac", 0.78)))
H = lambda x: np.array(srgb(x))
TEN = H("#d9a27e") if not ELIF else H("#e3b797")
SACR = H("#23160e") if not ELIF else H("#2a1812")
RENK = srgb("#7c2432") if not ELIF else srgb("#26304a")
SIY = np.array((0.01, 0.009, 0.009))


def X(p, x):
    return (p[0] * x, p[1], p[2])


INCE = 0.9 if ELIF else 1.0


def bagla(*kokler):
    """Yakınlık ağırlığı ama yalnızca izin verilen kemiklere (pantolon ele yapışmasın)."""
    def f(ob, arm_ob):
        izin = [b for b in arm_ob.data.bones if b.name.split(".")[0] in kokler]
        gr = {b.name: ob.vertex_groups.new(name=b.name) for b in izin}
        for v in ob.data.vertices:
            p = ob.matrix_world @ v.co
            ds = []
            for b in izin:
                if (b.name.endswith(".L") and p.x < -0.004) or (b.name.endswith(".R") and p.x > 0.004):
                    continue
                if "chest" in kokler and "arm" in b.name and abs(p.x) < 0.15 * INCE:
                    continue
                a, u = b.head_local, b.tail_local
                t = max(0.0, min(1.0, (p - a).dot(u - a) / (u - a).length_squared))
                ds.append(((p - a.lerp(u, t)).length + 1e-4, b.name))
            ds.sort()
            sec = [(1 / x ** 5, n) for x, n in ds[:3] if x < ds[0][0] * 1.7]
            top = sum(x for x, _ in sec)
            for x, n in sec:
                gr[n].add([v.index], x / top, "REPLACE")
    return f
OM, DR, BL = (0.178 * INCE, 0.01, 1.455), (0.232 * INCE, 0.03, 1.18), (0.25 * INCE, -0.02, 0.92)
KA, DZ, AY = (0.09, 0.0, 0.95), (0.098, -0.012, 0.51), (0.1, 0.02, 0.085)

# ================================================================ üst: kapüşonlu / hırka
G = Alan((-0.4, -0.22, 0.8), (0.4, 0.24, 1.66), 0.0058)
KO = Alan((-0.36, -0.14, 0.86), (0.36, 0.16, 1.56), 0.0058)      # kollar ayrı: oturunca gövdeye yapışmasın
G.elips((0, 0.0, 1.31), (0.168 * INCE, 0.112, 0.19), 0.05)
G.elips((0, 0.005, 1.09), (0.158 * INCE, 0.115, 0.15), 0.05)
G.elips((0, 0.005, 1.0), (0.162 * INCE, 0.12, 0.07), 0.02)
G.elips((0, 0.012, 1.465), (0.14 * INCE, 0.07, 0.05), 0.05)
if ELIF:
    for x in (1, -1):
        G.elips((0.062 * x, -0.07, 1.335), (0.06, 0.05, 0.058), 0.035)
for x in (1, -1):
    G.elips(X(OM, x), (0.06, 0.062, 0.06), 0.05)
    KO.elips(X((OM[0] - 0.006, OM[1], OM[2]), x), (0.058, 0.06, 0.058), 0.05)
    KO.kapsul(X(OM, x), X(DR, x), 0.058 * INCE, 0.05 * INCE, 0.02)
    KO.kapsul(X(DR, x), X((BL[0], BL[1], BL[2] + 0.03), x), 0.05 * INCE, 0.045 * INCE, 0.012)
    # kol kıvrımları
    for i, (t, r) in enumerate(((0.1, 0.052), (0.55, 0.05), (0.78, 0.05), (0.9, 0.051))):
        q = np.array(X(DR, x)) * (1 - t) + np.array(X(BL, x)) * t
        KO.zincir([tuple(q + np.array((math.sin(a) * r * INCE, math.cos(a) * r * INCE, 0.012 * math.sin(2 * a + i)))) for a in np.linspace(0, 6.283, 13)], 0.006, k=0.012)
    KO.zincir([tuple(np.array(X((BL[0], BL[1], BL[2] + 0.014), x)) + np.array((math.sin(a) * 0.036, math.cos(a) * 0.036, 0))) for a in np.linspace(0, 6.283, 13)], 0.011, k=0.004)
# etek lastiği
G.zincir([(0.153 * INCE * math.sin(a), 0.005 - 0.112 * math.cos(a), 0.955) for a in np.linspace(0, 6.283, 40)], 0.017, k=0.006)
if not ELIF:
    # kapüşon: ense arkasında kat kat kumaş
    for r, z, yy in ((0.115, 1.535, 0.06), (0.1, 1.565, 0.075), (0.08, 1.52, 0.115)):
        G.zincir([(r * 1.05 * math.sin(a), yy - r * 0.72 * math.cos(a), z + 0.012 * math.cos(a) - 0.05 * max(0, math.cos(a)) ** 2) for a in np.linspace(0, 6.283, 26)], 0.027, k=0.02)
    # kanguru cebi
    G.elips((0, -0.108, 1.07), (0.105, 0.022, 0.062), 0.006)
    for x in (1, -1):
        G.zincir([(0.04 * x, -0.125, 1.475), (0.045 * x, -0.128, 1.4), (0.048 * x, -0.13, 1.32)], 0.0055, k=0.003)
G.elips((0, -0.02, 1.6), (0.06, 0.055, 0.09), 0.012, oy=True)
G.puruz(0.0022, 0.05)
KO.puruz(0.0016, 0.05)
G.puruz(0.0005, 0.012)


def ust_renk(p, n, ao):
    g2 = gurultu(p, 0.006, 2)
    c = np.ones((len(p), 3))
    ax = np.abs(p[:, 0])
    if ELIF:
        v = (p[:, 1] < -0.02) & (ax < 0.018 + np.clip(p[:, 2] - 1.2, 0, 1) * 0.17) & (p[:, 2] > 1.2)
        c = c * RENK
        c[v] = H("#d9d5cb")
        c[(p[:, 1] < -0.03) & (ax < 0.003) & (p[:, 2] < 1.2)] *= 0.35
        for z in (1.15, 1.08, 1.01):
            c[np.hypot(p[:, 0] - 0.01, p[:, 2] - z) < 0.008] = H("#c9b27a")
    else:
        ip = (p[:, 1] < -0.1) & (np.abs(ax - 0.045) < 0.0085) & (p[:, 2] > 1.31) & (p[:, 2] < 1.48) & (ao > 0.75)
        c[ip] = 6.0
        c[(p[:, 2] < 0.972) | ((ax > 0.2 * INCE) & (p[:, 2] < BL[2] + 0.035))] *= 0.72
    return c * (0.8 + 0.4 * g2)[:, None] * (0.25 + 0.75 * ao)[:, None] * 0.98


# köşe rengi 0-1 aralığında kalsın diye açık parçalar ayrı parça olarak eklenir (aşağıda)
def ust_renk1(p, n, ao):
    return np.clip(ust_renk(p, n, ao), 0, 1)


G.mesh("ust", 7500 if not ELIF else 14000, ust_renk1, KUMAS if not ELIF else kose_malzeme("hirka", 0.92), bagla("spine", "chest", "upperarm"))
KO.mesh("kollar", 4500, ust_renk1, KUMAS if not ELIF else kose_malzeme("hirka", 0.92), bagla("upperarm", "forearm"))

# ================================================================ alt: kot / etek + ayakkabı
P = Alan((-0.27, -0.24, -0.01), (0.27, 0.22, 1.06), 0.0058)
P.elips((0, 0.005, 0.955), (0.135, 0.092, 0.085), 0.03)
for x in (1, -1):
    if ELIF:
        P.kapsul(X(KA, x), X(DZ, x), 0.07, 0.048, 0.03)
        P.elips(X((0.1, 0.022, 0.36), x), (0.046, 0.05, 0.1), 0.03)
        P.kapsul(X(DZ, x), X(AY, x), 0.046, 0.034, 0.012)
    else:
        P.kapsul(X((0.078, 0, 0.92), x), X(DZ, x), 0.08, 0.068, 0.03)
        P.kapsul(X(DZ, x), X((0.1, 0.015, 0.1), x), 0.066, 0.06, 0.012)
        for z, r in ((0.13, 0.062), (0.17, 0.06), (0.47, 0.068), (0.53, 0.07)):
            P.zincir([(x * 0.1 + r * math.sin(a), 0.008 + r * math.cos(a), z + 0.013 * math.sin(2 * a + z * 40)) for a in np.linspace(0, 6.283, 14)], 0.007, k=0.012)
    P.elips(X((0.104, -0.06, 0.05), x), (0.046, 0.118, 0.043), 0.012)
    P.elips(X((0.102, 0.035, 0.055), x), (0.042, 0.052, 0.05), 0.012)
P.elips((0, 0, -0.032), (0.5, 0.4, 0.034), 0.004, oy=True)
if ELIF:                                       # pileli etek
    for i in range(72):
        a = i / 72 * 2 * math.pi
        k = 1.0 + 0.045 * (1 if i % 3 == 0 else -0.4)
        P.kapsul((0.135 * math.sin(a), 0.005 - 0.1 * math.cos(a), 1.0), (0.215 * k * math.sin(a), 0.005 - 0.175 * k * math.cos(a), 0.58), 0.012, 0.009, 0.014)
P.puruz(0.0015, 0.04)


def alt_renk(p, n, ao):
    g1, g2 = gurultu(p, 0.05, 7), gurultu(p, 0.005, 8)
    z, ax = p[:, 2], np.abs(p[:, 0])
    if ELIF:
        c = np.where((z > 0.565)[:, None], H("#33353d"), H("#17161a"))
    else:
        c = karis(H("#2c3f5c"), H("#5b7596"), 0.8 * yumusak(0.35, 0.75, g1) * (p[:, 1] < 0.02))
    ay = z < 0.098
    c[ay] = H("#e4e1d8") if not ELIF else H("#141212")
    if not ELIF:
        c[ay & (z > 0.03) & (np.abs(p[:, 1] + 0.03) < 0.012)] = H("#7c2432")
        c[ay & (p[:, 1] < -0.045) & (p[:, 1] > -0.1) & (ax > 0.085) & (ax < 0.12) & (z > 0.07) & ((np.abs(((p[:, 1] * 80) % 1) - 0.5)) < 0.22)] = H("#9a988f")
    c[z < 0.022] = H("#c9c5b8" if not ELIF else "#0b0a0a")
    return c * (0.78 + 0.44 * g2)[:, None] * (0.25 + 0.75 * ao)[:, None]


P.mesh("alt", 10000, alt_renk, KOTM, bagla("hips", "thigh", "shin", "foot"))

# ================================================================ eller
E = Alan((-0.33, -0.12, 0.68), (0.33, 0.07, 0.98), 0.0042)
for x in (1, -1):
    b = np.array(BL)
    E.kapsul(X(tuple(b + (0, 0, 0.03)), x), X(tuple(b + (0.002, -0.003, -0.02)), x), 0.027, 0.026, 0.01)
    E.elips(X(tuple(b + (0.004, -0.008, -0.055)), x), (0.02, 0.036, 0.046), 0.012)
    for j in range(4):
        u = 0.045 * (1.08 if j in (1, 2) else 0.9)
        p0 = b + (0.004, -0.036 + j * 0.0195, -0.088)
        E.zincir([X(tuple(p0), x), X(tuple(p0 + (-0.005, -0.004, -u)), x), X(tuple(p0 + (-0.018, -0.006, -u * 1.75)), x)], 0.0088, 0.007, 0.005)
    E.zincir([X(tuple(b + (0.0, -0.034, -0.042)), x), X(tuple(b + (-0.012, -0.055, -0.08)), x), X(tuple(b + (-0.018, -0.057, -0.106)), x)], 0.0108, 0.0085, 0.008)
E.mesh("eller", 3600, lambda p, n, ao: karis(TEN, TEN * np.array((0.85, 0.6, 0.55)), 0.7 * yumusak(0.85, 0.77, p[:, 2])) * (0.35 + 0.65 * ao)[:, None], TENM, bagla("forearm", "hand"))

# ================================================================ çanta
if not ELIF:
    C = Alan((-0.24, -0.2, 0.98), (0.24, 0.36, 1.58), 0.0062)
    for x in (1, -1):
        for z in (1.09, 1.4):
            C.kapsul((0.1 * x, 0.17, z), (0.1 * x, 0.235, z), 0.055, 0.048, 0.09)
        C.zincir([(0.105 * x, 0.15, 1.45), (0.112 * x, 0.06, 1.525), (0.115 * x, -0.04, 1.51), (0.122 * x, -0.112, 1.42), (0.13 * x, -0.125, 1.28), (0.15 * x, -0.085, 1.15), (0.16 * x, 0.02, 1.09), (0.13 * x, 0.13, 1.09)], 0.0165, k=0.006)
    C.elips((0, 0.2, 1.245), (0.145, 0.082, 0.2), 0.05)
    C.elips((0, 0.285, 1.15), (0.105, 0.034, 0.085), 0.01)
    C.zincir([(-0.035, 0.16, 1.455), (-0.03, 0.165, 1.5), (0.03, 0.165, 1.5), (0.035, 0.16, 1.455)], 0.01, k=0.006)
    C.puruz(0.0014, 0.045)

    def canta_renk(p, n, ao):
        c = np.where(((np.abs(p[:, 1] - 0.235) < 0.0045) | (p[:, 1] > 0.262) | (p[:, 1] < 0.13))[:, None], H("#143a40"), H("#1f6d76"))
        c[(np.abs(p[:, 2] - 1.2) < 0.004) & (p[:, 1] > 0.26)] = H("#c8b98a")
        return c * (0.8 + 0.4 * gurultu(p, 0.006, 5))[:, None] * (0.25 + 0.75 * ao)[:, None]
    C.mesh("canta", 5500, canta_renk, CANTAM, "chest")

# ================================================================ kafa (yerel: y öne)
KM = Matrix.Translation((0, -0.014, 1.71)) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Diagonal((1.06, 1.06, 1.0, 1))
K = Alan((-0.13, -0.16, -0.22), (0.13, 0.17, 0.18), 0.0027)
K.elips((0, -0.02, 0.045), (0.078, 0.097, 0.094), 0.02)
K.elips((0, 0.018, -0.03), (0.062, 0.07, 0.082), 0.035)
K.elips((0, 0.046, -0.092), (0.026 if not ELIF else 0.021, 0.026, 0.018), 0.028)
K.kapsul((0, -0.03, -0.06), (0, -0.018, -0.21), 0.048 * INCE, 0.05 * INCE, 0.03)
for x in (1, -1):
    K.elips((0.079 * x, -0.02, 0.0), (0.009, 0.022, 0.032), 0.008)
    K.elips((0.083 * x, -0.014, 0.002), (0.006, 0.012, 0.02), 0.004, oy=True)
    K.elips((0.036 * x, 0.052, -0.02), (0.022, 0.024, 0.02), 0.03)         # elmacık
    K.elips((0.0325 * x, 0.082, 0.014), (0.02, 0.016, 0.013), 0.014, oy=True)  # göz çukuru
    K.kapsul((0.014 * x, 0.0745, 0.036), (0.044 * x, 0.062, 0.038), 0.007, 0.005, 0.02)
    K.elips((0.032 * x, 0.0585, 0.0135), (0.0186, 0.0172, 0.0172), 0.005)     # göz kapağı kabarıklığı
    K.elips((0.032 * x, 0.076, 0.0125), (0.0168, 0.0135, 0.0088 if not ELIF else 0.0096), 0.002, oy=True)
    K.elips((0.0095 * x, 0.093, -0.0235), (0.0072, 0.0095, 0.007), 0.006)
K.kapsul((0, 0.078, 0.022), (0, 0.1, -0.018), 0.0062, 0.0095, 0.012)
for x in (1, -1):
    K.elips((0.0058 * x, 0.099, -0.0295), (0.0028, 0.005, 0.0028), 0.002, oy=True)
K.elips((0, 0.0765, -0.0515), (0.0245, 0.0125, 0.0052), 0.007)                  # dudaklar
K.elips((0, 0.0765, -0.0595), (0.02, 0.0125, 0.0058), 0.007)
K.elips((0, 0.079, -0.0556), (0.0245, 0.0118, 0.0011), 0.0015, oy=True)
K.puruz(0.0004, 0.012)


def kafa_renk(p, n, ao):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    ax = np.abs(x)
    g = gurultu(p, 0.02, 4)
    c = karis(TEN, TEN * np.array((0.88, 0.66, 0.6)), 0.6 * (g - 0.3))
    al = lambda q: q[:, None]
    kirmizi = TEN * np.array((1.0, 0.62, 0.55))
    c = karis(c, kirmizi, 0.55 * yumusak(0.032, 0.008, np.hypot(ax - 0.042, z + 0.02)) * (y > 0.02))
    c = karis(c, kirmizi, 0.45 * yumusak(0.018, 0.004, np.hypot(x, z + 0.022)) * (y > 0.08))
    d = (np.hypot(x / 0.0245, (z + 0.0555) / 0.0105) < 1.0) & (y > 0.074)
    c[d] = H("#a4544c" if ELIF else "#b3705f")
    c = karis(c, c * np.array((0.72, 0.55, 0.52)), yumusak(0.02, 0.012, np.hypot(ax - 0.032, (z - 0.0135) * 1.1)) * (y > 0.05) * 0.6)
    return c * (0.35 + 0.65 * ao)[:, None]


K.mesh("kafa", 9000, kafa_renk, TENM, "head", KM)


def kf(x, y, z):
    return tuple(KM @ Vector((x, y, z)))


BEY, IRIS, BEBEK = mat("goz_ak", srgb("#e9e4da"), 0.12), mat("iris", srgb("#4a2c17" if not ELIF else "#3f5a3a"), 0.1), mat("bebek", srgb("#050404"), 0.05)
for x in (1, -1):
    kure(f"goz{x}", kf(0.032 * x, 0.0578, 0.013), (0.0338, 0.0324, 0.0338), BEY, "head", seg=20, hal=14)
    kure(f"iris{x}", kf(0.0315 * x, 0.0706, 0.0135), (0.0166, 0.0078, 0.0166), IRIS, "head", seg=16, hal=8)
    kure(f"bebek{x}", kf(0.0315 * x, 0.0728, 0.0135), (0.0078, 0.0046, 0.0078), BEBEK, "head", seg=12, hal=6)

# ================================================================ saç + kaş
S = Alan((-0.15, -0.2, -0.36 if ELIF else -0.12), (0.15, 0.15, 0.2), 0.0032)
r_ = np.random.default_rng(5)
S.elips((0, -0.026, 0.056), (0.0835, 0.1, 0.0965), 0.004)
S.elips((0, 0.065, -0.01), (0.075, 0.075, 0.075), 0.012, oy=True)              # yüz açıklığı
S.elips((0, 0.0, -0.1), (0.2, 0.2, 0.075 if not ELIF else 0.0001), 0.02, oy=True)
for i in range(260 if not ELIF else 170):                                      # tutamlar
    u, a = r_.uniform(0.0, 0.95), r_.uniform(-math.pi, math.pi)
    e = math.acos(1 - u)
    q = np.array((0.083 * math.sin(e) * math.sin(a), -0.026 + 0.1 * math.sin(e) * math.cos(a), 0.056 + 0.096 * math.cos(e)))
    if q[1] > 0.03 and q[2] < 0.095:
        continue
    yon = np.array((q[0] * 2.2 + 0.25, (q[1] + 0.02) * 2.6 + 0.12, -0.35 - 0.7 * u))
    yon = yon / np.linalg.norm(yon) * r_.uniform(0.02, 0.036)
    S.zincir([tuple(q), tuple(q + yon * 0.6 + (0, 0, 0.004)), tuple(q + yon)], 0.0085, 0.003, 0.006)
if not ELIF:
    for i in range(30):                                                       # perçem
        x = r_.uniform(-0.062, 0.062)
        q = np.array((x * 0.85, 0.062 - 14 * x * x * 0.8, 0.118 - 6 * x * x))
        S.zincir([tuple(q), tuple(q + (0.01, 0.018, -0.012)), tuple(q + (0.018 + 0.01 * r_.random(), 0.02 - 3 * x * x, -0.032 - 0.012 * r_.random()))], 0.009, 0.0032, 0.007)
else:
    for x in (1, -1):                                                         # uzun saç: önden ayrık
        for i in range(26):
            t = i / 25
            a = 0.55 + 2.5 * t
            q0 = np.array((0.078 * math.sin(a) * x, -0.02 + 0.092 * math.cos(a), 0.065))
            uz = 0.29 + 0.04 * r_.random() - 0.06 * (1 - t)
            S.zincir([(0.004 * x, 0.045 - 0.12 * t, 0.147 - 0.01 * t), tuple(q0 * (1.02, 1.02, 1) + (0, 0, 0.012)), tuple(q0 * (1.13, 1.08, 1) - (0, 0, 0.1)), tuple(q0 * (1.02, 1.0, 1) - (0, 0.012 * t, uz * 0.72)), tuple(q0 * (0.92, 0.95, 1) - (0, 0.01, uz))], 0.0125, 0.0045, 0.009)
S.puruz(0.0009, 0.007)


def sac_renk(p, n, ao):
    tel = gurultu(p * np.array((1, 1, 0.12)), 0.003, 9)
    return SACR * (0.55 + 1.1 * tel)[:, None] * (0.2 + 0.8 * ao)[:, None]


S.mesh("sac", 9000 if not ELIF else 11000, sac_renk, SACM, "head", KM)
KAS = Alan((-0.07, 0.03, 0.015), (0.07, 0.11, 0.065), 0.0018)
for x in (1, -1):
    q = []
    for a, b in ((0.013, 0.0345), (0.022, 0.0385), (0.033, 0.0405), (0.044, 0.0385), (0.051, 0.034)):
        yy = np.linspace(0.12, 0.03, 200)                  # kaşı alnın yüzeyine oturt
        dd = K.oku(np.stack([np.full(200, a * x), yy, np.full(200, b)], 1))
        q.append((a * x, float(yy[np.argmax(dd < 0)]) + 0.0006, b))
    KAS.zincir(q, 0.0038 if not ELIF else 0.0027, 0.0018, 0.002)
KAS.mesh("kas", 500, sac_renk, SACM, "head", KM)
if ELIF:                                      # gömlek yakası
    Y = Alan((-0.09, -0.13, 1.44), (0.09, 0.08, 1.6), 0.0035)
    for x in (1, -1):
        Y.zincir([(0.004 * x, -0.085, 1.485), (0.045 * x, -0.066, 1.53), (0.06 * x, -0.01, 1.555), (0.03 * x, 0.045, 1.56), (0, 0.05, 1.56)], 0.011, k=0.004)
    Y.mesh("yaka", 1500, lambda p, n, ao: H("#dcd8cf") * (0.4 + 0.6 * ao)[:, None], KOTM, "chest")
else:                                         # kapüşon ipleri
    for x in (1, -1):
        IPM = mat("ip", srgb("#ece7dc"), 0.7)
        silindir(f"ip{x}", (0.042 * x, -0.128, 1.47), (0.046 * x, -0.139, 1.4), 0.0048, 0.0048, IPM, "chest", seg=8)
        silindir(f"ipb{x}", (0.046 * x, -0.139, 1.4), (0.048 * x, -0.14, 1.315), 0.0048, 0.0055, IPM, "chest", seg=8)

KEMIK = [("hips", (0, 0, 0.95), (0, 0, 1.08), None), ("spine", (0, 0, 1.08), (0, 0, 1.28), "hips"), ("chest", (0, 0, 1.28), (0, 0, 1.52), "spine"),
         ("neck", (0, 0, 1.53), (0, -0.005, 1.63), "chest"), ("head", (0, -0.01, 1.63), (0, -0.01, 1.85), "neck")]
for T, x in (("L", 1), ("R", -1)):
    KEMIK += [(f"upperarm.{T}", X(OM, x), X(DR, x), "chest"), (f"forearm.{T}", X(DR, x), X(BL, x), f"upperarm.{T}"),
              (f"hand.{T}", X(BL, x), X((BL[0], BL[1], BL[2] - 0.17), x), f"forearm.{T}"), (f"thigh.{T}", X(KA, x), X(DZ, x), "hips"),
              (f"shin.{T}", X(DZ, x), X(AY, x), f"thigh.{T}"), (f"foot.{T}", X(AY, x), X((0.1, -0.15, 0.03), x), f"shin.{T}")]
arm = iskelet(KEMIK)
govde = birlestir_ve_bagla(arm, "Elif" if ELIF else "Tahir")
sg = isaretler(arm)


def ileri(k, a):
    """k kemiğini öne doğru a radyan döndür."""
    return (sg[k] * a, 0, 0)


def yuru(t):
    p = {}
    for T, faz in (("L", 0.0), ("R", 0.5)):
        u = s(t + faz)                     # +: bacak önde
        salinim = max(0.0, c(t + faz))     # bacak öne savrulurken diz bükülür
        p[f"thigh.{T}"] = {"rot": ileri(f"thigh.{T}", 0.5 * u)}
        p[f"shin.{T}"] = {"rot": ileri(f"shin.{T}", -(0.15 + 0.75 * salinim))}
        p[f"upperarm.{T}"] = {"rot": ileri(f"upperarm.{T}", -0.42 * u)}
        p[f"forearm.{T}"] = {"rot": ileri(f"forearm.{T}", 0.3 + 0.12 * max(0.0, -u))}
    zipla = 0.028 * (1 - abs(s(t)))
    p["hips"] = {"loc": (0, zipla, 0), "rot": (0, 0.09 * s(t), 0)}
    p["spine"] = {"rot": ileri("spine", 0.04)}
    p["chest"] = {"rot": (0, -0.14 * s(t), 0)}
    p["head"] = {"rot": (ileri("head", -0.02 + 0.02 * c(2 * t))[0], 0.05 * s(t), 0)}
    return p


def bekle(t):
    nefes = s(t)
    p = {
        "hips": {"loc": (0, -0.004 + 0.004 * nefes, 0)},
        "chest": {"rot": ileri("chest", -0.025 * nefes)},
        "neck": {"rot": ileri("neck", 0.03 * nefes)},
        "head": {"rot": (ileri("head", 0.04)[0], 0.22 * s(t + 0.1) * 0.8, 0.03 * c(t))},
    }
    for T in ("L", "R"):
        p[f"upperarm.{T}"] = {"rot": ileri(f"upperarm.{T}", 0.03 * s(t + 0.25))}
        p[f"forearm.{T}"] = {"rot": ileri(f"forearm.{T}", 0.18)}
        p[f"thigh.{T}"] = {"rot": ileri(f"thigh.{T}", 0.02)}
        p[f"shin.{T}"] = {"rot": ileri(f"shin.{T}", -0.04)}
    return p


a_walk = aksiyon(arm, "walk", 22, yuru)
a_idle = aksiyon(arm, "idle", 72, bekle)


def kos(t):
    p = yuru(t)
    for T, faz in (("L", 0.0), ("R", 0.5)):
        u, sal = s(t + faz), max(0.0, c(t + faz))
        p[f"thigh.{T}"] = {"rot": ileri(f"thigh.{T}", 0.25 + 0.85 * u)}
        p[f"shin.{T}"] = {"rot": ileri(f"shin.{T}", -(0.35 + 1.35 * sal))}
        p[f"upperarm.{T}"] = {"rot": ileri(f"upperarm.{T}", -0.85 * u)}
        p[f"forearm.{T}"] = {"rot": ileri(f"forearm.{T}", 1.35)}
    p["hips"] = {"loc": (0, 0.06 * (1 - abs(s(t))) - 0.02, 0), "rot": (0, 0.14 * s(t), 0)}
    p["spine"] = {"rot": ileri("spine", 0.2)}
    return p


def hareket(ust, alt=None):
    """Durarak yapılan el hareketi: bekleme pozu üstüne kol açıları."""
    def f(t):
        p = bekle(t)
        for k, v in ust(t).items():
            p[k] = v
        return p
    return f


def _kol(T, omuz, dirsek, yana=0.0, el=0.0):
    x = 1 if T == "L" else -1
    return {f"upperarm.{T}": {"rot": (sg[f"upperarm.{T}"] * omuz, 0, yana * x)},
            f"forearm.{T}": {"rot": (sg[f"forearm.{T}"] * dirsek, 0, el * x)}}


a_kos = aksiyon(arm, "kos", 16, kos)
a_salla = aksiyon(arm, "salla", 24, hareket(lambda t: _kol("R", 2.5, 0.5, 0.1, 0.45 * s(2 * t))))
a_onay = aksiyon(arm, "onay", 24, hareket(lambda t: _kol("R", 1.0, 0.75 + 0.08 * s(2 * t))))
a_isaret = aksiyon(arm, "isaret", 24, hareket(lambda t: _kol("R", 1.5, 0.05 + 0.04 * s(2 * t))))
a_alkis = aksiyon(arm, "alkis", 12, hareket(lambda t: {**_kol("L", 0.95, 0.75, 0.0, -0.45 - 0.25 * s(t)), **_kol("R", 0.95, 0.75, 0.0, -0.45 - 0.25 * s(t))}))
a_sus = aksiyon(arm, "sus", 24, hareket(lambda t: {**_kol("R", 1.15, 1.75, 0.0, -0.5), "head": {"rot": ileri("head", 0.12)}}))
a_yuz = aksiyon(arm, "yuzkapat", 32, hareket(lambda t: {**_kol("L", 1.3, 1.9, 0.0, -0.3), **_kol("R", 1.3, 1.9, 0.0, -0.3), "head": {"rot": (ileri("head", 0.45)[0], 0.12 * s(2 * t), 0)}}))
a_dans = aksiyon(arm, "dans", 32, hareket(lambda t: {
    **_kol("L", 2.2 + 0.5 * s(2 * t), 0.8, 0.3), **_kol("R", 2.2 - 0.5 * s(2 * t), 0.8, 0.3),
    "hips": {"loc": (0.06 * s(t), -0.03 - 0.03 * c(2 * t), 0), "rot": (0, 0.35 * s(t), 0.14 * s(t))},
    "chest": {"rot": (0, -0.3 * s(t), 0)}, "thigh.L": {"rot": ileri("thigh.L", 0.2 + 0.12 * s(t))}, "shin.L": {"rot": ileri("shin.L", -0.4 - 0.2 * s(t))},
    "thigh.R": {"rot": ileri("thigh.R", 0.2 - 0.12 * s(t))}, "shin.R": {"rot": ileri("shin.R", -0.4 + 0.2 * s(t))}}))
a_otur = aksiyon(arm, "otur", 48, hareket(lambda t: {
    "hips": {"loc": (0, -0.42, 0)}, **{f"thigh.{T}": {"rot": ileri(f"thigh.{T}", 1.5)} for T in "LR"}, **{f"shin.{T}": {"rot": ileri(f"shin.{T}", -1.5)} for T in "LR"},
    "chest": {"rot": ileri("chest", 0.28 + 0.02 * s(t))}, "head": {"rot": (ileri("head", 0.3)[0], 0.08 * s(t), 0)},
    **_kol("R", 0.75, 0.75, 0.0, -0.3 + 0.06 * s(4 * t)), **_kol("L", 0.7, 0.85, 0.0, -0.5)}))
nla_hazirla(arm, [a_walk, a_idle, a_kos, a_salla, a_onay, a_isaret, a_alkis, a_sus, a_yuz, a_dans, a_otur])

ad = "elif" if ELIF else "karakter"
glb = f"/tmp/{ad}.glb"
disa_aktar(glb, os.path.join(YOL, f"{ad}.blend"))
deri_rengi_duzelt(glb, "sweatshirt", RENK)
import shutil
shutil.copy(glb, os.path.join(KOK, "kaynak", "modeller", f"{ad}.bin"))
print("yazildi", ad, sum(len(p.vertices) - 2 for p in govde.data.polygons))
