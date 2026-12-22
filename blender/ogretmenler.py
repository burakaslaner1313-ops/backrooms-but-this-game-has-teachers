"""ogretmen0..4.bin: beş öğretmen (Kimya, Biyoloji, PTU, Beden, İngilizce). Yüzler tamamen uydurmadır.
Kullanım: python3 blender/ogretmenler.py [0-4]   (parametresiz: hepsi)
"""
import math, os, subprocess, sys
YOL = os.path.dirname(os.path.abspath(__file__))
if len(sys.argv) < 2:
    for i in range(5):
        subprocess.run([sys.executable, os.path.abspath(__file__), str(i)], check=True)
    sys.exit()
NO = int(sys.argv[1])
sys.path.insert(0, YOL)
import numpy as np
src = open(os.path.join(YOL, "canavar.py"), encoding="utf-8").read()
exec(compile(src[:src.index("SOLUK, KOMUR =")], "sdf", "exec"))
KUMAS = kose_malzeme("kumas", 0.88)
TENM = kose_malzeme("ten", 0.55)
H = srgb
TEN = [np.array(H(x)) for x in ("#b07a62", "#a9ad93", "#8d8b8c", "#c58d6e", "#cfa78c")][NO]
UST = [np.array(H(x)) for x in ("#cfccbf", "#3f5238", "#17171b", "#7d1518", "#1d2544")][NO]
ALT = [np.array(H(x)) for x in ("#33343a", "#3b3226", "#121215", "#6b1215", "#1b1c22")][NO]
SACR = [np.array(H(x)) for x in ("#2c1b14", "#241d16", "#101010", "#16110e", "#38201a")][NO]
KAN_, SIY = np.array(H("#4a0d0a")), np.array((0.006, 0.005, 0.005))
UZ = 1.22 if NO == 2 else 1.0            # PTU: kolları uzun


def X(p, x):
    return (p[0] * x, p[1], p[2])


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
                if "chest" in kokler and "arm" in b.name and abs(p.x) < 0.15:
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

OM, DR, BL = (0.185, 0.01, 1.47), (0.245, 0.03, 1.47 - 0.29 * UZ), (0.262, -0.03, 1.47 - 0.56 * UZ)
KA, DZ, AY = (0.095, 0.0, 0.95), (0.105, -0.015, 0.51), (0.108, 0.025, 0.085)
G = Alan((-0.42, -0.24, -0.01), (0.42, 0.24, 1.66), 0.0062)
KO = Alan((-0.42, -0.24, 0.5), (0.42, 0.24, 1.6), 0.0062)
G.elips((0, 0.0, 1.30), (0.165, 0.102, 0.2), 0.05)
G.elips((0, 0.005, 1.08), (0.145, 0.098, 0.16), 0.05)
G.elips((0, 0.005, 0.97), (0.15, 0.1, 0.1), 0.04)
G.elips((0, 0.01, 1.47), (0.15, 0.07, 0.055), 0.05)
G.kapsul((0, 0.005, 1.5), (0, -0.005, 1.62), 0.05, 0.046, 0.025)
if NO == 1:
    G.elips((0, -0.055, 1.1), (0.125, 0.085, 0.12), 0.05)
