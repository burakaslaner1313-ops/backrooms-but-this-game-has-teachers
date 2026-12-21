"""Blender model yardımcıları: parça ekleme, iskelet, rijit ağırlık, animasyon, glb dışa aktarma.

Bütün modeller Blender'ın Python modülüyle (bpy) koddan üretilir:
    python3 blender/karakter.py   ->  oyun/modeller/karakter.glb (+ .blend)
    python3 blender/canavar.py    ->  oyun/modeller/canavar.glb  (+ .blend)

Yön kuralı: model -Y'ye bakar (Blender önden görünüm). glTF'de bu +Z olur;
oyun (fx.gd load_model) modeli 180° çevirip -Z'ye baktırır.
"""
import math
import os
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

FPS = 24


# ------------------------------------------------------------------ sahne
def yeni_sahne():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = FPS
    return sc


# ------------------------------------------------------------------ malzeme
_MATS = {}


def mat(ad, renk, pürüz=0.7, metal=0.0, isik=None, isik_guc=0.0):
    """Principled BSDF malzeme. renk: (r,g,b) 0..1 (sRGB değil, doğrusal)."""
    if ad in _MATS:
        return _MATS[ad]
    m = bpy.data.materials.new(ad)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*renk, 1.0)
    b.inputs["Roughness"].default_value = pürüz
    b.inputs["Metallic"].default_value = metal
    if isik is not None:
        b.inputs["Emission Color"].default_value = (*isik, 1.0)
        b.inputs["Emission Strength"].default_value = isik_guc
    m.diffuse_color = (*renk, 1.0)
    _MATS[ad] = m
    return m


def srgb(h):
    """'#rrggbb' -> doğrusal renk."""
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


# ------------------------------------------------------------------ parçalar
PARCALAR = []   # (obje, kemik adı)


def _bitir(ob, malzeme, kemik, bevel=0.0, bevel_seg=2, subsurf=0, yumusak=True, displace=None):
    if bevel > 0:
        md = ob.modifiers.new("bevel", "BEVEL")
        md.width = bevel
        md.segments = bevel_seg
        md.limit_method = "NONE"
    if subsurf:
        md = ob.modifiers.new("subsurf", "SUBSURF")
        md.levels = subsurf
        md.render_levels = subsurf
    if displace:
        # (güç, desen boyutu): yüzeye yumru/pürüz verir
        guc, boyut = displace
        sub = ob.modifiers.new("disp_sub", "SUBSURF")   # yumru için yeterli yoğunluk
        sub.levels = 1
        sub.render_levels = 1
        tex = bpy.data.textures.new(f"tx_{ob.name}", "CLOUDS")
        tex.noise_scale = boyut
        tex.noise_depth = 1
        md = ob.modifiers.new("disp", "DISPLACE")
        md.texture = tex
        md.strength = guc
        md.mid_level = 0.5
        md.texture_coords = "GLOBAL"
    ob.data.materials.clear()
    ob.data.materials.append(malzeme)
    if yumusak:
        for p in ob.data.polygons:
            p.use_smooth = True
    PARCALAR.append((ob, kemik))
    return ob


def kutu(ad, merkez, boyut, malzeme, kemik, don=(0, 0, 0), **kw):
    bpy.ops.mesh.primitive_cube_add(size=1, location=merkez, rotation=don)
    ob = bpy.context.active_object
    ob.name = ad
    ob.scale = boyut
    kw.setdefault("yumusak", kw.get("bevel", 0) > 0 or kw.get("subsurf", 0) > 0)
    return _bitir(ob, malzeme, kemik, **kw)


def kure(ad, merkez, boyut, malzeme, kemik, don=(0, 0, 0), seg=16, hal=10, **kw):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=hal, radius=0.5, location=merkez, rotation=don)
    ob = bpy.context.active_object
    ob.name = ad
    ob.scale = boyut
    return _bitir(ob, malzeme, kemik, **kw)


