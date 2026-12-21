#!/usr/bin/env bash
# usage: ci_cache_mtime.sh restore|record <manifest.json>
# Makes cached Xcode / SwiftPM build state reusable after a fresh checkout without ever trusting a stale build.
#   record:  stores {path: [sha1, mtime]} for every tracked file next to the cached build products.
#   restore: gives each tracked file whose content is byte-identical to the recorded one its recorded mtime back,
#            so the build system sees it as unchanged. Changed, new or unrecorded files get the current time.
# Content identical => same mtime as when the cache was built; content changed => different, newer mtime. No manifest => every file is treated as changed.
set -eu
mode="${1:?restore|record}"; manifest="${2:?manifest path}"
python3 - "$mode" "$manifest" <<'PY'
import hashlib, json, os, subprocess, sys
mode, manifest = sys.argv[1], sys.argv[2]
files = subprocess.check_output(["git", "ls-files", "-z"]).decode().split("\0")
files = [f for f in files if f and os.path.isfile(f) and not os.path.islink(f)]
def sha(p):
    with open(p, "rb") as fh:
        return hashlib.sha1(fh.read()).hexdigest()
if mode == "record":
    data = {f: [sha(f), os.stat(f).st_mtime_ns] for f in files}
    os.makedirs(os.path.dirname(manifest) or ".", exist_ok=True)
    with open(manifest, "w") as fh:
        json.dump(data, fh)
    print(f"recorded {len(data)} files")
elif mode == "restore":
    data = {}
    if os.path.isfile(manifest):
        with open(manifest) as fh:
            data = json.load(fh)
    same = 0
    for f in files:
        rec = data.get(f)
        if rec and rec[0] == sha(f):
            os.utime(f, ns=(rec[1], rec[1])); same += 1
        else:
            os.utime(f, None)  # changed, new or unknown: strictly newer than anything in the cache
    print(f"restored mtimes of {same}/{len(files)} unchanged files")
PY
