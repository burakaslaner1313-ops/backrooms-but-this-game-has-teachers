"""karakter.glb: Tahir — kapüşonlu, sırt çantalı öğrenci (online modda diğer oyuncular).
Boy ~1.8 m. Animasyonlar: walk, idle.
Çalıştır:  python3 blender/karakter.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import *  # noqa: E402,F403

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

yeni_sahne()

TEN = mat("ten", srgb("#e2ae86"), 0.65)
SAC = mat("sac", srgb("#2b1c13"), 0.8)
GOZ = mat("goz", srgb("#1a120d"), 0.3)
DUDAK = mat("dudak", srgb("#a8584f"), 0.6)
SWEAT = mat("sweatshirt", srgb("#7c2432"), 0.85)
SWEAT_K = mat("sweatshirt_koyu", srgb("#561821"), 0.85)
IP = mat("ip", srgb("#ece7dc"), 0.7)
KOT = mat("kot", srgb("#33465f"), 0.9)
AYAKKABI = mat("ayakkabi", srgb("#e9e6df"), 0.6)
TABAN = mat("taban", srgb("#2a2a2c"), 0.8)
CANTA = mat("canta", srgb("#1f6d76"), 0.75)
CANTA_K = mat("canta_koyu", srgb("#13464c"), 0.8)

for T, x in (("L", 1), ("R", -1)):
    # bacaklar
    kutu(f"ayakkabi.{T}", (0.1 * x, -0.045, 0.055), (0.115, 0.27, 0.09), AYAKKABI, f"foot.{T}", bevel=0.035, bevel_seg=3)
    kutu(f"taban.{T}", (0.1 * x, -0.045, 0.014), (0.125, 0.285, 0.028), TABAN, f"foot.{T}", bevel=0.01)
    kutu(f"bagcik.{T}", (0.1 * x, -0.115, 0.1), (0.06, 0.1, 0.012), IP, f"foot.{T}", don=(0.35, 0, 0))
    silindir(f"incik.{T}", (0.1 * x, 0, 0.09), (0.1 * x, 0, 0.52), 0.072, 0.066, KOT, f"shin.{T}")
    kure(f"diz.{T}", (0.1 * x, 0, 0.52), (0.14, 0.15, 0.14), KOT, f"shin.{T}")
    silindir(f"uyluk.{T}", (0.1 * x, 0, 0.52), (0.1 * x, 0, 0.94), 0.07, 0.09, KOT, f"thigh.{T}")
    # kollar (sweatshirt kolu + manşet + el)
    kure(f"omuz.{T}", (0.225 * x, 0, 1.37), (0.15, 0.15, 0.15), SWEAT, f"upperarm.{T}")
    silindir(f"pazu.{T}", (0.235 * x, 0, 1.37), (0.265 * x, 0, 1.11), 0.062, 0.056, SWEAT, f"upperarm.{T}")
    kure(f"dirsek.{T}", (0.265 * x, 0, 1.11), (0.11, 0.11, 0.11), SWEAT, f"forearm.{T}")
    silindir(f"onkol.{T}", (0.265 * x, 0, 1.11), (0.28 * x, 0, 0.9), 0.055, 0.05, SWEAT, f"forearm.{T}")
    silindir(f"manset.{T}", (0.28 * x, 0, 0.92), (0.282 * x, 0, 0.87), 0.054, 0.052, SWEAT_K, f"forearm.{T}")
    kure(f"el.{T}", (0.285 * x, -0.005, 0.81), (0.07, 0.085, 0.12), TEN, f"hand.{T}")
    kure(f"basparmak.{T}", (0.27 * x, -0.04, 0.83), (0.03, 0.035, 0.06), TEN, f"hand.{T}")
    # çanta askıları
    kutu(f"aski_ust.{T}", (0.12 * x, 0.0, 1.445), (0.055, 0.25, 0.03), CANTA_K, "chest", bevel=0.008)
    kutu(f"aski_on.{T}", (0.125 * x, -0.122, 1.29), (0.05, 0.018, 0.27), CANTA_K, "chest", bevel=0.006)
    # kapüşon ipleri
    silindir(f"ip.{T}", (0.045 * x, -0.125, 1.43), (0.05 * x, -0.13, 1.28), 0.007, 0.007, IP, "chest", seg=6)
    kure(f"ip_ucu.{T}", (0.05 * x, -0.13, 1.275), (0.018, 0.018, 0.03), IP, "chest", seg=8, hal=6)
    # yüz
    kure(f"kulak.{T}", (0.113 * x, 0.005, 1.645), (0.035, 0.055, 0.07), TEN, "head", seg=10, hal=8)
    kure(f"goz.{T}", (0.046 * x, -0.112, 1.665), (0.034, 0.02, 0.042), GOZ, "head", seg=10, hal=8)
    kutu(f"kas.{T}", (0.047 * x, -0.117, 1.71), (0.052, 0.014, 0.013), SAC, "head", don=(0, -0.12 * x, 0), bevel=0.004)

# gövde
kutu("kalca", (0, 0, 0.97), (0.34, 0.2, 0.17), KOT, "hips", bevel=0.05, bevel_seg=3)
kutu("kemer", (0, 0, 1.05), (0.345, 0.205, 0.03), TABAN, "hips", bevel=0.01)
kutu("bel", (0, 0, 1.15), (0.37, 0.22, 0.24), SWEAT, "spine", bevel=0.07, bevel_seg=3)
kutu("sweat_etek", (0, 0, 1.05), (0.375, 0.225, 0.05), SWEAT_K, "spine", bevel=0.02, bevel_seg=2)
kutu("cep", (0, -0.112, 1.11), (0.22, 0.02, 0.1), SWEAT_K, "spine", bevel=0.008)
kutu("gogus", (0, 0, 1.33), (0.42, 0.235, 0.2), SWEAT, "chest", bevel=0.08, bevel_seg=3)
kure("kapuson", (0, 0.085, 1.455), (0.3, 0.17, 0.12), SWEAT_K, "chest")
silindir("boyun", (0, 0, 1.42), (0, 0, 1.55), 0.05, 0.048, TEN, "neck")
# çanta
kutu("canta", (0, 0.19, 1.22), (0.32, 0.14, 0.38), CANTA, "chest", bevel=0.05, bevel_seg=3)
kutu("canta_cep", (0, 0.265, 1.13), (0.24, 0.05, 0.16), CANTA_K, "chest", bevel=0.025, bevel_seg=2)
kutu("canta_tutamak", (0, 0.15, 1.425), (0.1, 0.03, 0.02), CANTA_K, "chest", bevel=0.006)
# kafa
kure("kafa", (0, 0, 1.65), (0.22, 0.235, 0.27), TEN, "head", seg=24, hal=16)
kure("burun", (0, -0.122, 1.625), (0.03, 0.035, 0.045), TEN, "head", seg=10, hal=8)
kutu("agiz", (0, -0.112, 1.58), (0.05, 0.012, 0.009), DUDAK, "head", bevel=0.003)
kure("sac", (0, 0.022, 1.705), (0.238, 0.25, 0.21), SAC, "head", seg=24, hal=14, displace=(0.012, 0.03))
kutu("perçem", (0.01, -0.1, 1.755), (0.21, 0.07, 0.06), SAC, "head", don=(0.45, 0, 0.05), bevel=0.02, bevel_seg=2)
kutu("ense_sac", (0, 0.07, 1.6), (0.2, 0.12, 0.1), SAC, "head", bevel=0.04, bevel_seg=2)

KEMIK = [
    ("hips", (0, 0, 0.94), (0, 0, 1.06), None),
    ("spine", (0, 0, 1.06), (0, 0, 1.24), "hips"),
    ("chest", (0, 0, 1.24), (0, 0, 1.42), "spine"),
    ("neck", (0, 0, 1.42), (0, 0, 1.53), "chest"),
    ("head", (0, 0, 1.53), (0, 0, 1.82), "neck"),
]
for T, x in (("L", 1), ("R", -1)):
    KEMIK += [
        (f"upperarm.{T}", (0.235 * x, 0, 1.37), (0.265 * x, 0, 1.11), "chest"),
        (f"forearm.{T}", (0.265 * x, 0, 1.11), (0.282 * x, 0, 0.88), f"upperarm.{T}"),
        (f"hand.{T}", (0.282 * x, 0, 0.88), (0.285 * x, 0, 0.74), f"forearm.{T}"),
        (f"thigh.{T}", (0.1 * x, 0, 0.94), (0.1 * x, 0, 0.52), "hips"),
        (f"shin.{T}", (0.1 * x, 0, 0.52), (0.1 * x, 0, 0.1), f"thigh.{T}"),
        (f"foot.{T}", (0.1 * x, 0, 0.1), (0.1 * x, -0.16, 0.03), f"shin.{T}"),
    ]
arm = iskelet(KEMIK)
govde = birlestir_ve_bagla(arm, "Tahir")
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

if __name__ == "__main__":
    cikti = sys.argv[1] if len(sys.argv) > 1 else os.path.join(KOK, "oyun", "modeller", "karakter.glb")
    disa_aktar(cikti, os.path.join(KOK, "blender", "karakter.blend"))
    print("yazildi:", cikti, "üçgen:", sum(len(p.vertices) - 2 for p in govde.data.polygons))
