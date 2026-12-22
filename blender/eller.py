"""eller.glb: birinci şahıs elleri. Her poz ayrı mesh: rahat, kos, acik, basparmak, isaret, zafer, tut, sus.
El +Y yönüne bakar (oyunda -Z = ileri), avuç aşağı (-Z), sağ el. Sol el oyunda aynalanır.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv = sys.argv[:1]
import types
import numpy as np
# SDF araçlarını canavar.py'den ödünç al (modelini üretmeden)
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "canavar.py"), encoding="utf-8").read()
exec(compile(src[:src.index("# ================================================================ malzemeler")], "sdf", "exec"))
TEN, TEN2, SWEAT = np.array(srgb("#d79f7a")), np.array(srgb("#b5694f")), np.array(srgb("#6d1f2c"))
TIRNAK = np.array(srgb("#e9c3ad"))
m = bpy.data.materials.new("el"); m.use_nodes = True
b_ = m.node_tree.nodes["Principled BSDF"]; b_.inputs["Roughness"].default_value = 0.62
ca = m.node_tree.nodes.new("ShaderNodeVertexColor"); ca.layer_name = "Renk"
m.node_tree.links.new(ca.outputs["Color"], b_.inputs["Base Color"])

# parmak kökleri: işaret, orta, yüzük, serçe (sağ el, avuç aşağı: başparmak solda)
KOK_ = [(-0.030, 0.088), (-0.010, 0.094), (0.011, 0.090), (0.030, 0.080)]
BOY = [(0.040, 0.025, 0.021), (0.045, 0.029, 0.022), (0.041, 0.027, 0.021), (0.032, 0.020, 0.019)]
KAL = [0.0094, 0.0098, 0.0092, 0.0082]


def el(ad, bukum, bas, acik=0.06):
    """bukum: parmak başına (kök, orta, uç) açıları; bas: başparmak noktaları."""
    A = Alan((-0.11, -0.36, -0.13), (0.11, 0.21, 0.10), 0.0034)
    # avuç: yassı, kenarları dolgun
    A.elips((-0.012, 0.045, 0.0), (0.036, 0.055, 0.0155), 0.012)
    A.elips((0.016, 0.040, 0.0), (0.031, 0.052, 0.0150), 0.014)
    A.elips((-0.026, 0.020, -0.007), (0.018, 0.034, 0.015), 0.014)      # başparmak eti
    A.elips((0.027, 0.020, -0.006), (0.014, 0.036, 0.013), 0.012)
    A.kapsul((0, -0.005, 0), (0, -0.075, 0.0), 0.0245, 0.026, 0.02)     # bilek
    tir = []
    for i, ((x, y), boy, r) in enumerate(zip(KOK_, BOY, KAL)):
        p = np.array((x, y, 0.001)); a = 0.0; yan = (x / 0.03) * acik
        A.kapsul((x * 0.7, 0.03, 0.007), p, 0.0065, 0.0085, 0.01)       # el sırtı kirişi
        for j in range(3):
            a += bukum[i][j]
            d = np.array((math.sin(yan) * math.cos(a), math.cos(yan) * math.cos(a), -math.sin(a)))
            q = p + d * boy[j]
            rr = r * (1 - 0.07 * j)
            A.kapsul(p, q, rr, rr * 0.93, 0.0045)
            A.elips(p, (rr * 1.07,) * 3, 0.004)
            p = q
        ust = np.array((math.sin(yan) * math.sin(a), math.cos(yan) * math.sin(a), math.cos(a)))
        tir.append((p - d * 0.002 + ust * r * 0.72, r))
    b0, b1, b2 = [np.array(q, float) for q in bas]
    A.kapsul((-0.024, 0.012, -0.004), b0, 0.0155, 0.0125, 0.012)
    A.kapsul(b0, b1, 0.0122, 0.0108, 0.006); A.kapsul(b1, b2, 0.0108, 0.0092, 0.005)
    # kapüşonlu kolu: lastikli manşet + bol kol
    for k in range(6):
        t = k / 5
        A.kapsul((0, -0.062 - 0.030 * t, 0), (0, -0.0625 - 0.030 * t, 0), 0.0335, k=0.003)
    A.kapsul((0, -0.108, 0), (0, -0.36, 0.0), 0.044, 0.056, 0.012)
    for k in range(6):                                                  # yumuşak kumaş kıvrımları
        y = -0.118 - 0.037 * k
        r = 0.0455 + 0.0021 * k
        A.kapsul((0.004 * math.sin(k * 2.1), y, 0.003 * math.cos(k * 1.3)), (0.004 * math.sin(k * 2.1), y - 0.010, 0), r, k=0.022)
    A.puruz(0.0004, 0.006)

    def rnk(p, n, ao):
        g1, g2 = gurultu(p, 0.02, 3), gurultu(p, 0.004, 4)
        c = karis(TEN, TEN2, 0.25 + 0.5 * (g1 - 0.4))
        for (x, y) in KOK_:
            c = karis(c, TEN2, 0.45 * yumusak(0.014, 0.004, np.hypot(p[:, 0] - x, p[:, 1] - y)))
        for t, r in tir:
            dd = np.linalg.norm(p - t, axis=1)
            c = karis(c, TIRNAK, yumusak(r * 0.75, r * 0.55, dd))
        kol = yumusak(-0.056, -0.061, p[:, 1])
        orgu = 0.8 + 0.2 * np.sin(p[:, 1] * 2200) * np.sin((np.arctan2(p[:, 0], p[:, 2])) * 60)
        c = c * (1 - kol[:, None]) + (SWEAT * orgu[:, None]) * kol[:, None]
        return c * (0.88 + 0.24 * g2)[:, None] * (0.35 + 0.65 * ao)[:, None]
    ob = A.mesh(ad, 5200, rnk, m, None)
    ob.data.name = ad
    PARCALAR.clear()


Dz, Yk, Tm = (0.10, 0.12, 0.08), (0.75, 0.95, 0.6), (1.35, 1.55, 1.0)
SOL = [(-0.052, 0.040, -0.004), (-0.066, 0.066, -0.002), (-0.073, 0.088, 0.0)]
el("rahat", [(0.35, 0.5, 0.35), (0.42, 0.6, 0.4), (0.5, 0.65, 0.4), (0.55, 0.65, 0.4)], [(-0.046, 0.044, -0.014), (-0.052, 0.074, -0.022), (-0.050, 0.098, -0.027)])
el("kos", [(1.1, 1.35, 0.8)] * 4, [(-0.046, 0.046, -0.022), (-0.036, 0.074, -0.038), (-0.014, 0.090, -0.046)])
el("acik", [Dz, (0.06, 0.08, 0.06), Dz, (0.14, 0.12, 0.1)], SOL, 0.24)
el("basparmak", [Tm] * 4, [(-0.044, 0.040, 0.004), (-0.050, 0.050, 0.036), (-0.052, 0.052, 0.066)])
el("isaret", [Dz, Tm, Tm, Tm], [(-0.044, 0.046, -0.024), (-0.028, 0.072, -0.040), (-0.004, 0.082, -0.046)])
el("zafer", [Dz, (0.06, 0.08, 0.06), Tm, Tm], [(-0.040, 0.046, -0.026), (-0.018, 0.068, -0.042), (0.010, 0.072, -0.046)], 0.32)
el("tut", [Yk, Yk, Yk, Yk], [(-0.046, 0.046, -0.026), (-0.040, 0.070, -0.050), (-0.018, 0.078, -0.064)])
for o in bpy.data.objects:
    o.select_set(True)
yol = os.path.join(KOK, "kaynak", "modeller", "eller.bin")
disa_aktar("/tmp/eller.glb", os.path.join(KOK, "blender", "eller.blend"))
import shutil; shutil.copy("/tmp/eller.glb", yol); print("yazildi", yol)
