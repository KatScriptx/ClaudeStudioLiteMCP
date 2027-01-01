# sky, fire, smoke, rain and the title, painted over the drawing
import sys, json, random, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
which = sys.argv[1]; im = Image.open("/tmp/art_%s.png" % which).convert("RGBA"); W, H = im.size; rnd = random.Random(4); nr = np.random.default_rng(4); fires = json.load(open("/tmp/fires_%s.json" % which)); k = H / 1080
def noise(w, h, oct=5, sx=1.0):
    a = np.zeros((h, w))
    for o in range(oct): n = 3 * 2 ** o; a += np.asarray(Image.fromarray((nr.random((n, max(2, int(n * w / h * sx)))) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255 / 2 ** o
    return (a - a.min()) / (a.max() - a.min())
y = np.linspace(0, 1, H)[:, None, None]; top, mid, low = np.array((18, 26, 44.)), np.array((70, 74, 92.)), np.array((226, 120, 52.))
sky = np.where(y < .38, top + (mid - top) * (y / .38), mid + (low - mid) * np.clip((y - .38) / .3, 0, 1)) * np.ones((H, W, 1)); c = noise(W, H, 6, .5)[..., None]; sky = sky * (.5 + .75 * c)
bg = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8)).convert("RGBA")
def blob(img, x, y, r, col, a):
    l = Image.new("RGB", (W, H)); ImageDraw.Draw(l).ellipse((x - r, y - r, x + r, y + r), fill=tuple(int(v * a) for v in col)); return ImageChops.screen(img.convert("RGB"), l.filter(ImageFilter.GaussianBlur(r * .55))).convert("RGBA")
def smoke(img, x, y, r):
    l = Image.new("L", (W, H)); D = ImageDraw.Draw(l)
    for i in range(26): t = i / 25; q = r * (.5 + 2.3 * t); px, py = x + r * 2.6 * t * t + rnd.uniform(-.3, .3) * q, y - r * 6.5 * t; D.ellipse((px - q, py - q, px + q, py + q), fill=int(215 * (1 - t * .75)))
    a = np.asarray(l.filter(ImageFilter.GaussianBlur(r * .35)), float) * np.clip(noise(W, H, 6) * 1.7 - .25, 0, 1); d = Image.new("RGBA", (W, H), (30, 30, 36, 255)); d.putalpha(Image.fromarray(a.astype(np.uint8))); return Image.alpha_composite(img, d)
def flame(img, x, y, r):
    for col, sc, n in (((220, 60, 14), 1, 16), ((255, 128, 24), .72, 13), ((255, 214, 110), .42, 9)):
        l = Image.new("L", (W, H)); D = ImageDraw.Draw(l)
        for i in range(n): px = x + rnd.uniform(-1, 1) * r * sc; h = r * sc * rnd.uniform(1.3, 2.8) * (1 - .55 * abs(px - x) / r); w = r * sc * rnd.uniform(.22, .42); b = rnd.uniform(-.3, .3) * r * sc; D.polygon([(px - w, y), (px - w * .8, y - h * .35), (px + b, y - h), (px + w * .7, y - h * .4), (px + w, y)], fill=235)
        d = Image.new("RGBA", (W, H), col + (255,)); d.putalpha(l.filter(ImageFilter.GaussianBlur(r * .07))); img = Image.alpha_composite(img, d)
    return blob(img, x, y - r * .8, r * 3.2, (255, 110, 30), .55)
F = [(x * W, (1 - y_) * H, r * H / d * (1.0 if which == "thumb" else 1.5)) for x, y_, d, r in fires]
for x, y_, r in F: bg = smoke(bg, x, y_, r)
bg = blob(bg, W * .5, H * .62, H * .42, (255, 120, 40), .45)
im = Image.alpha_composite(bg, im)
# the fire on the castle roof burns behind the front people: only where nothing stands close is fine
im = smoke(im, *F[2][:2], F[2][2] * .8); im = flame(im, *F[2])
# sparks and rain
l = Image.new("RGB", (W, H)); D = ImageDraw.Draw(l)
for _ in range(150 if which == "thumb" else 70): x, y_, q = rnd.uniform(0, W), rnd.uniform(H * .1, H), rnd.uniform(1, 3.4) * k; D.ellipse((x - q, y_ - q * 1.5, x + q, y_ + q * 1.5), fill=rnd.choice(((255, 150, 50), (255, 200, 90), (230, 90, 30))))
im = ImageChops.screen(im.convert("RGB"), ImageChops.screen(l, l.filter(ImageFilter.GaussianBlur(5 * k))))
l = Image.new("L", (W, H)); D = ImageDraw.Draw(l)
for _ in range(360): x, y_, q = rnd.uniform(-50, W), rnd.uniform(-50, H), rnd.uniform(26, 75) * k; D.line((x, y_, x - q * .2, y_ + q), fill=rnd.randint(28, 80), width=max(1, int(2 * k)))
im = ImageChops.screen(im, Image.merge("RGB", [l.filter(ImageFilter.GaussianBlur(.7 * k))] * 3))
a = np.asarray(im, float); yy, xx = np.mgrid[0:H, 0:W]; d = np.hypot((xx - W / 2) / (W / 2), (yy - H / 2) / (H / 2)); a *= np.clip(1.12 - .36 * np.clip(d - .45, 0, 1), 0, 2)[..., None]; a = (a / 255 - .5) * 1.1 + .52; im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
if which == "thumb":
    import glob; fp = next(iter(glob.glob("/usr/share/fonts/**/Oswald*.ttf", recursive=True) + glob.glob("/usr/share/fonts/**/Anton*.ttf", recursive=True) + glob.glob("/usr/share/fonts/**/Roboto?wdth*.ttf", recursive=True))); print(fp)
    def font(z):
        f = ImageFont.truetype(fp, z)
        try: f.set_variation_by_name("Bold")
        except Exception: pass
        return f
    t = "NATIONS OF WARFARE"; z = 400; 
    while font(z).getbbox(t, stroke_width=int(z * .03))[2] > W * .86: z -= 4
    f = font(z); b = f.getbbox(t); m = Image.new("L", (W, H)); pos = ((W - b[2] - b[0]) / 2, H * .035 - b[1]); ImageDraw.Draw(m).text(pos, t, font=f, fill=255)
    sh = m.filter(ImageFilter.MaxFilter(13)); im = im.convert("RGBA"); d = Image.new("RGBA", (W, H), (10, 9, 10, 255)); d.putalpha(ImageChops.lighter(sh, ImageChops.offset(sh, 0, int(10 * k)).filter(ImageFilter.GaussianBlur(3)))); im = Image.alpha_composite(im, d)
    wear = np.clip((noise(W, H, 8) - .33) * 9, 0, 1); gy = np.clip((np.arange(H) - H * .035) / (b[3] - b[1]), 0, 1)[:, None, None]; col = np.array((246, 236, 212.)) * (1 - gy) + np.array((222, 138, 62.)) * gy; col = col * (.62 + .38 * wear[..., None]); d = Image.fromarray(np.broadcast_to(col, (H, W, 3)).astype(np.uint8)).convert("RGBA"); d.putalpha(m); im = Image.alpha_composite(im, d).convert("RGB")
im.save("/home/claude/out/nations_of_warfare_%s.png" % which)
