# Codes HUD icon: tilted golden ticket, pink star stub, "CODE", sparkles. Drawn at 1024, saved 512.
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math
S = 1024
INK = (27, 20, 48, 255)

def lerp(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))

def vgrad(w, h, top, mid, bot):
    g = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(g)
    for y in range(h):
        t = y / (h - 1)
        c = lerp(top, mid, t * 2) if t < 0.5 else lerp(mid, bot, (t - 0.5) * 2)
        d.line([(0, y), (w, y)], fill=c)
    return g

def ticket_mask(w, h, r, notch):
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, w - 1, h - 1], r, fill=255)
    for x in (0, w - 1):
        d.ellipse([x - notch, h / 2 - notch, x + notch, h / 2 + notch], fill=0)
    return m

W, H = 760, 440
layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ox, oy = (S - W) // 2, (S - H) // 2
# outline = mask grown
m = ticket_mask(W, H, 70, 62)
big = Image.new("L", (S, S), 0)
big.paste(m, (ox, oy))
out = big.filter(ImageFilter.MaxFilter(45))
# drop shadow
sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
sh.paste((10, 6, 24, 150), (0, 24), out)
layer = Image.alpha_composite(layer, sh)
layer.paste(INK, (0, 0), out)
# body gradient
body = vgrad(W, H, (255, 246, 160, 255), (255, 200, 50, 255), (226, 132, 12, 255))
layer.paste(body, (ox, oy), m)
d = ImageDraw.Draw(layer)
# stub panel (right) pink
stubx = ox + int(W * 0.66)
stub = vgrad(W - int(W * 0.66), H, (255, 150, 210, 255), (240, 80, 160, 255), (180, 30, 110, 255))
sm = m.crop((int(W * 0.66), 0, W, H))
layer.paste(stub, (stubx, oy), sm)
# perforation
for y in range(oy + 40, oy + H - 30, 46):
    d.rounded_rectangle([stubx - 9, y, stubx + 9, y + 26], 9, fill=INK)
# inner rim line
inset = Image.new("L", (S, S), 0)
inset.paste(ticket_mask(W - 70, H - 70, 46, 40), (ox + 35, oy + 35))
rim = inset.filter(ImageFilter.MaxFilter(9))
ring = Image.eval(rim, lambda v: v)
ringmask = Image.new("L", (S, S), 0)
ringmask.paste(rim, (0, 0))
ringmask = Image.fromarray(__import__("numpy").clip(__import__("numpy").array(rim).astype(int) - __import__("numpy").array(inset).astype(int), 0, 255).astype("uint8"))
layer.paste((255, 255, 255, 120), (0, 0), ringmask)
# star on stub
cx, cy, R = stubx + (W - int(W * 0.66)) // 2 - 6, oy + H // 2, 112
def star(R, inner):
    return [(cx + math.cos(math.radians(-90 + i * 36)) * (R if i % 2 == 0 else R * inner),
             cy + math.sin(math.radians(-90 + i * 36)) * (R if i % 2 == 0 else R * inner)) for i in range(10)]
d.polygon(star(R + 26, 0.5), fill=INK)
d.polygon(star(R, 0.46), fill=(255, 236, 90, 255))
d.polygon(star(R * 0.55, 0.46), fill=(255, 252, 200, 255))
# CODE text with thick ink
try:
    f = ImageFont.truetype("C:/Windows/Fonts/ariblk.ttf", 118)
except OSError:
    f = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 150)
tx = ox + int(W * 0.34)
d.text((tx, cy), "CODE", font=f, anchor="mm", fill=(255, 255, 255, 255), stroke_width=20, stroke_fill=INK)
# gloss: white band over the top third, clipped to body
gl = Image.new("L", (S, S), 0)
ImageDraw.Draw(gl).rounded_rectangle([ox + 30, oy + 22, ox + W - 30, oy + 120], 50, fill=90)
gl = Image.fromarray((__import__("numpy").minimum(__import__("numpy").array(gl), __import__("numpy").array(big))).astype("uint8"))
layer.paste((255, 255, 255, 255), (0, 0), gl)
# rotate
layer = layer.rotate(14, resample=Image.BICUBIC)
d = ImageDraw.Draw(layer)
def spark(x, y, r):
    p = [(x, y - r), (x + r * 0.22, y - r * 0.22), (x + r, y), (x + r * 0.22, y + r * 0.22), (x, y + r), (x - r * 0.22, y + r * 0.22), (x - r, y), (x - r * 0.22, y - r * 0.22)]
    d.polygon(p, fill=(255, 255, 255, 255), outline=INK, width=10)
spark(150, 260, 85)
spark(880, 790, 70)
spark(870, 230, 45)
layer.resize((512, 512), Image.LANCZOS).save("code_icon.png")
print("ok")
