"""canavar.glb: "Küf" — kambur, sıska, uzun kollu yaratık (Ayarlar > 3D yaratık).
Gövde metaball ile tek parça organik deri olarak üretilir; köşe renkleriyle
küf lekeleri, damarlar ve kir boyanır. Boy ~2.3 m (oyun 2.7 m'ye ölçekler).
Animasyonlar: walk, idle.
Çalıştır:  python3 blender/canavar.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import *  # noqa: E402,F403
from ortak import _bitir, yama, yuzey, metaball_govde, boya, deri_rengi_duzelt  # noqa: E402
from mathutils import Vector, noise  # noqa: E402

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
random.seed(7)

yeni_sahne()

DERI_RENK = srgb("#9a8652")


def deri_malzeme():
    """Taban renk = deri rengi x köşe rengi (glTF: baseColorFactor x COLOR_0)."""
    m = bpy.data.materials.new("deri")
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.5
    ca = nt.nodes.new("ShaderNodeVertexColor")
    ca.layer_name = "Renk"
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    nt.links.new(ca.outputs["Color"], mix.inputs[6])
    mix.inputs[7].default_value = (*DERI_RENK, 1)
    nt.links.new(mix.outputs[2], b.inputs["Base Color"])
    m.diffuse_color = (*DERI_RENK, 1)
    return m


DERI = deri_malzeme()
DERI_S = mat("deri_soluk", srgb("#a2925f"), 0.5)
KUF_K = mat("kuf_koyu", srgb("#1c2112"), 0.95)
PENCE = mat("pence", srgb("#15120e"), 0.3)
DIS = mat("dis", srgb("#c9bd98"), 0.35)
OYUK = mat("oyuk", srgb("#050404"), 1.0)
GOZ = mat("goz", srgb("#fff1b0"), 0.2, isik=srgb("#ffe08a"), isik_guc=12.0)


def X(p, x):
    return (p[0] * x, p[1], p[2])


def ara(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


OMUZ, DIRSEK, BILEK = (0.3, -0.4, 1.98), (0.42, -0.39, 1.42), (0.45, -0.45, 0.84)
KALCA, DIZ, AYAK_B = (0.15, 0.0, 1.28), (0.19, -0.13, 0.72), (0.19, 0.06, 0.13)
AVUC = (0.46, -0.46, 0.74)

# ---------------------------------------------------------------- metaball gövde
E = [
    ("ELLIPSOID", (0, 0.0, 1.3), None, ((0.16, 0.11, 0.11), (0, 0, 0))),        # leğen
    ("BALL", (0, -0.05, 1.45), 0.095, None),                                     # bel arkası
    ("ELLIPSOID", (0, -0.11, 1.6), None, ((0.095, 0.075, 0.09), (0.3, 0, 0))),  # ince bel
    ("ELLIPSOID", (0, -0.19, 1.75), None, ((0.15, 0.11, 0.11), (0.5, 0, 0))),   # alt kaburga
    ("ELLIPSOID", (0, -0.29, 1.9), None, ((0.2, 0.13, 0.15), (0.7, 0, 0))),     # göğüs
    ("BALL", (0, -0.2, 2.03), 0.13, None),                                       # kambur
    ("ELLIPSOID", (0, -0.33, 2.02), None, ((0.22, 0.1, 0.1), (0.4, 0, 0))),     # sırt üstü
    ("CAPSULE", None, 0.055, ((0, -0.4, 2.03), (0, -0.64, 2.05))),               # boyun
    ("ELLIPSOID", (0, -0.79, 1.98), None, ((0.115, 0.125, 0.26), (0.35, 0, 0))),  # kafa
    ("ELLIPSOID", (0, -0.71, 2.12), None, ((0.12, 0.12, 0.13), (0, 0, 0))),     # kafatası arkası
    ("ELLIPSOID", (0, -0.86, 1.79), None, ((0.075, 0.08, 0.065), (0, 0, 0))),   # çene
]
for i in range(4):   # kaburga sırtları
    z = 1.68 + 0.065 * i
    for x in (1, -1):
        E.append(("CAPSULE", None, 0.017, ((0.05 * x, -0.29 - 0.035 * i, z), (0.16 * x, -0.16 - 0.04 * i, z + 0.05))))
for T, x in (("L", 1), ("R", -1)):
    E += [
        ("CAPSULE", None, 0.06, ((0.1 * x, -0.31, 2.06), X(OMUZ, x))),           # trapez
        ("BALL", X(OMUZ, x), 0.07, None),
        ("CAPSULE", None, 0.042, (X(OMUZ, x), X(DIRSEK, x))),
        ("CAPSULE", None, 0.05, (X(OMUZ, x), X(ara(OMUZ, DIRSEK, 0.55), x))),   # pazı
        ("BALL", X(DIRSEK, x), 0.048, None),
        ("CAPSULE", None, 0.032, (X(DIRSEK, x), X(BILEK, x))),
        ("CAPSULE", None, 0.04, (X(DIRSEK, x), X(ara(DIRSEK, BILEK, 0.45), x))),
        ("ELLIPSOID", X(AVUC, x), None, ((0.035, 0.03, 0.075), (0, 0, 0))),
        ("BALL", X(KALCA, x), 0.085, None),
        ("CAPSULE", None, 0.055, (X(KALCA, x), X(DIZ, x))),
        ("CAPSULE", None, 0.07, (X(KALCA, x), X(ara(KALCA, DIZ, 0.5), x))),     # uyluk kası
        ("BALL", X(DIZ, x), 0.055, None),
        ("CAPSULE", None, 0.036, (X(DIZ, x), X(AYAK_B, x))),
        ("CAPSULE", None, 0.046, (X((DIZ[0], DIZ[1] + 0.03, DIZ[2] - 0.05), x), X(ara(DIZ, AYAK_B, 0.45), x))),
        ("BALL", X(AYAK_B, x), 0.042, None),
        ("ELLIPSOID", X((0.19, -0.08, 0.05), x), None, ((0.055, 0.15, 0.045), (0, 0, 0))),
    ]
govde_mesh = metaball_govde("Kuf_deri", E, cozunurluk=0.018)
_bitir(govde_mesh, DERI, None, yumusak=True, displace=(0.012, 0.05))
n_tri = sum(len(p.vertices) - 2 for p in govde_mesh.data.polygons)
dec = govde_mesh.modifiers.new("decimate", "DECIMATE")
dec.ratio = min(1.0, 12000 / max(n_tri * 4, 1))   # displace öncesi subsurf x4 yapar
print("metaball üçgen:", n_tri, "-> oran", round(dec.ratio, 3))

# ---------------------------------------------------------------- yüz: minik parlayan gözler, uzun sırıtış
ON = (0, 1, 0.12)
for x in (1, -1):
    yama(f"goz_cukuru{x}", (0.055 * x, -0.8, 2.1), ON, (0.07, 0.045, 0.05), OYUK, "head", gom=0.014)
    yama(f"goz{x}", (0.055 * x, -0.8, 2.1), ON, (0.022, 0.016, 0.022), GOZ, "head", gom=0.004, seg=10, hal=6)
for i in range(15):
    u = (i - 7) / 7
    yama(f"agiz{i}", (u * 0.095, -0.8, 1.88 + 0.05 * u * u), ON, (0.036, 0.03, 0.03), OYUK, "head",
         gom=0.012, seg=8, hal=6)
for i in range(13):
    u = (i - 6) / 6
    h = yuzey((u * 0.088, -0.8, 1.88 + 0.05 * u * u), ON)
    if h:
        loc, nor = h
        boy = 0.022 + 0.012 * random.random()
        silindir(f"dis_ust{i}", loc + Vector((0, 0.006, 0.012)), loc + Vector((0, -0.006, 0.012 - boy)), 0.008, 0.0, DIS, "head", seg=5)
        silindir(f"dis_alt{i}", loc + Vector((0.004, 0.006, -0.012)), loc + Vector((0.004, -0.006, -0.012 + boy * 0.8)), 0.007, 0.0, DIS, "head", seg=5)

# omurga çıkıntıları
for i in range(9):
    z = 1.4 + i * 0.085
    yama(f"omur{i}", (0, 0.5, z), (0, -1, 0.15), (0.05, 0.045, 0.04), DERI_S, "spine" if z < 1.8 else "chest",
         gom=0.01, seg=10, hal=8)

# küf kümeleri (köşe rengine ek olarak kabarık sporlar)
for i, (p, yon, kemik) in enumerate([
    ((0.1, -0.2, 2.05), (0, 0.3, -1), "chest"), ((-0.18, -0.3, 1.9), (1, 0, 0), "chest"),
    ((0.04, -0.75, 2.15), (0.2, 0.3, -1), "head"), ((-0.05, 0.0, 1.35), (0, -1, 0), "hips"),
    ((0.17, -0.05, 1.05), (-1, 0.5, 0), "thigh.L"), ((-0.36, -0.4, 1.7), (1, 0.4, 0), "upperarm.R"),
]):
    for k in range(9):
        q = (p[0] + random.uniform(-0.07, 0.07), p[1] + random.uniform(-0.07, 0.07), p[2] + random.uniform(-0.07, 0.07))
        r = random.uniform(0.014, 0.028)
        yama(f"spor{i}_{k}", q, yon, (r, r, r * 0.8), KUF_K, kemik, seg=6, hal=4, gom=0.004)

# parmaklar ve pençeler
for T, x in (("L", 1), ("R", -1)):
    for j, (dx, dy) in enumerate(((-0.03, -0.03), (-0.01, -0.04), (0.015, -0.035), (0.035, -0.02))):
        kok = (0.46 + dx, -0.46 + dy * 0.4, 0.69)
        orta = (0.46 + dx * 1.3, -0.46 + dy * 1.1, 0.5 + 0.02 * j)
        uc = (0.46 + dx * 1.5, -0.46 + dy * 2.4, 0.36 + 0.03 * abs(j - 1.5))
        silindir(f"parmak{j}.{T}", X(kok, x), X(orta, x), 0.015, 0.011, DERI_S, f"hand.{T}", seg=7)
        silindir(f"pence{j}.{T}", X(orta, x), X(uc, x), 0.011, 0.0, PENCE, f"hand.{T}", seg=7)
    silindir(f"bas.{T}", X((0.43, -0.48, 0.71), x), X((0.4, -0.54, 0.57), x), 0.014, 0.0, PENCE, f"hand.{T}", seg=7)
    for j, dx in enumerate((-0.035, 0.0, 0.035)):
        silindir(f"tirnak{j}.{T}", X((0.19 + dx, -0.2, 0.045), x), X((0.19 + dx * 1.4, -0.32, 0.012), x),
                 0.016, 0.0, PENCE, f"foot.{T}", seg=6)


# ---------------------------------------------------------------- deri boyası (köşe rengi = deri rengi çarpanı)
def deri_boya(p, n):
    leke = noise.noise(Vector((p.x * 3.2 + 11.0, p.y * 3.2, p.z * 3.2)))   # büyük küf lekeleri
    ince = noise.noise(p * 28.0)                                           # ince doku
    damar = abs(noise.noise(p * 9.0 + Vector((3, 1, 7))))                  # çatlak/damar
    v = 0.9 + 0.1 * ince
    v *= 0.7 + 0.3 * (n.z * 0.5 + 0.5)          # alt yüzeyler koyu (sahte gölge)
    if p.z < 0.45:                              # ayaklar kirli
        v *= 0.65 + 0.35 * (p.z / 0.45)
    if 0.35 < p.z < 0.8 and abs(p.x) > 0.38:    # eller kirli
        v *= 0.75
    m = [v, v, v]
    k = max(0.0, min(1.0, (leke - 0.15) / 0.25))
    kuf = (0.42, 0.55, 0.42)                    # deri rengini yeşilimsi koyulaştırır
    m = [m[i] * (1 - k) + m[i] * kuf[i] * 0.55 * k for i in range(3)]
    if damar < 0.03:
        m = [x * 0.5 for x in m]
    return tuple(m)


# ---------------------------------------------------------------- iskelet
KEMIK = [
    ("hips", (0, 0, 1.28), (0, -0.05, 1.48), None),
    ("spine", (0, -0.05, 1.48), (0, -0.2, 1.78), "hips"),
    ("chest", (0, -0.2, 1.78), (0, -0.38, 2.02), "spine"),
    ("neck", (0, -0.4, 2.03), (0, -0.64, 2.05), "chest"),
    ("head", (0, -0.64, 2.05), (0, -0.88, 2.22), "neck"),
]
for T, x in (("L", 1), ("R", -1)):
    KEMIK += [
        (f"upperarm.{T}", X(OMUZ, x), X(DIRSEK, x), "chest"),
        (f"forearm.{T}", X(DIRSEK, x), X(BILEK, x), f"upperarm.{T}"),
        (f"hand.{T}", X(BILEK, x), X((0.47, -0.48, 0.38), x), f"forearm.{T}"),
        (f"thigh.{T}", X(KALCA, x), X(DIZ, x), "hips"),
        (f"shin.{T}", X(DIZ, x), X(AYAK_B, x), f"thigh.{T}"),
        (f"foot.{T}", X(AYAK_B, x), X((0.19, -0.3, 0.03), x), f"shin.{T}"),
    ]
arm = iskelet(KEMIK)

# deri: modifier'ları uygula ve boya; sonra hepsini birleştir
bpy.ops.object.select_all(action="DESELECT")
govde_mesh.select_set(True)
bpy.context.view_layer.objects.active = govde_mesh
for md in list(govde_mesh.modifiers):
    bpy.ops.object.modifier_apply(modifier=md.name)
boya(govde_mesh, deri_boya)
print("deri üçgen:", sum(len(p.vertices) - 2 for p in govde_mesh.data.polygons))

govde = birlestir_ve_bagla(arm, "Kuf")
sg = isaretler(arm)


def ileri(k, a):
    return (sg[k] * a, 0, 0)


def kivrim(t, n=3):
    """Düzensiz ama döngüsel seğirme sinyali."""
    return sum(math.sin(2 * math.pi * (k + 1) * t + k * 1.7) / (k + 1) for k in range(n))


def yuru(t):
    p = {}
    for T, faz in (("L", 0.0), ("R", 0.5)):
        u = s(t + faz)
        sal = max(0.0, c(t + faz))
        p[f"thigh.{T}"] = {"rot": ileri(f"thigh.{T}", 0.42 * u)}
        p[f"shin.{T}"] = {"rot": ileri(f"shin.{T}", -(0.1 + 0.7 * sal))}
        p[f"upperarm.{T}"] = {"rot": ileri(f"upperarm.{T}", 0.2 - 0.35 * u)}
        p[f"forearm.{T}"] = {"rot": ileri(f"forearm.{T}", 0.12 + 0.25 * max(0.0, -u))}
        p[f"hand.{T}"] = {"rot": ileri(f"hand.{T}", -0.2 * u)}
    yalpa = s(t)
    p["hips"] = {"loc": (0, 0.05 * (1 - abs(s(t))), 0), "rot": (0, 0.1 * yalpa, 0.06 * yalpa)}
    p["spine"] = {"rot": (ileri("spine", 0.04)[0], 0, -0.05 * yalpa)}
    p["chest"] = {"rot": (ileri("chest", 0.06 + 0.05 * abs(yalpa))[0], -0.12 * yalpa, -0.08 * yalpa)}
    p["neck"] = {"rot": ileri("neck", -0.1)}
    p["head"] = {"rot": (ileri("head", 0.06 * kivrim(t))[0], 0.06 * kivrim(t + 0.3), 0.12 * s(t + 0.2))}
    return p


def bekle(t):
    nefes = s(2 * t)
    egik = 0.3 * s(t)                            # kafayı yavaşça yana yatırır
    segir = 0.25 if 0.62 < t < 0.66 else 0.0    # ani seğirme
    p = {
        "hips": {"loc": (0, -0.01 + 0.012 * nefes, 0)},
        "spine": {"rot": ileri("spine", 0.03 * nefes)},
        "chest": {"rot": (ileri("chest", 0.05 * nefes)[0], 0.05 * s(t), 0)},
        "neck": {"rot": ileri("neck", -0.05)},
        "head": {"rot": (ileri("head", segir)[0], 0.08 * s(t + 0.25), egik)},
    }
    for T, faz in (("L", 0.0), ("R", 0.37)):
        p[f"upperarm.{T}"] = {"rot": ileri(f"upperarm.{T}", 0.08 + 0.06 * s(t + faz))}
        p[f"forearm.{T}"] = {"rot": ileri(f"forearm.{T}", 0.12 + 0.05 * s(t + faz + 0.2))}
        p[f"hand.{T}"] = {"rot": ileri(f"hand.{T}", 0.1 * s(2 * t + faz))}
        p[f"thigh.{T}"] = {"rot": ileri(f"thigh.{T}", 0.05)}
        p[f"shin.{T}"] = {"rot": ileri(f"shin.{T}", -0.08)}
    return p


a_walk = aksiyon(arm, "walk", 30, yuru)
a_idle = aksiyon(arm, "idle", 96, bekle)
nla_hazirla(arm, [a_walk, a_idle])

if __name__ == "__main__":
    cikti = sys.argv[1] if len(sys.argv) > 1 else os.path.join(KOK, "oyun", "modeller", "canavar.glb")
    disa_aktar(cikti, os.path.join(KOK, "blender", "canavar.blend"))
    deri_rengi_duzelt(cikti, "deri", DERI_RENK)
    print("yazildi:", cikti, "üçgen:", sum(len(p.vertices) - 2 for p in govde.data.polygons))
