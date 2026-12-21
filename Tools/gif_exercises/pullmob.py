"""pulldown, pullup, bandpullup, farmer, bridge, slbridge, catcamel, childpose, hipcircle, hipflexor, stairclimber."""
import math

from draw_gifs import *


def leg2(c, hip, ankle, side, col=SLATE, fa=0):
    """A second (far) leg: hip -> knee -> ankle -> toe."""
    ankle = reach(hip, ankle, THIGH + SHIN)
    knee = ik(hip, ankle, THIGH, SHIN, side)
    toe = add(ankle, (16 * math.cos(math.radians(fa)), 16 * math.sin(math.radians(fa))))
    c.line([hip, knee, ankle, toe], W_LEG, col)
    return knee


# ------------------------------------------------------------ pulldown ----
def pulldown():
    hx = 150
    hip = (hx, FLOOR - 56)
    ank = (hx + 50, FLOOR - 8)
    px = hx + 44                                  # pulley above the bar's start position

    def pose(th, dx, dy):
        sh = add(hip, vec(th, TORSO))
        return dict(hip=hip, torso=th, ankle=ank, kneeside=(0, -1), hd=-th * .6,
                    hand=(sh[0] + dx, sh[1] + dy), hand2=(sh[0] + dx - 2, sh[1] + dy + 2), elbowside=(-.3, 1))
    top, bot = pose(2, 42, -54), pose(-14, 18, 8)
    frames = []
    for p in timeline([(0, top), (.12, top), (.5, bot), (.62, bot), (.95, top), (1, top)], 44):
        c = Canvas(); c.floor()
        c.rect(250, 18, 300, FLOOR, PALE, 4)                             # weight stack
        for y in range(34, FLOOR - 10, 12):
            c.rect(257, y, 293, y + 8, LGREY, 2)
        c.line([(250, 14), (px, 14)], 8, LGREY)                          # overhead arm
        c.circle((px, 14), 6, GREY)
        c.line([(hx - 28, FLOOR - 44), (hx + 14, FLOOR - 44)], 14, GREY)  # seat
        c.line([(hx - 8, FLOOR - 44), (hx - 8, FLOOR)], 6, PALE)
        person(c, p, hot=("arm",))
        c.line([(px, 14), p["hand"]], 2.5, GREY)
        c.circle(p["hand"], 6, GREY)                                      # bar, seen end-on
        c.rect(hx + 22, hip[1] - 24, hx + 40, hip[1] - 8, GREY, 5)       # thigh pad
        c.line([(hx + 31, hip[1] - 24), (hx + 31, hip[1] - 50), (250, hip[1] - 50)], 5, LGREY)
        frames.append(c)
    return frames


# ------------------------------------------------------------ pull-ups ----
def _hang_pose(hx, bar, th, shx, shy, band_knee=False):
    sh = (hx + shx, bar + shy)
    hip = sub = (sh[0] - math.sin(math.radians(th)) * TORSO, sh[1] + math.cos(math.radians(th)) * TORSO)
    p = dict(hip=hip, torso=th, ankle=(hip[0] - 24, hip[1] + 42), kneeside=(1, .3), elbowside=(-.2, 1),
             hand=(hx, bar), hand2=(hx + 3, bar), hd=60, fa=115)
    return p


def pullup():
    hx, bar = 170, 16
    hang = _hang_pose(hx, bar, 0, 0, 68)
    top = _hang_pose(hx, bar, -8, -4, 14)
    top["elbowside"] = (-.5, 1)
    top["hd"] = 90
    frames = []
    for p in timeline([(0, hang), (.14, hang), (.5, top), (.62, top), (.94, hang), (1, hang)], 44):
        c = Canvas(); c.floor()
        pullup_bar(c, 92, 248, bar)
        person(c, p, hot=("arm",))
        c.circle((hx, bar), 3.5, LGREY)
        frames.append(c)
    return frames


