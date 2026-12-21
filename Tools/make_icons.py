#!/usr/bin/env python3
"""Draws the Earn the View app icon (a summit with a switchback trail and a red summit dot) and writes the asset catalogs.

    python3 Tools/make_icons.py            # needs Pillow
    -> iOS/Assets.xcassets/AppIcon.appiconset   icon-1024.png (opaque, full bleed)
    -> Watch/Assets.xcassets/AppIcon.appiconset icon-1024.png (full bleed, composition kept inside the circle the watch crops to)
    -> Mac/Assets.xcassets/AppIcon.appiconset   16...512 @1x/@2x (rounded-square body on a transparent canvas, with a soft shadow)
    -> Mac/Assets.xcassets/AccentColor.colorset
Everything is drawn from one set of coordinates (a 1000 x 1000 design space) with 4x supersampling, so it stays crisp at any size;
below 80 px a simplified drawing (fewer shapes, heavier trail) is used so it still reads at 16 px.
"""
import json, math, os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SPRUCE_TOP, SPRUCE_BOT = (37, 80, 63), (17, 38, 30)        # #25503f -> #11261e
BACK = (48, 92, 76)                                           # far peaks
SHADOW_FACE = (126, 166, 149)                                 # #7ea695
LIGHT_FACE = (243, 247, 244)                                  # #f3f7f4
TRAIL = (224, 83, 61)                                         # #e0533d

# design space is 1000 x 1000; y grows downward
LIGHT = [(-90, 1010), (500, 250), (562, 1070), (-90, 1070)]
SHADE = [(500, 250), (1090, 910), (1090, 1070), (562, 1070)]
LEFT_BACK = [(-90, 840), (150, 590), (400, 900)]
RIGHT_BACK = [(600, 900), (812, 470), (1090, 790), (1090, 900)]
TRAIL_PTS = [(400, 1090), (170, 975), (430, 875), (235, 790), (445, 715), (305, 640), (462, 570), (370, 500), (480, 440), (497, 300)]
TRAIL_SIMPLE = [(380, 1090), (190, 950), (440, 820), (260, 700), (470, 560), (497, 300)]
SUMMIT = (500, 266)


def lerp(a, b, t):
    return a + (b - a) * t


def vgradient(w, h, top, bot):
    g = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        g.putpixel((0, y), tuple(int(round(lerp(top[i], bot[i], t))) for i in range(3)))
    return g.resize((w, h))


def art(size, simple=False, scale=0.0, ox=0.0, oy=0.0, ss=4, shade_trail=True):
    """The artwork in a `size` x `size` RGB image. scale/ox/oy place the design space (default: fills the canvas)."""
    S = size * ss
    k = (S / 1000.0) * (scale if scale else 1.0)
    px = lambda p: ((p[0] * k) + ox * ss, (p[1] * k) + oy * ss)
    img = vgradient(S, S, SPRUCE_TOP, SPRUCE_BOT).convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    # a soft glow behind the summit
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    cx, cy = px((500, 330)); r = 430 * k
    gd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(70, 130, 105, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(120 * k))
    img.alpha_composite(glow)
    d = ImageDraw.Draw(img, "RGBA")
    if not simple:
        d.polygon([px(p) for p in LEFT_BACK], fill=BACK + (255,))
        d.polygon([px(p) for p in RIGHT_BACK], fill=BACK + (255,))
    d.polygon([px(p) for p in SHADE], fill=SHADOW_FACE + (255,))
    d.polygon([px(p) for p in LIGHT], fill=LIGHT_FACE + (255,))
    # the trail: a polyline that narrows as it climbs, round caps and joints
    w0, w1 = (64, 36) if not simple else (104, 64)
    pts = TRAIL_SIMPLE if simple else TRAIL_PTS
    n = len(pts) - 1
    for i in range(n):
        a, b = pts[i], pts[i + 1]
        wa, wb = lerp(w0, w1, i / n), lerp(w0, w1, (i + 1) / n)
        pa, pb = px(a), px(b)
        dx, dy = pb[0] - pa[0], pb[1] - pa[1]
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L, dx / L
        ra, rb = wa * k / 2, wb * k / 2
        d.polygon([(pa[0] + nx * ra, pa[1] + ny * ra), (pb[0] + nx * rb, pb[1] + ny * rb),
                   (pb[0] - nx * rb, pb[1] - ny * rb), (pa[0] - nx * ra, pa[1] - ny * ra)], fill=TRAIL + (255,))
        for p, r_ in ((pa, ra), (pb, rb)):
            d.ellipse([p[0] - r_, p[1] - r_, p[0] + r_, p[1] + r_], fill=TRAIL + (255,))
    # the summit dot: the view you earned
    sx, sy = px(SUMMIT); sr = (46 if not simple else 62) * k
    d.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=TRAIL + (255,))
    return img.resize((size, size), Image.LANCZOS)


