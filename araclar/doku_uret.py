"""Oyunun bütün yüzey dokularını üretir (kusursuz döşenir). RGB=renk, A=pürüzlülük; _n = normal.
python3 araclar/doku_uret.py  ->  kaynak/dokular/*.webp
"""
import os, sys
import numpy as np, cv2
N = 1024
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "kaynak", "dokular")
os.makedirs(OUT, exist_ok=True)
R = np.random.default_rng(5)
Y, X = np.mgrid[0:N, 0:N].astype(np.float32) / N
F = np.fft.fftfreq(N) * N
FX, FY = np.meshgrid(F, F)
FR = np.sqrt(FX ** 2 + FY ** 2) + 1e-6


def gur(us=1.8, lo=2, hi=400, ax=1.0, ay=1.0):
    """Periyodik gürültü (0..1): 1/f^us, [lo,hi] frekans bandı, ax/ay yön uzatma."""
    fr = np.sqrt((FX * ax) ** 2 + (FY * ay) ** 2) + 1e-6
    s = np.fft.fft2(R.standard_normal((N, N))) * fr ** (-us) * (fr >= lo) * (fr <= hi)
    v = np.real(np.fft.ifft2(s))
    v = (v - v.mean()) / (v.std() + 1e-9)
    return np.clip(v * 0.18 + 0.5, 0, 1).astype(np.float32)


