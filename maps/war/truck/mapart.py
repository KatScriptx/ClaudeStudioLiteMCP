import sys; sys.path.insert(0, "/home/claude/war/map"); sys.argv = ["x"]
import numpy as np, world as W
from scipy.ndimage import gaussian_filter
from skimage.measure import find_contours, approximate_polygon
S = 1024 / W.N; rnd = np.random.default_rng(4)
def paths(field, level, sm, tol, least, dec=0):
    f = gaussian_filter(field.astype(float), sm)[::3, ::3]; f = np.pad(f, 1, constant_values=f.min()); out = []
    for c in find_contours(f, level):
        c = (c - 1) * 3 * S
        if len(c) < 4: continue
        x, y = c[:, 0], c[:, 1]; area = abs(np.dot(x, np.roll(y, 1)) - np.dot(y, np.roll(x, 1))) / 2
        if area < least: continue
        p = approximate_polygon(c, tol)
        if len(p) < 4: continue
        out.append("M" + "L".join("%.*f %.*f" % (dec, a, dec, b) for a, b in p[:-1]) + "Z")
    return "".join(out)
land = W.h > W.SEA; lake = (W.h < W.water) & (W.water > W.SEA)
wet = lake & (W.war < .3)
o = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024"><defs><linearGradient id="p" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#d9c9a0"/><stop offset=".5" stop-color="#d3c196"/><stop offset="1" stop-color="#c2ad7e"/></linearGradient></defs>',
     '<rect width="1024" height="1024" fill="#a9b3a4"/>']
# lines of water around the coast
for d, op in ((95, .16), (62, .24), (32, .36)): o.append('<path d="%s" fill="#c3c7af" fill-opacity="%s" stroke="#6d8084" stroke-opacity="%s" stroke-width="1.5"/>' % (paths(gaussian_filter(land.astype(float), d / 4), .18, 3, 1.6, 400), .35, op + .2))
o.append('<path d="%s" fill="url(#p)" stroke="#4a3b28" stroke-width="3.4" stroke-linejoin="round"/>' % paths(land, .5, 1.5, .8, 30))
forest = gaussian_filter(W.forest * land, 4)
o.append('<path d="%s" fill="#97a172" fill-opacity=".6"/>' % paths(forest, .45, 4, 1.3, 120))
o.append('<path d="%s" fill="#8a6f52" fill-opacity=".62"/>' % paths(W.war * land, .5, 3, 1.3, 200))
for lv, c, w in ((60, "#a58a5e", 1), (110, "#997b50", 1.2), (165, "#8a6c45", 1.5)): o.append('<path d="%s" fill="#8d7048" fill-opacity=".13" stroke="%s" stroke-width="%s"/>' % (paths(W.h, lv, 4, 1.2, 60), c, w))
o.append('<path d="%s" fill="#f0ead6" fill-opacity=".8" stroke="#7a6a52" stroke-width="1"/>' % paths(W.h, 212, 3, 1, 40))
o.append('<path d="%s" fill="#8fa6a6" stroke="#43535a" stroke-width="2"/>' % paths(wet, .5, 1.5, .8, 60))
P = lambda x, z: ((x + 3000) / 4 * S, (z + 3000) / 4 * S)
# peaks
t = ""
hh = gaussian_filter(W.h, 6); pk = []
for _ in range(9000):
    i, j = rnd.integers(60, W.N - 60, 2)
    if hh[i, j] > 95 and hh[i, j] == hh[max(0, i - 14):i + 15, max(0, j - 14):j + 15].max() and all((i - a) ** 2 + (j - b) ** 2 > 45 ** 2 for a, b in pk): pk.append((i, j))
