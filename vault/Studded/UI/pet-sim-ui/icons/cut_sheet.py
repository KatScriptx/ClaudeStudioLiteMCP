"""Cut an AI-made icon sheet (transparent PNG, R x C grid) into square 512 px icons.

    py cut_sheet.py   (plain py: numpy lives in the user site; -I hides it) sheet1.png 3x3 out_dir RainbowEgg GoldenEgg ChronosEgg TickTockCat ...

Names go row by row. Per cell: keep alpha > 20, drop stray specks (keep the longest run of filled rows/cols,
gaps > 8 px end a run), crop, centre on a square with 4 % padding, resize to 512 (LANCZOS).
Writes contact.png (all icons on grey) next to the icons: look at it before uploading.
"""
import os
import sys
import numpy as np
from PIL import Image


def run(ix):
    best, s = (ix[0], ix[0]), ix[0]
    for p, q in zip(ix, ix[1:]):
        if q - p > 8:
            if p - s > best[1] - best[0]:
                best = (s, p)
            s = q
    if ix[-1] - s > best[1] - best[0]:
        best = (s, ix[-1])
    return best


def cut(sheet, grid, out, names, size=512, pad=0.04):
    cols, rows = (int(v) for v in grid.lower().split("x"))
    im = Image.open(sheet).convert("RGBA")
    W, H = im.size
    os.makedirs(out, exist_ok=True)
    done = []
    for r in range(rows):
        for c in range(cols):
            k = r * cols + c
            if k >= len(names):
                break
            cell = np.array(im.crop((c * W // cols, r * H // rows, (c + 1) * W // cols, (r + 1) * H // rows)))
            a = cell[:, :, 3] > 20
            ys, xs = np.where(a.sum(1) >= 6)[0], np.where(a.sum(0) >= 6)[0]
            if len(ys) == 0 or len(xs) == 0:
                print("empty cell", r, c)
                continue
            y0, y1 = run(ys)
            x0, x1 = run(xs)
            ic = Image.fromarray(cell).crop((x0, y0, x1 + 1, y1 + 1))
            s = max(ic.size)
            p = int(s * pad)
            sq = Image.new("RGBA", (s + 2 * p, s + 2 * p), (0, 0, 0, 0))
            sq.alpha_composite(ic, ((s - ic.width) // 2 + p, (s - ic.height) // 2 + p))
            path = os.path.join(out, names[k] + ".png")
            sq.resize((size, size), Image.LANCZOS).save(path)
            done.append(path)
    n = len(done)
    sh = Image.new("RGBA", (min(n, 4) * 200, ((n + 3) // 4) * 200), (60, 60, 80, 255))
    for i, p in enumerate(done):
        sh.alpha_composite(Image.open(p).resize((190, 190)), ((i % 4) * 200 + 5, (i // 4) * 200 + 5))
    sh.save(os.path.join(out, "contact.png"))
    return done


if __name__ == "__main__":
    if len(sys.argv) < 5:
        sys.exit(__doc__)
    print("\n".join(cut(sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:])))