def squircle_mask(size, inset, radius_frac=0.2237, ss=4, n=5.0):
    """Apple-style continuous-corner rounded square (a superellipse blended with a plain rounded rect), `inset` px from each edge."""
    S = size * ss
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    a = (S / 2) - inset * ss
    cx = cy = S / 2
    pts = []
    for i in range(720):
        t = 2 * math.pi * i / 720
        c, s = math.cos(t), math.sin(t)
        x = cx + a * math.copysign(abs(c) ** (2 / n), c)
        y = cy + a * math.copysign(abs(s) ** (2 / n), s)
        pts.append((x, y))
    d.polygon(pts, fill=255)
    return m.resize((size, size), Image.LANCZOS)


def mac_icon(px_size):
    """macOS: 824/1024 body centred on a transparent canvas, a soft shadow below it."""
    big = 1024
    body = 824
    inset = (big - body) / 2
    simple = px_size <= 64
    a = art(body, simple=simple).convert("RGBA")
    mask = squircle_mask(body, 0)
    canvas = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    shadow = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    sm = Image.new("L", (big, big), 0)
    sm.paste(mask, (int(inset), int(inset) + 12))
    sm = sm.filter(ImageFilter.GaussianBlur(14))
    shadow.putalpha(sm.point(lambda v: int(v * 0.45)))
    canvas.alpha_composite(shadow)
    # a hairline inner highlight along the top edge, like Apple's own icons
    hl = Image.new("RGBA", (body, body), (0, 0, 0, 0))
    ring = squircle_mask(body, 0).point(lambda v: v)
    inner = squircle_mask(body, 3)
    edge = Image.new("L", (body, body), 0)
    edge.paste(ring, (0, 0)); 
    from PIL import ImageChops
    rim = ImageChops.subtract(ring, inner)
    top_fade = Image.linear_gradient("L").resize((body, body)).transpose(Image.FLIP_TOP_BOTTOM).point(lambda v: int(v * 0.55))
    rim = ImageChops.multiply(rim, top_fade)
    white = Image.new("RGBA", (body, body), (255, 255, 255, 255)); white.putalpha(rim)
    a.alpha_composite(white)
    a.putalpha(mask)
    canvas.alpha_composite(a, (int(inset), int(inset)))
    return canvas.resize((px_size, px_size), Image.LANCZOS)


def watch_icon():
    """Full-bleed 1024 square; the watch crops it to a circle, so the whole mark is scaled to stay inside the inscribed circle."""
    # the silhouette is placed so its widest part and the trail's foot stay within ~0.47 of the canvas radius from the centre
    return art(1024, scale=0.92, ox=42, oy=92).convert("RGB")


def write(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)


def main():
    ios = art(1024).convert("RGB")                     # opaque: no alpha channel
    write(ios, os.path.join(ROOT, "iOS/Assets.xcassets/AppIcon.appiconset/icon-1024.png"))
    write(watch_icon(), os.path.join(ROOT, "Watch/Assets.xcassets/AppIcon.appiconset/icon-1024.png"))
    mac_dir = os.path.join(ROOT, "Mac/Assets.xcassets/AppIcon.appiconset")
    images = []
    for pt in (16, 32, 128, 256, 512):
        for sc in (1, 2):
            name = "icon_%dx%d%s.png" % (pt, pt, "@2x" if sc == 2 else "")
            write(mac_icon(pt * sc), os.path.join(mac_dir, name))
            images.append({"filename": name, "idiom": "mac", "scale": "%dx" % sc, "size": "%dx%d" % (pt, pt)})
    json.dump({"images": images, "info": {"author": "xcode", "version": 1}}, open(os.path.join(mac_dir, "Contents.json"), "w"), indent=2)
    json.dump({"info": {"author": "xcode", "version": 1}}, open(os.path.join(ROOT, "Mac/Assets.xcassets/Contents.json"), "w"), indent=2)
    acc = os.path.join(ROOT, "Mac/Assets.xcassets/AccentColor.colorset"); os.makedirs(acc, exist_ok=True)
    json.dump({"colors": [{"color": {"color-space": "srgb", "components": {"red": "0.878", "green": "0.325", "blue": "0.239", "alpha": "1.000"}}, "idiom": "universal"}],
               "info": {"author": "xcode", "version": 1}}, open(os.path.join(acc, "Contents.json"), "w"), indent=2)
    write(mac_icon(1024), os.path.join(ROOT, "Tools/icon-mac-1024.png"))
    print("icons written")


if __name__ == "__main__":
    main()
