#!/usr/bin/env python3
"""Generate the launcher and Play icons from the simplified SaaradhiGo mark.

The mark is assets/brand/badge-small-gold.svg (ring + pin + road with its
centre line cut out). Its geometry is redrawn here with Pillow so the build
needs no SVG renderer: `python tools/icons/make_icons.py`.

Output:
  android/app/src/main/res/mipmap-*/ic_launcher_foreground.png  adaptive foreground (108dp canvas)
  android/app/src/main/res/mipmap-*/ic_launcher_monochrome.png  themed-icon layer
  android/app/src/main/res/mipmap-*/ic_launcher.png             legacy (pre-API 26) icon
  android/app/src/main/res/values/ic_launcher_background.xml    adaptive background colour
  --previews DIR: icon-512.png (Play listing) and icon-preview-{48,96,512}.png

Rider: gold mark on black.  Driver: black mark on gold (the inverse), so the
two apps are told apart on a home screen.
"""
import argparse
import os

from PIL import Image, ImageDraw

GOLD = (255, 215, 0)
BLACK = (0, 0, 0)
SCHEMES = {
    "rider": {"bg": BLACK, "fg": GOLD},
    "driver": {"bg": GOLD, "fg": BLACK},
}
SS = 4  # supersampling factor

# Mark geometry in the 120x120 viewBox of badge-small-gold.svg.
CX, CY, RING_R = 60.0, 62.0, 49.0
RING_W = 9.0  # 8 in the SVG; a touch bolder to hold up at 48dp
ROAD = [(76, 36), ((56, 50), (38, 70), (30, 92)), (86, 92), ((80, 72), (78, 54), (76, 36))]
CUT = [(50, 92), ((58, 70), (68, 54), (75, 40)), (77, 41), ((74, 56), (72, 72), (70, 92))]
# Mark extent: ring outer radius, centred on (CX, CY).
OUTER = RING_R + RING_W / 2


def bez(p0, c1, c2, p3, n=24):
    pts = []
    for i in range(1, n + 1):
        t = i / n
        u = 1 - t
        pts.append((
            u**3 * p0[0] + 3 * u * u * t * c1[0] + 3 * u * t * t * c2[0] + t**3 * p3[0],
            u**3 * p0[1] + 3 * u * u * t * c1[1] + 3 * u * t * t * c2[1] + t**3 * p3[1],
        ))
    return pts


def road_poly(path):
    """Path = M p0, C c1 c2 p1, L p2, C c1 c2 p0 (closed)."""
    p0, (c1, c2, p1), p2, (d1, d2, p3) = path
    return [p0] + bez(p0, c1, c2, p1) + [p2] + bez(p2, d1, d2, p3)


def pin_poly():
    # M60 44 C60 44 49 34 49 27 A11 11 0 0 1 71 27 C71 34 60 44 60 44 Z
    import math
    pts = [(60, 44)] + bez((60, 44), (60, 44), (49, 34), (49, 27))
    pts += [(60 + 11 * math.cos(math.pi - a * math.pi / 40), 27 - 11 * math.sin(math.pi - a * math.pi / 40)) for a in range(1, 40)]
    pts += [(71, 27)] + bez((71, 27), (71, 34), (60, 44), (60, 44))
    return pts


def draw_mark(size, mark_d, color, offset=(0, 0)):
    """RGBA layer (size x size) with the mark of outer diameter mark_d, centred."""
    big = size * SS
    scale = mark_d * SS / (2 * OUTER)
    ox = big / 2 - CX * scale + offset[0] * SS
    oy = big / 2 - CY * scale + offset[1] * SS

    def tx(pts):
        return [(ox + x * scale, oy + y * scale) for x, y in pts]

    mask = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(mask)
    r_out, r_in = (RING_R + RING_W / 2) * scale, (RING_R - RING_W / 2) * scale
    cx, cy = ox + CX * scale, oy + CY * scale
    d.ellipse([cx - r_out, cy - r_out, cx + r_out, cy + r_out], fill=255)
    d.ellipse([cx - r_in, cy - r_in, cx + r_in, cy + r_in], fill=0)
    d.polygon(tx(road_poly(ROAD)), fill=255)
    d.polygon(tx(pin_poly()), fill=255)
    d.polygon(tx(road_poly(CUT)), fill=0)
    mask = mask.resize((size, size), Image.LANCZOS)
    layer = Image.new("RGBA", (size, size), color + (0,))
    layer.putalpha(mask)
    return layer


def solid(size, color):
    return Image.new("RGBA", (size, size), color + (255,))


def rounded(img, radius_frac):
    size = img.size[0]
    m = Image.new("L", (size * SS, size * SS), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size * SS - 1, size * SS - 1], radius=size * SS * radius_frac, fill=255)
    m = m.resize((size, size), Image.LANCZOS)
    out = img.copy()
    out.putalpha(m)
    return out


def square_icon(size, scheme, mark_frac):
    """Full-bleed square icon: background colour with the mark centred."""
    img = solid(size, scheme["bg"])
    img.alpha_composite(draw_mark(size, size * mark_frac, scheme["fg"]))
    return img


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--app", choices=SCHEMES, required=True)
    ap.add_argument("--res", default="android/app/src/main/res")
    ap.add_argument("--previews", help="folder for icon-512.png and icon-preview-*.png")
    a = ap.parse_args()
    s = SCHEMES[a.app]

    # Adaptive layers: 108dp canvas, only the central 66dp is always visible
    # (circle masks cut to ~72dp). The mark ring is 60dp across.
    for dens, k in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
        px = int(108 * k)
        save(draw_mark(px, 60 * k, s["fg"]), f"{a.res}/mipmap-{dens}/ic_launcher_foreground.png")
        save(draw_mark(px, 60 * k, (255, 255, 255)), f"{a.res}/mipmap-{dens}/ic_launcher_monochrome.png")
        lp = int(48 * k)
        save(rounded(square_icon(lp, s, 0.74), 0.22), f"{a.res}/mipmap-{dens}/ic_launcher.png")

    hexbg = "#%02X%02X%02X" % s["bg"]
    with open(f"{a.res}/values/ic_launcher_background.xml", "w", newline="\n") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
                f'    <color name="ic_launcher_background">{hexbg}</color>\n</resources>\n')

    if a.previews:
        play = square_icon(512, s, 0.70)
        save(play, f"{a.previews}/icon-512.png")  # Play applies its own mask
        for px in (48, 96, 512):
            big = rounded(square_icon(px, s, 0.70), 0.22)
            save(big, f"{a.previews}/icon-preview-{px}.png")


if __name__ == "__main__":
    main()
