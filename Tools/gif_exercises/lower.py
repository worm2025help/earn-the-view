"""backsquat, frontsquat, bwsquat, bss, splitsquat, revlunge, calfraise, soleus, broadjump, sled, tbdl."""
import math

import draw_gifs as dg
from draw_gifs import *

CX = 150


# ------------------------------------------------------------ helpers ----
def leg2(c, hip, ankle, fa=0, side=(1, 0), col=NAVY):
    """A second leg (hip -> knee -> ankle -> toe), drawn behind the main figure."""
    ankle = reach(hip, ankle, THIGH + SHIN)
    knee = ik(hip, ankle, THIGH, SHIN, side)
    f = math.radians(fa)
    c.line([hip, knee, ankle, add(ankle, (16 * math.cos(f), 16 * math.sin(f)))], W_LEG, col)


def plate(c, pos, r=13, col=GREY):
    """Weight plate seen end-on."""
    c.circle(pos, r, col)
    c.circle(pos, 4, LGREY)


def shoulder(p):
    return add(p["hip"], vec(p["torso"], dg.TORSO))


class scaled:
    """Temporarily shrink the figure (body proportions) so a tall pose still fits the frame."""
    NAMES = ("THIGH", "SHIN", "TORSO", "UARM", "FARM", "HEAD_R", "W_TORSO", "W_LEG", "W_ARM", "W_NECK")

    def __init__(self, k):
        self.k = k

    def __enter__(self):
        self.old = {n: getattr(dg, n) for n in self.NAMES}
        for n, v in self.old.items():
            setattr(dg, n, v * self.k)

    def __exit__(self, *a):
        for n, v in self.old.items():
            setattr(dg, n, v)


def vec_deg(a, b):
    """Compass angle (0 = up, 90 = right) from a to b."""
    return math.degrees(math.atan2(b[0] - a[0], a[1] - b[1]))


def neutral_head(p, k=.75):
    return -p["torso"] * k


def pole(c, x, y0=FLOOR, y1=60):
    c.line([(x, y0), (x, y1)], 6, PALE)


# ------------------------------------------------------------ squats -----
def squat_poses():
    ank = (CX, FLOOR - 8)
    up = dict(hip=(CX + 2, FLOOR - 106), torso=3, ankle=ank)
    dn = dict(hip=(CX - 34, FLOOR - 54), torso=38, ankle=ank)
    return up, dn


def backsquat():
    up, dn = squat_poses()
    frames = []
    for p in timeline([(0, up), (.12, up), (.52, dn), (.62, dn), (.98, up), (1, up)], 46):
        c = Canvas(); c.floor(CX)
        sh = shoulder(p)
        bar = add(add(sh, vec(p["torso"] - 90, 9)), vec(p["torso"], -3))          # on the upper back
        p["hd"] = neutral_head(p)
        p["hand"] = add(bar, (7, 3)); p["elbowside"] = (-1, .7)                     # elbows down and back
        sh, hand = person(c, p, hot=("leg",))
        plate(c, bar, 13)
        c.line([sh, ik(sh, hand, UARM, FARM, p["elbowside"]), hand], W_ARM, SLATE)   # hands stay in front of the bar
        frames.append(c)
    return frames


def frontsquat():
    up, dn = squat_poses()
    dn = dict(dn, hip=(CX - 28, FLOOR - 54), torso=26)                                 # more upright than the back squat
    frames = []
    for p in timeline([(0, up), (.12, up), (.52, dn), (.62, dn), (.98, up), (1, up)], 46):
        c = Canvas(); c.floor(CX)
        sh = shoulder(p)
        bar = add(add(sh, vec(p["torso"] + 90, 11)), vec(p["torso"], 1))           # across the front delts
        p["hd"] = neutral_head(p, .5)
        elbow = add(sh, vec(p["torso"] + 74, 42))                                    # elbows high, pointing ahead
        p["elbow"] = elbow
        p["hand"] = add(bar, vec(p["torso"], -6))
        sh, hand = person(c, p, hot=("leg",))
        plate(c, bar, 12)
        c.line([elbow, add(elbow, vec(vec_deg(elbow, hand), 18))], W_ARM, SLATE)      # forearm in front of the bar
        frames.append(c)
    return frames