def silindir(ad, a, b, r1, r2, malzeme, kemik, seg=12, **kw):
    """a noktasından b noktasına uzanan (konik olabilen) silindir."""
    a, b = Vector(a), Vector(b)
    v = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r1, radius2=r2, depth=v.length,
                                    location=(a + b) / 2)
    ob = bpy.context.active_object
    ob.name = ad
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(v.normalized())
    return _bitir(ob, malzeme, kemik, **kw)


def metaball_govde(ad, elemanlar, cozunurluk=0.02, esik=0.6):
    """elemanlar: [('BALL'|'CAPSULE'|'ELLIPSOID', merkez, yaricap, ekstra)] ->
    birbirine eriyen tek parça organik mesh. Yarıçaplar görünen yarıçaptır.
    CAPSULE: ekstra=(a, b) uç noktaları. ELLIPSOID: yaricap yok sayılır,
    ekstra=((yarı eksen x,y,z), (dönüş x,y,z))."""
    K = 1 / 0.575   # stiffness 2, eşik 0.6'da görünen yüzey yarıçapın ~0.575 katı
    mb = bpy.data.metaballs.new(ad)
    mb.resolution = cozunurluk
    mb.render_resolution = cozunurluk
    mb.threshold = esik
    ob = bpy.data.objects.new(ad, mb)
    bpy.context.collection.objects.link(ob)
    for tur, merkez, r, ek in elemanlar:
        e = mb.elements.new()
        e.radius = (r or 0.1) * K
        e.stiffness = 2.0
        if tur == "BALL":
            e.type = "BALL"
            e.co = merkez
        elif tur == "CAPSULE":
            a, b = Vector(ek[0]), Vector(ek[1])
            e.type = "CAPSULE"
            e.co = (a + b) / 2
            e.size_x = (b - a).length / 2
            e.rotation = Vector((1, 0, 0)).rotation_difference((b - a).normalized())
        elif tur == "ELLIPSOID":
            (sx, sy, sz), don = ek
            m = max(sx, sy, sz)
            e.radius = m * K
            e.type = "ELLIPSOID"
            e.co = merkez
            e.size_x, e.size_y, e.size_z = sx / m, sy / m, sz / m
            e.rotation = Euler(don).to_quaternion()
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.object.convert(target="MESH")
    me_ob = bpy.context.active_object
    me_ob.name = ad
    # metaball objesi bazen ayrı kalır: temizle
    for o in list(bpy.data.objects):
        if o.type == "META":
            bpy.data.objects.remove(o)
    return me_ob


def yakinlik_agirliklari(ob, arm_ob, us=6.0, pay=1.35):
    """Her köşeyi en yakın kemik parçalarına 1/d^us ile ağırlıklandırır (en yakın mesafenin
    'pay' katı içindeki kemikler). Isı ağırlığından daha öngörülebilir."""
    kemikler = []
    for b in arm_ob.data.bones:
        kemikler.append((b.name, arm_ob.matrix_world @ b.head_local, arm_ob.matrix_world @ b.tail_local))
    gruplar = {ad: ob.vertex_groups.new(name=ad) for ad, _, _ in kemikler}
    mw = ob.matrix_world
    for v in ob.data.vertices:
        p = mw @ v.co
        ds = []
        for ad, a, b in kemikler:
            ab = b - a
            t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
            ds.append(((p - (a + ab * t)).length + 1e-4, ad))
        ds.sort()
        dmin = ds[0][0]
        sec = [(d, ad) for d, ad in ds if d <= dmin * pay][:3]
        w = [(1.0 / d ** us, ad) for d, ad in sec]
        top = sum(x for x, _ in w)
        for x, ad in w:
            gruplar[ad].add([v.index], x / top, "REPLACE")


