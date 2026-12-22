"""Oyunun efekt seslerini sentezler -> kaynak/sounds/*.pcm (32 kHz, 16 bit, mono)."""
import os
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 32000
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "kaynak", "sounds")
R = np.random.default_rng(3)
T = lambda s: np.arange(int(SR * s)) / SR
G = lambda n: R.standard_normal(n)


def bp(x, lo, hi, o=2):
    return sosfilt(butter(o, [lo, min(hi, SR / 2 - 100)], "band", fs=SR, output="sos"), x)


def lp(x, f, o=2):
    return sosfilt(butter(o, f, "low", fs=SR, output="sos"), x)


def yanki(x, s=1.2, m=0.35, ton=3500):
    n = int(SR * s)
    ir = lp(G(n) * np.exp(-np.arange(n) / SR * 5 / s), ton)
    ir /= np.sqrt((ir ** 2).sum())
    y = fftconvolve(np.pad(x, (0, n)), ir)[:len(x) + n]
    return np.pad(x, (0, n)) * (1 - m * 0.5) + y * m


def kaydet(ad, x, tepe=0.8):
    x = x - x.mean()
    x = x / (np.abs(x).max() + 1e-9) * tepe
    k = min(400, len(x) // 8)
    x[-k:] *= np.linspace(1, 0, k)
    (x * 32767).astype("<i2").tofile(f"{OUT}/{ad}.pcm")


def vur(f, s, d, gur=0.3, n=0.5):
    t = T(n)
    return sum(np.sin(2 * np.pi * f * k * t + R.random() * 6) * np.exp(-t * d * k ** 0.6) / k ** 0.8 for k in s) + gur * bp(G(len(t)), 800, 6000) * np.exp(-t * 70)


def yerlestir(n, ps):
    x = np.zeros(int(SR * n))
    for t0, y, g in ps:
        i = int(t0 * SR)
        m = min(len(y), len(x) - i)
        x[i:i + m] += y[:m] * g
    return x


# kapı gıcırtısı: titreşen sürtünme
t = T(1.5)
f = 210 + 160 * np.sin(t * 2.4) + 60 * np.sin(t * 9)
gic = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * (0.4 + 0.6 * (np.sin(2 * np.pi * np.cumsum(38 + 25 * np.sin(t * 3)) / SR) > 0.2))
kaydet("kapi", yanki(bp(gic, 500, 3200) * np.sin(np.pi * t / 1.5) ** 0.5 + yerlestir(1.5, [(0.02, vur(130, [1, 2.7], 30), 0.8)]), 1.4, 0.4), 0.6)
kaydet("kapi_kapan", yanki(yerlestir(0.5, [(0, vur(62, [1, 1.7, 2.9], 14, 0.9), 1), (0.05, vur(900, [1, 2.3], 60, 0.2, 0.2), 0.3)]), 1.8, 0.5, 1800))
t = T(0.42)
kaydet("cekmece", yerlestir(0.7, [(0, bp(G(len(t)), 250, 2600) * np.sin(np.pi * t / 0.42) ** 0.6 * (1 + 0.5 * np.sin(t * 260)), 0.8), (0.38, vur(170, [1, 2.4, 4.1], 32, 0.7), 1.2)]), 0.6)
kaydet("anahtar", yanki(yerlestir(0.7, [(i * 0.055 + R.random() * 0.03, vur(2600 + 1900 * R.random(), [1, 1.53, 2.71], 28, 0.1, 0.3), 0.5 + 0.5 * R.random()) for i in range(9)]), 0.5, 0.2), 0.5)
kaydet("salter", yanki(yerlestir(0.6, [(0, vur(210, [1, 2.2, 3.9, 6.1], 26, 1.4), 1), (0.09, vur(95, [1, 1.9], 18, 0.6), 1)]) + 0.18 * np.sign(np.sin(2 * np.pi * 50 * T(0.6))) * np.exp(-T(0.6) * 6), 1.2, 0.35), 0.75)
t = T(1.1)
kaydet("vana", yanki(bp(np.sign(np.sin(2 * np.pi * np.cumsum(95 + 40 * np.sin(t * 6)) / SR)) + G(len(t)) * 0.4, 300, 2400) * (0.5 + 0.5 * np.sin(t * 11)) + bp(G(len(t)), 2500, 9000) * (t / 1.1) ** 2 * 0.8, 1.0, 0.3), 0.5)
kaydet("cam", yanki(yerlestir(1.1, [(0, bp(G(int(SR * .12)), 1500, 12000) * np.exp(-T(.12) * 30), 2.4)] + [(0.01 + R.random() ** 2 * 0.7, vur(2200 + 5200 * R.random(), [1, 1.41, 2.3], 24, 0.1, 0.3), 0.6 * R.random()) for _ in range(46)]), 1.3, 0.35), 0.8)
t = T(2.6)
kaydet("zil", yanki(sum(np.sin(2 * np.pi * f * t) * a for f, a in ((1180, 1), (2360, .5), (3190, .4), (4720, .25))) * (np.sin(2 * np.pi * 17 * t) > -0.2) * np.minimum(1, (2.6 - t) * 6), 1.6, 0.45), 0.55)
t = T(1.9)
kaydet("telefon", yanki((np.sin(2 * np.pi * 440 * t) + np.sin(2 * np.pi * 487 * t) + 0.5 * np.sin(2 * np.pi * 1900 * t)) * (np.sin(2 * np.pi * 21 * t) > 0) * (t < 1.4), 1.8, 0.5, 2200), 0.45)
t = T(0.5)
kaydet("damla", yanki(np.sin(2 * np.pi * np.cumsum(900 + 1500 * t ** 0.5) / SR) * np.exp(-t * 34), 2.2, 0.6), 0.4)
kaydet("tik", yerlestir(0.08, [(0, vur(1500, [1, 2.1], 90, 0.5, 0.08), 1)]), 0.3)
kaydet("sayfa", bp(G(int(SR * .5)), 1200, 9000) * np.abs(lp(G(int(SR * .5)), 25)) * np.sin(np.pi * T(.5) / .5), 0.4)
t = T(1.0)
kaydet("kalem", bp(G(len(t)), 1800, 7000) * np.clip(np.sin(t * 38) + np.sin(t * 23), 0, 2) * 0.6, 0.25)
t = T(0.95)
kaydet("duduk", yanki(np.sin(2 * np.pi * np.cumsum(2850 + 110 * np.sign(np.sin(2 * np.pi * 34 * t))) / SR) * np.minimum(1, t * 40) * np.minimum(1, (0.95 - t) * 14) + 0.15 * bp(G(len(t)), 2000, 6000), 1.4, 0.35), 0.55)
# yaratık: alçak, boğuk hırıltı + çene takırtısı
t = T(2.3)
v = sum(np.sign(np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.05 * np.sin(t * 5 + i)) + 5 * lp(G(len(t)), 9) * 40) / SR)) for i, f0 in enumerate((41, 57, 63)))
v = bp(v, 90, 900) * 0.8 + bp(v, 1100, 1900) * 0.35 + bp(G(len(t)), 300, 2600) * 0.9 * np.abs(np.sin(t * 13))
kaydet("hirilti", yanki(v * np.sin(np.pi * t / 2.3) ** 0.7, 1.9, 0.45, 1600), 0.75)
kaydet("takirti", yanki(yerlestir(1.6, [(i * 0.075 + 0.02 * R.random(), vur(420 + 160 * R.random(), [1, 2.6, 5.2], 70, 1.0, 0.1), 0.4 + 0.6 * R.random()) for i in range(16)]), 1.4, 0.4), 0.55)
# çığlık: insan + metal karışımı
t = T(1.5)
f = 620 + 520 * np.exp(-((t - 0.25) / 0.3) ** 2) + 45 * np.sin(2 * np.pi * 31 * t)
src = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) + 0.7 * np.sign(np.sin(2 * np.pi * np.cumsum(f * 1.498) / SR)) + 1.4 * G(len(t))
kaydet("ciglik", yanki((bp(src, 700, 1500) + 0.9 * bp(src, 2300, 4200) + 0.5 * bp(src, 120, 300)) * np.minimum(1, t * 60) * np.exp(-np.maximum(t - 0.7, 0) * 4), 1.8, 0.35), 0.95)
# adımlar: halı, beton, metal, fayans, ahşap (3'er)
for ad, lo, hi, d, f0, ek in (("hali", 80, 900, 42, 74, 0), ("beton", 200, 4200, 60, 105, 0), ("metal", 300, 6000, 26, 190, 1), ("fayans", 500, 7000, 70, 150, 0), ("ahsap", 120, 1800, 38, 120, 0)):
    for k in range(3):
        t = T(0.32)
        g = f0 * (0.92 + 0.16 * R.random())
        x = np.sin(2 * np.pi * g * t) * np.exp(-t * 34) + bp(G(len(t)), lo, hi) * np.exp(-t * d) * 1.6
        x += np.roll(bp(G(len(t)), lo, hi * 0.7) * np.exp(-t * d * 1.4), int(SR * 0.06)) * 0.5
        if ek:
            x += 0.5 * sum(np.sin(2 * np.pi * g * q * t) * np.exp(-t * 15) for q in (3.1, 5.7, 8.2))
        kaydet(f"adim_{ad}{k}", x * (1 - np.exp(-t * 900)), 0.55)