def bandpullup():
    hx, bar = 170, 16
    hang = _hang_pose(hx, bar, 0, 0, 68)
    top = _hang_pose(hx, bar, -8, -4, 14)
    top["elbowside"] = (-.5, 1)
    top["hd"] = 90
    for q in (hang, top):
        q["ankle"] = (q["hip"][0] - 26, q["hip"][1] + 42)
        q["kneeside"] = (1, 0)
    frames = []
    for p in timeline([(0, hang), (.14, hang), (.5, top), (.62, top), (.94, hang), (1, hang)], 44):
        c = Canvas(); c.floor()
        pullup_bar(c, 92, 248, bar)
        knee = ik(p["hip"], p["ankle"], THIGH, SHIN, p["kneeside"])
        p["knee"] = knee
        # the band: looped over the bar, the knee rests in the bottom of the loop
        bw = max(2.5, 7 - (knee[1] - bar - 60) / 18)                       # thins as it stretches
        c.line([(hx + 24, bar), (hx + 24, bar + 4), (knee[0] + 9, knee[1] + 14)], bw, PEACH)
        c.line([(hx + 12, bar), (knee[0] - 9, knee[1] + 14)], bw, PEACH)
        c.line([(knee[0] - 9, knee[1] + 14), (knee[0], knee[1] + 19), (knee[0] + 9, knee[1] + 14)], bw, PEACH)
        person(c, p, hot=("arm",))
        c.circle((hx, bar), 3.5, LGREY)
        frames.append(c)
    return frames


# -------------------------------------------------------------- farmer ----
def farmer():
    hip_y = FLOOR - 100
    cx = 150
    stride = 26
    frames = []
    for i in range(44):
        t = i / 44

        def foot(u):
            u %= 1
            if u < .5:                                           # stance: foot slides back under the body
                return (cx + stride - 2 * stride * (u / .5), FLOOR - 8)
            v = (u - .5) / .5                                    # swing: lift and reach forward
            return (cx - stride + 2 * stride * ease(v), FLOOR - 8 - 16 * math.sin(math.pi * v))
        hip = (cx, hip_y + 2 * abs(math.sin(2 * math.pi * t)))
        c = Canvas(); c.floor()
        for k in range(-1, 8):                                   # ground moving under the walker
            x = (k * 52 - t * 104) % 364 - 20
            c.rect(x, FLOOR - 3, x + 14, FLOOR, PALE, 1)
        leg2(c, hip, foot(t + .5), (1, 0), SLATE, 0)
        sh = add(hip, vec(2, TORSO))
        hand = (sh[0] + 2, sh[1] + 68.5)
        p = dict(hip=hip, torso=2, ankle=foot(t), kneeside=(1, 0), hand=hand, hand2=(hand[0] - 4, hand[1]), hd=0,
                 elbowside=(-.3, 1))
        dumbbell(c, (hand[0] - 4, hand[1] + 2), 90, LGREY)       # far weight
        person(c, p, hot=("arm",))
        dumbbell(c, (hand[0], hand[1] + 2), 90, GREY)            # near weight
        frames.append(c)
    return frames


# ------------------------------------------------------------- bridges ----
def _bridge_pose(sx, ax, h, foot_y=FLOOR - 8):
    hip = (sx + math.sqrt(TORSO ** 2 - h ** 2), FLOOR - 12 - h)
    th = -90 - math.degrees(math.asin(h / TORSO))
    return dict(hip=hip, torso=th, ankle=(ax, foot_y), kneeside=(0, -1), hd=math.degrees(math.asin(h / TORSO)),
                hand=(sx + 66, FLOOR - 5), elbowside=(0, -1))


def bridge():
    sx, ax = 70, 172
    frames = []
    lo, hi = _bridge_pose(sx, ax, 0), _bridge_pose(sx, ax, 38)
    for p in timeline([(0, lo), (.1, lo), (.4, hi), (.65, hi), (.92, lo), (1, lo)], 44):
        c = Canvas(); c.floor()
        person(c, p, hot=("leg",))
        frames.append(c)
    return frames


def slbridge():
    sx, ax = 70, 172
    frames = []
    lo, hi = _bridge_pose(sx, ax, 0), _bridge_pose(sx, ax, 36)
    for p in timeline([(0, lo), (.1, lo), (.4, hi), (.65, hi), (.92, lo), (1, lo)], 44):
        c = Canvas(); c.floor()
        hip = p["hip"]
        knee = ik(hip, p["ankle"], THIGH, SHIN, (0, -1))
        d = (knee[0] - hip[0], knee[1] - hip[1])                  # the free leg stays straight, parallel to the working thigh
        n = math.hypot(*d)
        free = (hip[0] + d[0] / n * (THIGH + SHIN), hip[1] + d[1] / n * (THIGH + SHIN))
        c.line([hip, free], W_LEG, SLATE)
        person(c, p, hot=("leg",))
        frames.append(c)
    return frames