def bwsquat():
    up, dn = squat_poses()
    frames = []
    for p in timeline([(0, up), (.12, up), (.52, dn), (.62, dn), (.98, up), (1, up)], 46):
        c = Canvas(); c.floor(CX)
        sh = shoulder(p)
        p["hd"] = neutral_head(p)
        p["hand"] = add(sh, (67, 2 - 8 * ease(p["torso"] / 38)))                    # arms out front as a counterweight
        p["elbowside"] = (0, 1)
        person(c, p, hot=("leg",))
        frames.append(c)
    return frames


def bss():
    fx, by = 188, FLOOR - 50                                                          # front ankle x, bench height
    ank = (fx, FLOOR - 8)
    rear = (86, by - 14)                                                              # rear instep rests on the bench
    up = dict(hip=(fx - 34, FLOOR - 103), torso=6, ankle=ank)
    dn = dict(hip=(fx - 40, FLOOR - 62), torso=12, ankle=ank)
    frames = []
    for p in timeline([(0, up), (.12, up), (.52, dn), (.62, dn), (.98, up), (1, up)], 46):
        c = Canvas(); c.floor(fx)
        bench(c, 36, 96, by)
        leg2(c, p["hip"], rear, fa=0, side=(0, 1), col=NAVY)
        # the rear toe points back: mirror the foot so it trails behind the ankle
        c.line([rear, add(rear, (-16, 0))], W_LEG, NAVY)
        sh = shoulder(p)
        p["hd"] = neutral_head(p)
        p["hand"] = add(sh, (2, 66)); p["elbowside"] = (-.5, 1)
        person(c, p, hot=("leg",))
        dumbbell(c, add(p["hand"], (0, 6)))
        frames.append(c)
    return frames


def splitsquat():
    fx = CX + 48
    front = (fx, FLOOR - 8)
    rear = (CX - 56, FLOOR - 22)                                                      # back heel up, toe on the floor
    up = dict(hip=(CX - 2, FLOOR - 94), torso=0, ankle=front)
    dn = dict(hip=(CX - 5, FLOOR - 60), torso=0, ankle=front)
    frames = []
    for p in timeline([(0, up), (.12, up), (.52, dn), (.62, dn), (.98, up), (1, up)], 46):
        c = Canvas(); c.floor(CX)
        leg2(c, p["hip"], rear, fa=60, side=(0, 1), col=ORANGE)
        sh = shoulder(p)
        p["hd"] = 0
        p["hand"] = add(p["hip"], (10, -4)); p["elbowside"] = (-1, .2)             # hands on hips
        person(c, p, hot=("leg",))
        frames.append(c)
    return frames


def revlunge():
    fx = 186
    front = (fx, FLOOR - 8)
    stand = dict(hip=(fx, FLOOR - 104), torso=0, ankle=front, foot=(fx - 2, FLOOR - 8, 0))
    swing = dict(hip=(fx - 6, FLOOR - 102), torso=2, ankle=front, foot=(fx - 40, FLOOR - 42, 25))
    stepped = dict(hip=(fx - 14, FLOOR - 98), torso=4, ankle=front, foot=(fx - 106, FLOOR - 22, 60))
    bottom = dict(hip=(fx - 50, FLOOR - 62), torso=10, ankle=front, foot=(fx - 106, FLOOR - 22, 60))
    mid_up = dict(hip=(fx - 30, FLOOR - 80), torso=6, ankle=front, foot=(fx - 106, FLOOR - 22, 60))
    swing2 = dict(hip=(fx - 6, FLOOR - 102), torso=2, ankle=front, foot=(fx - 60, FLOOR - 40, 25))
    keys = [(0, stand), (.07, stand), (.17, swing), (.27, stepped), (.5, bottom), (.6, bottom),
            (.74, mid_up), (.84, swing2), (.93, stand), (1, stand)]
    frames = []
    for p in timeline(keys, 56):
        c = Canvas(); c.floor(fx)
        fx0, fy0, ffa = p["foot"]
        leg2(c, p["hip"], (fx0, fy0), fa=ffa, side=(0, 1) if fx0 < fx - 20 else (1, 0), col=NAVY)
        p["hd"] = -p["torso"] * .5
        p["hand"] = add(p["hip"], (10, -4)); p["elbowside"] = (-1, .2)
        person(c, p, hot=("leg",))
        frames.append(c)
    return frames


