"""dokular/gurultu.png: yuzey.gdshader'ın leke gürültüsü (R: fbm, G: tek oktav). 16 birimde bir kusursuz tekrar eder."""
import os
import numpy as np
from PIL import Image
N, B = 512, 16
R = np.random.default_rng(3)


def v(kat):
    n = B * kat
    k = R.random((n, n))
    u = np.arange(N) / N * n
    i = u.astype(int)
    f = u - i
    f = f * f * (3 - 2 * f)
    x0, x1 = i % n, (i + 1) % n
    fx, fy = f[None, :], f[:, None]
    a = k[np.ix_(x0, x0)] * (1 - fx) + k[np.ix_(x0, x1)] * fx
    b = k[np.ix_(x1, x0)] * (1 - fx) + k[np.ix_(x1, x1)] * fx
    return a * (1 - fy) + b * fy


r = v(1) * 0.55 + v(2) * 0.28 + v(4) * 0.17
o = np.stack([r, v(1), r * 0], 2)
Image.fromarray((o * 255 + 0.5).astype("uint8")).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "kaynak", "dokular", "gurultu.png"))