def yum(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def renk(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255


def karis(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[..., None]


def bulan(v, s):
    k = int(s * 4) | 1
    return cv2.GaussianBlur(np.pad(v, k, mode="wrap"), (0, 0), s)[k:-k, k:-k]


def catlak(n=7, kalin=1.2, dallan=0.3):
    im = np.zeros((N, N), np.float32)
    for _ in range(n):
        p = R.random(2) * N
        a = R.random() * 6.28
        for i in range(R.integers(120, 420)):
            a += R.normal() * 0.22
            q = p + np.array([np.cos(a), np.sin(a)]) * 3
            for dx in (-N, 0, N):
                for dy in (-N, 0, N):
                    cv2.line(im, (int(p[0] + dx), int(p[1] + dy)), (int(q[0] + dx), int(q[1] + dy)), 1.0, 1, cv2.LINE_AA)
            p = q % N
            if R.random() < 0.004 * dallan * 10:
                a += R.choice([-1, 1]) * 0.9
    return np.clip(bulan(im, kalin) * 1.8, 0, 1)


def kaydet(ad, col, h, rough, guc=3.0):
    col = np.clip(col, 0, 1)
    rough = np.clip(np.broadcast_to(rough, (N, N)), 0.04, 1)
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * guc
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * guc
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    a = np.dstack([col[..., ::-1], rough])
    cv2.imwrite(f"{OUT}/{ad}.webp", (a * 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 93])
    cv2.imwrite(f"{OUT}/{ad}_n.webp", ((n[..., ::-1] * 0.5 + 0.5) * 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 95])
    print(ad)


def karo(nx, ny, derz, kaydir=0.0):
    """nx x ny karo: (derz maskesi 0..1, karo kimliği rastgele değer, karo içi u,v)"""
    row = np.floor(Y * ny)
    u = (X * nx + kaydir * (row % 2)) % nx
    v = Y * ny
    fu, fv = u % 1, v % 1
    d = np.minimum(np.minimum(fu, 1 - fu) / nx, np.minimum(fv, 1 - fv) / ny) * N
    idr = R.random((64, 64)).astype(np.float32)[(np.floor(v).astype(int)) % 64, (np.floor(u).astype(int)) % 64]
    return 1 - yum(derz * 0.5, derz * 0.5 + 2.0, d), idr, fu, fv


ince, orta, iri = gur(0.6, 40, 500), gur(1.4, 6, 300), gur(2.2, 1, 40)
lif = gur(0.4, 60, 512)


def kagit(ad, zemin, koyu, motif, cizgi=16, damask=False):
    """Duvar kağıdı: dikey çizgi + tekrarlayan küçük motif, ek yerleri, su lekesi."""
    st = yum(0.42, 0.5, np.abs((X * cizgi) % 1 - 0.5)) * 0.5
    u, v = (X * cizgi) % 1 - 0.5, (Y * cizgi * 1.0 + 0.5 * (np.floor(X * cizgi) % 2)) % 1 - 0.5
    if damask:
        r = np.hypot(u * 1.5, v)
        th = np.arctan2(v, u * 1.5)
        m = yum(0.03, 0.0, np.abs(r - 0.27 - 0.09 * np.cos(4 * th))) + yum(0.13, 0.1, r * (1 + 0.35 * np.cos(8 * th)))
    else:
        m = yum(0.05, 0.02, np.abs(np.abs(u) * 1.2 + v * 0.9 - 0.08)) * (np.abs(u) < 0.3) * (v < 0.2) + yum(0.05, 0.035, np.hypot(u, v + 0.3))
    m = np.clip(m, 0, 1).astype(np.float32)
    leke = yum(0.6, 0.78, iri) * (0.6 + 0.4 * orta)
    halka = yum(0.03, 0.0, np.abs(iri - 0.62)) * 0.5
    c = karis(np.broadcast_to(renk(zemin), (N, N, 3)), renk(koyu), st * 0.35)
    c = karis(c, renk(motif), m * 0.55)
    c = c * (0.9 + 0.16 * orta + 0.06 * (ince - 0.5))[..., None]
    c = karis(c, renk(koyu) * 0.62, leke * 0.45 + halka * 0.5)
    ek = yum(2.0, 0.5, np.minimum((X * 2) % 1, 1 - (X * 2) % 1) * N / 2)
    c *= (1 - 0.35 * ek)[..., None]
    h = m * 0.5 + ince * 0.35 + orta * 0.5 - ek * 1.2 + bulan(leke, 3) * 0.6
    kaydet(ad, c, h, 0.72 - 0.15 * m - 0.25 * leke + 0.1 * ince, 2.2)


def hali(ad, a, b, kare=0):
    tuy = gur(0.2, 90, 512)
    ilmek = (np.sin(X * 6.2832 * 128) * np.sin(Y * 6.2832 * 128) * 0.5 + 0.5).astype(np.float32)
    t = np.clip(tuy * 0.7 + ilmek * 0.3, 0, 1)
    c = karis(np.broadcast_to(renk(a), (N, N, 3)), renk(b), yum(0.3, 0.75, t))
    c = c * (0.72 + 0.5 * orta)[..., None]
    leke = yum(0.58, 0.74, iri)
    c = karis(c, renk(b) * 0.45, leke * 0.6)
    h = t * 1.0 + orta * 0.4
    if kare:
        g, idr, _, _ = karo(kare, kare, 1.5)
        c *= (0.88 + 0.24 * idr)[..., None] * (1 - 0.5 * g)[..., None]
        h = h - g * 1.5
    kaydet(ad, c, h, 0.95 - 0.45 * leke, 2.6)


def tavan(ad, a):
    g, idr, fu, fv = karo(2, 2, 14)
    delik = (gur(0.1, 100, 400) > 0.72).astype(np.float32) * (gur(0.5, 20, 90) > 0.42)
    delik = bulan(delik, 0.8)
    leke = yum(0.62, 0.8, iri)
    c = np.broadcast_to(renk(a), (N, N, 3)) * (0.86 + 0.12 * idr + 0.1 * orta)[..., None]
    c = karis(c, renk("#6b5a33"), leke * 0.55 + yum(0.025, 0, np.abs(iri - 0.63)) * 0.5)
    c *= (1 - 0.55 * delik)[..., None]
    c = karis(c, renk("#c9c6b8") * 0.85, g)
    kenar = np.minimum(np.minimum(fu, 1 - fu), np.minimum(fv, 1 - fv)) * N / 2
    h = -delik * 1.4 + ince * 0.4 + g * 3.0 - yum(16, 7, kenar) * (1 - g) * 2.0
    kaydet(ad, c, bulan(h, 0.7), 0.92 - 0.5 * g, 2.0)


def beton(ad, a, kalip=True, parlak=0.0):
    c = np.broadcast_to(renk(a), (N, N, 3)) * (0.66 + 0.42 * iri + 0.24 * orta + 0.1 * (ince - 0.5))[..., None]
    goz = bulan((gur(0.1, 40, 200) > 0.86).astype(np.float32), 1.0)
    ck = catlak(6 if kalip else 9, 1.0)
    akinti = yum(0.56, 0.8, gur(1.6, 1, 120, 1.0, 0.12)) if kalip else yum(0.6, 0.75, gur(2, 1, 60))
    c = karis(c, renk("#2c2a26"), akinti * 0.45)
    c *= (1 - 0.6 * goz)[..., None] * (1 - 0.75 * ck)[..., None]
    h = orta * 1.2 + ince * 0.5 - goz * 2.0 - ck * 2.5
    if kalip:
        g, idr, fu, fv = karo(1, 2, 5)
        bul = yum(9, 7, np.hypot((X * 2 % 1 - 0.5) * 512, (Y * 2 % 1 - 0.5) * 512))
        c *= (1 - 0.4 * g)[..., None] * (1 - 0.6 * bul)[..., None]
        h = h - g * 2 - bul * 3
    kaydet(ad, c, h, 0.88 - parlak - 0.3 * akinti, 2.4)


def metal(ad, a):
    g, idr, fu, fv = karo(2, 1, 4)
    pas = yum(0.52, 0.7, iri * 0.6 + orta * 0.4)
    pasr = karis(np.broadcast_to(renk("#6b3517"), (N, N, 3)), renk("#2f1a10"), ince)
    c = np.broadcast_to(renk(a), (N, N, 3)) * (0.75 + 0.3 * orta + 0.1 * idr)[..., None]
    c = karis(c, pasr, pas)
    c = karis(c, renk("#3a2012"), yum(0.6, 0.8, gur(1.4, 1, 200, 1, 0.08)) * 0.6)
    pu, pv = (X * 16) % 1 - 0.5, (Y * 16) % 1 - 0.5
    kenar = (np.minimum(fu, 1 - fu) < 1 / 16) | (np.minimum(fv, 1 - fv) < 1 / 16)
    per = yum(0.24, 0.16, np.hypot(pu, pv)) * kenar
    c *= (1 - 0.6 * g)[..., None] * (1 + 0.15 * per)[..., None]
    h = per * 3 - g * 3 + pas * (orta * 2.5) + ince * 0.2
    kaydet(ad, c, bulan(h, 0.8), 0.42 + 0.5 * pas + 0.1 * ince, 2.4)


def baklava(ad):
    u, v = X * 16, Y * 16
    t = ((np.floor(u) + np.floor(v)) % 2).astype(np.float32)
    a, b = u % 1 - 0.5, v % 1 - 0.5
    p, q = (a + b) / 1.414, (a - b) / 1.414
    p, q = np.where(t > 0, p, q), np.where(t > 0, q, p)
    k = yum(1.0, 0.75, (p / 0.42) ** 2 + (q / 0.13) ** 2)
    pas = yum(0.55, 0.75, iri)
    c = np.broadcast_to(renk("#4d4a47"), (N, N, 3)) * (0.7 + 0.35 * orta + 0.25 * k)[..., None]
    c = karis(c, renk("#4a2814"), pas * 0.7 * (1 - 0.5 * k))
    kaydet(ad, c, bulan(k, 1.2) * 3 + ince * 0.3, 0.42 + 0.35 * pas - 0.1 * k, 2.6)


def siva(ad, a):
    c = np.broadcast_to(renk(a), (N, N, 3)) * (0.86 + 0.18 * iri + 0.05 * (ince - 0.5))[..., None]
    rulo = gur(0.9, 60, 300)
    siyr = catlak(4, 0.8)
    leke = yum(0.64, 0.8, gur(2, 1, 60))
    c = karis(c, renk("#5b5346"), leke * 0.4)
    c *= (1 - 0.4 * siyr)[..., None]
    kaydet(ad, c, rulo * 1.1 - siyr * 1.5, 0.7 + 0.15 * rulo - 0.2 * leke, 1.7)


def fayans(ad, a, n, derz, kirli=0.5, renk2=None):
    g, idr, fu, fv = karo(n, n, derz)
    c = np.broadcast_to(renk(a), (N, N, 3)) * (0.88 + 0.14 * idr)[..., None]
    if renk2:
        c = karis(c, renk(renk2), (idr > 0.72).astype(np.float32) * 0.8)
    kir = yum(0.45, 0.8, orta * 0.5 + iri * 0.5)
    ck = catlak(3, 0.8)
    c = karis(c, renk("#5d6a55"), kir * kirli * 0.4)
    c = karis(c, renk("#6f7468") * (0.7 + 0.4 * ince[..., None]), g)
    c *= (1 - 0.5 * ck)[..., None]
    k = np.minimum(np.minimum(fu, 1 - fu), np.minimum(fv, 1 - fv))
    h = (1 - g) * 2 + yum(0, 0.08, k) * 1.0 + idr * 0.15 - ck * 1.5
    kaydet(ad, c, bulan(h, 1.0), 0.1 + 0.75 * g + 0.35 * kir * kirli, 2.4)


def asfalt(ad):
    tas = gur(0.2, 90, 450)
    c = np.broadcast_to(renk("#3c3c3e"), (N, N, 3)) * (0.6 + 0.5 * orta + 0.35 * yum(0.55, 0.8, tas))[..., None]
    yag = yum(0.62, 0.72, iri)
    ck = catlak(10, 1.1)
    c = karis(c, renk("#121113"), yag * 0.7)
    c *= (1 - 0.6 * ck)[..., None]
    kaydet(ad, c, tas * 1.3 - ck * 3, 0.85 - 0.6 * yag, 2.4)


def et(ad, a, b):
    """Boşluk katmanı: ıslak, damarlı, canlı gibi duvar."""
    d = np.abs(gur(1.3, 3, 60) - 0.5)
    dm = yum(0.05, 0.0, d)
    bog = gur(1.8, 2, 80)
    c = karis(np.broadcast_to(renk(a), (N, N, 3)), renk(b), yum(0.4, 0.7, bog))
    c = karis(c, renk("#2a0b0c"), dm * 0.7)
    kaydet(ad, c * (0.8 + 0.3 * ince)[..., None], bog * 5 + bulan(dm, 2) * 2.5 + ince * 0.3, 0.28 + 0.4 * ince, 2.4)


def ahsap(ad, a, b, n=6):
    row = np.floor(X * n)
    kay = R.random(n).astype(np.float32)[row.astype(int) % n]
    dam = gur(1.2, 4, 400, 1.0, 0.06)
    hal = (np.sin((X * n * 3 + dam * 7 + kay * 9) * 6.28) * 0.5 + 0.5).astype(np.float32)
    fx = (X * n) % 1
    g = yum(3, 1, np.minimum(fx, 1 - fx) * N / n)
    fy = (Y + kay) % 1
    g = np.maximum(g, yum(3, 1, np.minimum(fy, 1 - fy) * N))
    c = karis(np.broadcast_to(renk(a), (N, N, 3)), renk(b), dam * 0.7 + hal * 0.35)
    c *= (0.82 + 0.3 * kay)[..., None] * (1 - 0.7 * g)[..., None]
    kaydet(ad, c, dam * 0.9 - g * 3, 0.5 + 0.25 * dam, 1.8)


kagit("kagit_sari", "#c9b264", "#8d7733", "#a48f45")
hali("hali_sari", "#8d7c46", "#54471f")
tavan("tavan", "#d6d0b6")
beton("beton_duvar", "#8f8e89")
beton("beton_zemin", "#74726c", False, 0.3)
metal("metal_duvar", "#5d6b62")
baklava("metal_zemin")
siva("siva", "#c3c1b4")
hali("hali_ofis", "#5a636e", "#2c3138", 4)
kagit("kagit_kirmizi", "#7d1d1b", "#3b0b0c", "#a43a2c", 8, True)
hali("hali_kirmizi", "#5c1716", "#260809")
fayans("fayans", "#dfe7e6", 12, 5, 0.7)
fayans("fayans_zemin", "#a9c6c9", 24, 4, 0.9, "#4d8f99")
asfalt("asfalt")
fayans("linolyum", "#b9bfae", 4, 1.6, 1.0, "#6f8274")
et("et_duvar", "#3b3230", "#15100f")
et("et_zemin", "#2a2422", "#0d0a0a")
ahsap("ahsap", "#9a6a3c", "#4f3018")
# genel eşya detayı (gri, çarpan olarak kullanılır)
c = np.ones((N, N, 3), np.float32) * (0.82 + 0.22 * orta + 0.08 * (ince - 0.5))[..., None]
kaydet("detay", c * (1 - 0.35 * catlak(10, 0.7))[..., None], orta * 0.8 + ince * 0.5, 0.7, 1.3)