# güvenli oda: radyodan gelen yumuşak döngü ezgi
beat, notalar = 0.62, [57, 64, 69, 72, 71, 69, 64, 60, 53, 60, 65, 69, 67, 65, 60, 57, 48, 55, 60, 64, 67, 64, 60, 55, 52, 59, 64, 68, 71, 68, 64, 59]
x = np.zeros(int(SR * beat * len(notalar)))
for i, n in enumerate(notalar):
    t = T(2.4)
    y = sum(np.sin(2 * np.pi * 440 * 2 ** ((n - 69) / 12) * k * t) * np.exp(-t * (1.6 + k)) / k ** 1.6 for k in (1, 2, 3, 4))
    j = (np.arange(len(y)) + int(i * beat * SR)) % len(x)
    np.add.at(x, j, y)
x = bp(x, 260, 3200) + 0.02 * bp(G(len(x)), 400, 5000)
x = np.tanh(x * 1.4)
(x / np.abs(x).max() * 0.5 * 32767).astype("<i2").tofile(f"{OUT}/radyo.pcm")
# ortam: uzak uğultu döngüsü (havalandırma + yapı iniltisi)
n = SR * 12
fr = np.fft.rfftfreq(n, 1 / SR)
sp = np.fft.rfft(G(n)) * np.where(fr > 25, 1 / np.maximum(fr, 25) ** 1.25, 0)
x = np.fft.irfft(sp, n)
x = x / x.std() * (1 + 0.5 * np.sin(2 * np.pi * np.arange(n) / n * 3))
(np.clip(x * 0.16, -1, 1) * 32767).astype("<i2").tofile(f"{OUT}/ugultu.pcm")
print(sorted(os.listdir(OUT)))


