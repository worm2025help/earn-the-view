#!/usr/bin/env python3
"""Regenerates EarnTheView.xcodeproj (project.pbxproj, workspace, one shared scheme per target).

Hand-written pbxproj format, Xcode 15 / objectVersion 56.  Run from anywhere:  python3 Tools/make_pbxproj.py

Layout it expects (Swift files are picked up automatically, so adding a file to a folder is enough):

    Shared/   Swift files compiled into every app target, plus the `gifs` folder reference
    Mac/      macOS-only files
    iOS/      iPhone-only files, plus `Assets.xcassets` (app icon, accent colour)
    Watch/    (later) watchOS-only files: add a folder here and an entry to TARGETS below

TO ADD A THIRD TARGET (the Apple Watch app), only two edits are needed in this file:
  1. add "Watch" to FOLDERS (and, if the watch shares files, list them per target in `shared_only`, see below);
  2. add a dict to TARGETS, for example
         dict(name="EarnTheView Watch", key="watch", sdk="watchos", bundle="com.example.earntheview.watchkitapp",
              folders=["Watch"], resources=["Watch/Assets.xcassets"], settings=WATCH_SETTINGS)
     where WATCH_SETTINGS holds WATCHOS_DEPLOYMENT_TARGET, SDKROOT, TARGETED_DEVICE_FAMILY = 4 and so on.
  A watch app that ships inside the iPhone app also needs an embed phase and a target dependency on the iOS target;
  `embeds=[...]` / `dependencies=[...]` are not implemented yet, add them where the targets are written (search "buildPhases").
"""
import hashlib, os, re

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
PROJECT = "EarnTheView"
PACKAGE_PATH = "EarnTheViewCore"       # local Swift package, relative to the project
PACKAGE_PRODUCT = "EarnTheViewCore"

# Folders shown as groups in the navigator, in order. Their *.swift files are sources; `*.xcassets` and `gifs` are resources.
FOLDERS = ["Shared", "Mac", "iOS", "Watch", "PhoneSync", "LiveActivity", "Complication", "MacUITests", "iOSUITests"]
# Non-Swift items of a folder that may be listed as resources of a target: (folder-relative path) -> Xcode file type
FOLDER_ITEMS = {"Shared/gifs": "folder", "Shared/Fonts": "folder", "iOS/Assets.xcassets": "folder.assetcatalog", "Mac/Assets.xcassets": "folder.assetcatalog",
                "Watch/Assets.xcassets": "folder.assetcatalog", "Watch/Info.plist": "text.plist.xml",
                "LiveActivity/Info.plist": "text.plist.xml", "Complication/Info.plist": "text.plist.xml"}

COMMON_PROJECT = [
    "EARN_ID_PREFIX = com.example",      # change (or override: update.sh does) to get unique bundle ids on a free Apple ID
    "ALWAYS_SEARCH_USER_PATHS = NO", "CLANG_ENABLE_MODULES = YES", "CLANG_ENABLE_OBJC_ARC = YES", "COPY_PHASE_STRIP = NO",
    "ENABLE_STRICT_OBJC_MSGSEND = YES", "ENABLE_USER_SCRIPT_SANDBOXING = YES",
]
DEBUG_PROJECT = ["DEBUG_INFORMATION_FORMAT = dwarf", "ENABLE_TESTABILITY = YES", "GCC_OPTIMIZATION_LEVEL = 0",
                 "MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE", "ONLY_ACTIVE_ARCH = YES", "SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG",
                 'SWIFT_OPTIMIZATION_LEVEL = "-Onone"']
RELEASE_PROJECT = ['DEBUG_INFORMATION_FORMAT = "dwarf-with-dsym"', "ENABLE_NS_ASSERTIONS = NO", "MTL_ENABLE_DEBUG_INFO = NO",
                   "SWIFT_COMPILATION_MODE = wholemodule"]

