"""goblet, pushup, rdl, sideplank, rower, pallof."""
import math

from draw_gifs import *


def goblet():
    cx = 150
    ank = (cx, FLOOR - 8)
    up = dict(hip=(cx, FLOOR - 106), torso=0, ankle=ank)
    dn = dict(hip=(cx - 48, FLOOR - 46), torso=34, ankle=ank)
    frames = []
    for p in timeline([(0, up), (.12, up), (.50, dn), (.62, dn), (.98, up), (1, up)], 44):
        c = Canvas(); c.floor(cx)
        sh = add(p["hip"], vec(p["torso"], TORSO))
        p["hand"] = add(add(sh, vec(p["torso"], -24)), vec(p["torso"] + 90, 20))   # bell held at the chest
        p["elbowside"] = (0, 1)
        person(c, p, hot=("leg",))
        dumbbell(c, add(p["hand"], (2, 12)), 0)
        frames.append(c)
    return frames


def pushup():
    hx = 214                                      # hands stay put, directly under the shoulder at the top
    ay = FLOOR - 14                               # ankle height: toes on the floor
    length = THIGH + SHIN + TORSO

    def pose(rise):                               # shoulder height above the ankle; shoulder stays over the hands
        th = math.asin(rise / length)
        sh = (hx, ay - rise)
        return dict(hip=add(sh, vec(90 - math.degrees(th), -TORSO)), torso=90 - math.degrees(th),
                    ankle=(hx - length * math.cos(th), ay), fa=90, hand=(hx, FLOOR - 5), elbowside=(-1, 0), hd=-22)
    up, dn = pose(60), pose(14)
    frames = []
    for p in timeline([(0, up), (.1, up), (.5, dn), (.58, dn), (.95, up), (1, up)], 44):
        c = Canvas(); c.floor()
        c.rect(hx - 9, FLOOR - 7, hx + 9, FLOOR, LGREY, 2)          # push-up handle
        person(c, p, hot=("arm",))
        frames.append(c)
    return frames


def rdl():
    cx = 150
    ank = (cx, FLOOR - 8)
    up = dict(hip=(cx, FLOOR - 106), torso=0, ankle=ank, knee=(cx, FLOOR - 56))
    # soft knees: shins stay vertical, the knee never passes behind the ankle; the hips travel back
    dn = dict(hip=(cx - 30, FLOOR - 95), torso=62, ankle=ank, knee=(cx + 4, FLOOR - 56), hd=-30)
    frames = []
    for p in timeline([(0, up), (.1, up), (.5, dn), (.6, dn), (.98, up), (1, up)], 44):
        c = Canvas(); c.floor(cx)
        sh = add(p["hip"], vec(p["torso"], TORSO))
        p["hand"] = (sh[0] - 8 * ease(p["torso"] / 62), sh[1] + 66)  # arms hang straight, bells brush the legs
        person(c, p, hot=("arm",))
        dumbbell(c, add(p["hand"], (0, 4)))
        frames.append(c)
    return frames


def sideplank():
    ex, ey = 232, FLOOR - 5                       # elbow on the floor
    sy, ank_y = FLOOR - 62, FLOOR - 10            # shoulder height (long upper arm), ankle height
    foot_x = ex - math.sqrt((THIGH + SHIN + TORSO) ** 2 - (ank_y - sy) ** 2)
    k = (THIGH + SHIN) / (THIGH + SHIN + TORSO)

    def pose(hip, sh):
        return dict(hip=hip, torso=math.degrees(math.atan2(sh[0] - hip[0], hip[1] - sh[1])), ankle=(foot_x, ank_y),
                    hand=(sh[0] + 24, FLOOR - 5), elbow=(sh[0], FLOOR - 5), hand2=(sh[0] + 3, sh[1] - 68),
                    hd=-12, kneeside=(0, 1))
    up = pose((foot_x + k * (ex - foot_x), ank_y + k * (sy - ank_y)), (ex, sy))      # one straight line
    hip_dn = (foot_x + THIGH + SHIN, FLOOR - 12)                                     # hips resting on the floor
    dn = pose(hip_dn, (hip_dn[0] + math.sqrt(TORSO ** 2 - (hip_dn[1] - sy) ** 2), sy))
    frames = []
    for p in timeline([(0, dn), (.12, dn), (.45, up), (.8, up), (.95, dn), (1, dn)], 44):
        c = Canvas(); c.floor()
        person(c, p, hot=("arm",))
        frames.append(c)
    return frames


def rower():
    ank = (224, FLOOR - 62)

    def pose(sx, torso, reach):                   # reach 1 = arms out to the flywheel, 0 = handle at the ribs
        hip = (sx, FLOOR - 49)
        sh = add(hip, vec(torso, TORSO))
        return dict(hip=hip, torso=torso, ankle=ank, fa=-55, kneeside=(0, -1), elbowside=(-.3, 1), hd=0,
                    hand=(sh[0] + 14 + 52 * reach, sh[1] + 6 + 28 * (1 - reach)))
    catch, mid, fin = pose(176, 22, 1), pose(128, 18, 1), pose(112, -20, 0)
    rec1, rec2 = pose(112, -20, 1), pose(146, 24, 1)
    frames = []
    for p in timeline([(0, catch), (.08, catch), (.24, mid), (.36, fin), (.46, fin), (.58, rec1),
                       (.76, rec2), (.94, catch), (1, catch)], 48):
        c = Canvas(); c.floor()
        rower_machine(c, p["hip"][0])
        person(c, p, hot=("leg",))
        c.line([(256, FLOOR - 48), p["hand"]], 2.5, GREY)                 # chain
        c.circle(p["hand"], 5, GREY)
        frames.append(c)
    return frames


def pallof():
    cx, cy, k = 205, 112, 1.2                     # seen from above, facing up the screen; k scales the figure
    frames = []
    for t in timeline([(0, dict(h=20)), (.12, dict(h=20)), (.45, dict(h=64)), (.65, dict(h=64)), (.95, dict(h=20)), (1, dict(h=20))], 44):
        c = Canvas(); c.floor()
        hand = (cx, cy - t["h"] * k)
        pulley = cable_stack(c, 34, cy - 20 * k, top=34, bottom=190)
        for dx in (-14, 14):
            c.line([(cx + dx * k, cy + 40 * k), (cx + dx * k, cy + 52 * k)], 13, NAVY)    # feet
        c.line([(cx - 14 * k, cy + 6 * k), (cx + 14 * k, cy + 6 * k)], 24, NAVY)         # hips
        c.line([(cx - 28 * k, cy), (cx + 28 * k, cy)], 26, NAVY)                         # shoulders
        c.line([pulley, hand], 2.5, GREY)
        for d in (-1, 1):
            s = (cx + d * 28 * k, cy)
            c.line([s, ik(s, hand, UARM * k, FARM * k, (d * .5, 1)), hand], W_ARM, ORANGE)
        c.circle((cx, cy - 1), 13, NAVY)                                                 # head
        c.circle(hand, 6, GREY)
        frames.append(c)
    return frames


EXERCISES = {
    "goblet": (goblet, "sit between your heels, chest tall"),
    "pushup": (pushup, "one plank: ribs down, chest to the floor"),
    "rdl": (rdl, "hips back like closing a door, back flat"),
    "sideplank": (sideplank, "elbow under shoulder, ear to ankle in a line"),
    "rower": (rower, "legs, then back, then arms. reverse it"),
    "pallof": (pallof, "press out, don't let it turn you"),
}