for x in (1, -1):
    G.elips(X(OM, x), (0.053, 0.055, 0.052), 0.05)
    G.kapsul((0.05 * x, 0.01, 1.53), X((OM[0], OM[1], OM[2] + 0.01), x), 0.034, 0.04, 0.05)
    KO.elips(X((OM[0] - 0.008, OM[1], OM[2]), x), (0.05, 0.052, 0.05), 0.04)
    KO.kapsul(X(OM, x), X(DR, x), 0.05, 0.041, 0.02)
    KO.kapsul(X(DR, x), X(BL, x), 0.041, 0.034, 0.012)
    b = np.array(BL)
    KO.elips(X(tuple(b + (0.004, -0.008, -0.055)), x), (0.021, 0.036, 0.048), 0.012)
    for j in range(4):
        u = 0.05 * (1.9 if NO == 2 else 1.0) * (1.08 if j in (1, 2) else 0.92)
        p0 = b + (0.004, -0.038 + j * 0.0205, -0.09)
        KO.zincir([X(tuple(p0), x), X(tuple(p0 + (-0.004, -0.004, -u)), x), X(tuple(p0 + (-0.014, -0.006, -u * 1.8)), x)], 0.0088, 0.0066, 0.005)
    KO.zincir([X(tuple(b + (0.0, -0.036, -0.045)), x), X(tuple(b + (-0.012, -0.058, -0.085)), x), X(tuple(b + (-0.018, -0.06, -0.115)), x)], 0.0105, 0.008, 0.008)
    G.kapsul(X(KA, x), X(DZ, x), 0.086, 0.06, 0.03)
    G.kapsul(X(DZ, x), X(AY, x), 0.058, 0.05, 0.012)
    G.elips(X((0.112, -0.055, 0.045), x), (0.045, 0.125, 0.042), 0.015)
    G.elips(X((0.108, 0.045, 0.045), x), (0.038, 0.05, 0.046), 0.015)
G.elips((0, 0, -0.03), (0.5, 0.4, 0.033), 0.004, oy=True)
if NO == 0:                                               # laboratuvar önlüğü eteği
    for i in range(64):
        a = i / 64 * 2 * math.pi
        if abs(math.sin(a / 2)) < 0.05:
            continue
        p = lambda r, z: (r * math.sin(a), -0.72 * r * math.cos(a), z)
        G.kapsul(p(0.15, 1.02), p(0.2 + 0.009 * math.sin(a * 7), 0.52), 0.015, 0.012, 0.03)
if NO in (2, 4):                                          # ceket eteği + yaka
    for i in range(56):
        a = i / 56 * 2 * math.pi
        p = lambda r, z: (r * math.sin(a), -0.7 * r * math.cos(a), z)
        G.kapsul(p(0.15, 1.05), p(0.17, 0.84), 0.013, 0.01, 0.028)
    for x in (1, -1):
        G.zincir([(0.045 * x, -0.03, 1.545), (0.075 * x, -0.082, 1.46), (0.012 * x, -0.108, 1.24)], 0.014, 0.01, 0.008)
if NO == 3:                                               # eşofman yakası, fermuar
    G.zincir([(0.06 * math.sin(a), 0.01 - 0.055 * math.cos(a), 1.545) for a in np.linspace(0, 6.28, 14)], 0.014, k=0.008)
G.puruz(0.0016, 0.045)
KO.puruz(0.0014, 0.045)
G.puruz(0.0006, 0.012)