COMMON_TARGET = [
    "CODE_SIGN_STYLE = Automatic",          # no team: set one in Signing & Capabilities (a free Apple ID works)
    "CURRENT_PROJECT_VERSION = 1",
    "GENERATE_INFOPLIST_FILE = YES",
    'INFOPLIST_KEY_CFBundleDisplayName = "Earn the View"',
    "MARKETING_VERSION = 0.1",
    'PRODUCT_NAME = "EarnTheView"',
    "SWIFT_EMIT_LOC_STRINGS = YES",
    "SWIFT_VERSION = 5.0",
]
MAC_SETTINGS = COMMON_TARGET + [
    "ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon",
    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor",
    "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES",
    'CODE_SIGN_IDENTITY = "-"',
    "COMBINE_HIDPI_IMAGES = YES",
    'INFOPLIST_KEY_LSApplicationCategoryType = "public.app-category.healthcare-fitness"',
    'INFOPLIST_KEY_NSHumanReadableCopyright = ""',
    'LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/../Frameworks")',
    "MACOSX_DEPLOYMENT_TARGET = 13.0",
    "SDKROOT = macosx",
]
IOS_SETTINGS = COMMON_TARGET + [
    "ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon",
    "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES",
    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor",
    'CODE_SIGN_IDENTITY = "Apple Development"',
    'DEVELOPMENT_TEAM = ""',
    "INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO",
    "INFOPLIST_KEY_NSSupportsLiveActivities = YES",     # an Info.plist key only: no entitlement or capability is involved
    "INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES",
    "INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES",
    "INFOPLIST_KEY_UILaunchScreen_Generation = YES",
    "INFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait",
    "INFOPLIST_KEY_UIUserInterfaceStyle = Automatic",
    "IPHONEOS_DEPLOYMENT_TARGET = 16.0",
    'LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks")',
    "SDKROOT = iphoneos",
    "SUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\"",
    "SUPPORTS_MACCATALYST = NO",
    "SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO",
    "TARGETED_DEVICE_FAMILY = 1",            # iPhone only
]

WATCH_SETTINGS = [s for s in COMMON_TARGET if not s.startswith(("PRODUCT_NAME", "INFOPLIST_KEY_CFBundleDisplayName"))] + [
    "ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon",
    'INFOPLIST_FILE = "Watch/Info.plist"',
    'INFOPLIST_KEY_CFBundleDisplayName = "Earn the View"',
    'LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks")',
    'PRODUCT_NAME = "Earn the View"',
    "SDKROOT = watchos",
    "SKIP_INSTALL = YES",
    'SUPPORTED_PLATFORMS = "watchos watchsimulator"',
    "TARGETED_DEVICE_FAMILY = 4",
    "WATCHOS_DEPLOYMENT_TARGET = 9.0",
    'WK_COMPANION_BUNDLE_ID = "$(EARN_ID_PREFIX).earntheview"',
]

# WidgetKit extensions (no App Group, no entitlements: a free Personal Team can sign them). They do not link the core package.
EXT_COMMON = [s for s in COMMON_TARGET if not s.startswith(("PRODUCT_NAME", "INFOPLIST_KEY_CFBundleDisplayName"))] + [
    'INFOPLIST_KEY_CFBundleDisplayName = "Earn the View"',
    "SKIP_INSTALL = YES",
]
LIVEACT_SETTINGS = EXT_COMMON + [
    'CODE_SIGN_IDENTITY = "Apple Development"',
    'DEVELOPMENT_TEAM = ""',
    "INFOPLIST_FILE = LiveActivity/Info.plist",
    "IPHONEOS_DEPLOYMENT_TARGET = 16.1",
    'LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks", "@executable_path/../../Frameworks")',
    'PRODUCT_NAME = "EarnTheViewLiveActivity"',
    "SDKROOT = iphoneos",
    'SUPPORTED_PLATFORMS = "iphoneos iphonesimulator"',
    "TARGETED_DEVICE_FAMILY = 1",
]
COMPLICATION_SETTINGS = EXT_COMMON + [
    "INFOPLIST_FILE = Complication/Info.plist",
    'LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks", "@executable_path/../../Frameworks")',
    'PRODUCT_NAME = "EarnTheViewComplication"',
    "SDKROOT = watchos",
    'SUPPORTED_PLATFORMS = "watchos watchsimulator"',
    "TARGETED_DEVICE_FAMILY = 4",
    "WATCHOS_DEPLOYMENT_TARGET = 9.0",
]
EMBED_WATCH = dict(spec=16, path="$(CONTENTS_FOLDER_PATH)/Watch", title="Embed Watch Content")
EMBED_EXT = dict(spec=13, path="", title="Embed Foundation Extensions")

