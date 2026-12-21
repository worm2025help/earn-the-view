#!/usr/bin/env bash
# Regenerates everything derived from the web app: the Swift content file and the golden JSON.
# Usage: Tools/regenerate.sh "/path/to/Earn the View - app with GIFs.html"
set -euo pipefail
SRC="${1:?path to the web app html}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${TMPDIR:-/tmp}/etv-golden-work"; mkdir -p "$WORK"
# 1. strip the embedded GIFs so the file is readable/small
python3 -I - "$SRC" "$WORK/app_nodata.html" <<'PY'
import re,sys
s=open(sys.argv[1],encoding='utf8').read()
open(sys.argv[2],'w').write(re.sub(r'data:image/gif;base64,[A-Za-z0-9+/=]+','DATA',s))
PY
# 2. test copy exposing window.__etv
node "$HERE/Tools/build_test_html.js" "$WORK/app_nodata.html" "$WORK/app_test.html"
# 3. static content -> Swift + golden content.json
node "$HERE/Tools/gen_content.js" "$WORK/app_test.html" "$HERE/Tests/EarnTheViewCoreTests/Golden/content.json" "$HERE/Sources/EarnTheViewCore/Content.generated.swift"
# 4. golden plan/logic/action data
node "$HERE/Tools/make_golden.js" "$WORK/app_test.html" "$HERE/Tests/EarnTheViewCoreTests/Golden"