def govde_renk(p, n, ao):
    g1, g2 = gurultu(p, 0.05, 1), gurultu(p, 0.007, 2)
    ax = np.abs(p[:, 0])
    kol = (ax > 0.172) & (p[:, 2] < 1.6)
    ceket_alt = {0: 0.5, 1: 0.99, 2: 0.83, 3: 1.0, 4: 0.83}[NO]
    c = np.where(((p[:, 2] > ceket_alt) | (kol & (p[:, 2] > 0.55)))[:, None], UST, ALT)
    on_ = p[:, 1] < -0.03
    if NO in (0, 2, 4):                                    # gömlek + kravat
        v = on_ & (ax < 0.012 + np.clip(p[:, 2] - 1.24, 0, 1) * 0.16) & (p[:, 2] > 1.24) & (p[:, 2] < 1.56)
        c[v] = np.array(H(("#7a8f9c", "", "#d8d4ca", "", "#e2ddd2")[NO]))
        kr = v & (ax < 0.017 + 0.01 * np.clip((1.5 - p[:, 2]) * 4, 0, 1))
        c[kr] = np.array(H(("#2d3f38", "", "#5a0f10", "", "#6d1622")[NO]))
        c[on_ & (ax < 0.0035) & (p[:, 2] < 1.24) & (p[:, 2] > ceket_alt)] *= 0.3
        for z in (1.17, 1.08, 0.99):
            c[np.hypot(p[:, 0] - 0.014, p[:, 2] - z) < 0.008] = SIY * 3
    if NO == 1:                                            # yelek baklava deseni
        d = on_ & (p[:, 2] > 1.02) & (ax < 0.15)
        q = (np.abs(((p[:, 0] * 14) % 1) - 0.5) + np.abs(((p[:, 2] * 9) % 1) - 0.5)) < 0.36
        c[d & q] = np.array(H("#7a5a33"))
        c[on_ & (ax < np.clip(p[:, 2] - 1.36, 0, 1) * 0.35) & (p[:, 2] > 1.36)] = np.array(H("#c9c2ab"))
    if NO == 3:                                            # yan şerit + fermuar
        s = (np.abs(p[:, 1]) < 0.045)
        c[s & (((ax > 0.15) & (p[:, 2] < 1.0)) | ((ax > 0.27) | (np.abs(ax - 0.235) < 0.012) & (n[:, 0] * np.sign(p[:, 0]) > 0.5)))] = np.array(H("#d9d6cc"))
        c[on_ & (ax < 0.004) & (p[:, 2] > 1.0)] = np.array(H("#bdbdbd"))
    ayak = p[:, 2] < 0.088
    c[ayak] = np.array(H("#cfcdc6" if NO == 3 else "#120f0d"))
    c[ayak & (p[:, 2] < 0.018)] = SIY * 2
    el = (ax > 0.222) & (p[:, 2] < BL[2] - 0.012) & (p[:, 2] > 0.55)
    c[el] = karis(TEN, TEN * np.array((0.6, 0.42, 0.4)), 0.25 + 0.6 * (g1 - 0.4))[el]
    if NO == 2:
        c[el] = (c * 0.55)[el]
    c[(p[:, 2] > 1.565) & (ax < 0.07)] = TEN * 0.8
    leke = yumusak(0.62, 0.75, g1) * (0.55 if NO != 0 else 0.8)
    c = karis(c, KAN_ if NO == 0 else c * 0.35, leke * (p[:, 2] < 1.55))
    return c * (0.78 + 0.44 * g2)[:, None] * (0.3 + 0.7 * ao)[:, None]


G.mesh("govde", 15500, govde_renk, KUMAS, bagla("hips", "spine", "chest", "neck", "upperarm", "thigh", "shin", "foot"))
KO.mesh("kollar", 6500, govde_renk, KUMAS, bagla("upperarm", "forearm", "hand"))

# ================================================================ kafa (yerel: y öne)
KM = Matrix.Translation((0, -0.012, 1.735)) @ Matrix.Rotation(math.pi, 4, "Z") if False else None
from mathutils import Matrix, Vector  # noqa: E402
KM = Matrix.Translation((0, -0.012, 1.74)) @ Matrix.Rotation(math.pi, 4, "Z")
GER = 1.32 if NO == 3 else (1.12 if NO == 2 else 1.0)      # Beden: gerilmiş uzun yüz
K = Alan((-0.15, -0.17, -0.24), (0.15, 0.24, 0.24), 0.0031)
Z = lambda z: z * GER
K.elips((0, -0.018, Z(0.045)), (0.079, 0.098, 0.093 * GER), 0.02)
K.elips((0, 0.02, Z(-0.03)), (0.062, 0.072, 0.092 * GER), 0.03)
K.elips((0, 0.045, Z(-0.105)), (0.03, 0.032, 0.022), 0.025)
K.kapsul((0, -0.03, -0.07), (0, -0.02, -0.2), 0.05, 0.052, 0.03)
if NO != 2:
    for x in (1, -1):
        K.elips((0.079 * x, -0.018, Z(0.0)), (0.011, 0.024, 0.036), 0.01)
        K.kapsul((0.012 * x, 0.085, Z(0.042)), (0.056 * x, 0.063, Z(0.047)), 0.011, 0.01, 0.012)
        K.elips((0.048 * x, 0.052, Z(-0.02)), (0.02, 0.022, 0.018), 0.02)
    if NO != 0:
        K.kapsul((0, 0.083, Z(0.03)), (0, 0.112, Z(-0.02)), 0.0075, 0.0125, 0.012)
        for x in (1, -1):
            K.elips((0.011 * x, 0.1, Z(-0.024)), (0.008, 0.012, 0.008), 0.006)
