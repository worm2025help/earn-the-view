#!/usr/bin/env bash
# Builds the three apps, drives them in demo mode and saves screenshots to ./shots (CI: .github/workflows/screenshots.yml).
# Every step tolerates failure so as many shots as possible are produced; ./shots/log.txt says what happened.
set -u
mkdir -p shots
LOG=shots/log.txt
: > "$LOG"
say() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$LOG"; }
DD="${RUNNER_TEMP:-/tmp}/dd"
ARGS=(-ETVDemo YES -ETVDate 2026-12-21)
FLAGS=(-skipPackagePluginValidation -skipMacroValidation CODE_SIGNING_ALLOWED=NO)

eval "$(python3 Tools/pick_sims.py)"
say "iOS sim: $IOS_NAME"; say "watch sim: $WATCH_NAME"

# ---------------------------------------------------------------- iPhone
say "build iOS"
xcodebuild -project EarnTheView.xcodeproj -scheme "EarnTheView iOS" -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$DD/ios" "${FLAGS[@]}" build > shots/build-ios.log 2>&1 && say "iOS built" || { say "iOS BUILD FAILED"; grep -E 'error:' shots/build-ios.log | head -20 | tee -a "$LOG"; }
IOS_APP="$DD/ios/Build/Products/Debug-iphonesimulator/EarnTheView.app"
if [ -d "$IOS_APP" ] && [ -n "$IOS_DT" ]; then
  P=$(xcrun simctl create etv-phone "$IOS_DT" "$IOS_RT") && xcrun simctl boot "$P" && xcrun simctl bootstatus "$P" -b >/dev/null 2>&1
  xcrun simctl status_bar "$P" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularMode active --cellularBars 4 --wifiBars 3 >/dev/null 2>&1
  xcrun simctl install "$P" "$IOS_APP" && say "iOS installed"
  BID=com.example.earntheview
  # On a slow (Intel) runner the first launch can take over half a minute: warm up so that shot 1 is not the home screen.
  xcrun simctl launch "$P" $BID "${ARGS[@]}" >> "$LOG" 2>&1
  sleep 45
  ios_shot() { # name appearance args...
    local name=$1 look=$2; shift 2
    local png="shots/iphone-$name.png" size=0 try
    xcrun simctl ui "$P" appearance "$look" >/dev/null 2>&1
    xcrun simctl terminate "$P" $BID >/dev/null 2>&1
    xcrun simctl launch "$P" $BID "${ARGS[@]}" "$@" >> "$LOG" 2>&1
    sleep 8
    # An empty frame compresses to under 100 KB: wait (up to about a minute more) until something is drawn.
    for try in 1 2 3 4 5 6 7 8 9 10 11 12; do
      xcrun simctl io "$P" screenshot "$png" >> "$LOG" 2>&1
      size=$(stat -f%z "$png" 2>/dev/null || echo 0)
      [ "$size" -ge 100000 ] && break
      sleep 5
    done
    sleep 3   # let fades and late images finish, then take the shot that is kept
    xcrun simctl io "$P" screenshot "$png" >> "$LOG" 2>&1 && say "shot iphone-$name (try $try, $(stat -f%z "$png" 2>/dev/null) bytes)"
  }
  ios_shot today-light light -ETVTab today
  ios_shot today-dark dark -ETVTab today
  ios_shot gym-light light -ETVTab today -ETVScrollTo gym
  ios_shot gym-dark dark -ETVTab today -ETVScrollTo gym
  ios_shot timer-light light -ETVTab today -ETVTimer YES
  ios_shot timer-dark dark -ETVTab today -ETVTimer YES
  ios_shot week-light light -ETVTab week
  ios_shot plan-light light -ETVTab plan
  ios_shot checkin-light light -ETVTab checkin
  ios_shot more-light light -ETVTab more
  ios_shot why-light light -ETVTab why
  ios_shot setup-light light -ETVTab setup
  ios_shot back-light light -ETVTab back
  ios_shot guide-light light -ETVTab guide
  ios_shot gifsheet-light light -ETVTab today -ETVScrollTo gym -ETVSheet gif
  ios_shot today-large light -ETVTab today -UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityL
  xcrun simctl shutdown "$P" >/dev/null 2>&1
else
  say "iOS shots skipped (no app or no simulator)"
fi

# ---------------------------------------------------------------- Watch
say "build watch"
xcodebuild -project EarnTheView.xcodeproj -scheme "EarnTheView Watch" -destination 'generic/platform=watchOS Simulator' \
  -derivedDataPath "$DD/watch" "${FLAGS[@]}" build > shots/build-watch.log 2>&1 && say "watch built" || { say "watch BUILD FAILED"; grep -E 'error:' shots/build-watch.log | head -20 | tee -a "$LOG"; }
