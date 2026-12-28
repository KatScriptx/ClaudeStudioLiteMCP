# Flat cash coin (replaces coin_icon.py's glossy one, which read as AI art): hard-edged cartoon shapes only.
# Ink outline, darker side band, flat gold face, inset ring, flat "$", one crisp shine crescent. No gradients or blur.
# Usage: py coin_flat.py out.png   (draws at 4x, saves 512 px)
import sys
from PIL import Image, ImageDraw, ImageFont, ImageChops
S = 2048
INK, SIDE, FACE, RING, INNER, SYM, SHINE = (27, 20, 48), (205, 112, 18), (255, 200, 58), (232, 150, 26), (255, 214, 92), (214, 124, 18), (255, 244, 190)

def disc(box):
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).ellipse(box, fill=255)
    return m

im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
c, r, depth, ink = S / 2, 800, 120, 96
top = c - depth / 2
face = [c - r, top - r, c + r, top + r]
side = [c - r, top - r + depth, c + r, top + r + depth]
d = ImageDraw.Draw(im)
# outline = face + side grown by ink
d.ellipse([face[0] - ink, face[1] - ink, face[2] + ink, face[3] + ink], fill=INK)
d.ellipse([side[0] - ink, side[1] - ink, side[2] + ink, side[3] + ink], fill=INK)
d.rectangle([face[0] - ink, top, face[2] + ink, top + depth], fill=INK)
d.ellipse(side, fill=SIDE)
d.rectangle([face[0], top, face[2], top + depth], fill=SIDE)
d.ellipse(face, fill=FACE)
# inset ring + inner disc
k = 150
d.ellipse([face[0] + k, face[1] + k, face[2] - k, face[3] - k], fill=RING)
k2 = k + 42
d.ellipse([face[0] + k2, face[1] + k2, face[2] - k2, face[3] - k2], fill=INNER)
# shine: crescent between two circles, clipped to the face, top-left only
sh = ImageChops.subtract(disc([face[0] + 60, face[1] + 60, face[2] - 60, face[3] - 60]),
                         disc([face[0] + 150, face[1] + 130, face[2] + 40, face[3] + 20]))
cut = Image.new("L", (S, S), 0)
ImageDraw.Draw(cut).pieslice([face[0], face[1], face[2], face[3]], 160, 290, fill=255)
im.paste(SHINE, (0, 0), ImageChops.multiply(sh, cut))
# "$": flat, with a thin ink edge so it reads at 40 px
font = ImageFont.truetype("C:/Windows/Fonts/ariblk.ttf", 1180)
d.text((c, top + 20), "$", font=font, fill=SYM, anchor="mm", stroke_width=26, stroke_fill=(170, 88, 10))
im.resize((512, 512), Image.LANCZOS).save(sys.argv[1] if len(sys.argv) > 1 else "coin_flat.png")