if NO == 1:
    K.elips((0.033, 0.095, 0.02), (0.021, 0.024, 0.015), 0.008, oy=True)
    K.elips((-0.034, 0.095, 0.025), (0.026, 0.03, 0.022), 0.008, oy=True)
    K.zincir([(-0.05, 0.063, -0.06), (0, 0.086, -0.066), (0.05, 0.063, -0.055)], 0.005, k=0.004, ) if False else None
    K.kapsul((-0.042, 0.082, -0.063), (0.042, 0.082, -0.06), 0.0045, k=0.004, oy=True)
elif NO == 2:                                             # yüz yok; kulaktan kulağa yarık
    for i in range(14):
        a = (i - 6.5) / 6.5 * 1.15
        K.elips((0.066 * math.sin(a), 0.02 + 0.073 * math.cos(a), Z(-0.052 + 0.034 * (a / 1.15) ** 2)), (0.014, 0.03, 0.015), 0.006, oy=True)
elif NO == 3:
    for x in (1, -1):
        K.elips((0.034 * x, 0.093, Z(0.022)), (0.022, 0.026, 0.026), 0.006, oy=True)
    K.elips((0, 0.09, Z(-0.07)), (0.022, 0.05, 0.036), 0.008, oy=True)
elif NO == 4:
    for q, r in (((0.004, 0.1, 0.085), 0.022), ((-0.043, 0.07, -0.05), 0.02), ((0.05, 0.072, 0.012), 0.022)):
        K.elips(q, (r, 0.026, r * 0.8), 0.006, oy=True)
    K.kapsul((0.012, 0.1, -0.035), (0.02, 0.085, -0.085), 0.0085, k=0.006, oy=True)
if NO == 0:                                               # gaz maskesi
    K.elips((0, 0.03, -0.005), (0.081, 0.08, 0.092), 0.008)
    K.kapsul((0, 0.09, -0.052), (0, 0.142, -0.066), 0.03, 0.033, 0.01)
    K.kapsul((0, 0.142, -0.066), (0, 0.176, -0.075), 0.042, 0.042, 0.003)
    for x in (1, -1):
        K.kapsul((0.036 * x, 0.085, 0.03), (0.04 * x, 0.105, 0.032), 0.031, 0.031, 0.004)
        K.kapsul((0.05 * x, 0.07, -0.06), (0.075 * x, 0.085, -0.075), 0.02, 0.022, 0.006)
    for z in (0.055, -0.02):
        K.zincir([(0.083 * math.sin(a), -0.018 - 0.1 * math.cos(a), z) for a in np.linspace(-1.7, 1.7, 14)], 0.007, k=0.004)
# saç
r_ = np.random.default_rng(NO)
if NO in (1, 3, 4):
    n = {1: 120, 3: 90, 4: 200}[NO]
    for i in range(n):
        u, a = r_.uniform(0.0, 1.0), r_.uniform(0, 6.283)
        e = math.acos(1 - u * (1.0 if NO == 4 else 0.75))
        q = np.array((0.08 * math.sin(e) * math.sin(a), -0.02 - 0.1 * math.sin(e) * math.cos(a), Z(0.05) + 0.092 * GER * math.cos(e)))
        if q[1] > 0.045 + (0.02 if NO == 4 else 0) and q[2] < Z(0.115):
            continue
        yon = np.array((math.sin(a) * 0.3, -0.75, -0.15 if NO == 4 else -0.5)) * r_.uniform(0.016, 0.034)
        K.kapsul(q, q + yon, 0.008, 0.0045, 0.006)
    if NO == 4:
        K.elips((0, -0.115, 0.115), (0.04, 0.036, 0.036), 0.012)