def yuzey(nokta, yon):
    """nokta'dan yon doğrultusunda ışın atar; şimdiye kadarki parçalara çarptığı yeri ve
    yüzey normalini döndürür (yoksa None)."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    yon = Vector(yon).normalized()
    ok, loc, nor, _i, _ob, _m = bpy.context.scene.ray_cast(dg, Vector(nokta) - yon * 2.0, yon)
    return (loc, nor) if ok else None


def yama(ad, nokta, yon, boyut, malzeme, kemik, gom=0.0, seg=12, hal=8, **kw):
    """Yüzeye yapışık yassı küre (leke, göz, diş kökü...). boyut=(en, boy, kalınlık):
    kalınlık yüzey normali doğrultusunda. gom: yüzeyin ne kadar içine gömüleceği."""
    h = yuzey(nokta, yon)
    if h is None:
        return None
    loc, nor = h
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=hal, radius=0.5, location=loc - nor * gom)
    ob = bpy.context.active_object
    ob.name = ad
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(nor)
    ob.scale = boyut
    return _bitir(ob, malzeme, kemik, **kw)


# ------------------------------------------------------------------ iskelet
def iskelet(kemikler):
    """kemikler: [(ad, bas, uc, ebeveyn)] -> armatür objesi."""
    arm = bpy.data.armatures.new("Iskelet")
    ob = bpy.data.objects.new("Iskelet", arm)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for ad, bas, uc, ebeveyn in kemikler:
        eb = arm.edit_bones.new(ad)
        eb.head = bas
        eb.tail = uc
        eb.roll = 0.0
        if ebeveyn:
            eb.parent = arm.edit_bones[ebeveyn]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def boya(ob, fn):
    """'Renk' köşe rengi katmanını fn(dünya_konumu, normal) -> (r,g,b) ile doldurur."""
    me = ob.data
    at = me.color_attributes.get("Renk") or me.color_attributes.new("Renk", "FLOAT_COLOR", "POINT")
    mw = ob.matrix_world
    nm = mw.to_3x3()
    for v in me.vertices:
        r, g, b = fn(mw @ v.co, (nm @ v.normal).normalized())
        at.data[v.index].color = (r, g, b, 1.0)


def birlestir_ve_bagla(arm_ob, ad="Govde"):
    """Bütün parçaların modifier'larını uygula, her parçayı kendi kemiğine %100 ağırlıkla
    bağla (kemik None ise yakınlık ağırlıkları), tek mesh yap ve armatüre parent et.
    Köşe rengi 'Renk' her parçada bulunur (boyanmamışsa beyaz = malzeme rengi aynen)."""
    obs = []
    for ob, kemik in PARCALAR:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        for md in list(ob.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if kemik is None:
            yakinlik_agirliklari(ob, arm_ob)
        elif callable(kemik):
            kemik(ob, arm_ob)          # özel ağırlık fonksiyonu
        else:
            vg = ob.vertex_groups.new(name=kemik)
            vg.add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")
        if ob.data.color_attributes.get("Renk") is None:
            boya(ob, lambda p, n: (1.0, 1.0, 1.0))
        obs.append(ob)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    govde = bpy.context.active_object
    govde.name = ad
    govde.data.name = ad
    md = govde.modifiers.new("Armature", "ARMATURE")
    md.object = arm_ob
    govde.parent = arm_ob
    PARCALAR.clear()
    return govde


# ------------------------------------------------------------------ animasyon
def _ileri_isaret(arm_ob, kemik):
    """Kemiği +X ekseninde döndürünce 'öne' mi gidiyor? +1 / -1."""
    pb = arm_ob.pose.bones[kemik]
    pb.rotation_mode = "XYZ"
    eski = pb.rotation_euler.copy()
    pb.rotation_euler = (0, 0, 0)
    bpy.context.view_layer.update()
    t0 = (arm_ob.matrix_world @ pb.tail).copy()
    pb.rotation_euler = (0.3, 0, 0)
    bpy.context.view_layer.update()
    t1 = (arm_ob.matrix_world @ pb.tail).copy()
    pb.rotation_euler = eski
    bpy.context.view_layer.update()
    d = t1 - t0
    # ileri = uç öne (-Y) ya da aşağı (-Z) gider (yatay kemiklerde başı öne eğmek)
    return 1.0 if (d.y + d.z) < 0 else -1.0


def isaretler(arm_ob):
    return {pb.name: _ileri_isaret(arm_ob, pb.name) for pb in arm_ob.pose.bones}


def aksiyon(arm_ob, ad, kare_sayisi, poz_fn):
    """poz_fn(t) -> {kemik: {'rot': (x,y,z), 'loc': (x,y,z)}}, t: 0..1 döngü fazı.
    Son kare ilk kareye eşit olur (kusursuz döngü)."""
    for pb in arm_ob.pose.bones:
        pb.rotation_mode = "XYZ"
    arm_ob.animation_data_create()
    act = bpy.data.actions.new(ad)
    act.use_fake_user = True
    arm_ob.animation_data.action = act
    for f in range(kare_sayisi + 1):
        t = (f % kare_sayisi) / kare_sayisi
        poz = poz_fn(t)
        for pb in arm_ob.pose.bones:
            d = poz.get(pb.name, {})
            pb.rotation_euler = d.get("rot", (0, 0, 0))
            pb.location = d.get("loc", (0, 0, 0))
            pb.keyframe_insert("rotation_euler", frame=f + 1)
            pb.keyframe_insert("location", frame=f + 1)
    act.frame_range = (1, kare_sayisi + 1)
    act.use_frame_range = True
    arm_ob.animation_data.action = None
    for pb in arm_ob.pose.bones:
        pb.rotation_euler = (0, 0, 0)
        pb.location = (0, 0, 0)
    return act


def nla_hazirla(arm_ob, aksiyonlar):
    """Her aksiyonu ayrı NLA izine koy (glTF dışa aktarıcı hepsini ayrı animasyon yazar)."""
    ad = arm_ob.animation_data
    for act in aksiyonlar:
        tr = ad.nla_tracks.new()
        tr.name = act.name
        st = tr.strips.new(act.name, 1, act)
        st.name = act.name
        tr.mute = True
    ad.action = None


# ------------------------------------------------------------------ dışa aktarma
def disa_aktar(yol_glb, yol_blend=None):
    os.makedirs(os.path.dirname(yol_glb), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=yol_glb,
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=True,
        export_frame_step=1,
        export_skins=True,
        export_morph=False,
        export_cameras=False,
        export_lights=False,
    )
    if yol_blend:
        os.makedirs(os.path.dirname(yol_blend), exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=yol_blend, compress=True)


def s(x):
    return math.sin(2 * math.pi * x)


def c(x):
    return math.cos(2 * math.pi * x)


def deri_rengi_duzelt(yol_glb, malzeme_adi, renk):
    """glb'de malzemenin baseColorFactor'ını renk yap: oyunda deri = renk x COLOR_0.
    (Blender dışa aktarıcısı Çarp düğümünü çözemeyip faktörü 1 bırakabiliyor.)"""
    import json
    import struct
    d = bytearray(open(yol_glb, "rb").read())
    jl, = struct.unpack_from("<I", d, 12)
    j = json.loads(bytes(d[20:20 + jl]))
    for m in j.get("materials", []):
        if m.get("name") == malzeme_adi:
            m.setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = [renk[0], renk[1], renk[2], 1.0]
            m["pbrMetallicRoughness"].pop("baseColorTexture", None)
    yeni = json.dumps(j, separators=(",", ":")).encode()
    yeni += b" " * ((4 - len(yeni) % 4) % 4)
    geri = bytes(d[20 + jl:])
    toplam = 12 + 8 + len(yeni) + len(geri)
    out = struct.pack("<4sII", b"glTF", 2, toplam) + struct.pack("<I4s", len(yeni), b"JSON") + yeni + geri
    open(yol_glb, "wb").write(out)
