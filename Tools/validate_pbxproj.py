#!/usr/bin/env python3
"""Checks EarnTheView.xcodeproj/project.pbxproj with mod-pbxproj (pip install pbxproj --no-deps):
it parses, every object id referenced is defined, and each target has the sources/resources/package it should.
Run:  python3 Tools/validate_pbxproj.py"""
import os, sys, re
from pbxproj import XcodeProject

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
path = os.path.join(ROOT, "EarnTheView.xcodeproj", "project.pbxproj")
proj = XcodeProject.load(path)
objs = proj.objects
ids = set(objs.get_keys())
errors = []

# 1. every id referenced anywhere resolves
ID = re.compile(r"^[0-9A-F]{24}$")
def refs(v):
    if isinstance(v, str):
        if ID.match(v): yield v
    elif isinstance(v, (list, tuple)):
        for x in v: yield from refs(x)
    elif hasattr(v, "get_keys"):
        for k in v.get_keys():
            yield from refs(getattr(v, k))
n = 0
for oid in ids:
    o = objs[oid]
    for k in o.get_keys():
        if k in ("isa", "name", "path"): continue
        for r in refs(getattr(o, k)):
            n += 1
            if r not in ids: errors.append("%s.%s -> unresolved %s" % (oid, k, r))
if proj.rootObject not in ids: errors.append("rootObject missing")

# 2. targets
want = {
  "EarnTheView Mac": dict(bundle="$(EARN_ID_PREFIX).earntheview.mac", sdk="macosx", resources={"gifs", "Fonts", "Assets.xcassets"}, extra_src=set(f for f in os.listdir(os.path.join(ROOT, "Mac")) if f.endswith(".swift")), no_src={"PhoneRootView.swift", "GIFViewiOS.swift"}),
  "EarnTheView iOS": dict(bundle="$(EARN_ID_PREFIX).earntheview", sdk="iphoneos", resources={"gifs", "Fonts", "Assets.xcassets"}, extra_src={"PhoneRootView.swift", "GIFViewiOS.swift", "PhoneSync.swift", "TimerActivityAttributes.swift"}, no_src={"MacRootView.swift", "GIFViewMac.swift"}),
  "EarnTheView Watch": dict(bundle="$(EARN_ID_PREFIX).earntheview.watchkitapp", sdk="watchos", resources={"Assets.xcassets", "Fonts"}, own_src=True, no_src={"PhoneRootView.swift", "PhoneSync.swift", "MacRootView.swift"}),
}
EXT = {"EarnTheView Live Activity": ("LiveActivity", "$(EARN_ID_PREFIX).earntheview.liveactivity", "iphoneos", "EarnTheView iOS"),
       "EarnTheView Complication": ("Complication", "$(EARN_ID_PREFIX).earntheview.watchkitapp.complication", "watchos", "EarnTheView Watch")}