K.puruz(0.0009, 0.011)


def kafa_renk(p, n, ao):
    g1, g2 = gurultu(p, 0.03, 4), gurultu(p, 0.006, 5)
    x, y, z = p[:, 0], p[:, 1], p[:, 2] / GER
    c = karis(TEN, TEN * np.array((0.7, 0.45, 0.42)), 1.1 * (g1 - 0.42))
    c = karis(c, KAN_ * 0.9, 0.0 * x)
    if NO in (1, 3, 4):
        sac = ((np.hypot(np.hypot(x / 0.081, (y + 0.02) / 0.1), (z - 0.05) / 0.094) > 0.985) & (z > (0.03 if NO != 4 else -0.01)) & ((y < 0.05) | (z > 0.112))) | (y < -0.108)
        c[sac] = SACR * 1.2
    if NO == 0:
        mk = ((y > 0.012) & (z < 0.085) & (z > -0.1)) | (np.hypot(np.hypot(x / 0.081, (y + 0.02) / 0.1), (z - 0.045) / 0.094) > 1.045)
        c[mk] = np.array(H("#22261f"))
        c[(y > 0.139) & (z < -0.02)] = np.array(H("#4b5046"))
        c[(y > 0.176)] = SIY * 4
        yan = (z > 0.02) & ~mk & (x > 0.01)
        c = karis(c, KAN_, yan * yumusak(0.35, 0.65, g1))
    oyuk = yumusak(0.5, 0.2, ao)
    if NO in (2, 3):
        c = karis(c, SIY, oyuk * (z < 0.06))
    if NO in (1, 4):
        c = karis(c, KAN_ * 0.5, oyuk * (y > 0.03))
    if NO == 1:                                            # dikişler
        dk = np.abs(x - 0.012 - 0.12 * (z - 0.02)) < 0.0022
        dk2 = (np.abs(((z * 60) % 1) - 0.5) < 0.12) & (np.abs(x - 0.012 - 0.12 * (z - 0.02)) < 0.012)
        ag = (np.abs(((x * 95) % 1) - 0.5) < 0.16) & (np.abs(p[:, 2] + 0.0615) < 0.012) & (np.abs(x) < 0.045)
        c[(dk | dk2 | ag) & (y > 0.02)] = SIY * 2
        c = karis(c, KAN_, yumusak(0.012, 0.003, np.abs(x - 0.012 - 0.12 * (z - 0.02))) * (y > 0.02) * 0.4)
    if NO == 3:
        c = karis(c, np.array(H("#b5483a")), yumusak(0.05, 0.02, np.hypot(np.abs(x) - 0.045, z + 0.02)) * (y > 0.02) * 0.5)
    if NO == 4:                                            # olması gereken yerde kapalı göz kapakları
        for s_ in (1, -1):
            c[(np.abs(z - 0.022 + 0.6 * (np.abs(x) - 0.033) ** 2 * 20) < 0.0022) & (np.abs(np.abs(x) - 0.033) < 0.016) & (y > 0.05) & (x * s_ > 0)] = SIY * 3
    return c * (0.82 + 0.36 * g2)[:, None] * (0.22 + 0.78 * ao)[:, None]


K.mesh("kafa", 9000, kafa_renk, TENM, "head", KM)


def kf(x, y, z):
    return tuple(KM @ Vector((x, y, z)))


BEY = mat("beyaz", H("#e8e2d2"), 0.18)
SM = mat("siyah", H("#070606"), 0.15)
MT = mat("metal", H("#b9b9bd"), 0.22, 0.9)
if NO == 0:
    CAMM = mat("cam", H("#2b8f3a"), 0.08, isik=H("#58ff6a"), isik_guc=2.2)
    for x in (1, -1):
        kure(f"cam{x}", kf(0.041 * x, 0.134, 0.032), (0.052, 0.012, 0.052), CAMM, "head", seg=20, hal=10)
