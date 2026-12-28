"""Rebuild every effect image the kit uses (white or black on transparent, tinted in Roblox with ImageColor3).

    py gen_fx.py <out_dir>      (plain py: needs numpy + PIL)

shadow.png   256  black rounded rect 64..192 r24, blur 18. Use ScaleType Slice, SliceCenter 100,100,156,156, SliceScale 0.4
glow.png     256  white radial (1 - r)^2.2. Behind icons, under floating art
sparkle.png  128  white 4-point star with a round core. Twinkles, reward bursts
startex.png  256  tiling soft stars + dots (jittered grid, wraps). Window back / panel: Tile 200, T 0.55 / 0.75
rays.png     512  white sunburst, 16 rays, soft centre falloff. Behind rewards, HUD squares (T 0.6)
Upload each once (ICONS.md) and put the ids in the kit's ICON table / builders.
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter


def white(alpha):
    a = Image.fromarray(np.clip(alpha, 0, 255).astype("uint8"))
    return Image.merge("RGBA", [Image.new("L", a.size, 255)] * 3 + [a])


def main(D):
    os.makedirs(D, exist_ok=True)
    m = Image.new("L", (256, 256), 0)
    ImageDraw.Draw(m).rounded_rectangle((64, 64, 192, 192), 24, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(18))
    Image.merge("RGBA", [Image.new("L", (256, 256), 0)] * 3 + [m]).save(os.path.join(D, "shadow.png"))

    y, x = np.mgrid[0:256, 0:256]
    r = np.hypot(x - 127.5, y - 127.5) / 128
    white(np.clip(1 - r, 0, 1) ** 2.2 * 255).save(os.path.join(D, "glow.png"))

    s, c = 128, 63.5
    y, x = np.mgrid[0:s, 0:s]
    star = np.clip(1 - (np.sqrt(np.abs(x - c) / c) + np.sqrt(np.abs(y - c) / c)), 0, 1)
    core = np.clip(1 - np.hypot(x - c, y - c) / (c * 0.35), 0, 1) ** 2
    white(np.clip(star * 1.6 + core, 0, 1) * 255).save(os.path.join(D, "sparkle.png"))

    S = 256
    y, x = np.mgrid[0:S, 0:S].astype(float)
    a = np.zeros((S, S))
    rng = np.random.default_rng(11)
    for gy in range(4):
        for gx in range(4):
            cx, cy = gx * 64 + 32 + rng.uniform(-14, 14), gy * 64 + 32 + rng.uniform(-14, 14)
            dx, dy = (x - cx + S / 2) % S - S / 2, (y - cy + S / 2) % S - S / 2
            if (gx + gy) % 2 == 0:
                rr = rng.uniform(9, 13)
                st = np.clip(1 - (np.sqrt(np.abs(dx) / rr) + np.sqrt(np.abs(dy) / rr)), 0, 1)
                a = np.maximum(a, np.clip(st * 1.8, 0, 1))
            else:
                rr = rng.uniform(3.5, 5.5)
                a = np.maximum(a, np.clip((rr - np.hypot(dx, dy)) + 0.5, 0, 1) * 0.85)
    white(a * 255).save(os.path.join(D, "startex.png"))

    S = 1024  # draw big, downsample for clean edges
    y, x = np.mgrid[0:S, 0:S].astype(float)
    ang = np.arctan2(y - S / 2, x - S / 2)
    rad = np.hypot(x - S / 2, y - S / 2) / (S / 2)
    ray = (np.cos(ang * 16) > 0.15).astype(float)          # 16 wedges, a bit thinner than the gaps
    fall = np.clip(1.0 - rad, 0, 1) ** 0.6 * np.clip(rad / 0.12, 0, 1)
    img = white(ray * fall * 255).resize((512, 512), Image.LANCZOS)
    img.save(os.path.join(D, "rays.png"))
    print("wrote shadow glow sparkle startex rays to", D)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