# osuruk: kas halkasının düzensiz açılıp kapanması (darbe dizisi) + vücut rezonansı
def gaz(n, f0, f1, islak, kesik):
    t = T(n)
    dal = lp(G(len(t)), 9)
    dal /= np.abs(dal).max()
    f = np.linspace(f0, f1, len(t)) * (1 + 0.45 * dal) + 8 * np.sin(2 * np.pi * 5.3 * t)
    faz = np.cumsum(np.maximum(f, 18)) / SR
    k = np.floor(faz).astype(int)
    amp = (0.45 + 0.55 * R.random(k.max() + 2))[k] * (R.random(k.max() + 2) > kesik)[k]
    y = faz % 1
    darbe = np.where(y < 0.42, np.sin(np.pi * y / 0.42) ** 2, 0) * amp
    hava = bp(G(len(t)), 350, 3800) * darbe
    x = 1.5 * bp(darbe, 70, 420) + 0.8 * bp(darbe, 420, 1300) + islak * hava
    zarf = np.minimum(1, t * 55) * np.minimum(1, (n - t) * 6) ** 1.4 * (0.75 + 0.25 * np.sin(2 * np.pi * 2.1 * t + 1))
    return yanki(np.tanh(x / np.abs(x).max() * 2.6) * zarf, 0.5, 0.16, 1500)


kaydet("gaz1", gaz(0.75, 105, 62, 0.25, 0.02), 0.85)
kaydet("gaz2", gaz(1.35, 78, 44, 0.55, 0.12), 0.85)
kaydet("gaz3", gaz(0.42, 165, 120, 0.15, 0.0), 0.8)
kaydet("gaz4", gaz(1.8, 60, 120, 0.4, 0.22), 0.85)


# ortam döngüleri: eskiden oyunda her karede hesaplanıyordu
def dongu(ad, x, z=0.25):
    m = int(SR * z)
    x = x.copy()
    x[:m] = x[:m] * np.linspace(0, 1, m) + x[-m:] * np.linspace(1, 0, m)
    x = x[:-m]
    (np.clip(x, -1, 1) * 32767).astype("<i2").tofile(f"{OUT}/{ad}.pcm")


t = T(4.25)
w = 2 * np.pi * 60 * t
dongu("vizilti", 0.62 * (np.sin(w) * 0.35 + np.sin(2 * w) * 0.4 + np.sin(3 * w) * 0.18 + np.sin(4 * w) * 0.1 + lp(G(len(t)), 140) / np.abs(lp(G(len(t)), 140)).max() * 0.45))
t = T(5.25)
dongu("ugultu_alcak", 0.38 * (np.sin(2 * np.pi * 38 * t) + np.sin(2 * np.pi * 39.6 * t) + 0.5 * np.sin(2 * np.pi * 114 * t)))
g = lp(lp(G(int(SR * 4.25)), 75), 75)
dongu("gurleme", g / np.abs(g).max() * 0.95)
t = T(0.6)
kb = np.exp(-t * 28) * np.sin(2 * np.pi * 52 * t)
b = np.maximum(t - 0.2, 0)
kb += 0.75 * np.exp(-b * 28) * np.sin(2 * np.pi * 46 * b)
(kb * 0.95 * 32767).astype("<i2").tofile(f"{OUT}/kalp.pcm")