# --------------------------------------------------------------- calves ---
def calf_frames(bend, step, cap_fa=(-22, 48)):
    """Heel raise. bend = knees stay softly bent; step = stand on a step edge (heels hang off, lower below it)."""
    k = .88
    px = CX - 20                                                                      # ball of the foot
    top_y = FLOOR - (11 if step else 0)                                               # surface the toes rest on
    pole_x = CX + 30
    dn_fa, up_fa = cap_fa
    frames = []
    with scaled(k):
        leg = (dg.THIGH + dg.SHIN)
        for t in timeline([(0, dict(fa=dn_fa)), (.28, dict(fa=up_fa)), (.40, dict(fa=up_fa)),
                           (.90, dict(fa=dn_fa)), (1, dict(fa=dn_fa))], 46):
            c = Canvas(); c.floor(CX)
            fa = t["fa"]
            f = math.radians(fa)
            toe = (px + 16, top_y - 7)                                                # centre of the forefoot, fixed
            ankle = (toe[0] - 16 * math.cos(f), toe[1] - 16 * math.sin(f))
            if step:
                box(c, px + 2, px + 90, 11, LGREY)
            p = dict(ankle=ankle, fa=fa)
            if bend:                                                                  # knees stay bent, hips over the feet
                p.update(hip=(ankle[0] - 22, ankle[1] - 0.84 * leg), torso=2, kneeside=(1, 0))
            else:
                hip = (ankle[0] + 4, ankle[1] - (leg - .3))
                p.update(hip=hip, torso=0, knee=lerp(hip, ankle, dg.THIGH / leg))
            sh = shoulder(p)
            p["hd"] = 0
            p["hand"] = (pole_x, sh[1] + 36); p["elbowside"] = (-.3, 1)
            pole(c, pole_x, FLOOR, 70)
            person(c, p, hot=("leg",))
            frames.append(c)
    return frames


def calfraise():
    return calf_frames(False, True)


def soleus():
    return calf_frames(True, False, (-8, 52))


# ------------------------------------------------------------ broad jump --
def broadjump():
    a0 = 70                                                                           # ankle x at take-off
    land_x = 236
    def P(hip, torso, ankle, fa, arm):
        return dict(hip=hip, torso=torso, ankle=ankle, fa=fa, arm=arm)
    stand = P((a0, FLOOR - 104), 0, (a0, FLOOR - 8), 0, 180)
    load = P((a0 - 34, FLOOR - 56), 44, (a0, FLOOR - 8), 0, 235)
    toe_ank = (a0 + 6, FLOOR - 22)
    drive = P(add(toe_ank, vec(40, 95)), 40, toe_ank, 60, 40)
    land = P((land_x - 34, FLOOR - 56), 42, (land_x, FLOOR - 8), 0, 85)
    end = P((land_x, FLOOR - 104), 0, (land_x, FLOOR - 8), 0, 180)

    def mix(a, b, u):
        return {k: lerp(a[k], b[k], u) for k in a}

    poses = []
    poses += [stand] * 5
    poses += [mix(stand, load, ease(i / 9)) for i in range(1, 10)]                    # load back and down
    poses += [load] * 2
    poses += [mix(load, drive, (i / 5) ** 1.5) for i in range(1, 6)]                  # explode
    n = 13
    for i in range(1, n + 1):                                                         # flight
        u = i / n
        q = mix(drive, land, u)
        q["hip"] = (q["hip"][0], q["hip"][1] - 36 * 4 * u * (1 - u))
        q["ankle"] = (q["ankle"][0], q["ankle"][1] - 52 * 4 * u * (1 - u))
        q["arm"] = lerp(40, 85, ease(u))
        q["fa"] = lerp(60, 0, ease(min(1, u * 1.5)))
        poses.append(q)
    poses += [land] * 4
    poses += [mix(land, end, ease(i / 8)) for i in range(1, 9)]
    poses += [end] * 8
    frames = []
    for p in poses:
        c = Canvas(); c.floor()
        c.rect(a0 + 12, FLOOR - 6, a0 + 15, FLOOR, PEACH, 1)                           # take-off line
        c.rect(a0 + 12, FLOOR + 3, land_x + 18, FLOOR + 5, PALE, 1)                    # distance marker
        sh = shoulder(p)
        p["hd"] = -p["torso"] * .5
        p["hand"] = add(sh, vec(p["arm"], 60)); p["elbowside"] = (-.3, 1)
        person(c, p, hot=("leg",))
        frames.append(c)
    return frames


