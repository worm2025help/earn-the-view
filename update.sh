#!/usr/bin/env bash
# Pulls the latest code and installs Earn the View on this Mac, your iPhone and (through the iPhone) your Apple Watch.
# Usage: ./update.sh [--mac-only | --phone-only] [--device <name|id>]
# Safe to re-run. Free Apple ID installs expire after 7 days: run it weekly.
set -euo pipefail
cd "$(dirname "$0")"

DO_MAC=1; DO_PHONE=1; DEVICE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --mac-only) DO_PHONE=0 ;;
    --phone-only) DO_MAC=0 ;;
    --device) shift; DEVICE="${1:-}"; [ -n "$DEVICE" ] || { echo "--device needs a name or id"; exit 1; } ;;
    -h|--help) sed -n 2,4p "$0"; exit 0 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
  shift
done

say() { echo "==> $*"; }
UPDATED=()

# 1. Preconditions
if ! command -v xcodebuild >/dev/null 2>&1 || ! xcrun --find devicectl >/dev/null 2>&1; then
  echo "Install Xcode from the App Store, open it once, then run this again (Xcode 15 or newer is needed)."
  exit 1
fi
say "Using $(xcodebuild -version | tr '\n' ' ')"

# 2. Update the code
if [ -n "$(git status --porcelain)" ]; then
  echo "You have local changes in this folder. Commit, stash or discard them first, then run this again."
  git status --short
  exit 1
fi
say "Pulling the latest code"
git pull --ff-only

# 3. Team ID and bundle prefix
if [ ! -s .team ]; then
  cat <<'MSG'
I need your Apple Developer Team ID (10 letters/digits). To find it:
  Xcode > Settings > Accounts > select your Apple ID > the Team ID is shown next to your team,
  or open EarnTheView.xcodeproj once and pick your team under Signing & Capabilities.
MSG
  read -r -p "Team ID: " TEAM_IN
  TEAM_IN="$(echo "$TEAM_IN" | tr -d '[:space:]')"
  [ -n "$TEAM_IN" ] || { echo "No Team ID given."; exit 1; }
  echo "$TEAM_IN" > .team
fi
TEAM="$(head -n1 .team | tr -d '[:space:]')"
PREFIX="com.example"
[ -s .bundle-prefix ] && PREFIX="$(head -n1 .bundle-prefix | tr -d '[:space:]')"
# EARN_ID_PREFIX feeds the iPhone id ($PREFIX.earntheview), Mac id (.mac), Watch id (.watchkitapp), the extension ids (.liveactivity, .watchkitapp.complication)
# and the watch Info.plist companion id (WK_COMPANION_BUNDLE_ID), all derived inside the project.
say "Team $TEAM, bundle prefix $PREFIX"

COMMON=(-project EarnTheView.xcodeproj -allowProvisioningUpdates -skipPackagePluginValidation -skipMacroValidation "DEVELOPMENT_TEAM=$TEAM" "EARN_ID_PREFIX=$PREFIX")

# 4. Mac app
if [ "$DO_MAC" = 1 ]; then
  say "Building the Mac app"
  xcodebuild "${COMMON[@]}" -scheme "EarnTheView Mac" -configuration Release -destination 'platform=macOS' \
    -derivedDataPath build/dd CODE_SIGN_IDENTITY="Apple Development" build -quiet
  APP="build/dd/Build/Products/Release/EarnTheView.app"
  [ -d "$APP" ] || { echo "Mac build finished but $APP was not found."; exit 1; }
  say "Installing to /Applications/Earn the View.app"
  osascript -e 'tell application "EarnTheView" to quit' >/dev/null 2>&1 || true
  rm -rf "/Applications/Earn the View.app"
  ditto "$APP" "/Applications/Earn the View.app"
  open "/Applications/Earn the View.app"
  UPDATED+=("Mac app")
fi

# 5. iPhone (+ Watch)
if [ "$DO_PHONE" = 1 ]; then
  TMPJ="$(mktemp -t devices).json"
  trap 'rm -f "$TMPJ"' EXIT
  xcrun devicectl list devices --json-output "$TMPJ" >/dev/null 2>&1 || true
  DEV_ID="$(python3 - "$TMPJ" "$DEVICE" <<'PY'
import json, sys
path, want = sys.argv[1], sys.argv[2]
try:
    devs = json.load(open(path))["result"]["devices"]
except Exception:
    devs = []
for d in devs:
    hw = d.get("hardwareProperties", {}); p = d.get("deviceProperties", {}); c = d.get("connectionProperties", {})
    if hw.get("deviceType", "iPhone") != "iPhone" and hw.get("platform") != "iOS":
        continue
    if c.get("tunnelState") == "unavailable":
        continue
    names = {p.get("name"), d.get("identifier"), hw.get("udid")}
    if want and want not in names:
        continue
    print(d.get("identifier")); break
PY
)"
  if [ -z "$DEV_ID" ]; then
    cat <<'MSG'
No iPhone found. Check that:
  - the iPhone is unlocked and connected by cable once, and you tapped "Trust This Computer";
  - Developer Mode is on (Settings > Privacy & Security > Developer Mode);
  - for Wi-Fi updates: Xcode > Window > Devices and Simulators > select the iPhone > "Connect via network".
Then run ./update.sh --phone-only again (or pass --device <name>).
MSG
    [ "$DO_MAC" = 1 ] && echo "(The Mac app was updated.)"
    exit 1
  fi
  rm -rf build/dd/Build/Products/Release-iphoneos
  say "Building the iPhone app (with the Watch app inside)"
  xcodebuild "${COMMON[@]}" -scheme "EarnTheView iOS" -configuration Release -destination 'generic/platform=iOS' \
    -derivedDataPath build/dd build -quiet \
    2>&1 | tail -n 40 || true
  IOS_APP="build/dd/Build/Products/Release-iphoneos/EarnTheView.app"
  [ -d "$IOS_APP" ] || { echo "iPhone build failed (see messages above). Open the project in Xcode once to sign in / pick your team."; exit 1; }
  say "Installing on the iPhone ($DEV_ID)"
  xcrun devicectl device install app --device "$DEV_ID" "$IOS_APP"
  UPDATED+=("iPhone app" "Apple Watch app (installs through the iPhone)")
  echo "Note: the Watch app installs on its own if iPhone > Watch app > General/Available Apps has \"Automatic App Install\" on;"
  echo "      otherwise open the Watch app on the iPhone and tap Install next to Earn the View."
fi

# 7. Finish
echo
say "Done. Updated: $(IFS=,; echo "${UPDATED[*]}")"
echo "Reminder: installs from a free Apple ID expire after 7 days. Re-run ./update.sh weekly."
