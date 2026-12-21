#!/usr/bin/env python3
"""Draws the exercise illustrations in Shared/gifs/ (Pillow only).

    python3 Tools/draw_gifs.py [id ...]              # write Shared/gifs/<id>.gif (none = all)
    python3 Tools/draw_gifs.py --sheet OUT.png id ...  # contact sheet, 4 frames per id, for review

HOW TO ADD AN EXERCISE
  Create Tools/gif_exercises/<group>.py (one file per author/batch, so nothing conflicts):

      from draw_gifs import *                  # framework: Canvas, person, timeline, equipment ...
      def squat():
          frames = []
          for p in timeline([(0, up), (.5, down), (1, up)], 40):   # keyframe poses, cosine-eased
              c = Canvas(); c.floor(); person(c, p, hot=("leg",))  # hot = orange limbs
              frames.append(c)                                     # return Canvases; the caption is added later
          return frames
      EXERCISES = {"bwsquat": (squat, "sit between your heels")}   # id -> (function, lowercase caption)

  draw_gifs.py imports every module in Tools/gif_exercises/ and merges their EXERCISES.

STYLE (match the existing illustrations): 320x240, cream BG, 2 px floor line at y=204, caption strip
below it (Inter 13 px, short lowercase cue), navy figure (head r13, legs 15 px, arms 11, torso 24),
the working limb (or the equipment's moving part) ORANGE, ghost/start position PEACH, equipment GREY /
LGREY / PALE, slate (SLATE) for the non-working arm; side view facing +x; 25-60 frames at 60 ms,
holds = repeated keyframes; <= 31 colours (quantised automatically).

Framework: a tiny 2-D skeleton (hip + torso angle, two-bone IK for legs and arms), keyframed poses,
equipment helpers, caption strip and a GIF writer with one palette per animation.
"""
import importlib
import math
import os
import pkgutil
import sys

from PIL import Image, ImageDraw, ImageFont

W, H, SS = 320, 240, 3           # canvas size and supersampling factor
FLOOR = 204                       # y of the floor line (strip starts below it)
FRAME_MS = 60

BG, STRIP, LINE = (246, 242, 234), (236, 230, 218), (191, 183, 173)
NAVY, ORANGE, PEACH = (44, 52, 64), (224, 84, 31), (243, 164, 132)
SLATE, GREY, LGREY, PALE = (91, 102, 117), (74, 82, 93), (150, 160, 172), (206, 200, 190)
SHADOW = (223, 216, 206)
FONT = "/usr/share/fonts/opentype/inter/Inter-Regular.otf"

# body proportions (px, side view, figure faces +x)
THIGH, SHIN, TORSO, UARM, FARM = 50, 48, 60, 35, 34
HEAD_R, W_TORSO, W_LEG, W_ARM, W_NECK = 13, 24, 15, 11, 8


# ---------------------------------------------------------------- maths ----
def add(a, b): return (a[0] + b[0], a[1] + b[1])
def vec(deg, n=1.0): return (n * math.sin(math.radians(deg)), -n * math.cos(math.radians(deg)))
def ease(t): return 0.5 - 0.5 * math.cos(math.pi * t)


def lerp(a, b, t):
    if isinstance(a, tuple):
        return tuple(lerp(x, y, t) for x, y in zip(a, b))
    return a + (b - a) * t