# ---------------------------------------------------------------- sled ----
def sled_push():
    hip = (112, FLOOR - 84)
    torso = 58
    frames = []
    n = 48
    for i in range(n):
        ph = i / n

        def foot(phase):
            phase %= 1
            if phase < .5:                                                            # stance: toe fixed on the ground
                s = phase / .5
                fa = 55 * ease(max(0, (s - .55) / .45))
                toe_x = hip[0] + 36 - 88 * s
                return (toe_x - 16 * math.cos(math.radians(fa)), FLOOR - 8 - 16 * math.sin(math.radians(fa))), fa
            s = (phase - .5) / .5                                                     # swing: lift and reach
            a0 = (hip[0] - 61, FLOOR - 21)
            a1 = (hip[0] + 20, FLOOR - 8)
            x = lerp(a0[0], a1[0], ease(s))
            y = lerp(a0[1], a1[1], s) - 36 * math.sin(math.pi * s)
            return (x, y), 55 * (1 - s) ** 1.5
        h = (hip[0], hip[1] + 2 * math.sin(4 * math.pi * ph))
        c = Canvas(); c.floor()
        for k in range(-1, 9):                                                        # floor ticks slide back as we advance
            x = k * 44 - 176 * ph
            c.rect(x, FLOOR + 2, x + 3, FLOOR + 8, PALE, 1)
        sh = add(h, vec(torso, TORSO))
        hand = (sh[0] + 68, sh[1] + 10)
        sled(c, hand[0] + 24, FLOOR - 13)
        c.rect(hand[0] - 3, hand[1], hand[0] + 3, FLOOR - 34, GREY, 2)                # upright handle post
        far, fa_far = foot(ph + .5)
        near, fa_near = foot(ph)
        leg2(c, h, far, fa_far, side=(1, 0), col=PEACH)
        p = dict(hip=h, torso=torso, ankle=near, fa=fa_near, hd=-34, hand=hand, elbowside=(0, 1))
        person(c, p, hot=("leg",))
        c.circle(hand, 6, GREY)
        frames.append(c)
    return frames


# ------------------------------------------------------- trap-bar deadlift
def tbdl():
    bx = CX + 8                                                                        # hands (and bar) over mid-foot
    ank = (CX, FLOOR - 8)
    frames = []
    for t in timeline([(0, dict(u=0)), (.12, dict(u=0)), (.50, dict(u=1)), (.62, dict(u=1)),
                       (.96, dict(u=0)), (1, dict(u=0))], 46):
        u = t["u"]
        c = Canvas(); c.floor(CX)
        torso = lerp(42, 0, u)
        hip_y = lerp(FLOOR - 61, FLOOR - 104, u ** 1.2)
        sh_y = hip_y - TORSO * math.cos(math.radians(torso))
        hip = (bx - TORSO * math.sin(math.radians(torso)), hip_y)
        hand = (bx, sh_y + 66)
        plate(c, add(hand, (0, 16)), 22, GREY)                                                       # the bar rides with the hands
        p = dict(hip=hip, torso=torso, ankle=ank, hd=-torso * .6, hand=hand, elbowside=(-1, 0))
        person(c, p, hot=("leg",))
        c.line([add(hand, (-9, 0)), add(hand, (9, 0))], 7, GREY)                       # the handle in the fists
        frames.append(c)
    return frames


EXERCISES = {
    "backsquat": (backsquat, "bar on your back, chest up, sit down"),
    "frontsquat": (frontsquat, "elbows high, stay tall, knees out"),
    "bwsquat": (bwsquat, "chest tall, knees track over your toes"),
    "bss": (bss, "back foot up, drop straight down"),
    "splitsquat": (splitsquat, "drop straight down, front heel stays flat"),
    "revlunge": (revlunge, "step back, lower, push through the front foot"),
    "calfraise": (calfraise, "up on your toes, lower for three seconds"),
    "soleus": (soleus, "knees bent, heels up, slow down"),
    "broadjump": (broadjump, "load, swing, jump, land quietly"),
    "sled": (sled_push, "low and long, drive through the floor"),
    "tbdl": (tbdl, "push the floor away, bar close, back flat"),
}