TARGETS = [
    dict(name="EarnTheView Mac", key="mac", bundle="$(EARN_ID_PREFIX).earntheview.mac", folders=["Shared", "Mac"],
         resources=["Shared/gifs", "Shared/Fonts", "Mac/Assets.xcassets"], settings=MAC_SETTINGS),
    dict(name="EarnTheView iOS", key="ios", bundle="$(EARN_ID_PREFIX).earntheview", folders=["Shared", "iOS"],
         resources=["Shared/gifs", "Shared/Fonts", "iOS/Assets.xcassets"], settings=IOS_SETTINGS,
         extra_sources=["PhoneSync/PhoneSync.swift", "LiveActivity/TimerActivityAttributes.swift"], embeds=["watch", "liveact"]),
    dict(name="EarnTheView Watch", key="watch", bundle="$(EARN_ID_PREFIX).earntheview.watchkitapp", folders=["Watch"],
         resources=["Watch/Assets.xcassets", "Shared/Fonts"], settings=WATCH_SETTINGS, extra_sources=["Shared/Fonts.swift"], product_name="Earn the View.app",
         embed=EMBED_WATCH, embeds=["complication"]),
    dict(name="EarnTheView Live Activity", key="liveact", bundle="$(EARN_ID_PREFIX).earntheview.liveactivity", folders=["LiveActivity"], resources=[],
         settings=LIVEACT_SETTINGS, product_name="EarnTheViewLiveActivity.appex", ext=True, embed=EMBED_EXT),
    dict(name="EarnTheView Complication", key="complication", bundle="$(EARN_ID_PREFIX).earntheview.watchkitapp.complication", folders=["Complication"], resources=[],
         settings=COMPLICATION_SETTINGS, product_name="EarnTheViewComplication.appex", ext=True, embed=EMBED_EXT),
]
# XCUITest bundles: they drive the built app (`uitest_of` = the app target's key) and compile only their own folder.
MACUI_SETTINGS = [
    'CODE_SIGN_IDENTITY = "-"', "CODE_SIGN_STYLE = Manual", "GENERATE_INFOPLIST_FILE = YES",
    'LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/../Frameworks", "@loader_path/../Frameworks")',
    "MACOSX_DEPLOYMENT_TARGET = 13.0", 'PRODUCT_NAME = "$(TARGET_NAME)"', "SDKROOT = macosx", "SWIFT_VERSION = 5.0",
    'TEST_TARGET_NAME = "EarnTheView Mac"',
]
IOSUI_SETTINGS = [
    "CODE_SIGN_STYLE = Automatic", "GENERATE_INFOPLIST_FILE = YES", "IPHONEOS_DEPLOYMENT_TARGET = 16.0",
    'LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks", "@loader_path/Frameworks")',
    'PRODUCT_NAME = "$(TARGET_NAME)"', "SDKROOT = iphoneos", 'SUPPORTED_PLATFORMS = "iphoneos iphonesimulator"',
    "SWIFT_VERSION = 5.0", "TARGETED_DEVICE_FAMILY = 1", 'TEST_TARGET_NAME = "EarnTheView iOS"',
]
TARGETS += [
    dict(name="MacUITests", key="macui", bundle="$(EARN_ID_PREFIX).earntheview.macuitests", folders=["MacUITests"], resources=[],
         settings=MACUI_SETTINGS, uitest_of="mac", product_name="MacUITests.xctest"),
    dict(name="iOSUITests", key="iosui", bundle="$(EARN_ID_PREFIX).earntheview.iosuitests", folders=["iOSUITests"], resources=[],
         settings=IOSUI_SETTINGS, uitest_of="ios", product_name="iOSUITests.xctest"),
]
BY_KEY = {t["key"]: t for t in TARGETS}


def oid(name):
    return hashlib.md5(("EarnTheView:" + name).encode()).hexdigest()[:24].upper()


def q(s):
    """Quote a pbxproj string when needed."""
    return s if re.fullmatch(r"[A-Za-z0-9_./]+", s) else '"%s"' % s.replace("\\", "\\\\").replace('"', '\\"')


def swift_files(folder):
    d = os.path.join(ROOT, folder)
    return sorted(f for f in os.listdir(d) if f.endswith(".swift"))


# ---------------------------------------------------------------- model
P = {k: oid(k) for k in ["project", "mainGroup", "productsGroup", "configListProject", "debugProject", "releaseProject", "pkgRef"]}
files = []          # (relpath, file type)
for folder in FOLDERS:
    for f in swift_files(folder):
        files.append((folder + "/" + f, "sourcecode.swift"))
