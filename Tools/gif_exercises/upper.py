"""bbrow, csrow, tablerow, dbbench, inclinedb, dbohp, dbcurl, ezcurl, hammer, latraise."""
import math

from draw_gifs import *


def _plate(c, pos, r=15):
    """Barbell or EZ-bar seen end-on: a plate disc with the bar in its middle."""
    c.circle(pos, r, GREY)
    c.circle(pos, 4, LGREY)


def _db_side(c, pos, deg):
    """Dumbbell seen from the side, handle at deg from vertical (smaller than the framework one)."""
    a, b = add(pos, vec(deg, -11)), add(pos, vec(deg, 11))
    c.line([a, b], 5, GREY)
    for e in (a, b):
        c.line([add(e, vec(deg + 90, -8)), add(e, vec(deg + 90, 8))], 8, GREY)


# ------------------------------------------------------------------ rows ----
def bbrow():
    cx = 150
    ank = (cx, FLOOR - 8)
    base = dict(hip=(cx - 42, FLOOR - 92), torso=58, ankle=ank, hd=-25, elbowside=(-1, -.5))
    sh = add(base["hip"], vec(58, TORSO))
    dn = dict(base, elbow=(sh[0], sh[1] + 35), hand=(sh[0], sh[1] + 67))        # arms hang, bar over mid-foot
    up = dict(base, elbow=(sh[0] - 29, sh[1] - 14), hand=(sh[0] - 16, sh[1] + 19))   # elbow back past the torso, bar at the belly
    frames = []
    for p in timeline([(0, dn), (.1, dn), (.45, up), (.58, up), (.95, dn), (1, dn)], 44):
        c = Canvas(); c.floor(cx)
        person(c, p, hot=("arm",))
        c.circle(add(p["hip"], vec(p["torso"], TORSO)), 6, ORANGE)
        _plate(c, p["hand"], 16)
        frames.append(c)
    return frames


def csrow():
    ax, ay = 62, FLOOR - 16                       # toes on the floor, body one straight line up the pad
    ang = 45
    hip = add((ax, ay), vec(90 - ang, THIGH + SHIN - .1))
    sh = add(hip, vec(ang, TORSO))
    base = dict(hip=hip, torso=ang, ankle=(ax, ay), fa=100, hd=12, elbowside=(-1, -.6),
                knee=((hip[0] + ax) / 2, (hip[1] + ay) / 2))
    dn = dict(base, elbow=(sh[0] + 2, sh[1] + 35), hand=(sh[0] + 4, sh[1] + 67))
    up = dict(base, elbow=(sh[0] - 24, sh[1] + 2), hand=(sh[0] - 24, sh[1] + 36))   # elbow up behind the shoulder, forearm vertical
    n = vec(ang + 90, 19)                         # pad sits under the chest, on the chest side of the body
    p0 = add(add(hip, vec(ang, 6)), n)
    p1 = add(add(sh, vec(ang, 8)), n)
    frames = []
    for p in timeline([(0, dn), (.1, dn), (.45, up), (.58, up), (.95, dn), (1, dn)], 44):
        c = Canvas(); c.floor()
        c.line([p0, p1], 12, LGREY)                                  # incline pad
        for q in (p0, p1):
            c.line([(q[0] + 2, q[1]), (q[0] + 2, FLOOR)], 6, LGREY)
        c.line([(p0[0] - 10, FLOOR - 3), (p1[0] + 14, FLOOR - 3)], 6, PALE)
        person(c, p, hot=("arm",))
        c.circle(sh, 6, ORANGE)
        dumbbell(c, p["hand"])
        frames.append(c)
    return frames


