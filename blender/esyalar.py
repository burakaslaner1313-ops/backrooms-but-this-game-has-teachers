"""Katmanlara özel eşyalar -> kaynak/modeller/esyalar.bin (tek dosyada, her eşya bir obje).
Yön: sırtı y=0 duvarına dayalı, -Y'ye (odaya) uzanır, z yukarı. Oyunda +Z odaya bakar.
Çalıştır:  python3 blender/esyalar.py
"""
import math
import os
import random
import sys
YOL = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, YOL)
from ortak import *  # noqa
import ortak
import bpy
import bmesh
from mathutils import Vector, Matrix

yeni_sahne()
R = random.Random(4)
P = math.pi
# ad önekleri oyunda dokuyu seçer: m_ metal, a_ ahşap, k_ kumaş/karton, p_ plastik, i_ ışıklı, c_ cam/ıslak
RENK = {
    "m_gri": ("#7d8084", .45, .8), "m_koyu": ("#2c2e31", .5, .7), "m_krom": ("#c9ccd0", .18, 1), "m_pas": ("#7a4526", .85, .4), "m_mavi": ("#2f5f86", .5, .3), "m_turuncu": ("#c4611c", .5, .3),
    "m_beyaz": ("#d6d8d2", .45, .1), "m_pirinc": ("#a8843c", .3, .9), "m_yesil": ("#4c6b52", .5, .3), "m_kirmizi": ("#8e1f1a", .45, .3),
    "a_acik": ("#a98457", .6, 0), "a_koyu": ("#4b2f1e", .5, 0), "k_karton": ("#a97f50", .95, 0), "k_bant": ("#c9b184", .6, 0), "k_carsaf": ("#cfd3ca", .95, 0), "k_perde": ("#7fa196", .95, 0), "k_yesil": ("#4a5a40", .95, 0), "k_kir": ("#5b1410", .7, 0),
    "k_saman": ("#8f7a55", 1, 0), "p_bej": ("#c3b899", .55, 0), "p_koyu": ("#1d1e20", .45, 0), "p_beyaz": ("#e2e2dc", .4, 0), "p_turuncu": ("#e0591a", .5, 0), "p_kirmizi": ("#b3221e", .4, 0), "p_mavi": ("#2a66a8", .4, 0), "p_sari": ("#e2a91b", .4, 0.1),
    "k_lastik": ("#141414", .9, 0), "k_toprak": ("#30231a", 1, 0), "k_bitki": ("#6d6331", .9, 0), "c_et": ("#3d100f", .3, 0), "c_kemik": ("#c4b393", .4, 0), "c_cam": ("#20282c", .06, 0), "c_goz": ("#a89f8b", .1, 0), "c_iris": ("#7a1410", .08, 0), "c_bebek": ("#050303", .05, 0),
}
ISIK = {"i_ekran": ("#7fd0a0", 1.6), "i_mavi": ("#8fb8ff", 1.5), "i_far": ("#ffe2a8", 5.0), "i_ampul": ("#ff9a45", 4.5), "i_kirmizi": ("#ff2a18", 4.0), "i_yesil": ("#38ff6a", 3.0)}


def M(ad):
    if ad in ISIK:
        r, g = ISIK[ad]
        return mat(ad, srgb(r), .4, 0, srgb(r), g)
    r, p, m = RENK[ad]
    return mat(ad, srgb(r), p, m)


def K(x, y, z, sx, sy, sz, m, don=(0, 0, 0), b=0.008):
    b = min(b, min(sx, sy, sz) * 0.4)
    ob = kutu("k", (x, y, z), (sx, sy, sz), M(m), "x", don)
    if b > 0.001:                       # ölçek uygulanmadan pah bozulur
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        md = ob.modifiers.new("b", "BEVEL")
        md.width = b
        md.segments = 1
    return ob


def S(a, b, r, m, r2=None, seg=14):
    ob = silindir("s", a, b, r, r if r2 is None else r2, M(m), "x", seg=seg)
    for q in ob.data.polygons:
        q.use_smooth = len(q.vertices) == 4
    return ob


def E(x, y, z, sx, sy, sz, m, seg=16, hal=10, don=(0, 0, 0)):
    return kure("e", (x, y, z), (sx, sy, sz), M(m), "x", don, seg=seg, hal=hal)