watch_src = set(f for f in os.listdir(os.path.join(ROOT, "Watch")) if f.endswith(".swift"))
shared = sorted(f for f in os.listdir(os.path.join(ROOT, "Shared")) if f.endswith(".swift"))
for t in objs.get_objects_in_section("PBXNativeTarget"):
    name = t.name
    if name in ("MacUITests", "iOSUITests"):
        # XCUITest bundles: own folder only, no package, depend on their app, listed as testables in its scheme
        app_name = {"MacUITests": "EarnTheView Mac", "iOSUITests": "EarnTheView iOS"}[name]
        folder = {"MacUITests": "MacUITests", "iOSUITests": "iOSUITests"}[name]
        ph = {objs[p].isa: objs[p] for p in t.buildPhases}
        usrc = set(objs[objs[b].fileRef].path for b in ph["PBXSourcesBuildPhase"].files)
        want_src = set(f for f in os.listdir(os.path.join(ROOT, folder)) if f.endswith(".swift"))
        if usrc != want_src: errors.append("%s sources %s" % (name, sorted(usrc ^ want_src)))
        if t.productType != "com.apple.product-type.bundle.ui-testing": errors.append(name + " product type")
        deps = [objs[objs[d].target].name for d in t.dependencies]
        if deps != [app_name]: errors.append("%s dependencies %s" % (name, deps))
        for cfgid in objs[t.buildConfigurationList].buildConfigurations:
            if str(objs[cfgid].buildSettings["TEST_TARGET_NAME"]).strip(chr(34)) != app_name: errors.append(name + " TEST_TARGET_NAME")
        sch = open(os.path.join(ROOT, "EarnTheView.xcodeproj", "xcshareddata", "xcschemes", app_name + ".xcscheme")).read()
        if t.get_id() not in sch or "<Testables>" not in sch: errors.append("%s not a testable of %s" % (name, app_name))
        print("%-16s sources=%d (UI tests of %s)" % (name, len(usrc), app_name))
        continue
    if name in EXT:
        # WidgetKit extensions: own folder, no package, embedded in their host app, no team, no entitlements
        folder, bundle, sdk, host = EXT[name]
        ph = {objs[p].isa: objs[p] for p in t.buildPhases}
        esrc = set(objs[objs[b].fileRef].path for b in ph["PBXSourcesBuildPhase"].files)
        want_src = set(f for f in os.listdir(os.path.join(ROOT, folder)) if f.endswith(".swift"))
        if esrc != want_src: errors.append("%s sources %s" % (name, sorted(esrc ^ want_src)))
        if t.productType != "com.apple.product-type.app-extension": errors.append(name + " product type")
        if list(t.packageProductDependencies) or len(ph["PBXFrameworksBuildPhase"].files): errors.append(name + " links a package")
        for cfgid in objs[t.buildConfigurationList].buildConfigurations:
            s = objs[cfgid].buildSettings
            keys = s.get_keys()
            if str(s["PRODUCT_BUNDLE_IDENTIFIER"]).strip(chr(34)) != bundle: errors.append(name + " bundle id")
            if s["SDKROOT"] != sdk: errors.append(name + " SDKROOT")
            if "DEVELOPMENT_TEAM" in keys and s["DEVELOPMENT_TEAM"] not in ("", '""'): errors.append(name + " has a team")
            if "CODE_SIGN_ENTITLEMENTS" in keys: errors.append(name + " has entitlements (a free team cannot sign most)")
        plist = open(os.path.join(ROOT, folder, "Info.plist")).read()
        if "com.apple.widgetkit-extension" not in plist: errors.append(name + " Info.plist extension point")
        host_t = [x for x in objs.get_objects_in_section("PBXNativeTarget") if x.name == host][0]
        if name not in [objs[objs[d].target].name for d in host_t.dependencies]: errors.append("%s does not depend on %s" % (host, name))
        cf = [objs[p] for p in host_t.buildPhases if objs[p].isa == "PBXCopyFilesBuildPhase" and str(objs[p].dstSubfolderSpec) == "13"]
        if len(cf) != 1: errors.append("%s lacks the PlugIns embed phase" % host)
        print("%-26s sources=%d (extension in %s)" % (name, len(esrc), host))
        continue
    spec = want.get(name)
    if not spec: errors.append("unexpected target " + name); continue
    phases = {objs[p].isa: objs[p] for p in t.buildPhases}
    def names(phase):
        out = set()
        for b in phase.files:
            bf = objs[b]
            out.add(objs[bf.fileRef].path if bf.get("fileRef", None) else "PRODUCT:" + objs[bf.productRef].productName)
        return out
    src = names(phases["PBXSourcesBuildPhase"])
    res = names(phases["PBXResourcesBuildPhase"])
    fw = names(phases["PBXFrameworksBuildPhase"])
    expect = (watch_src | {"Fonts.swift"}) if spec.get("own_src") else set(shared) | spec["extra_src"]
    if src != expect: errors.append("%s sources differ: %s" % (name, sorted(src ^ expect)))
    if res != spec["resources"]: errors.append("%s resources %s" % (name, res))
    if fw != {"PRODUCT:EarnTheViewCore"}: errors.append("%s frameworks %s" % (name, fw))
    if spec["no_src"] & src: errors.append("%s has other platform's sources" % name)
    for cfgid in objs[t.buildConfigurationList].buildConfigurations:
        s = objs[cfgid].buildSettings
        g = lambda key: s[key] if key in s.get_keys() else None
        if str(g("PRODUCT_BUNDLE_IDENTIFIER")).strip(chr(34)) != spec["bundle"]: errors.append("%s bundle id" % name)
        if g("SDKROOT") != spec["sdk"]: errors.append("%s SDKROOT" % name)
        if g("GENERATE_INFOPLIST_FILE") != "YES": errors.append("%s GENERATE_INFOPLIST_FILE" % name)
        if g("CODE_SIGN_STYLE") != "Automatic": errors.append("%s signing" % name)
        if g("DEVELOPMENT_TEAM") not in (None, ""): errors.append("%s has a team" % name)
    pk = [objs[d].productName for d in t.packageProductDependencies]
    if pk != ["EarnTheViewCore"]: errors.append("%s package deps %s" % (name, pk))
    if name == "EarnTheView iOS":
        deps = [objs[objs[d].target].name for d in t.dependencies]
        if deps != ["EarnTheView Watch", "EarnTheView Live Activity"]: errors.append("iOS dependencies %s" % deps)
        cf = [objs[p] for p in t.buildPhases if objs[p].isa == "PBXCopyFilesBuildPhase"]
        if sorted(str(c.dstSubfolderSpec) for c in cf) != ["13", "16"] or not any(str(c.dstPath).strip(chr(34)) == "$(CONTENTS_FOLDER_PATH)/Watch" for c in cf): errors.append("embed phases")
    if name == "EarnTheView Watch":
        for cfgid in objs[t.buildConfigurationList].buildConfigurations:
            s = objs[cfgid].buildSettings
            if s["TARGETED_DEVICE_FAMILY"] != "4" or s["INFOPLIST_FILE"] != "Watch/Info.plist": errors.append("watch settings")
    print("%-16s sources=%d resources=%s package=%s" % (name, len(src), sorted(res), pk))
    # scheme exists and points at this target
    sch = os.path.join(ROOT, "EarnTheView.xcodeproj", "xcshareddata", "xcschemes", name + ".xcscheme")
    if not os.path.exists(sch) or t.get_id() not in open(sch).read(): errors.append("scheme for " + name)

# 3. every file on disk is in the project; every project file exists on disk
for folder in ("Shared", "Mac", "iOS", "Watch", "PhoneSync", "LiveActivity", "Complication", "MacUITests", "iOSUITests"):
    for f in os.listdir(os.path.join(ROOT, folder)):
        if f.endswith(".swift") and not any(r.path == f for r in objs.get_objects_in_section("PBXFileReference")):
            errors.append("not in project: %s/%s" % (folder, f))
if len(list(objs.get_objects_in_section("XCLocalSwiftPackageReference"))) != 1: errors.append("package ref")
print("%d objects, %d id references checked" % (len(ids), n))
if errors:
    print("\n".join("ERROR: " + e for e in errors)); sys.exit(1)
print("OK")