def tablerow():
    ax, ay = 50, FLOOR - 8                        # heels on the floor, body one stiff plank
    L = THIGH + SHIN + TORSO

    def sh_at(th):
        return add((ax, ay), (L * math.cos(math.radians(th)), -L * math.sin(math.radians(th))))
    th_up = 30
    hx, hy = add(sh_at(th_up), (-14, -12))          # hands grip the table edge, fixed in space
    lo, hi = 5.0, th_up                           # bottom: arms straight
    for _ in range(40):
        th_dn = (lo + hi) / 2
        if math.dist(sh_at(th_dn), (hx, hy)) > 66: lo = th_dn
        else: hi = th_dn

    def pose(th, top=False):
        hip = add((ax, ay), ((THIGH + SHIN) * math.cos(math.radians(th)), -(THIGH + SHIN) * math.sin(math.radians(th))))
        s = sh_at(th)
        elbow = (s[0] - 14, s[1] + 22) if top else ik(s, (hx, hy), UARM, FARM, (-1, .5))   # top: elbows down and back
        return dict(hip=hip, torso=90 - th, ankle=(ax, ay), fa=-82, hand=(hx, hy), elbow=elbow, hd=0,
                    knee=((hip[0] + ax) / 2, (hip[1] + ay) / 2))
    dn, up = pose(th_dn), pose(th_up, True)
    frames = []
    for p in timeline([(0, dn), (.1, dn), (.45, up), (.58, up), (.95, dn), (1, dn)], 44):
        c = Canvas(); c.floor()
        c.rect(24, hy - 10, hx + 12, hy + 2, PALE, 3)                 # table top
        c.line([(34, hy + 2), (34, FLOOR)], 6, PALE)                 # far legs
        c.line([(hx + 4, hy + 2), (hx + 4, FLOOR)], 6, PALE)
        person(c, p, hot=("arm",))
        c.circle(add(p["hip"], vec(p["torso"], TORSO)), 6, ORANGE)
        frames.append(c)
    return frames


# ----------------------------------------------------------------- presses ----
def dbbench():
    bx0, bx1, by = 92, 236, FLOOR - 52
    hip = (206, by - 6 - 12)                      # lying on the pad, head to the left
    base = dict(hip=hip, torso=-90, ankle=(250, FLOOR - 8), fa=0, kneeside=(.5, -1), hd=-6, elbowside=(.4, 1))
    sh = add(hip, vec(-90, TORSO))
    dn = dict(base, elbow=(sh[0] + 14, sh[1] + 14), hand=(sh[0] + 14, sh[1] - 20))   # elbows tucked, forearms vertical
    up = dict(base, elbow=(sh[0] + 5, sh[1] - 35), hand=(sh[0] + 4, sh[1] - 66))
    frames = []
    for p in timeline([(0, up), (.08, up), (.45, dn), (.58, dn), (.95, up), (1, up)], 44):
        c = Canvas(); c.floor()
        bench(c, bx0, bx1, by)
        person(c, p, hot=("arm",))
        dumbbell(c, p["hand"])
        frames.append(c)
    return frames


def inclinedb():
    ang = -48                                     # torso leaned back against the pad
    hip = (190, FLOOR - 66)
    seat_y = hip[1] + 18
    sh = add(hip, vec(ang, TORSO))
    base = dict(hip=hip, torso=ang, ankle=(hip[0] + 40, FLOOR - 8), fa=0, kneeside=(.4, -1), hd=14, elbowside=(-.2, 1))
    up = dict(base, hand=(sh[0] + 6, sh[1] - 66))
    dn = dict(base, elbow=(sh[0] + 22, sh[1] + 22), hand=(sh[0] + 23, sh[1] - 12))
    up = dict(up, elbow=(sh[0] + 8, sh[1] - 34))
    n = vec(ang - 90, 19)                         # pad lies behind the back
    q0 = add(add(hip, vec(ang, -8)), n)
    q1 = add(add(sh, vec(ang, 22)), n)
    frames = []
    for p in timeline([(0, up), (.08, up), (.45, dn), (.58, dn), (.95, up), (1, up)], 44):
        c = Canvas(); c.floor()
        c.line([(hip[0] - 34, seat_y), (hip[0] + 26, seat_y)], 12, LGREY)      # seat
        c.line([q0, q1], 12, LGREY)                                              # back pad
        for x in (hip[0] - 26, hip[0] + 18):
            c.line([(x, seat_y), (x, FLOOR)], 6, LGREY)
        c.line([((q0[0] + q1[0]) / 2 + 6, (q0[1] + q1[1]) / 2 + 6), (hip[0] - 26, seat_y)], 6, LGREY)
        person(c, p, hot=("arm",))
        dumbbell(c, p["hand"])
        frames.append(c)
    return frames


