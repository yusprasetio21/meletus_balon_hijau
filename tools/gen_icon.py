#!/usr/bin/env python3
"""Generate app icon BaroBalon: balon hijau di atas langit gradasi biru."""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 1024
SS = 3  # supersample untuk anti-aliasing
W = S * SS


def gradient_bg(size):
    top = np.array([11, 46, 79], dtype=np.float32)     # 0B2E4F
    mid = np.array([27, 108, 168], dtype=np.float32)   # 1B6CA8
    bot = np.array([126, 200, 227], dtype=np.float32)  # 7EC8E3
    t = np.linspace(0, 1, size, dtype=np.float32)
    t1 = np.clip(t / 0.55, 0, 1)[:, None]
    t2 = np.clip((t - 0.55) / 0.45, 0, 1)[:, None]
    rows = np.where((t <= 0.55)[:, None], top + (mid - top) * t1, mid + (bot - mid) * t2)
    arr = np.repeat(rows[:, None, :], size, axis=1)
    return Image.fromarray(arr.astype(np.uint8))


def balloon_body_rgba(rx, ry, bx, by):
    """Badan balon dengan shading 3D halus (numpy), transparan di luar oval."""
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)
    inside = (((xx - bx) / rx) ** 2 + ((yy - by) / ry) ** 2) <= 1.0
    # titik highlight di kiri-atas
    gx, gy = bx - rx * 0.38, by - ry * 0.42
    dist = np.sqrt(((xx - gx) / (rx * 1.75)) ** 2 + ((yy - gy) / (ry * 1.75)) ** 2)
    shade = np.clip(dist, 0, 1) ** 0.8
    light = np.array([150, 242, 188], dtype=np.float32)
    dark = np.array([28, 150, 82], dtype=np.float32)
    col = light[None, None, :] * (1 - shade[..., None]) + dark[None, None, :] * shade[..., None]
    alpha = np.where(inside, 255.0, 0.0)
    rgba = np.dstack([col, alpha]).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def draw_balloon(img, scale=1.0, cx=W / 2, cy=W * 0.42):
    rx = W * 0.285 * scale
    ry = W * 0.335 * scale
    bx, by = cx, cy

    # badan balon (numpy → composite langsung, satu objek image)
    body = balloon_body_rgba(rx, ry, bx, by)
    img = Image.alpha_composite(img.convert("RGBA"), body)

    # semua gambar sesudah ini pada objek image yang SUDAH final dari composite
    d = ImageDraw.Draw(img)
    oval = [(bx - rx, by - ry), (bx + rx, by + ry)]

    # ring luar
    d.ellipse(oval, outline=(24, 128, 70, 255), width=max(5, int(W * 0.012 * scale)))

    # simpul
    kw = rx * 0.26
    d.polygon(
        [(bx - kw, by + ry * 0.98), (bx + kw, by + ry * 0.98), (bx, by + ry * 1.13)],
        fill=(40, 180, 98, 255),
    )

    # tali bergelombang
    sw = max(4, int(W * 0.010 * scale))
    pts = []
    str_len = W * 0.24 * scale
    for i in range(60):
        f = i / 59
        y = by + ry * 1.10 + f * str_len
        x = bx + math.sin(f * math.pi * 1.5 + 0.3) * W * 0.038 * scale * (1 - f * 0.3)
        pts.append((x, y))
    d.line(pts, fill=(255, 255, 255, 220), width=sw, joint="curve")

    # kilau putih blur (paling akhir)
    hl = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hl)
    hd.ellipse(
        [bx - rx * 0.58, by - ry * 0.56, bx - rx * 0.02, by + ry * 0.04],
        fill=(255, 255, 255, 110),
    )
    hl = hl.filter(ImageFilter.GaussianBlur(W * 0.018))
    ov = Image.new("L", (W, W), 0)
    ImageDraw.Draw(ov).ellipse(oval, fill=255)
    hl.putalpha(Image.composite(hl.split()[3], Image.new("L", (W, W), 0), ov))
    img = Image.alpha_composite(img, hl)
    return img


# ---- icon utama (full-bleed) ----
img = gradient_bg(W)
d = ImageDraw.Draw(img)
d.rectangle([0, W * 0.90, W, W], fill=(31, 122, 61, 255))   # tanah
d.ellipse([W * 0.30, W * 0.855, W * 0.70, W * 0.945],
          fill=(31, 122, 61, 255))                          # bukit lembut
img = draw_balloon(img)
img = img.resize((S, S), Image.LANCZOS)
img.convert("RGB").save("assets/icon/app_icon.png")

# ---- adaptive foreground (balon lebih kecil, latar transparan) ----
fg = Image.new("RGBA", (W, W), (0, 0, 0, 0))
fg = draw_balloon(fg, scale=0.60, cy=W * 0.44)
fg = fg.resize((S, S), Image.LANCZOS)
fg.save("assets/icon/app_icon_foreground.png")
print("icons generated")