for i, j in pk: x, y = i * S, j * S; h = 9 + hh[i, j] / 22; t += "M%.0f %.0fL%.0f %.0fL%.0f %.0fM%.0f %.0fL%.0f %.0f" % (x - h, y + h * .6, x, y - h * .8, x + h, y + h * .6, x + h * .1, y - h * .5, x + h * .45, y + h * .4)
o.append('<path d="%s" fill="none" stroke="#5a452c" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round"/>' % t)
# trees as small marks
t = ""; n = 0
for k, x, z, s, yaw in W.things:
    if k[0] in "po" and rnd.random() < .05: a, b = P(x, z); t += "M%.0f %.0fv-5m-3 2l3-5 3 5" % (a, b); n += 1
o.append('<path d="%s" fill="none" stroke="#5d6a42" stroke-width="1.3"/>' % t)
# shell holes
t = "".join("M%.0f %.0fh.1" % P(x, z) for x, z, r, _ in W.craters if r >= 9 and rnd.random() < .7)
o.append('<path d="%s" stroke="#5b4430" stroke-width="5" stroke-linecap="round" stroke-opacity=".55"/>' % t)
# roads
rd = ""
for q in W.paths[:]:
    p = approximate_polygon(np.array([P(x, z) for x, z in q[::4]]), .8); rd += "M" + "L".join("%.0f %.0f" % (a, b) for a, b in p)
o.append('<path d="%s" fill="none" stroke="#4a3826" stroke-width="5.5" stroke-linejoin="round" stroke-linecap="round"/><path d="%s" fill="none" stroke="#e6d9b4" stroke-width="2.8" stroke-linejoin="round" stroke-linecap="round"/>' % (rd, rd))
# the trench
for z in (46, -46): o.append('<path d="M%s" fill="none" stroke="%s" stroke-width="4" stroke-linejoin="round"/>' % ("L".join("%.1f %.1f" % P(-96 + 24 * i, z + (9 if i % 2 else -9)) for i in range(9)), "#2f4a6b" if z > 0 else "#7a2a22"))
# places: small houses, and a star shape for the bases
for s in W.SITES.values():
    a, b = P(s["x"], s["z"])
    if s["kind"] == "town": o.append('<path d="%s" fill="#5a4630"/>' % "".join("M%.0f %.0fh%dv%dh-%dz" % (a + dx, b + dy, w, h, w) for dx, dy, w, h in ((-17, -13, 10, 8), (-3, -17, 8, 8), (9, -11, 11, 8), (-19, 2, 8, 11), (10, 3, 8, 10), (-6, 8, 12, 8))))
    else: o.append('<path d="M%.0f %.0fl30-18 30 18v34l-30 18-30-18z" fill="#b59d70" stroke="#4a3826" stroke-width="3.5"/><path d="M%.0f %.0fh14v12h-14zm22 4h12v20h-12zm-20 16h12v9h-12z" fill="#5a4630"/>' % (a - 30, b - 17, a - 16, b - 14))
# grid, folds, frame, compass
g = "".join("M%d 0V1024M0 %dH1024" % (k, k) for k in range(128, 1024, 128)); o.append('<path d="%s" stroke="#4a3b28" stroke-opacity=".13" stroke-width="1.5"/>' % g)
o.append('<path d="M341 0V1024M683 0V1024M0 512H1024" stroke="#3a2c1a" stroke-opacity=".16" stroke-width="7"/><path d="M345 0V1024M687 0V1024M0 516H1024" stroke="#fff6dc" stroke-opacity=".2" stroke-width="3"/>')
o.append('<path d="M12 12H1012V1012H12Z" fill="none" stroke="#3f3120" stroke-width="5"/><path d="M22 22H1002V1002H22Z" fill="none" stroke="#3f3120" stroke-width="1.6"/>')
o.append('<g transform="translate(925 925)"><circle r="44" fill="#d3c196" stroke="#3f3120" stroke-width="3"/><path d="M0-56L11 0 0 12-11 0Z" fill="#7a2a22"/><path d="M0 56L11 0 0-12-11 0Z" fill="#3f3120"/><path d="M-38 0H-16M16 0H38" stroke="#3f3120" stroke-width="3"/></g></svg>')
t = "\n".join(o); open("map.svg", "w").write(t); print("size", len(t), "peaks", len(pk), "trees", n, [len(x) for x in o])