# ------------------------------------------------------------ cat-camel ----
def catcamel():
    kx, hy = 105, FLOOR - 58                                      # knees under hips
    hip = (kx, hy)
    handx = 172
    sh = (handx, FLOOR - 5 - 66)
    frames = []
    for t in timeline([(0, dict(b=-20, hd=125)), (.5, dict(b=14, hd=55)), (1, dict(b=-20, hd=125))], 48):
        c = Canvas(); c.floor()
        c.rect(55, FLOOR - 3, 215, FLOOR, PALE, 1)
        c.line([hip, (kx, FLOOR - 8), (kx - 48, FLOOR - 8), (kx - 33, FLOOR - 8)], W_LEG, NAVY)     # thigh, shin, foot
        sp = [(lerp(hip[0], sh[0], u / 10), lerp(hip[1], sh[1], u / 10) + t["b"] * 4 * (u / 10) * (1 - u / 10) * 1.0)
              for u in range(11)]
        c.line([sh, (handx, FLOOR - 5)], W_ARM, SLATE)
        c.line(sp, W_TORSO, ORANGE)
        head = add(sh, vec(t["hd"], HEAD_R + 12))
        c.line([sh, head], W_NECK, NAVY)
        c.circle(head, HEAD_R, NAVY)
        frames.append(c)
    return frames


# ------------------------------------------------------------ child pose ----
def childpose():
    kx = 160
    ank = (kx - 48, FLOOR - 8)
    knee = (kx, FLOOR - 8)
    allfours = dict(hip=(kx, FLOOR - 60), torso=77, ankle=ank, knee=knee, hand=(kx + 58.5, FLOOR - 5), hd=-20,
                    elbowside=(.5, -1))
    rest = dict(hip=(kx - 40, FLOOR - 36), torso=84, ankle=ank, knee=knee, hand=(kx + 82, FLOOR - 5), hd=48,
                elbowside=(.5, -1))
    breath = dict(rest, torso=88, hip=(kx - 40, FLOOR - 33))
    frames = []
    for p in timeline([(0, allfours), (.1, allfours), (.45, rest), (.62, breath), (.78, rest), (.88, breath), (.94, rest), (1, allfours)], 52):
        c = Canvas(); c.floor()
        c.rect(40, FLOOR - 3, 250, FLOOR, PALE, 1)
        sh, hand = person(c, p, hot=())
        c.line([p["hip"], sh], W_TORSO, ORANGE)                # the back that is lengthening
        c.line([sh, hand], W_ARM, SLATE)
        head = add(sh, vec(p["torso"] + p["hd"], HEAD_R + 8))
        c.line([sh, head], W_NECK, NAVY)
        c.circle(head, HEAD_R, NAVY)
        frames.append(c)
    return frames


# ------------------------------------------------------------ hip circle ----
def hipcircle():
    """Standing, one knee lifted and drawn round in a circle, seen from the front."""
    cx, hy = 160, FLOOR - 104
    sy = hy - 62
    C, r = (cx + 30, hy + 38), 18
    frames = []
    for i in range(48):
        a = 2 * math.pi * i / 48 + math.pi / 2                  # starts at the bottom of the circle
        c = Canvas(); c.floor(cx - 12)
        # ghost of the path
        for k in range(36):
            q = 2 * math.pi * k / 36
            c.circle((C[0] + r * math.cos(q), C[1] + r * math.sin(q)), 1.8, PEACH)
        c.line([(cx - 12, hy), (cx - 12, FLOOR - 7), (cx - 26, FLOOR - 7)], W_LEG, NAVY)           # standing leg
        K = (C[0] + r * math.cos(a), C[1] + r * math.sin(a))
        A = (K[0] + (K[0] - (cx + 12)) * .25 - 6, K[1] + 40)
        c.line([(cx + 12, hy), K, A], W_LEG, ORANGE)
        c.line([(cx, hy), (cx, sy)], 32, NAVY)                                                      # torso
        c.line([(cx, sy), (cx, sy - 10)], W_NECK, NAVY)
        c.circle((cx, sy - 24), HEAD_R, NAVY)
        for d in (-1, 1):                                                                             # hands on hips
            c.line([(cx + d * 16, sy + 4), (cx + d * 40, sy + 30), (cx + d * 17, hy + 2)], W_ARM, SLATE)
        frames.append(c)
    return frames