def T(nok, r, m, seg=10, uc=None):
    """noktalardan geçen boru (yumuşak dönüşlü)"""
    cu = bpy.data.curves.new("t", "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = r
    cu.bevel_resolution = max(1, seg // 4)
    cu.use_fill_caps = True
    sp = cu.splines.new("NURBS")
    sp.points.add(len(nok) - 1)
    for i, q in enumerate(nok):
        sp.points[i].co = (*q, 1)
        if uc is not None:
            sp.points[i].radius = 1 + (uc - 1) * i / (len(nok) - 1)
    sp.use_endpoint_u = True
    sp.order_u = 3
    sp.resolution_u = 5
    ob = bpy.data.objects.new("t", cu)
    bpy.context.collection.objects.link(ob)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.convert(target="MESH")
    ob = bpy.context.active_object
    ob.data.materials.clear()
    ob.data.materials.append(M(m))
    for q in ob.data.polygons:
        q.use_smooth = True
    ortak.PARCALAR.append((ob, "x"))
    return ob


HEPSI = []


def bitir(ad):
    obs = [o for o, _ in ortak.PARCALAR]
    ortak.PARCALAR.clear()
    dg = bpy.context.evaluated_depsgraph_get()
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    o = bpy.context.active_object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    sinir = {"et_kok": 3200, "goz": 800, "goz_cukuru": 1000, "kazan": 2600, "perde": 1800, "zincir": 700, "ortulu_yatak": 2400}.get(ad, 99999)
    if n > sinir:                       # sık tekrarlanan parçalar telefonda da akıcı kalsın
        md = o.modifiers.new("d", "DECIMATE")
        md.ratio = sinir / n
        bpy.ops.object.modifier_apply(modifier="d")
    o.name = ad
    o.data.name = ad
    HEPSI.append(o)
    d = o.dimensions
    print("%-14s %5d üçgen  %.2f x %.2f x %.2f" % (ad, sum(len(p.vertices) - 2 for p in o.data.polygons), d.x, d.y, d.z))


def koli(x, y, z, s, h, a=0.0, m="k_karton"):
    c, q = math.cos(a), math.sin(a)
    K(x, y, z + h / 2, s, s * .8, h, m, (0, 0, a), .006)
    K(x, y, z + h + .001, s * .16, s * .81, .004, "k_bant", (0, 0, a), 0)
    K(x - q * -s * .4, y - c * s * .4, z + h * .82, s * .16, .006, h * .36, "k_bant", (0, 0, a), 0)


# ================================================================ 1 sarı odalar
def sandalye(z, dx=0., a=0., y0=-.35):
    for x in (-.18, .18):
        for y in (-.17, .17):
            S((dx + x, y0 + y, z), (dx + x * .92, y0 + y * .92, z + .44), .011, "m_krom", seg=8)
        S((dx + x, y0 + .17, z + .44), (dx + x, y0 + .23, z + .84), .011, "m_krom", seg=8)
    K(dx, y0, z + .45, .42, .4, .025, "p_turuncu", (0, 0, a), .01)
    K(dx, y0 + .215, z + .74, .4, .022, .2, "p_turuncu", (.12, 0, a), .01)


for i in range(5):
    sandalye(i * .085, (i % 2) * .012, 0, -.36 + i * -.012)
bitir("sandalye_yigini")
K(0, -.35, .62, .74, .5, .04, "a_koyu"); K(0, -.35, .2, .74, .5, .03, "a_koyu")
for x in (-.35, .35):
    for y in (-.13, -.57):
        S((x, y, .06), (x, y, 1.0 if y > -.3 else .62), .014, "m_koyu", seg=8); E(x, y, .035, .06, .03, .07, "k_lastik", 10, 6)
K(0, -.33, .9, .62, .46, .5, "p_koyu", b=.03); K(0, -.12, .9, .4, .12, .34, "p_koyu", b=.03)
K(-.05, -.562, .92, .46, .01, .36, "i_ekran", b=.004); K(.245, -.562, .92, .07, .01, .4, "m_gri")
for z in (1.03, .97): S((.245, -.565, z), (.245, -.585, z), .018, "p_koyu", seg=10)
for x in (-1, 1): S((0, -.33, 1.14), (.22 * x, -.3, 1.5), .004, "m_krom", seg=6)
bitir("televizyon")
S((0, -.3, 0), (0, -.3, .32), .15, "p_bej", .19); S((0, -.3, .3), (0, -.3, .31), .175, "k_toprak")
for i in range(9):
    a = i * 2.4; h = .5 + .5 * R.random(); e = .25 + .25 * R.random()
    T([(0, -.3, .3), (math.cos(a) * e * .4, -.3 + math.sin(a) * e * .3, .3 + h * .8), (math.cos(a) * e, -.3 + math.sin(a) * min(e, .26), .3 + h * (.8 if i % 2 else 1)), (math.cos(a) * e * 1.3, -.3 + math.sin(a) * min(e, .26) * 1.1, .3 + h * .55)], .006, "k_bitki", 6)
    E(math.cos(a) * e * 1.2, -.3 + math.sin(a) * min(e, .26), .3 + h * .62, .06, .015, .26, "k_bitki", 8, 6, (.4 * math.sin(a), .5 * math.cos(a), a))
bitir("kuru_bitki")

# ================================================================ 2 beton depo
for x in (-1.25, 1.25):
    for y in (-.06, -.76):
        K(x, y, 1.35, .06, .06, 2.7, "m_mavi")
    for i in range(5):
        S((x, -.06, .3 + i * .5), (x, -.76, .3 + (i + (1 if i % 2 else 0)) * .5), .012, "m_mavi", seg=6)
for z in (.32, 1.2, 2.1):
    for y in (-.05, -.77): K(0, y, z - .05, 2.5, .04, .1, "m_turuncu")
    K(0, -.41, z + .01, 2.46, .72, .025, "a_acik")
for z in (.335, 1.215, 2.115):
    x = -1.05
    while x < .95:
        s = R.uniform(.34, .55); h = R.uniform(.24, .55)
        if R.random() < .82: koli(x + s / 2, -.4, z, s, h, R.uniform(-.12, .12))
        x += s + R.uniform(.03, .2)
bitir("raf")
def varil(x, y, m, yat=False):
    if yat:
        S((x - .44, y, .3), (x + .44, y, .3), .29, m, seg=24)
        for d in (-.43, -.15, .15, .43): S((x + d - .012, y, .3), (x + d + .012, y, .3), .302, m, seg=24)
    else:
        S((x, y, 0), (x, y, .88), .29, m, seg=24)
        for z in (.012, .3, .58, .87): S((x, y, z - .012), (x, y, z + .012), .302, m, seg=24)
        S((x + .13, y, .88), (x + .13, y, .9), .035, "m_koyu", seg=10)
varil(-.62, -.35, "m_mavi"); varil(.02, -.33, "m_pas"); varil(.35, -.88, "m_turuncu"); bitir("variller")
for dx, dz in ((0, 0), (0, .15), (0, .3)):
    for i in range(6): K(-.5 + i * .2, -.55, dz + .13, .13, .95, .02, "a_acik", b=.003)
    for y in (-.12, -.55, -.98): K(0, y, dz + .07, 1.13, .09, .1, "a_acik", b=.003)
koli(-.25, -.6, .44, .56, .42, .1); koli(.33, -.5, .44, .44, .34, -.2); koli(-.1, -.55, .86, .42, .3, .3)
bitir("palet")

# ================================================================ 3 borular
S((0, -.62, .25), (0, -.62, 1.95), .52, "m_pas", seg=30); E(0, -.62, 1.95, 1.04, 1.04, .5, "m_pas", 30, 12); E(0, -.62, .25, 1.04, 1.04, .4, "m_pas", 30, 12)
for z in (.45, 1.1, 1.75):
    S((0, -.62, z - .03), (0, -.62, z + .03), .54, "m_koyu", seg=30)
    for i in range(14): E(math.sin(i * .449) * .545, -.62 - math.cos(i * .449) * .545, z, .035, .035, .035, "m_gri", 8, 5)
S((-.2, -1.1, 1.42), (-.2, -1.2, 1.42), .11, "m_pirinc", seg=20); S((-.2, -1.2, 1.42), (-.2, -1.205, 1.42), .095, "p_beyaz", seg=20); K(-.18, -1.21, 1.44, .07, .004, .008, "p_kirmizi", (0, -.7, 0), 0)
S((.2, -1.08, .85), (.2, -1.17, .85), .19, "m_koyu", seg=20); K(.2, -1.175, .85, .22, .01, .07, "i_ampul")
T([(0, -.62, 2.1), (0, -.62, 2.5), (.1, -.5, 2.66), (.8, -.3, 2.66), (1.0, -.3, 2.66)], .09, "m_gri", 14); T([(-.4, -.4, 1.9), (-.5, -.25, 2.3), (-.5, -.2, 2.7)], .06, "m_pas", 12)
for x in (-.35, .35):
    for y in (-.3, -.94): S((x, y, 0), (x, y, .35), .04, "m_koyu", seg=8)
bitir("kazan")
def flans(a, b, r, m):
    a, b = Vector(a), Vector(b); d = (b - a).normalized() * .025
    for q in (a + d, b - d): S(q - d, q + d, r * 1.55, m, seg=14)
for z, r, m in ((2.35, .09, "m_gri"), (2.12, .06, "m_pas"), (.35, .075, "m_pas")):
    S((-1.95, -.16, z), (1.95, -.16, z), r, m); flans((-1.95, -.16, z), (0, -.16, z), r, m); flans((0, -.16, z), (1.95, -.16, z), r, m)
    for x in (-1.2, 1.2): K(x, -.08, z, .05, .16, .22, "m_koyu")
T([(.6, -.16, 2.12), (.6, -.24, 1.7), (.6, -.2, 1.2), (.6, -.16, .5), (.6, -.16, .35)], .035, "m_pirinc")
S((-.7, -.16, .35), (-.7, -.16, 2.35), .05, "m_gri"); S((-.7, -.2, 1.35), (-.7, -.34, 1.35), .018, "m_koyu", seg=8)
for i in range(10):
    a, b = i * P / 5, (i + 1) * P / 5
    S((-.7 + .13 * math.sin(a), -.34, 1.35 + .13 * math.cos(a)), (-.7 + .13 * math.sin(b), -.34, 1.35 + .13 * math.cos(b)), .014, "m_kirmizi", seg=8)
for a in (0, P / 2): S((-.7 - .13 * math.cos(a), -.34, 1.35 - .13 * math.sin(a)), (-.7 + .13 * math.cos(a), -.34, 1.35 + .13 * math.sin(a)), .01, "m_kirmizi", seg=6)
bitir("boru_duvar")
for y, z, r, m in ((-.5, -.16, .11, "m_gri"), (-.8, -.12, .07, "m_pas"), (-1.0, -.1, .045, "m_pirinc")):
    S((-2.0, y, z), (2.0, y, z), r, m); flans((-2.0, y, z), (2.0, y, z), r, m)
for x in (-1.3, 1.3): K(x, -.75, -.3, .04, .8, .03, "m_koyu"); K(x, -.4, -.15, .03, .03, .3, "m_koyu"); K(x, -1.12, -.15, .03, .03, .3, "m_koyu")
bitir("boru_tavan")

# ================================================================ 4 ofis
def ekran(x, y, z, a=0.):
    K(x, y, z + .2, .4, .34, .36, "p_bej", (0, 0, a), .03); K(x, y + .14, z + .19, .28, .2, .26, "p_bej", (0, 0, a), .03)
    K(x + math.sin(a) * .172, y - math.cos(a) * .172, z + .215, .31, .008, .235, "i_ekran", (0, 0, a), .003); K(x, y, z + .01, .26, .24, .03, "p_bej", (0, 0, a))
K(0, -.42, .73, 1.6, .78, .035, "a_acik"); K(.55, -.42, .36, .42, .7, .7, "m_gri")
for z in (.14, .37, .6): K(.55, -.775, z, .38, .012, .2, "m_gri"); K(.55, -.79, z + .04, .12, .02, .015, "m_krom")
K(-.77, -.42, .36, .035, .7, .7, "a_acik"); K(-.1, -.06, .5, 1.3, .02, .42, "a_acik")
ekran(-.2, -.32, .75, .12); K(-.22, -.64, .76, .42, .15, .025, "p_bej")
for i in range(4): K(-.22, -.69 + i * .032, .776, .38, .022, .008, "p_beyaz", b=0)
K(.13, -.64, .765, .06, .1, .03, "p_bej"); K(.5, -.4, .77, .22, .3, .04, "k_carsaf", (0, 0, .2)); K(.49, -.41, .8, .21, .29, .02, "k_bant", (0, 0, -.1))
S((-.6, -.55, .75), (-.6, -.55, .85), .04, "p_kirmizi", seg=14); T([(-.55, -.2, .75), (-.55, -.2, 1.05), (-.55, -.28, 1.17), (-.55, -.4, 1.12)], .008, "m_koyu", 6); S((-.55, -.38, 1.14), (-.55, -.44, 1.05), .03, "m_yesil", .08)
# sandalye
S((-.2, -1.05, .1), (-.2, -1.05, .44), .025, "m_koyu", seg=8); K(-.2, -1.05, .47, .46, .44, .07, "k_yesil", (0, 0, .5), .03); K(-.36, -1.24, .8, .42, .06, .45, "k_yesil", (0, 0, 2.2), .03)
for i in range(5): a = i * P * .4; S((-.2, -1.05, .1), (-.2 + math.cos(a) * .27, -1.05 + math.sin(a) * .27, .05), .016, "m_koyu", seg=6); E(-.2 + math.cos(a) * .27, -1.05 + math.sin(a) * .27, .03, .05, .05, .06, "k_lastik", 8, 6)
bitir("calisma_masasi")
K(0, -.33, .45, .62, .6, .9, "p_bej", b=.02); K(0, -.33, .98, .6, .56, .15, "p_bej", b=.03); K(0, -.32, 1.075, .56, .5, .035, "p_koyu", (.05, 0, 0), .01)
K(-.12, -.62, .98, .3, .05, .1, "p_koyu", (-.5, 0, 0)); K(-.14, -.645, 1.0, .16, .01, .05, "i_yesil", (-.5, 0, 0), 0); K(.42, -.33, .78, .24, .4, .025, "p_bej", (0, .3, 0)); K(.4, -.33, .81, .2, .3, .02, "k_carsaf", (0, .3, 0))
for z in (.2, .45): K(0, -.635, z, .56, .012, .22, "p_bej"); K(0, -.648, z + .06, .2, .02, .02, "p_koyu")
bitir("fotokopi")
for x in (-.8, .8): K(x, -.03, .75, .05, .05, 1.5, "m_gri")
K(0, -.03, .8, 1.56, .04, 1.32, "k_perde"); K(0, -.03, 1.48, 1.64, .055, .04, "m_gri"); K(.8, -.6, .75, .04, 1.16, 1.5, "k_perde")
for x, z, m in ((-.4, 1.1, "k_bant"), (-.15, 1.2, "k_carsaf"), (.2, 1.05, "p_sari"), (.45, 1.18, "k_carsaf")): K(x, -.054, z, .14, .004, .17, m, (0, R.uniform(-.1, .1), 0), 0)
bitir("bolme")

# ================================================================ 5 kırmızı koridorlar
def cerceve(w, h, z, t=.07, m="m_pirinc"):
    for x in (-1, 1): K(x * (w + t) / 2, -.03, z, t, .05, h + 2 * t, m, b=.015)
    for q in (-1, 1): K(0, -.03, z + q * (h + t) / 2, w + 2 * t, .05, t, m, b=.015)
for no in range(3):
    cerceve(.62, .84, 1.6); K(0, -.015, 1.6, .64, .02, .86, "a_koyu", b=0)
    E(0, -.03, 1.4, .46, .03, .42, "p_koyu", 20, 10); E(0, -.034, 1.72, .22, .03, .3, "k_saman" if no != 1 else "k_carsaf", 20, 12)
    S((0, -.034, 1.52), (0, -.034, 1.62), .045, "k_saman" if no != 1 else "k_carsaf", seg=12)
    if no == 0:                                                              # gözleri oyulmuş
        for x in (-.045, .045): E(x, -.046, 1.74, .045, .012, .06, "c_bebek", 12, 8); T([(x, -.052, 1.71), (x * 1.1, -.052, 1.6), (x * 1.05, -.05, 1.5)], .004, "k_kir", 6)
    elif no == 2:                                                            # fazla geniş gülümseme
        for x in (-.045, .045): E(x, -.046, 1.755, .025, .012, .025, "c_bebek", 10, 6)
        T([(-.085, -.05, 1.7), (-.04, -.054, 1.64), (.04, -.054, 1.64), (.085, -.05, 1.7)], .007, "c_bebek", 6)
    bitir(f"tablo{no}")
K(0, -.02, 1.75, .12, .03, .3, "m_pirinc", b=.012); T([(0, -.03, 1.68), (0, -.16, 1.64), (0, -.2, 1.72), (0, -.2, 1.78)], .01, "m_pirinc", 8); S((0, -.2, 1.77), (0, -.2, 1.79), .05, "m_pirinc", seg=14); S((0, -.2, 1.79), (0, -.2, 1.86), .016, "k_carsaf", seg=10); E(0, -.2, 1.895, .03, .03, .07, "i_ampul", 10, 8)
bitir("aplik")
K(0, -.26, 1.05, .52, .42, 1.55, "a_koyu", b=.02); K(0, -.26, .14, .6, .48, .28, "a_koyu", b=.03); K(0, -.26, 1.98, .6, .48, .4, "a_koyu", b=.03); K(0, -.26, 2.22, .5, .4, .1, "a_koyu", b=.04)
S((0, -.49, 1.98), (0, -.51, 1.98), .16, "k_carsaf", seg=28)
for i in range(12): a = i * P / 6; K(math.sin(a) * .13, -.515, 1.98 + math.cos(a) * .13, .008, .004, .03, "p_koyu", (0, a, 0), 0)
K(.035, -.52, 1.985, .008, .004, .09, "p_koyu", (0, 1.9, 0), 0); K(-.01, -.52, 2.03, .006, .004, .12, "p_koyu", (0, -.15, 0), 0)
K(0, -.468, 1.05, .34, .01, 1.2, "c_cam"); S((.03, -.485, 1.55), (.06, -.485, .85), .006, "m_pirinc", seg=6); S((.06, -.48, .82), (.06, -.5, .82), .075, "m_pirinc", seg=18)
bitir("ayakli_saat")
K(0, -.2, .8, 1.1, .36, .04, "a_koyu", b=.012); K(0, -.2, .7, 1.0, .3, .14, "a_koyu")
for x in (-.48, .48):
    for y in (-.06, -.33): T([(x, y, .68), (x * 1.06, y * 1.05, .45), (x * .95, y, .2), (x * 1.05, y * 1.05, 0)], .022, "a_koyu", 8)
S((-.25, -.2, .82), (-.25, -.2, 1.05), .05, "k_kir", .075); 
for i in range(6): a = i * 1.05; T([(-.25, -.2, 1.0), (-.25 + .08 * math.cos(a), -.2 + .06 * math.sin(a), 1.2), (-.25 + .17 * math.cos(a), -.2 + .1 * math.sin(a), 1.3 - .05 * (i % 3))], .004, "k_bitki", 6); E(-.25 + .17 * math.cos(a), -.2 + .1 * math.sin(a), 1.3 - .05 * (i % 3), .05, .05, .05, "k_kir", 8, 6)
K(.25, -.2, .83, .16, .16, .03, "p_koyu"); T([(.16, -.2, .87), (.2, -.2, .93), (.3, -.2, .93), (.34, -.2, .87)], .02, "p_koyu", 8); S((.25, -.2, .84), (.25, -.2, .88), .06, "p_koyu", .04)
bitir("konsol")

# ================================================================ 6 havuz odaları
for x in (-.32, .32):
    T([(x, -.45, 0), (x, -.45, .6), (x, -.4, .95), (x, -.2, .98), (x, -.12, .8), (x, -.12, 0)], .022, "m_krom", 10)
for z in (.2, .45, .7): K(0, -.45, z, .62, .09, .025, "p_beyaz")
bitir("havuz_merdiveni")
for i in range(16):
    t = i / 15; x = -.95 + 1.9 * t; z = .34 + max(0, t - .62) * 1.35
    K(x, -.4, z, .09, .6, .02, "p_beyaz", (0, -.93 if t > .62 else 0, 0), .006)
for y in (-.11, -.69):
    T([(-1.0, y, .32), (0, y, .32), (.25, y, .32), (.6, y, .55), (.98, y, .85)], .02, "m_beyaz", 8)
    for x in (-.8, .3): S((x, y, .32), (x, y, 0), .016, "m_beyaz", seg=8)
bitir("sezlong")
bpy.ops.mesh.primitive_torus_add(major_radius=.36, minor_radius=.11, major_segments=36, minor_segments=14, location=(0, -.5, .12)); o = bpy.context.active_object; o.data.materials.append(M("p_kirmizi")); o.data.materials.append(M("p_beyaz"))
for q in o.data.polygons: q.use_smooth = True; q.material_index = int((math.atan2(q.center.y, q.center.x) + P) / (P / 4)) % 2
ortak.PARCALAR.append((o, "x")); bitir("simit")
for i in range(4):
    x = -.68 + i * .455; K(x, -.24, .95, .44, .46, 1.9, "m_mavi"); K(x, -.478, .95, .4, .015, 1.82, "m_mavi")
    for z in (1.6, 1.64, 1.68): K(x, -.488, z, .2, .006, .012, "p_koyu", b=0)
    K(x + .15, -.495, 1.0, .03, .03, .1, "m_krom")
bitir("soyunma_dolabi")

# ================================================================ 7 karanlık otopark: duvardan çıkan okul servisi
K(0, -.75, 1.42, 2.3, 1.7, 1.95, "p_sari", b=.12); K(0, -1.62, 1.72, 1.96, .03, .95, "c_cam", b=.02); K(0, -1.64, 1.72, .05, .03, .95, "p_koyu"); K(0, -1.62, 2.27, 1.5, .05, .16, "p_koyu")
K(0, -1.75, .92, 2.1, .3, .62, "p_sari", b=.08); K(0, -1.91, .95, 1.1, .03, .32, "p_koyu", b=.02)
for z in (.84, .9, .96, 1.02, 1.08): K(0, -1.925, z, 1.04, .02, .022, "m_krom", b=0)
for x in (-.82, .82): S((x, -1.89, .95), (x, -1.93, .95), .13, "m_krom", seg=22); S((x, -1.93, .95), (x, -1.945, .95), .105, "i_far" if x > 0 else "c_cam", seg=22); K(x, -1.9, .72, .2, .03, .07, "p_turuncu")
K(0, -1.95, .52, 2.34, .14, .2, "m_koyu", b=.03); K(0, -2.03, .54, .5, .01, .12, "p_beyaz", b=.004)
for x in (-1.02, 1.02):
    S((x - .13, -.85, .46), (x + .13, -.85, .46), .46, "k_lastik", seg=28); S((x - .135, -.85, .46), (x + .135, -.85, .46), .22, "m_gri", seg=20)
    K(x * 1.02, -.85, .97, .32, 1.16, .06, "p_koyu", b=.02); T([(x * 1.1, -1.5, 1.4), (x * 1.32, -1.8, 1.55), (x * 1.32, -1.85, 1.7)], .014, "m_koyu", 8); K(x * 1.32, -1.86, 1.72, .2, .05, .3, "p_koyu", b=.02)
for x in (-1.156, 1.156): K(x, -.55, 1.78, .012, 1.1, .6, "c_cam", b=0); K(x, -.75, 1.28, .014, 1.5, .06, "p_koyu", b=0)
for x in (-.75, -.45, .45, .75): S((x, -1.58, 2.42), (x, -1.63, 2.42), .055, "i_kirmizi" if x == .75 else "p_turuncu", seg=14)
bitir("servis")
for x, y, a in ((-.3, -.35, 0), (.25, -.5, .4)):
    K(x, y, .015, .36, .36, .03, "p_koyu", (0, 0, a)); S((x, y, .03), (x, y, .62), .13, "p_turuncu", .025, 20); S((x, y, .3), (x, y, .42), .0855, "p_beyaz", .064, 20)
bitir("koniler")
for i, (dx, dy) in enumerate(((0, 0), (.03, -.02), (-.02, .02), (.02, 0))):
    bpy.ops.mesh.primitive_torus_add(major_radius=.24, minor_radius=.095, major_segments=28, minor_segments=10, location=(dx, -.4 + dy, .1 + i * .185)); o = bpy.context.active_object; o.scale.z = 1.0; o.data.materials.append(M("k_lastik"))
    for q in o.data.polygons: q.use_smooth = True
    ortak.PARCALAR.append((o, "x"))
bitir("lastikler")

# ================================================================ 8 hastane
def yatak(orten=False):
    K(0, -1.05, .5, .86, 1.9, .05, "m_beyaz"); K(0, -1.05, .6, .84, 1.86, .15, "k_carsaf", b=.04); K(0, -.32, .72, .6, .36, .12, "k_carsaf", (.1, 0, 0), .05)
    for y in (-.1, -2.02):
        T([(-.42, y, .1), (-.42, y, .9 if y > -1 else .75), (-.36, y, 1.02 if y > -1 else .85), (.36, y, 1.02 if y > -1 else .85), (.42, y, .9 if y > -1 else .75), (.42, y, .1)], .02, "m_beyaz", 8)
        for x in (-.2, 0, .2): S((x, y, .5), (x, y, 1.0 if y > -1 else .83), .01, "m_beyaz", seg=6)
        for x in (-.42, .42): E(x, y, .06, .05, .1, .11, "k_lastik", 10, 6)
yatak(); K(.2, -1.3, .69, .5, 1.0, .03, "k_yesil", (0, 0, .15), .015); E(-.1, -1.2, .68, .34, .5, .015, "k_kir", 16, 6)
for x in (-.44, .44): K(x, -.9, .42, .02, .1, .02, "k_saman"); T([(x, -.9, .5), (x * 1.08, -.95, .4), (x * 1.05, -1.0, .2)], .014, "k_saman", 6)
bitir("hastane_yatagi")
yatak(); 
for y, w, h in ((-.38, .2, .2), (-.62, .4, .24), (-.95, .38, .26), (-1.3, .3, .2), (-1.6, .24, .17), (-1.85, .22, .24)): E(0, y, .7, w * 1.35, .5, h * 1.35, "k_carsaf", 18, 10)
K(0, -1.1, .69, .8, 1.75, .02, "k_carsaf", b=.01); T([(.28, -.95, .74), (.42, -1.0, .66), (.47, -1.02, .45), (.48, -1.03, .1)], .026, "c_et", 8, .5)
bitir("ortulu_yatak")
S((0, -.3, .05), (0, -.3, 1.9), .012, "m_krom", seg=10); T([(-.14, -.3, 1.86), (-.14, -.3, 1.92), (0, -.3, 1.92), (.14, -.3, 1.92), (.14, -.3, 1.86)], .007, "m_krom", 6)
for i in range(5): a = i * P * .4; S((0, -.3, .1), (math.cos(a) * .25, -.3 + math.sin(a) * .25, .05), .012, "m_krom", seg=6); E(math.cos(a) * .25, -.3 + math.sin(a) * .25, .03, .05, .05, .06, "k_lastik", 8, 5)
K(.14, -.3, 1.72, .13, .035, .22, "k_kir", b=.015); T([(.14, -.3, 1.6), (.14, -.33, 1.3), (.05, -.4, .9), (.12, -.38, .5), (.2, -.36, .2)], .004, "k_kir", 6)
bitir("serum")
for x in (-.29, .29):
    bpy.ops.mesh.primitive_torus_add(major_radius=.29, minor_radius=.016, major_segments=36, minor_segments=8, location=(x, -.38, .31), rotation=(0, P / 2, 0)); o = bpy.context.active_object; o.data.materials.append(M("k_lastik")); ortak.PARCALAR.append((o, "x"))
    for i in range(8): a = i * P / 4; S((x, -.38, .31), (x, -.38 + math.cos(a) * .28, .31 + math.sin(a) * .28), .003, "m_krom", seg=5)
    T([(x * .85, -.12, .98), (x * .85, -.2, .95), (x * .85, -.22, .5), (x * .85, -.3, .45), (x * .85, -.65, .45), (x * .85, -.78, .15)], .012, "m_krom", 8); K(x * .9, -.45, .68, .05, .32, .03, "p_koyu"); K(x * .7, -.84, .13, .16, .2, .015, "p_koyu", (.3, 0, 0)); E(x * .85, -.7, .07, .03, .14, .14, "k_lastik", 12, 8)
K(0, -.45, .47, .46, .42, .03, "k_yesil", b=.012); K(0, -.22, .72, .46, .03, .45, "k_yesil", (-.08, 0, 0), .012)
bitir("tekerlekli")
S((-1.0, -.9, 2.1), (1.0, -.9, 2.1), .015, "m_krom", seg=8)
for x in (-1.0, 1.0): S((x, -.9, 0), (x, -.9, 2.1), .015, "m_krom", seg=8); K(x, -.9, .02, .04, .5, .04, "m_krom")
bm = bmesh.new(); N, H = 90, 12; v = [[bm.verts.new((-.95 + 1.5 * i / N, -.9 + .045 * math.sin(i * .9) + .02 * math.sin(i * .37) * (1 - j / H), .25 + 1.83 * j / H)) for j in range(H + 1)] for i in range(N + 1)]
for i in range(N):
    for j in range(H):
        f = bm.faces.new((v[i][j], v[i + 1][j], v[i + 1][j + 1], v[i][j + 1])); f.smooth = True; g = bm.faces.new((v[i][j + 1], v[i + 1][j + 1], v[i + 1][j], v[i][j])) if False else None
me = bpy.data.meshes.new("p"); bm.to_mesh(me); o = bpy.data.objects.new("p", me); bpy.context.collection.objects.link(o); me.materials.append(M("k_perde")); md = o.modifiers.new("s", "SOLIDIFY"); md.thickness = .006; ortak.PARCALAR.append((o, "x"))
bitir("perde")

# ================================================================ 9 karanlık boşluk
def kok_dal(x, y, z, r, n, yon):
    q = Vector((x, y, z)); L = [tuple(q)]
    for i in range(n): q = q + yon * R.uniform(.18, .3) + Vector((R.uniform(-.12, .12), R.uniform(-.06, .04), R.uniform(-.08, .08))); q.y = min(q.y, -.03); L.append(tuple(q))
    T(L, r, "c_et", 8, .15)
for i in range(13): kok_dal(R.uniform(-.7, .7), -.04, 0 if i % 2 else 3.35, R.uniform(.04, .1), R.randint(5, 9), Vector((R.uniform(-.3, .3), 0, 1 if i % 2 else -1)))
for i in range(12): E(R.uniform(-.8, .8), -.03, R.uniform(.1, 3.2), R.uniform(.15, .4), R.uniform(.06, .2), R.uniform(.12, .4), "c_et", 14, 9)
bitir("et_kok")
for i in range(16):
    E(.015 * math.sin(i * 2.1), 0, -.05 - i * .075, .055 if i % 2 else .02, .02 if i % 2 else .055, .1, "m_pas", 10, 6)
T([(0, 0, -1.2), (0, 0, -1.4), (.07, 0, -1.5), (.12, 0, -1.4), (.12, 0, -1.33)], .016, "m_pas", 8, .4)
bitir("zincir")
for i in range(15): a = i * 2.4; q = R.uniform(.085, .17); s = R.uniform(.05, .13); E(math.cos(a) * q, -.02 - .25 * max(0, .13 - q), math.sin(a) * q * .8, s * 1.7, s * .8, s, "c_et", 12, 8, (0, R.uniform(0, 3), 0))
for i in range(7): a = i * .95; T([(math.cos(a) * .1, -.02, math.sin(a) * .08), (math.cos(a + .3) * .2, -.012, math.sin(a + .3) * .17), (math.cos(a + .2) * .34, -.004, math.sin(a + .2) * .3)], .014, "c_et", 6, .2)
E(0, 0, 0, .3, .12, .26, "c_et", 18, 10)
bitir("goz_cukuru")
E(0, 0, 0, .13, .13, .13, "c_goz", 22, 14); E(0, -.0375, 0, .07, .062, .07, "c_iris", 18, 10); E(0, -.0505, 0, .034, .043, .034, "c_bebek", 14, 8)
for i in range(7): a = i * .9; T([(math.cos(a) * .058, -.03, math.sin(a) * .058), (math.cos(a + .2) * .05, -.044, math.sin(a + .2) * .05), (math.cos(a) * .04, -.0535, math.sin(a) * .04)], .0011, "k_kir", 4)
bitir("goz")
for x in (-1, 1): 
    T([(x * .5, -.25, 0), (x * .5, -.25, 1.5), (x * .35, -.25, 1.9), (0, -.25, 2.05)], .02, "m_pas", 8)
for i in range(9):
    a = i * P / 4.5; S((math.cos(a) * .42, -.5 + math.sin(a) * .36, .1), (math.cos(a) * .42, -.5 + math.sin(a) * .36, 1.35), .013, "m_pas", seg=6)
for z in (.1, .72, 1.35): bpy.ops.mesh.primitive_torus_add(major_radius=.4, minor_radius=.018, major_segments=30, minor_segments=8, location=(0, -.5, z)); o = bpy.context.active_object; o.scale.x = 1.06; o.data.materials.append(M("m_pas")); ortak.PARCALAR.append((o, "x"))
for i in range(5): E(R.uniform(-.2, .2), -.5 + R.uniform(-.15, .15), .14, .1, .28, .06, "c_kemik", 10, 6, (0, 0, R.uniform(0, 3)))
E(.05, -.52, .23, .17, .21, .17, "c_kemik", 16, 10); E(.02, -.62, .23, .045, .03, .045, "c_bebek", 10, 6); E(.09, -.61, .23, .045, .03, .045, "c_bebek", 10, 6)
bitir("kafes")

for o in HEPSI: o.location = (0, 0, 0)
bpy.ops.object.select_all(action="DESELECT")
for o in HEPSI: o.select_set(True)
glb = "/tmp/esyalar.glb"
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_apply=True, export_texcoords=False, export_animations=False)
import shutil
shutil.copy(glb, os.path.join(YOL, "..", "kaynak", "modeller", "esyalar.bin"))
print("yazildi", len(HEPSI), os.path.getsize(glb) // 1024, "KB")
if "--gor" in sys.argv:
    sc = bpy.context.scene
    for i, o in enumerate(HEPSI): o.location = ((i % 8) * 2.9, (i // 8) * 6.0, 1.6 if o.name in ("goz", "goz_cukuru") else 2.6 if o.name in ("zincir", "boru_tavan") else 0); o.rotation_euler.z = -.45
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[1].default_value = .8
    bpy.ops.object.light_add(type="SUN", rotation=(.7, .3, .4)); bpy.context.active_object.data.energy = 2.5
    sc.render.engine = "CYCLES"; sc.cycles.samples = 12; sc.cycles.use_denoising = True; sc.render.resolution_x = 1900; sc.render.resolution_y = 260; sc.view_settings.view_transform = "AgX"; sc.render.image_settings.file_format = "JPEG"
    c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(c); sc.camera = c; c.data.type = "ORTHO"; c.data.ortho_scale = 23.5; c.rotation_euler = (P / 2 - .06, 0, 0)
    for r in range((len(HEPSI) + 7) // 8):
        for i, o in enumerate(HEPSI): o.hide_render = i // 8 != r
        c.location = (10.1, r * 6 - 12, 2.0); sc.render.filepath = f"/home/claude/out/es{r}.jpg"; bpy.ops.render.render(write_still=True)
