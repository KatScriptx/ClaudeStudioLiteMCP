# Cash coin icon: one big chunky coin (thick ink outline, 3D edge, bevelled rim, bold $ with ink), shine + one sparkle.
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import math
S = 1024
INK = (27, 20, 48, 255)

def lerp(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))

def vgrad(top, bot):
    g = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(g)
    for y in range(S): d.line([(0, y), (S, y)], fill=lerp(top, bot, y / (S - 1)))
    return g

def disc(box):
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).ellipse(box, fill=255)
    return m

L, T, R, B, EDGE = 110, 90, 914, 860, 64   # face ellipse + thickness below it
face = disc([L, T, R, B])
edge = disc([L, T + EDGE, R, B + EDGE])
im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
# ink outline around face + edge
im.paste(INK, (0, 0), ImageChops.lighter(face, edge).filter(ImageFilter.MaxFilter(51)))
# edge (coin side) dark orange
im.paste(vgrad((214, 110, 8, 255), (150, 70, 4, 255)), (0, 0), edge)
# ridges on the edge
d = ImageDraw.Draw(im)
cx, cy, rx, ry = (L + R) / 2, (T + B) / 2, (R - L) / 2, (B - T) / 2
# rim: saturated gold, top light
im.paste(vgrad((255, 236, 96, 255), (238, 150, 14, 255)), (0, 0), face)
# inner face slightly inset, opposite gradient = bevel
k = 0.8
inner = disc([cx - rx * k, cy - ry * k, cx + rx * k, cy + ry * k])
groove = inner.filter(ImageFilter.MaxFilter(17))
im.paste((196, 104, 6, 255), (0, 0), groove)
im.paste(vgrad((246, 168, 20, 255), (255, 222, 80, 255)), (0, 0), inner)
# bold $: ink outline + white-gold fill + dark emboss shadow
f = ImageFont.truetype("C:/Windows/Fonts/ariblk.ttf", 520)
d = ImageDraw.Draw(im)
d.text((cx + 12, cy + 22), "$", font=f, anchor="mm", fill=(150, 72, 4, 255))
d.text((cx, cy), "$", font=f, anchor="mm", fill=(255, 250, 220, 255), stroke_width=22, stroke_fill=INK)
# shine: soft white crescent top-left of the rim + small specular dot
sh = disc([L + 50, T + 40, R - 200, cy - 40]).filter(ImageFilter.GaussianBlur(18))
sh = ImageChops.multiply(sh.point(lambda v: v * 0.55), face)
sh = ImageChops.subtract(sh, inner.point(lambda v: v))
im.paste((255, 255, 255, 255), (0, 0), sh)
d.ellipse([L + 120, T + 110, L + 190, T + 170], fill=(255, 255, 255, 230))
# one sparkle top-right
x, y, r = 860, 170, 96
p = [(x, y - r), (x + r * 0.22, y - r * 0.22), (x + r, y), (x + r * 0.22, y + r * 0.22), (x, y + r), (x - r * 0.22, y + r * 0.22), (x - r, y), (x - r * 0.22, y - r * 0.22)]
d.polygon(p, fill=(255, 255, 255, 255), outline=INK, width=12)
im.resize((512, 512), Image.LANCZOS).save("coin_icon.png")
print("ok")
