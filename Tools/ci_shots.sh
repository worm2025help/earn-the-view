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
  ios_shot done-light light -ETVTab today -ETVDayDone YES
  ios_shot done-dark dark -ETVTab today -ETVDayDone YES
  ios_shot gym-light light -ETVTab today -ETVScrollTo gym
  ios_shot gym-dark dark -ETVTab today -ETVScrollTo gym
  ios_shot timer-light light -ETVTab today -ETVTimer YES
  ios_shot timer-dark dark -ETVTab today -ETVTimer YES
  ios_shot week-light light -ETVTab week
  ios_shot plan-light light -ETVTab plan
  ios_shot checkin-light light -ETVTab checkin
  ios_shot more-light light -ETVTab more
  ios_shot week-dark dark -ETVTab week
  ios_shot checkin-hist-light light -ETVTab checkin -ETVStart 2026-10-05
  ios_shot checkin-hist-dark dark -ETVTab checkin -ETVStart 2026-10-05
  ios_shot trends-light light -ETVTab checkin -ETVStart 2026-10-05 -ETVScrollTo trends
  ios_shot trends-dark dark -ETVTab checkin -ETVStart 2026-10-05 -ETVScrollTo trends
  ios_shot plan-hist-light light -ETVTab plan -ETVStart 2026-10-05
  ios_shot plan-hist-dark dark -ETVTab plan -ETVStart 2026-10-05
  ios_shot week-hist-light light -ETVTab week -ETVStart 2026-10-05
  ios_shot why-light light -ETVTab why
  ios_shot setup-light light -ETVTab setup
  ios_shot setup-dark dark -ETVTab setup
  ios_shot onboarding-light light -ETVTab today -ETVOnboarding YES
  ios_shot onboarding-dark dark -ETVTab today -ETVOnboarding YES
  ios_shot expiry-light light -ETVTab today -ETVExpiryDays 1
  ios_shot back-light light -ETVTab back
  ios_shot guide-light light -ETVTab guide
  ios_shot back-dark dark -ETVTab back
  ios_shot guide-dark dark -ETVTab guide
  ios_shot gifsheet-light light -ETVTab today -ETVScrollTo gym -ETVSheet gif
  # Dynamic Type AX3 (accessibility 3rd step = UICTContentSizeCategoryAccessibilityXL) on every tab
  AX3=(-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXL)
  ios_shot ax3-today light -ETVTab today "${AX3[@]}"
  ios_shot ax3-gym light -ETVTab today -ETVScrollTo gym "${AX3[@]}"
  ios_shot ax3-timer-dark dark -ETVTab today -ETVTimer YES "${AX3[@]}"
  ios_shot ax3-week light -ETVTab week "${AX3[@]}"
  ios_shot ax3-plan light -ETVTab plan "${AX3[@]}"
  ios_shot ax3-checkin light -ETVTab checkin "${AX3[@]}"
  ios_shot ax3-trends light -ETVTab checkin -ETVStart 2026-10-05 -ETVScrollTo trends "${AX3[@]}"
  ios_shot ax3-more light -ETVTab more "${AX3[@]}"
  ios_shot ax3-back light -ETVTab back "${AX3[@]}"
  ios_shot ax3-why light -ETVTab why "${AX3[@]}"
  ios_shot ax3-guide light -ETVTab guide "${AX3[@]}"
  ios_shot ax3-setup light -ETVTab setup "${AX3[@]}"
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
  say "watch app: $WATCH_APP"
  xcrun simctl install "$W" "$WATCH_APP" >> "$LOG" 2>&1 && say "watch installed" || say "watch INSTALL FAILED"
  xcrun simctl listapps "$W" 2>/dev/null | grep -i -A3 earntheview >> "$LOG" 2>&1
  WBID=com.example.earntheview.watchkitapp
  xcrun simctl launch "$W" $WBID "${ARGS[@]}" >> "$LOG" 2>&1
  sleep 45
  watch_shot() {
    local name=$1; shift
    local png="shots/watch-$name.png" size=0 try
    xcrun simctl terminate "$W" $WBID >/dev/null 2>&1
    xcrun simctl launch "$W" $WBID "${ARGS[@]}" "$@" >> "$LOG" 2>&1 || say "watch launch failed ($name)"
    sleep 8
    # The launch spinner on black is about 20 KB, a drawn screen over 30 KB.
    for try in 1 2 3 4 5 6 7 8 9 10 11 12; do
      xcrun simctl io "$W" screenshot "$png" >> "$LOG" 2>&1
      size=$(stat -f%z "$png" 2>/dev/null || echo 0)
      [ "$size" -ge 27000 ] && break
      sleep 5
    done
    sleep 3
    xcrun simctl io "$W" screenshot "$png" >> "$LOG" 2>&1 && say "shot watch-$name (try $try, $(stat -f%z "$png" 2>/dev/null) bytes)"
  }
  watch_shot now -ETVTab now
  watch_shot today -ETVTab today
  watch_shot session -ETVTab session
  watch_shot timer -ETVTab today -ETVTimer YES
  watch_shot ax3-today -ETVTab today -UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXL
  watch_shot ax3-session -ETVTab session -UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXL
  watch_shot ax3-timer -ETVTab today -ETVTimer YES -UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXL
  xcrun simctl shutdown "$W" >/dev/null 2>&1
else
  say "watch shots skipped"
fi

# ---------------------------------------------------------------- Mac
# On the Intel runners SwiftUI's renderer aborts while loading Metal shaders, so every shot would be a crash dialog.
if [ "$(uname -m)" != arm64 ]; then
  say "Mac shots skipped (Intel runner GPU cannot render SwiftUI)"
else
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
  mac_shot done -ETVTab today -ETVDayDone YES
  mac_shot gym -ETVTab today -ETVScrollTo gym
  mac_shot week -ETVTab week
  mac_shot timer -ETVTab today -ETVTimer YES
  pkill -x EarnTheView >/dev/null 2>&1
  sleep 10   # a crash report is written a little after the crash
  for f in "$HOME"/Library/Logs/DiagnosticReports/EarnTheView*.ips; do
    [ -f "$f" ] && [ "$f" -nt "shots/build-mac.log" ] && cp "$f" "shots/crash-$(basename "$f" | tr ' ' '-')" && say "mac crash report: $(basename "$f")"
  done
else
  say "mac shots skipped"
fi
fi

# ---------------------------------------------------------------- index
{ echo "# Screenshots for ${GITHUB_SHA:-local}"; echo; echo "Simulators: $IOS_NAME; $WATCH_NAME"; echo; for f in shots/*.png; do echo "- $(basename "$f")"; done; } > shots/index.md