for path, ftype in FOLDER_ITEMS.items():
    assert os.path.exists(os.path.join(ROOT, path)), "missing " + path
    files.append((path, ftype))
file_type = dict(files)

for t in TARGETS:
    k = t["key"]
    for n in ["target", "sources", "frameworks", "resources", "configList", "debug", "release", "product", "pkgDep", "pkgBuild"]:
        t["id_" + n] = oid(k + ":" + n)
    t.setdefault("product_name", "EarnTheView.app")
    t.setdefault("embeds", [])
    t["deps"] = t["embeds"] + ([t["uitest_of"]] if t.get("uitest_of") else [])
    for e in t["deps"]:
        for n in ["embed", "embedFile", "proxy", "dependency"]:
            t["id_%s_%s" % (n, e)] = oid("%s:%s:%s" % (k, n, e))
    t["has_pkg"] = not t.get("uitest_of") and not t.get("ext")
    t["sources_list"] = [p for folder in t["folders"] for p, ty in files if p.startswith(folder + "/") and ty == "sourcecode.swift" and p.count("/") == 1]
    t["sources_list"] += t.get("extra_sources", [])
    for p in t["sources_list"]:
        assert p in file_type, p
    for r in t["resources"]:
        assert r in file_type, r

def build_id(t, path):
    return oid("build:%s:%s" % (t["key"], path))
def ref_id(path):
    return oid("ref:" + path)


# ---------------------------------------------------------------- pbxproj
L = []
w = L.append
w("// !$*UTF8*$!")
w("{")
w("\tarchiveVersion = 1;")
w("\tclasses = {")
w("\t};")
w("\tobjectVersion = 56;")
w("\tobjects = {")
w("")

w("/* Begin PBXBuildFile section */")
for t in TARGETS:
    for p in t["sources_list"]:
        w("\t\t%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };" % (build_id(t, p), os.path.basename(p), ref_id(p), os.path.basename(p)))
    for p in t["resources"]:
        w("\t\t%s /* %s in Resources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };" % (build_id(t, p), os.path.basename(p), ref_id(p), os.path.basename(p)))
    for e in t["embeds"]:
        w("\t\t%s /* %s in %s */ = {isa = PBXBuildFile; fileRef = %s /* %s */; settings = {ATTRIBUTES = (CodeSignOnCopy, RemoveHeadersOnCopy, ); }; };" % (t["id_embedFile_" + e], BY_KEY[e]["product_name"], BY_KEY[e]["embed"]["title"], BY_KEY[e]["id_product"], BY_KEY[e]["product_name"]))
    if t["has_pkg"]:
        w("\t\t%s /* %s in Frameworks */ = {isa = PBXBuildFile; productRef = %s /* %s */; };" % (t["id_pkgBuild"], PACKAGE_PRODUCT, t["id_pkgDep"], PACKAGE_PRODUCT))
w("/* End PBXBuildFile section */")
w("")

w("/* Begin PBXFileReference section */")
for p, ty in files:
    w("\t\t%s /* %s */ = {isa = PBXFileReference; lastKnownFileType = %s; path = %s; sourceTree = \"<group>\"; };" % (ref_id(p), os.path.basename(p), ty, q(os.path.basename(p))))
for t in TARGETS:
    w("\t\t%s /* %s */ = {isa = PBXFileReference; explicitFileType = %s; includeInIndex = 0; path = %s; sourceTree = BUILT_PRODUCTS_DIR; };" % (t["id_product"], t["product_name"], "wrapper.cfbundle" if t.get("uitest_of") else ("wrapper.app-extension" if t.get("ext") else "wrapper.application"), q(t["product_name"])))
w("/* End PBXFileReference section */")
w("")

w("/* Begin PBXContainerItemProxy section */")
for t in TARGETS:
    for e in t["deps"]:
        w("\t\t%s /* PBXContainerItemProxy */ = {" % t["id_proxy_" + e])
        w("\t\t\tisa = PBXContainerItemProxy;")
        w("\t\t\tcontainerPortal = %s /* Project object */;" % P["project"])
        w("\t\t\tproxyType = 1;")
        w("\t\t\tremoteGlobalIDString = %s;" % BY_KEY[e]["id_target"])
        w("\t\t\tremoteInfo = %s;" % q(BY_KEY[e]["name"]))
        w("\t\t};")
w("/* End PBXContainerItemProxy section */")
w("")