# ------------------------------------------------------------ hip flexor ----
def hipflexor():
    kx = 112                                                      # back knee on the floor
    knee = (kx, FLOOR - 8)
    ank = (kx - 48, FLOOR - 8)
    fa = (kx + 58, FLOOR - 8)                                     # front foot
    frames = []
    for t in timeline([(0, dict(a=2, up=0)), (.12, dict(a=2, up=0)), (.5, dict(a=24, up=1)), (.8, dict(a=24, up=1)),
                       (.96, dict(a=2, up=0)), (1, dict(a=2, up=0))], 48):
        c = Canvas(); c.floor()
        c.rect(40, FLOOR - 3, 200, FLOOR, PALE, 1)
        hip = add(knee, vec(t["a"], THIGH))
        torso = -2 - 6 * t["up"]
        sh = add(hip, vec(torso, TORSO))
        leg2(c, hip, fa, (1, -.1), NAVY, 0)                       # front leg, shin vertical
        p = dict(hip=hip, torso=torso, ankle=ank, knee=knee, fa=0, hd=55,
                 hand=(sh[0] - 8, sh[1] - 68), elbowside=(.3, -.5),
                 hand2=(hip[0] + 22, hip[1] - 4))
        person(c, p, hot=("leg", "arm"))
        frames.append(c)
    return frames


# ----------------------------------------------------------- stair climber ----
def stairclimber():
    run, rise = 30, 22
    cx = 150
    hip = (cx, FLOOR - 112)
    TL = FLOOR - 12                                               # tread height under the low foot
    low_a = (cx - 10, TL - 8)
    high_a = (cx - 10 + run, TL - rise - 8)
    frames = []
    for i in range(48):
        t = i / 48
        u = (t * 2) % 1
        s = u                                                      # stairs travel one step per half cycle
        c = Canvas(); c.floor()
        # staircase: a sawtooth sliding down-left along the slope
        pts = []
        for k in range(-4, 12):
            x0 = cx - 10 - run / 2 + k * run - s * run
            y0 = TL - k * rise + s * rise
            pts += [(x0, y0 + rise), (x0, y0), (x0 + run, y0)]
        poly = [(x, min(y, FLOOR)) for x, y in pts if -40 < x < 360]
        poly = [(max(0, min(W, x)), y) for x, y in poly]
        c.d.polygon([(x * SS, y * SS) for x, y in poly + [(poly[-1][0], FLOOR), (poly[0][0], FLOOR)]], PALE)
        c.line([p for p in poly], 5, LGREY)
        c.rect(0, FLOOR - 3, 60, FLOOR + 2, BG)
        c.floor()

        def pos(first):
            if first:                                              # leg that descends with the stairs (stance)
                return (lerp(high_a[0], low_a[0], s), lerp(high_a[1], low_a[1], s))
            return (lerp(low_a[0], high_a[0], s), lerp(low_a[1], high_a[1], s) - 22 * math.sin(math.pi * s))
        swap = int(t * 2) % 2
        near, far = (pos(False), pos(True)) if swap == 0 else (pos(True), pos(False))
        leg2(c, hip, far, (1, 0), ORANGE, 0)
        sh = add(hip, vec(6, TORSO))
        rail_y = sh[1] + 36
        c.line([(285, FLOOR), (285, 50)], 8, PALE)
        c.line([(sh[0] + 52, rail_y), (285, rail_y)], 6, LGREY)
        p = dict(hip=hip, torso=6, ankle=near, kneeside=(1, 0), hand=(sh[0] + 44, rail_y - 2), hd=0, elbowside=(-.3, 1))
        person(c, p, hot=("leg",))
        frames.append(c)
    return frames


EXERCISES = {
    "pulldown": (pulldown, "elbows to your pockets, chest up"),
    "pullup": (pullup, "shoulders down first, chin over the bar"),
    "bandpullup": (bandpullup, "knee in the band, pull your chest up"),
    "farmer": (farmer, "tall, ribs down, grip hard, walk"),
    "bridge": (bridge, "finish with your glutes, not your back"),
    "slbridge": (slbridge, "hips level, drive through the heel"),
    "catcamel": (catcamel, "small and slow, no forcing the ends"),
    "childpose": (childpose, "sink back, breathe into your back"),
    "hipcircle": (hipcircle, "big slow circles, stand tall"),
    "hipflexor": (hipflexor, "tuck the pelvis, then shift forward"),
    "stairclimber": (stairclimber, "tall, light hands, whole foot on the step"),
}