# v7: katman eşyaları ve kovalamaca
t = T(1.3)
kor = sum(np.sign(np.sin(2 * np.pi * f * t)) * 0.3 + np.sin(2 * np.pi * f * t) for f in (311, 392))
kaydet("korna", yanki(lp(kor, 1900) * np.minimum(1, t * 40) * np.minimum(1, (1.3 - t) * 14), 2.2, 0.5, 1600), 0.8)
kaydet("boru", yanki(yerlestir(1.4, [(0, vur(148, [1, 2.32, 4.1, 6.7], 5.5, 0.25), 1), (0.31, vur(163, [1, 2.4, 4.4], 8, 0.2), 0.45)]), 2.6, 0.55, 1500), 0.7)
kaydet("bip", yanki(np.sin(2 * np.pi * 980 * T(0.16)) * np.minimum(1, T(0.16) * 300) * np.minimum(1, (0.16 - T(0.16)) * 200), 1.2, 0.35, 2600), 0.35)
t = T(0.55)
vik = bp(G(len(t)), 300, 2400) * (0.5 + 0.5 * np.sin(2 * np.pi * (9 + 22 * t) * t)) ** 3 * np.sin(np.pi * t / 0.55)
kaydet("islak", yanki(vik + 0.7 * yerlestir(0.55, [(0.05 + 0.09 * i, np.sin(2 * np.pi * (240 + 500 * T(0.05) * 9) * T(0.05)) * np.exp(-T(0.05) * 70), 0.5) for i in range(5)]), 0.6, 0.2), 0.6)
t = T(2.6)
sta = bp(G(len(t)), 500, 9000) * (0.75 + 0.25 * np.sign(np.sin(2 * np.pi * 50 * t)))
dongu("statik", sta / np.abs(sta).max() * 0.5)
kaydet("saat", yanki(yerlestir(0.3, [(0, vur(1900, [1, 1.7], 90, 0.5), 1)]), 0.4, 0.2), 0.4)
kaydet("gong", yanki(vur(196, [1, 2.0, 2.76, 5.4], 1.5, 0.05)[: int(SR * 2.4)] if len(vur(196, [1], 1.5)) > SR * 2.4 else vur(196, [1, 2.0, 2.76, 5.4], 3.0, 0.05), 2.5, 0.5, 2200), 0.6)
for k in range(3):
    t = T(0.42)
    s = bp(G(len(t)), 500 + 120 * k, 4200) * np.minimum(1, t * 60) * np.exp(-t * 11)
    for _ in range(26):
        i = int(R.random() * SR * 0.25); tt = T(0.05); fr = 350 + 900 * R.random()
        s[i:i + len(tt)] += np.sin(2 * np.pi * (fr * tt + fr * 4 * tt ** 2)) * np.exp(-tt * 80) * 0.35 * R.random()
    kaydet(f"adim_su{k}", yanki(s, 0.9, 0.22, 2600), 0.5)
# kovalamaca: 132 bpm nabız, alçak vuruş, gerilen yaylılar (4 ölçü = 7.27 sn)
bpm = 132.0
vu = 60 / bpm
n = vu * 16
t = T(n + 0.25)
m = np.zeros(len(t))
tt = T(0.5)
tom = np.sin(2 * np.pi * (46 * tt + 14 * (1 - np.exp(-tt * 18)))) * np.exp(-tt * 9)
def koy(z, y, g):
    i = int(z * SR); q = min(len(y), len(m) - i); m[i:i + q] += y[:q] * g
for b in range(16):
    koy(b * vu, tom, 1.0 if b % 4 == 0 else 0.55)
    if b % 2: koy((b + 0.5) * vu, tom, 0.4)
    for z in (0, 0.25, 0.5, 0.75): koy((b + z) * vu, bp(G(int(SR * 0.05)), 3000, 9000) * np.exp(-T(0.05) * 90), 0.10 if z else 0.18)
yay = np.zeros(len(t))
for f, g in ((110, 1), (116.5, .8), (220, .5), (233.1, .5), (329.6, .25)):
    yay += g * (2 * ((f * t + 0.003 * np.sin(2 * np.pi * 5.5 * t) * f / 100) % 1) - 1)
yay = lp(yay, 1100) * (0.35 + 0.65 * (np.maximum(0, 1 - ((t / vu * 2) % 1) * 1.6)))
m += 0.16 * yay
dongu("kovalama", np.tanh(m * 0.9) * 0.75)