w("/* Begin PBXCopyFilesBuildPhase section */")
for t in TARGETS:
    for e in t["embeds"]:
        em = BY_KEY[e]["embed"]
        w("\t\t%s /* %s */ = {" % (t["id_embed_" + e], em["title"]))
        w("\t\t\tisa = PBXCopyFilesBuildPhase;")
        w("\t\t\tbuildActionMask = 2147483647;")
        w('\t\t\tdstPath = "%s";' % em["path"])
        w("\t\t\tdstSubfolderSpec = %d;" % em["spec"])
        w("\t\t\tfiles = (")
        w("\t\t\t\t%s /* %s in %s */," % (t["id_embedFile_" + e], BY_KEY[e]["product_name"], em["title"]))
        w("\t\t\t);")
        w('\t\t\tname = "%s";' % em["title"])
        w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
        w("\t\t};")
w("/* End PBXCopyFilesBuildPhase section */")
w("")

w("/* Begin PBXFrameworksBuildPhase section */")
for t in TARGETS:
    w("\t\t%s /* Frameworks */ = {" % t["id_frameworks"])
    w("\t\t\tisa = PBXFrameworksBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    if t["has_pkg"]:
        w("\t\t\t\t%s /* %s in Frameworks */," % (t["id_pkgBuild"], PACKAGE_PRODUCT))
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
w("/* End PBXFrameworksBuildPhase section */")
w("")

w("/* Begin PBXGroup section */")
w("\t\t%s = {" % P["mainGroup"])
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
for folder in FOLDERS:
    w("\t\t\t\t%s /* %s */," % (oid("group:" + folder), folder))
w("\t\t\t\t%s /* Products */," % P["productsGroup"])
w("\t\t\t);")
w("\t\t\tsourceTree = \"<group>\";")
w("\t\t};")
for folder in FOLDERS:
    w("\t\t%s /* %s */ = {" % (oid("group:" + folder), folder))
    w("\t\t\tisa = PBXGroup;")
    w("\t\t\tchildren = (")
    for p, ty in files:
        if p.startswith(folder + "/") and p.count("/") == 1:
            w("\t\t\t\t%s /* %s */," % (ref_id(p), os.path.basename(p)))
    w("\t\t\t);")
    w("\t\t\tpath = %s;" % folder)
    w("\t\t\tsourceTree = \"<group>\";")
    w("\t\t};")
w("\t\t%s /* Products */ = {" % P["productsGroup"])
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
for t in TARGETS:
    w("\t\t\t\t%s /* %s */," % (t["id_product"], t["product_name"]))
w("\t\t\t);")
w("\t\t\tname = Products;")
w("\t\t\tsourceTree = \"<group>\";")
w("\t\t};")
w("/* End PBXGroup section */")
w("")

w("/* Begin PBXNativeTarget section */")
for t in TARGETS:
    w("\t\t%s /* %s */ = {" % (t["id_target"], t["name"]))
    w("\t\t\tisa = PBXNativeTarget;")
    w("\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXNativeTarget \"%s\" */;" % (t["id_configList"], t["name"]))
    w("\t\t\tbuildPhases = (")
    w("\t\t\t\t%s /* Sources */," % t["id_sources"])
    w("\t\t\t\t%s /* Frameworks */," % t["id_frameworks"])
    w("\t\t\t\t%s /* Resources */," % t["id_resources"])
    for e in t["embeds"]:
        w("\t\t\t\t%s /* %s */," % (t["id_embed_" + e], BY_KEY[e]["embed"]["title"]))
    w("\t\t\t);")
    w("\t\t\tbuildRules = (")
    w("\t\t\t);")
    w("\t\t\tdependencies = (")
    for e in t["deps"]:
        w("\t\t\t\t%s /* PBXTargetDependency */," % t["id_dependency_" + e])
    w("\t\t\t);")
    w("\t\t\tname = %s;" % q(t["name"]))
    w("\t\t\tpackageProductDependencies = (")
    if t["has_pkg"]:
        w("\t\t\t\t%s /* %s */," % (t["id_pkgDep"], PACKAGE_PRODUCT))
    w("\t\t\t);")
    w("\t\t\tproductName = %s;" % q(t["name"]))
    w("\t\t\tproductReference = %s /* %s */;" % (t["id_product"], t["product_name"]))
    w("\t\t\tproductType = \"%s\";" % ("com.apple.product-type.bundle.ui-testing" if t.get("uitest_of") else ("com.apple.product-type.app-extension" if t.get("ext") else "com.apple.product-type.application")))
    w("\t\t};")
w("/* End PBXNativeTarget section */")
w("")

w("/* Begin PBXProject section */")
w("\t\t%s /* Project object */ = {" % P["project"])
w("\t\t\tisa = PBXProject;")
w("\t\t\tattributes = {")
w("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
w("\t\t\t\tLastSwiftUpdateCheck = 1500;")
w("\t\t\t\tLastUpgradeCheck = 1500;")
w("\t\t\t\tTargetAttributes = {")
for t in TARGETS:
    w("\t\t\t\t\t%s = {" % t["id_target"])
    w("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
    if t.get("uitest_of"):
        w("\t\t\t\t\t\tTestTargetID = %s;" % BY_KEY[t["uitest_of"]]["id_target"])
    w("\t\t\t\t\t};")
w("\t\t\t\t};")
w("\t\t\t};")
w("\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXProject \"%s\" */;" % (P["configListProject"], PROJECT))
w("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
w("\t\t\tdevelopmentRegion = en;")
w("\t\t\thasScannedForEncodings = 0;")
w("\t\t\tknownRegions = (")
w("\t\t\t\ten,")
w("\t\t\t\tBase,")
w("\t\t\t);")
w("\t\t\tmainGroup = %s;" % P["mainGroup"])
w("\t\t\tpackageReferences = (")
w("\t\t\t\t%s /* XCLocalSwiftPackageReference \"%s\" */," % (P["pkgRef"], PACKAGE_PATH))
w("\t\t\t);")
w("\t\t\tproductRefGroup = %s /* Products */;" % P["productsGroup"])
w("\t\t\tprojectDirPath = \"\";")
w("\t\t\tprojectRoot = \"\";")
w("\t\t\ttargets = (")
for t in TARGETS:
    w("\t\t\t\t%s /* %s */," % (t["id_target"], t["name"]))
w("\t\t\t);")
w("\t\t};")
w("/* End PBXProject section */")
w("")

w("/* Begin PBXResourcesBuildPhase section */")
for t in TARGETS:
    w("\t\t%s /* Resources */ = {" % t["id_resources"])
    w("\t\t\tisa = PBXResourcesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    for p in t["resources"]:
        w("\t\t\t\t%s /* %s in Resources */," % (build_id(t, p), os.path.basename(p)))
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
w("/* End PBXResourcesBuildPhase section */")
w("")

w("/* Begin PBXTargetDependency section */")
for t in TARGETS:
    for e in t["deps"]:
        w("\t\t%s /* PBXTargetDependency */ = {" % t["id_dependency_" + e])
        w("\t\t\tisa = PBXTargetDependency;")
        w("\t\t\ttarget = %s /* %s */;" % (BY_KEY[e]["id_target"], BY_KEY[e]["name"]))
        w("\t\t\ttargetProxy = %s /* PBXContainerItemProxy */;" % t["id_proxy_" + e])
        w("\t\t};")
w("/* End PBXTargetDependency section */")
w("")

w("/* Begin PBXSourcesBuildPhase section */")
for t in TARGETS:
    w("\t\t%s /* Sources */ = {" % t["id_sources"])
    w("\t\t\tisa = PBXSourcesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    for p in t["sources_list"]:
        w("\t\t\t\t%s /* %s in Sources */," % (build_id(t, p), os.path.basename(p)))
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
w("/* End PBXSourcesBuildPhase section */")
w("")


def cfg(cid, name, settings):
    w("\t\t%s /* %s */ = {" % (cid, name))
    w("\t\t\tisa = XCBuildConfiguration;")
    w("\t\t\tbuildSettings = {")
    for s in sorted(settings):
        w("\t\t\t\t%s;" % s)
    w("\t\t\t};")
    w("\t\t\tname = %s;" % name)
    w("\t\t};")


w("/* Begin XCBuildConfiguration section */")
cfg(P["debugProject"], "Debug", COMMON_PROJECT + DEBUG_PROJECT)
cfg(P["releaseProject"], "Release", COMMON_PROJECT + RELEASE_PROJECT)
for t in TARGETS:
    s = t["settings"] + ["PRODUCT_BUNDLE_IDENTIFIER = %s" % q(t["bundle"])]
    cfg(t["id_debug"], "Debug", s)
    cfg(t["id_release"], "Release", s)
w("/* End XCBuildConfiguration section */")
w("")

w("/* Begin XCConfigurationList section */")
def cfglist(lid, title, d, r):
    w("\t\t%s /* %s */ = {" % (lid, title))
    w("\t\t\tisa = XCConfigurationList;")
    w("\t\t\tbuildConfigurations = (")
    w("\t\t\t\t%s /* Debug */," % d)
    w("\t\t\t\t%s /* Release */," % r)
    w("\t\t\t);")
    w("\t\t\tdefaultConfigurationIsVisible = 0;")
    w("\t\t\tdefaultConfigurationName = Release;")
    w("\t\t};")
cfglist(P["configListProject"], 'Build configuration list for PBXProject "%s"' % PROJECT, P["debugProject"], P["releaseProject"])
for t in TARGETS:
    cfglist(t["id_configList"], 'Build configuration list for PBXNativeTarget "%s"' % t["name"], t["id_debug"], t["id_release"])
w("/* End XCConfigurationList section */")
w("")

w("/* Begin XCLocalSwiftPackageReference section */")
w("\t\t%s /* XCLocalSwiftPackageReference \"%s\" */ = {" % (P["pkgRef"], PACKAGE_PATH))
w("\t\t\tisa = XCLocalSwiftPackageReference;")
w("\t\t\trelativePath = %s;" % PACKAGE_PATH)
w("\t\t};")
w("/* End XCLocalSwiftPackageReference section */")
w("")

w("/* Begin XCSwiftPackageProductDependency section */")
for t in [x for x in TARGETS if x["has_pkg"]]:
    w("\t\t%s /* %s */ = {" % (t["id_pkgDep"], PACKAGE_PRODUCT))
    w("\t\t\tisa = XCSwiftPackageProductDependency;")
    w("\t\t\tproductName = %s;" % PACKAGE_PRODUCT)
    w("\t\t};")
w("/* End XCSwiftPackageProductDependency section */")
w("\t};")
w("\trootObject = %s /* Project object */;" % P["project"])
w("}")

# ---------------------------------------------------------------- write
proj = os.path.join(ROOT, PROJECT + ".xcodeproj")
os.makedirs(os.path.join(proj, "project.xcworkspace"), exist_ok=True)
schemes = os.path.join(proj, "xcshareddata", "xcschemes")
os.makedirs(schemes, exist_ok=True)
for f in os.listdir(schemes):
    os.remove(os.path.join(schemes, f))
open(os.path.join(proj, "project.pbxproj"), "w").write("\n".join(L) + "\n")
open(os.path.join(proj, "project.xcworkspace", "contents.xcworkspacedata"), "w").write(
'''<?xml version="1.0" encoding="UTF-8"?>
<Workspace
   version = "1.0">
   <FileRef
      location = "self:">
   </FileRef>
</Workspace>
''')

SCHEME = '''<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1500"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            %(ref)s
         </BuildActionEntry>%(testentries)s
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>%(testables)s
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         %(ref)s
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         %(ref)s
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
'''
def bref(t):
    return ('<BuildableReference\n               BuildableIdentifier = "primary"\n               BlueprintIdentifier = "%s"\n'
            '               BuildableName = "%s"\n               BlueprintName = "%s"\n'
            '               ReferencedContainer = "container:%s.xcodeproj">\n            </BuildableReference>') % (t["id_target"], t["product_name"], t["name"], PROJECT)

for t in TARGETS:
    if t.get("uitest_of") or t.get("ext"):
        continue                      # UI test bundles ride along in their app's scheme
    uis = [u for u in TARGETS if u.get("uitest_of") == t["key"]]
    testables = "".join('\n         <TestableReference\n            skipped = "NO">\n            %s\n         </TestableReference>' % bref(u) for u in uis)
    testentries = "".join('\n         <BuildActionEntry\n            buildForTesting = "YES"\n            buildForRunning = "NO"\n            buildForProfiling = "NO"\n            buildForArchiving = "NO"\n            buildForAnalyzing = "NO">\n            %s\n         </BuildActionEntry>' % bref(u) for u in uis)
    open(os.path.join(schemes, t["name"] + ".xcscheme"), "w").write(SCHEME % {"ref": bref(t), "testables": testables, "testentries": testentries})
print("wrote", proj, "with", len(TARGETS), "targets:", ", ".join(t["name"] for t in TARGETS))