elif NO == 1:
    kure("g1", kf(-0.034, 0.064, 0.025), (0.04, 0.04, 0.04), mat("kor", H("#7d7a6c"), 0.25), "head", seg=18, hal=12)
    kure("g1b", kf(-0.034, 0.0832, 0.025), (0.0045, 0.006, 0.019), mat("kir", H("#050202"), 0.1), "head", seg=12, hal=8)
    kure("g2", kf(0.033, 0.066, 0.02), (0.032, 0.032, 0.032), SM, "head", seg=14, hal=10)
elif NO == 2:
    for i in range(18):
        a = (i - 8.5) / 8.5 * 1.08
        z = -0.052 * GER + 0.034 * GER * (a / 1.15) ** 2
        for s_, dz in ((1, 0.0085), (-1, -0.0085)):
            kutu(f"d{i}{s_}", kf(0.060 * math.sin(a), 0.017 + 0.066 * math.cos(a), z + dz), (0.0068, 0.006, 0.0155), BEY, "head", don=(0, 0, a), bevel=0.0015)
elif NO == 3:
    for x in (1, -1):
        kure(f"g{x}", kf(0.034 * x, 0.079, 0.022 * GER), (0.046, 0.046, 0.046), BEY, "head", seg=18, hal=12)
        kure(f"gb{x}", kf(0.032 * x, 0.1015, 0.021 * GER), (0.008, 0.005, 0.008), SM, "head", seg=10, hal=6)
    silindir("duduk", kf(0, 0.085, -0.07 * GER), kf(0, 0.128, -0.074 * GER), 0.009, 0.011, MT, "head", seg=12)
    kure("duduk2", kf(0, 0.128, -0.083 * GER), (0.022, 0.03, 0.026), MT, "head", seg=12, hal=8)
    pts = [kf(0, 0.128, -0.09 * GER), (0.02, -0.135, 1.56), (0.055, -0.12, 1.45), (0.07, -0.07, 1.53), (0.05, 0.02, 1.57)]
    for i in range(4):
        silindir(f"ip{i}", pts[i], pts[i + 1], 0.0028, 0.0028, mat("ip", H("#1c5bb0"), 0.7), "chest" if i else "head", seg=6)
elif NO == 4:
    for i, (q, r) in enumerate((((0.004, 0.078, 0.085), 0.036), ((-0.041, 0.052, -0.05), 0.033), ((0.047, 0.053, 0.012), 0.036))):
        kure(f"g{i}", kf(*q), (r, r, r), BEY, "head", seg=16, hal=12)
        kure(f"gb{i}", kf(q[0] * 1.03, q[1] + r * 0.47, q[2]), (0.012, 0.006, 0.012), SM, "head", seg=10, hal=6)
    for t in np.linspace(0, 6.283, 17)[:-1]:
        p = lambda t: kf(0.047 + 0.026 * math.cos(t), 0.083 - 0.3 * abs(0.026 * math.cos(t)) , 0.012 + 0.024 * math.sin(t))
        silindir(f"gozluk{t:.2f}", p(t), p(t + 0.393), 0.0016, 0.0016, MT, "head", seg=5)

KEMIK = [("hips", (0, 0, 0.95), (0, 0, 1.08), None), ("spine", (0, 0, 1.08), (0, 0, 1.28), "hips"), ("chest", (0, 0, 1.28), (0, 0, 1.52), "spine"),
         ("neck", (0, 0, 1.54), (0, -0.005, 1.64), "chest"), ("head", (0, -0.01, 1.64), (0, -0.01, 1.86), "neck")]
for T_, x in (("L", 1), ("R", -1)):
    KEMIK += [(f"upperarm.{T_}", X(OM, x), X(DR, x), "chest"), (f"forearm.{T_}", X(DR, x), X(BL, x), f"upperarm.{T_}"),
              (f"hand.{T_}", X(BL, x), X((BL[0], BL[1], BL[2] - 0.18), x), f"forearm.{T_}"), (f"thigh.{T_}", X(KA, x), X(DZ, x), "hips"),
              (f"shin.{T_}", X(DZ, x), X(AY, x), f"thigh.{T_}"), (f"foot.{T_}", X(AY, x), X((0.108, -0.15, 0.03), x), f"shin.{T_}")]