def ik(a, b, l1, l2, side):
    """Middle joint of a two-bone chain a-m-b, bending towards `side` (a vector)."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = min(max(math.hypot(dx, dy), abs(l1 - l2) + 0.1), l1 + l2 - 0.05)
    phi = math.atan2(dy, dx)
    alpha = math.acos((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d))
    cands = [(a[0] + l1 * math.cos(phi + s * alpha), a[1] + l1 * math.sin(phi + s * alpha)) for s in (1, -1)]
    mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
    return max(cands, key=lambda m: (m[0] - mid[0]) * side[0] + (m[1] - mid[1]) * side[1])


def timeline(keys, n=40):
    """keys: [(t, pose)], t in 0..1, last pose == first. Returns n eased poses."""
    out = []
    for i in range(n):
        t = i / n
        k = max(j for j, (kt, _) in enumerate(keys[:-1]) if kt <= t)
        (t0, p0), (t1, p1) = keys[k], keys[k + 1]
        u = ease((t - t0) / (t1 - t0)) if t1 > t0 else 1
        out.append({key: lerp(p0[key], p1[key], u) if key in p1 else p0[key] for key in p0})
    return out


# ------------------------------------------------------------- drawing -----
class Canvas:
    def __init__(self):
        self.im = Image.new("RGB", (W * SS, H * SS), BG)
        self.d = ImageDraw.Draw(self.im)

    def line(self, pts, w, col):
        """Polyline with round caps and joints."""
        for p, q in zip(pts, pts[1:]):
            self.d.line([(p[0] * SS, p[1] * SS), (q[0] * SS, q[1] * SS)], col, int(w * SS))
        for p in pts:
            self.circle(p, w / 2, col)

    def circle(self, c, r, col):
        self.d.ellipse([(c[0] - r) * SS, (c[1] - r) * SS, (c[0] + r) * SS, (c[1] + r) * SS], col)

    def rect(self, x0, y0, x1, y1, col, r=0):
        self.d.rounded_rectangle([x0 * SS, y0 * SS, x1 * SS, y1 * SS], r * SS, col)

    def floor(self, shadow_x=None):
        self.rect(0, FLOOR, W, FLOOR + 2, LINE)
        if shadow_x is not None:
            self.d.ellipse([(shadow_x - 26) * SS, (FLOOR + 2) * SS, (shadow_x + 26) * SS, (FLOOR + 7) * SS], SHADOW)

    def finish(self, caption):
        im = self.im.resize((W, H), Image.LANCZOS)
        d = ImageDraw.Draw(im)
        d.rectangle([0, FLOOR + 2, W, H], STRIP)
        d.text((11, (FLOOR + 2 + H) // 2 + 1), caption, GREY, ImageFont.truetype(FONT, 13), anchor="lm")
        return im


def reach(a, b, n):
    """b pulled towards a if it is further than n away."""
    d = math.dist(a, b)
    return b if d <= n else (a[0] + (b[0] - a[0]) * n / d, a[1] + (b[1] - a[1]) * n / d)


def person(c, p, hot=()):
    """Draw one figure from pose p. Keys: hip, torso (deg from vertical, + = forward),
    ankle, fa (foot angle, 0 = flat), knee (optional override), hand and optional hand2 (second arm, slate),
    kneeside / elbowside (bend direction vectors), hd (head tilt).
    hot = limbs drawn orange: 'leg', 'arm'."""
    hip = p["hip"]
    sh = add(hip, vec(p["torso"], TORSO))
    head = add(sh, vec(p["torso"] + p.get("hd", 0), HEAD_R + 8))
    ankle = reach(hip, p["ankle"], THIGH + SHIN)
    knee = p.get("knee") or ik(hip, ankle, THIGH, SHIN, p.get("kneeside", (1, 0)))
    fa = math.radians(p.get("fa", 0))
    toe = add(ankle, (16 * math.cos(fa), 16 * math.sin(fa)))
    side = p.get("elbowside", (-.3, 1))
    leg, arm = (ORANGE if k in hot else NAVY for k in ("leg", "arm"))
    c.line([hip, sh], W_TORSO, NAVY)
    c.line([hip, knee, ankle, toe], W_LEG, leg)
    c.line([sh, head], W_NECK, NAVY)
    c.circle(head, HEAD_R, NAVY)
    if "hand2" in p:
        h2 = reach(sh, p["hand2"], UARM + FARM)
        c.line([sh, ik(sh, h2, UARM, FARM, side), h2], W_ARM, SLATE)
    hand = reach(sh, p["hand"], UARM + FARM)
    elbow = p.get("elbow") or ik(sh, hand, UARM, FARM, side)
    c.line([sh, elbow, hand], W_ARM, ORANGE if "arm" in hot else SLATE)
    return sh, hand


# ------------------------------------------------------------ equipment ----
def dumbbell(c, pos, deg=None, col=GREY):
    """End-on (a disc) when deg is None, else handle at angle deg from vertical."""
    if deg is None:
        c.circle(pos, 10, col)
        c.circle(pos, 4, LGREY)
        return
    a, b = add(pos, vec(deg, -15)), add(pos, vec(deg, 15))
    c.line([a, b], 5, col)
    for e in (a, b):
        c.line([add(e, vec(deg + 90, -12)), add(e, vec(deg + 90, 12))], 9, col)


def barbell(c, pos, half=60, col=GREY):
    c.line([(pos[0] - half, pos[1]), (pos[0] + half, pos[1])], 3, LGREY)
    c.circle(pos, 12, col)


def kettlebell(c, pos, col=GREY):
    c.circle((pos[0], pos[1] + 5), 14, col)
    c.line([(pos[0] - 8, pos[1] - 6), (pos[0] - 6, pos[1] - 20), (pos[0] + 6, pos[1] - 20), (pos[0] + 8, pos[1] - 6)], 4, col)


def bench(c, x0, x1, y, incline=0):
    c.line([(x0, y), (x1, y - incline)], 12, LGREY)
    for x in (x0 + 8, x1 - 8):
        c.line([(x, y), (x, FLOOR)], 6, LGREY)


def box(c, x0, x1, h, col=LGREY):
    c.rect(x0, FLOOR - h, x1, FLOOR, col, 3)


def pullup_bar(c, x0, x1, y):
    c.line([(x0, y), (x1, y)], 5, LGREY)
    for x in (x0, x1):
        c.line([(x, y), (x, FLOOR)], 6, PALE)


def band(c, a, b, col=ORANGE):
    c.line([a, b], 3, col)


def cable_stack(c, x, y_handle, top=30, bottom=FLOOR):
    """Weight-stack tower at x with its pulley (returned) on the right side at y_handle."""
    c.rect(x - 18, top, x + 18, bottom, PALE, 4)
    for y in range(top + 14, bottom - 10, 12):
        c.rect(x - 12, y, x + 12, y + 8, LGREY, 2)
    c.circle((x + 18, y_handle), 6, GREY)
    return (x + 18, y_handle)


def cable(c, a, b):
    c.line([a, b], 2.5, GREY)


def handle(c, pos, col=GREY):
    c.circle(pos, 5, col)


def rower_machine(c, seat_x, flywheel=(262, FLOOR - 48)):
    """Rail, stand, flywheel cage, footplate and sliding seat."""
    c.line([(30, FLOOR - 30), (flywheel[0], FLOOR - 30)], 6, LGREY)
    for x in (44, 236):
        c.line([(x, FLOOR - 30), (x, FLOOR)], 6, PALE)
    c.circle(flywheel, 34, LGREY)
    c.circle(flywheel, 28, BG)
    for a in range(0, 180, 45):
        c.line([add(flywheel, vec(a, 26)), add(flywheel, vec(a, -26))], 2, PALE)
    c.circle(flywheel, 6, GREY)
    c.line([(214, FLOOR - 72), (234, FLOOR - 42)], 8, GREY)            # footplate
    c.rect(seat_x - 15, FLOOR - 42, seat_x + 15, FLOOR - 33, GREY, 4)


def sled(c, x, y):
    c.line([(x - 34, y + 10), (x + 30, y + 10), (x + 38, y)], 6, GREY)
    c.rect(x - 28, y - 22, x + 28, y + 6, LGREY, 3)


# --------------------------------------------------------------- export ----
def save_gif(frames, path):
    """One shared palette (<= 31 colours) for the whole animation; identical neighbours merge."""
    sheet = Image.new("RGB", (W, H * len(frames)))
    for i, f in enumerate(frames):
        sheet.paste(f, (0, i * H))
    pal = sheet.quantize(31, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    out, dur = [], []
    for f in q:
        if out and f.tobytes() == out[-1].tobytes():
            dur[-1] += FRAME_MS
        else:
            out.append(f); dur.append(FRAME_MS)
    out[0].save(path, save_all=True, append_images=out[1:], duration=dur, loop=0, optimize=False, disposal=1)


def load_exercises():
    """Merge EXERCISES from every module in Tools/gif_exercises/."""
    here = os.path.dirname(os.path.abspath(__file__))
    sys.path.insert(0, here)
    out = {}
    for m in pkgutil.iter_modules([os.path.join(here, "gif_exercises")]):
        mod = importlib.import_module("gif_exercises." + m.name)
        dup = out.keys() & mod.EXERCISES.keys()
        assert not dup, f"duplicate exercise ids {sorted(dup)} in {m.name}"
        out.update(mod.EXERCISES)
    return out


def render(ex, i):
    func, caption = ex[i]
    return [c.finish(caption) for c in func()]


def contact_sheet(ex, ids, path):
    sheet = Image.new("RGB", (W * 4, H * len(ids)))
    for r, i in enumerate(ids):
        f = render(ex, i)
        for k in range(4):
            sheet.paste(f[k * len(f) // 4], (k * W, r * H))
    sheet.save(path)


def main(args):
    ex = load_exercises()
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Shared", "gifs")
    if args[:1] == ["--sheet"]:
        return contact_sheet(ex, args[2:], args[1])
    for i in args or ex:
        save_gif(render(ex, i), os.path.join(root, i + ".gif"))
        print("wrote", i)


if __name__ == "__main__":
    main(sys.argv[1:])