def dbohp():
    ang = -6
    hip = (140, FLOOR - 66)
    seat_y = hip[1] + 18
    sh = add(hip, vec(ang, TORSO))
    base = dict(hip=hip, torso=ang, ankle=(hip[0] + 46, FLOOR - 8), fa=0, hd=4, elbowside=(.1, 1))
    dn = dict(base, elbow=(sh[0] + 7, sh[1] + 26), hand=(sh[0] + 5, sh[1] - 6))
    up = dict(base, elbow=(sh[0] + 1, sh[1] - 34), hand=(sh[0] - 2, sh[1] - 66))
    n = vec(ang - 90, 19)
    q0 = add(add(hip, vec(ang, -6)), n)
    q1 = add(add(sh, vec(ang, 6)), n)
    frames = []
    for p in timeline([(0, dn), (.1, dn), (.5, up), (.62, up), (.96, dn), (1, dn)], 44):
        c = Canvas(); c.floor()
        c.line([(hip[0] - 30, seat_y), (hip[0] + 34, seat_y)], 12, LGREY)
        c.line([q0, q1], 12, LGREY)
        for x in (hip[0] - 22, hip[0] + 26):
            c.line([(x, seat_y), (x, FLOOR)], 6, LGREY)
        person(c, p, hot=("arm",))
        dumbbell(c, p["hand"])
        frames.append(c)
    return frames


# ------------------------------------------------------------------ curls ----
def _curl(bell, hammer_grip=False):
    cx = 150
    base = dict(hip=(cx, FLOOR - 106), torso=0, ankle=(cx, FLOOR - 8))
    sh = add(base["hip"], vec(0, TORSO))
    elbow = (sh[0] + 3, sh[1] + 34.8)             # pinned at the side the whole time
    frames = []
    for a in timeline([(0, dict(a=176)), (.1, dict(a=176)), (.5, dict(a=36)), (.62, dict(a=36)), (.96, dict(a=176)), (1, dict(a=176))], 44):
        p = dict(base, elbow=elbow, hand=add(elbow, vec(a["a"], FARM)))
        c = Canvas(); c.floor(cx)
        person(c, p, hot=("arm",))
        if hammer_grip:
            _db_side(c, p["hand"], a["a"] + 90)      # handle runs front-to-back, thumbs up
        else:
            bell(c, p["hand"])
        frames.append(c)
    return frames


def dbcurl(): return _curl(lambda c, pos: dumbbell(c, pos))
def ezcurl(): return _curl(lambda c, pos: _plate(c, pos, 13))
def hammer(): return _curl(None, True)


# ------------------------------------------------------------ lateral raise ----
def latraise():
    cx = 160                                      # front view: the raise happens in the plane facing us
    hy, sy = FLOOR - 106, FLOOR - 166
    frames = []
    for t in timeline([(0, dict(r=6)), (.1, dict(r=6)), (.5, dict(r=88)), (.62, dict(r=88)), (.96, dict(r=6)), (1, dict(r=6))], 44):
        c = Canvas(); c.floor(cx)
        for d in (-1, 1):
            c.line([(cx + d * 9, hy), (cx + d * 14, FLOOR - 8), (cx + d * 28, FLOOR - 8)], W_LEG, NAVY)   # legs, feet out
        c.line([(cx, hy), (cx, sy)], 34, NAVY)                                                  # torso
        c.line([(cx, sy), (cx, sy - 14)], W_NECK, NAVY)
        c.circle((cx, sy - 24), HEAD_R, NAVY)
        for d in (-1, 1):
            s = (cx + d * 20, sy + 2)
            hand = add(s, (d * 68.4 * math.sin(math.radians(t["r"])), 68.4 * math.cos(math.radians(t["r"]))))
            c.line([s, ik(s, hand, UARM, FARM, (d * .3, -1)), hand], W_ARM, ORANGE)
            dumbbell(c, hand)
        frames.append(c)
    return frames


EXERCISES = {
    "bbrow": (bbrow, "flat back, bar to your belly, elbows back"),
    "csrow": (csrow, "chest on the pad, elbows to the ceiling"),
    "tablerow": (tablerow, "stiff as a plank, chest to the table edge"),
    "dbbench": (dbbench, "wrists over elbows, press up and in"),
    "inclinedb": (inclinedb, "press to the ceiling, shoulder blades pinned"),
    "dbohp": (dbohp, "ribs down, press until the ears show"),
    "dbcurl": (dbcurl, "elbows pinned, curl without swinging"),
    "ezcurl": (ezcurl, "elbows at your sides, bar up slow"),
    "hammer": (hammer, "thumbs up, curl and lower slow"),
    "latraise": (latraise, "lead with the elbows, stop at shoulder height"),
}