arm = iskelet(KEMIK)
govde = birlestir_ve_bagla(arm, f"Ogretmen{NO}")
sg = isaretler(arm)
ileri = lambda k, a: (sg[k] * a, 0, 0)
kambur = [0.12, 0.22, 0.0, -0.04, 0.02][NO]


def yur(t, g=1.0, kos=False):
    p = {}
    for T_, f in (("L", 0.0), ("R", 0.5)):
        u, sal = s(t + f), max(0.0, c(t + f))
        p[f"thigh.{T_}"] = {"rot": ileri(f"thigh.{T_}", (0.25 + 0.8 * u) if kos else 0.42 * u)}
        p[f"shin.{T_}"] = {"rot": ileri(f"shin.{T_}", -((0.3 + 1.2 * sal) if kos else (0.1 + 0.65 * sal)))}
        if kos:                                             # koşarken kollar öne uzanır
            p[f"upperarm.{T_}"] = {"rot": ileri(f"upperarm.{T_}", 1.25 - 0.25 * u)}
            p[f"forearm.{T_}"] = {"rot": ileri(f"forearm.{T_}", 0.25)}
            p[f"hand.{T_}"] = {"rot": ileri(f"hand.{T_}", -0.35 + 0.2 * s(3 * t + f))}
        else:
            p[f"upperarm.{T_}"] = {"rot": ileri(f"upperarm.{T_}", -0.28 * u * (0.15 if NO == 2 else 1))}
            p[f"forearm.{T_}"] = {"rot": ileri(f"forearm.{T_}", 0.12 + 0.1 * max(0, -u))}
    p["hips"] = {"loc": (0, 0.03 * (1 - abs(s(t))) - 0.01, 0), "rot": (0, 0.08 * s(t), 0)}
    p["spine"] = {"rot": ileri("spine", kambur + (0.22 if kos else 0.0))}
    p["neck"] = {"rot": ileri("neck", -kambur * 0.5)}
    seg = 0.14 * s(5 * t) if NO in (1, 4) else 0.0
    p["head"] = {"rot": (ileri("head", -0.1 if kos else 0.0)[0], seg, [0.0, 0.16, 0.0, 0.05 * s(2 * t), -0.22][NO] + (0.1 * s(4 * t) if kos else 0))}
    return p


def bek(t):
    n = s(2 * t)
    p = {"spine": {"rot": ileri("spine", kambur + 0.015 * n)}, "chest": {"rot": ileri("chest", 0.02 * n)}, "neck": {"rot": ileri("neck", -kambur * 0.5)}}
    ani = 1.0 if 0.55 < t < 0.6 else 0.0
    p["head"] = {"rot": (ileri("head", 0.04 * n)[0], 0.12 * s(t) + (0.5 * ani if NO in (1, 4) else 0), [0.1 * s(t), 0.16 + 0.2 * ani, 0.42 * ani, 0.06 * s(3 * t), -0.22 + 0.15 * s(t)][NO])}
    for T_ in "LR":
        p[f"upperarm.{T_}"] = {"rot": ileri(f"upperarm.{T_}", -0.35 if NO == 3 else 0.02 * n)}
        p[f"forearm.{T_}"] = {"rot": ileri(f"forearm.{T_}", 0.1 + 0.02 * n)}
    return p


A = [aksiyon(arm, "walk", 28, yur), aksiyon(arm, "idle", 96, bek), aksiyon(arm, "kos", 17, lambda t: yur(t, 1, True))]
nla_hazirla(arm, A)
disa_aktar(f"/tmp/og{NO}.glb", os.path.join(YOL, f"ogretmen{NO}.blend"))
import shutil
shutil.copy(f"/tmp/og{NO}.glb", os.path.join(os.path.dirname(YOL), "kaynak", "modeller", f"ogretmen{NO}.bin"))
print("yazildi", NO, sum(len(p.vertices) - 2 for p in govde.data.polygons))
