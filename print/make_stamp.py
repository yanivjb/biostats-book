# Cover stamp: straightens the photo in figs/fun_figs/stamp.png, trims it to the stamp and gives it a
# perforated edge. Run once from the book folder: python3 print/make_stamp.py   (needs Pillow and numpy)
import numpy as np
from PIL import Image, ImageDraw
im = Image.open("figs/fun_figs/stamp.png").convert("RGB")
pad = 120                                                     # the photo is cut close at the top
a = np.pad(np.asarray(im), ((pad, pad), (pad, pad), (0, 0)), mode="edge"); im = Image.fromarray(a)
corners = [(235, 42), (1075, 42), (1080, 1262), (180, 1262)]  # the red frame in the photo
src = [(x + pad, y + pad) for x, y in corners]
W, H, m = 870, 1218, 63                                       # frame size and margin in the output
dst = [(m, m), (m + W, m), (m + W, m + H), (m, m + H)]
A, b = [], []
for (x, y), (u, v) in zip(dst, src):
    A += [[x, y, 1, 0, 0, 0, -u * x, -u * y], [0, 0, 0, x, y, 1, -v * x, -v * y]]; b += [u, v]
out = im.transform((W + 2 * m, H + 2 * m), Image.PERSPECTIVE, np.linalg.solve(np.array(A, float), np.array(b, float)), Image.BICUBIC)
s, r = 4, 13                                                  # mask drawn 4x for smooth holes
w, h = out.size; mask = Image.new("L", (w * s, h * s), 255); d = ImageDraw.Draw(mask)
def holes(n): k = round(n / 41); return [i * n / k for i in range(k + 1)]
for x, y in [(x, y) for x in holes(w) for y in (0, h)] + [(x, y) for y in holes(h) for x in (0, w)]:
    d.ellipse([(x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s], fill=0)
out.putalpha(mask.resize((w, h), Image.LANCZOS)); out.resize((760, round(760 * h / w)), Image.LANCZOS).save("print/typst/stamp.png", optimize=True)
