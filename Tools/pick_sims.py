#!/usr/bin/env python3
"""Prints shell assignments choosing simulator device types and runtimes that exist on this machine.
iPhone 16 Pro (else the newest iPhone Pro) on the newest iOS runtime; Apple Watch Series 10 46mm (else a 46mm / newest watch) on the newest watchOS."""
import json, subprocess, re

def lst(kind):
    return json.loads(subprocess.check_output(["xcrun", "simctl", "list", "-j", kind]))[kind]

def ver(s):
    return tuple(int(x) for x in re.findall(r"\d+", s))

runtimes = [r for r in lst("runtimes") if r.get("isAvailable", True)]
types = {t["identifier"]: t for t in lst("devicetypes")}

def pick(platform, wanted, fallbacks):
    rts = sorted([r for r in runtimes if r["name"].startswith(platform)], key=lambda r: ver(r["version"]), reverse=True)
    for rt in rts:
        sup = [types[s["identifier"]] for s in rt.get("supportedDeviceTypes", []) if s["identifier"] in types]
        for pat in [wanted] + fallbacks:
            hit = [t for t in sup if re.search(pat, t["name"])]
            if hit:
                return rt["identifier"], hit[-1]["identifier"], hit[-1]["name"], rt["name"]
    return None

ios = pick("iOS", r"^iPhone 16 Pro$", [r"iPhone 1\d Pro$", r"iPhone .*Pro", r"iPhone"])
watch = pick("watchOS", r"^Apple Watch Series 10 \(46mm\)$", [r"Series 1\d \(46mm\)", r"46mm", r"Apple Watch"])
for k, v in (("IOS", ios), ("WATCH", watch)):
    if v:
        print(f'{k}_RT="{v[0]}"; {k}_DT="{v[1]}"; {k}_NAME="{v[2]} / {v[3]}"')
    else:
        print(f'{k}_RT=""; {k}_DT=""; {k}_NAME="none"')