WATCH_APP=$(ls -d "$DD"/watch/Build/Products/Debug-watchsimulator/*.app 2>/dev/null | head -1)
if [ -n "$WATCH_APP" ] && [ -n "$WATCH_DT" ]; then
  W=$(xcrun simctl create etv-watch "$WATCH_DT" "$WATCH_RT") && xcrun simctl boot "$W" && xcrun simctl bootstatus "$W" -b >/dev/null 2>&1
  xcrun simctl install "$W" "$WATCH_APP" >> "$LOG" 2>&1 && say "watch installed"
  WBID=com.example.earntheview.watchkitapp
  watch_shot() {
    local name=$1; shift
    xcrun simctl terminate "$W" $WBID >/dev/null 2>&1
    xcrun simctl launch "$W" $WBID "${ARGS[@]}" "$@" >> "$LOG" 2>&1
    sleep 5
    xcrun simctl io "$W" screenshot "shots/watch-$name.png" >> "$LOG" 2>&1 && say "shot watch-$name"
  }
  watch_shot today -ETVTab today
  watch_shot session -ETVTab session
  watch_shot timer -ETVTab today -ETVTimer YES
  xcrun simctl shutdown "$W" >/dev/null 2>&1
else
  say "watch shots skipped"
fi

# ---------------------------------------------------------------- Mac
say "build mac"
xcodebuild -project EarnTheView.xcodeproj -scheme "EarnTheView Mac" -destination 'platform=macOS' \
  -derivedDataPath "$DD/mac" "${FLAGS[@]}" build > shots/build-mac.log 2>&1 && say "mac built" || { say "mac BUILD FAILED"; grep -E 'error:' shots/build-mac.log | head -20 | tee -a "$LOG"; }
MAC_APP="$DD/mac/Build/Products/Debug/EarnTheView.app"
if [ -d "$MAC_APP" ]; then
  MAC_W=1000; MAC_H=640
  mac_shot() {
    local name=$1; shift
    pkill -x EarnTheView >/dev/null 2>&1; sleep 1
    open -n "$MAC_APP" --args "${ARGS[@]}" -ETVWindowSize ${MAC_W}x${MAC_H} "$@"
    sleep 6
    osascript -e 'tell application "EarnTheView" to activate' >/dev/null 2>&1
    sleep 4
    local id="" try
    for try in 1 2 3; do
      id=$(swift Tools/winid.swift EarnTheView 2>>"$LOG"); [ -n "$id" ] && break; sleep 3
    done
    say "mac window id: ${id:-none}"
    rm -f "shots/mac-$name.png"
    [ -n "$id" ] && screencapture -x -o -l "$id" "shots/mac-$name.png" 2>>"$LOG"
    if [ -s "shots/mac-$name.png" ]; then say "shot mac-$name (window)"; else
      # no window id: the app put its window at the top-left of the screen with a known size, so crop the full screen to that frame
      screencapture -x -R "0,25,${MAC_W},${MAC_H}" "shots/mac-$name.png" 2>>"$LOG" && say "shot mac-$name (cropped to ${MAC_W}x${MAC_H})"
    fi
    screencapture -x "shots/mac-$name-fullscreen.png" 2>>"$LOG" && say "shot mac-$name-fullscreen"
  }
  mac_shot today -ETVTab today
  mac_shot gym -ETVTab today -ETVScrollTo gym
  mac_shot week -ETVTab week
  mac_shot timer -ETVTab today -ETVTimer YES
  pkill -x EarnTheView >/dev/null 2>&1
else
  say "mac shots skipped"
fi

# ---------------------------------------------------------------- crash reports
sleep 30   # reports are written a little after the crash
say "arch: $(uname -m); mac binary: $(lipo -archs "$MAC_APP/Contents/MacOS/EarnTheView" 2>/dev/null)"
n=0
for f in "$HOME"/Library/Logs/DiagnosticReports/*.ips "$HOME"/Library/Logs/DiagnosticReports/*EarnTheView* /Library/Logs/DiagnosticReports/*EarnTheView*; do
  [ -f "$f" ] || continue
  b="crash-$(basename "$f" | tr ' ' '-')"
  [ -f "shots/$b" ] && continue
  cp "$f" "shots/$b"; n=$((n+1))
  echo "===== $b ====="; head -n 80 "$f"
  python3 -I Tools/crash_summary.py "$f" | tee -a "$LOG"
done
say "crash reports: $n"

# ---------------------------------------------------------------- index
{ echo "# Screenshots for ${GITHUB_SHA:-local}"; echo; echo "Simulators: $IOS_NAME; $WATCH_NAME"; echo; for f in shots/*.png; do echo "- $(basename "$f")"; done; } > shots/index.md
