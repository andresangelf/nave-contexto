import sys, numpy as np, potrace
from PIL import Image, ImageFilter
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGBA')
a = im.split()[3]
bbox = a.getbbox(); a = a.crop(bbox)
S = 4
a = a.resize((a.width*S, a.height*S), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.2))
bm = np.asarray(a) <= 128
bmp = potrace.Bitmap(bm)
path = bmp.trace(turdsize=8, turnpolicy=potrace.POTRACE_TURNPOLICY_MINORITY, alphamax=1.0, opticurve=True, opttolerance=0.2)
W, H = a.width, a.height
parts = []
def f(v): return str(int(round(v)))
for curve in path:
    p = [f"M{f(curve.start_point.x)} {f(curve.start_point.y)}"]
    for seg in curve.segments:
        if seg.is_corner:
            p.append(f"L{f(seg.c.x)} {f(seg.c.y)}L{f(seg.end_point.x)} {f(seg.end_point.y)}")
        else:
            p.append(f"C{f(seg.c1.x)} {f(seg.c1.y)} {f(seg.c2.x)} {f(seg.c2.y)} {f(seg.end_point.x)} {f(seg.end_point.y)}")
    p.append("Z")
    parts.append("".join(p))
d = "".join(parts)
svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><path fill="#FFF5EE" fill-rule="evenodd" d="{d}"/></svg>'
open(out, 'w').write(svg)
print(W, H, len(svg), len(path))
