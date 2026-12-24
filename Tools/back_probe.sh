#!/usr/bin/env bash
# Throwaway: compares the back-button variants. Modes: shots, publish, test.
set -u
mkdir -p shots
LOG=shots/log.txt
say() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$LOG"; }
DD="${RUNNER_TEMP:-/tmp}/dd/ios"
BID=com.example.earntheview
FLAGS=(-skipPackagePluginValidation -skipMacroValidation CODE_SIGNING_ALLOWED=NO)
case "$1" in
shots)
  eval "$(python3 Tools/pick_sims.py)"
  say "iOS sim: $IOS_NAME"
  P=$(xcrun simctl create etv-phone "$IOS_DT" "$IOS_RT") && xcrun simctl boot "$P"
  echo "$P" > "$RUNNER_TEMP/sim"
  say "build"
  xcodebuild -project EarnTheView.xcodeproj -scheme "EarnTheView iOS" -destination "platform=iOS Simulator,id=$P" \
    -derivedDataPath "$DD" "${FLAGS[@]}" build-for-testing > shots/build-ios.log 2>&1 \
    && say "built" || { say "BUILD FAILED"; grep -E 'error:' shots/build-ios.log | head -20 | tee -a "$LOG"; exit 1; }
  xcrun simctl bootstatus "$P" -b >/dev/null 2>&1
  xcrun simctl status_bar "$P" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularMode active --cellularBars 4 --wifiBars 3 >/dev/null 2>&1
  xcrun simctl install "$P" "$DD/Build/Products/Debug-iphonesimulator/EarnTheView.app" && say "installed"
  ARGS=(-ETVDemo YES -ETVDate 2026-12-21 -ETVTab back)
  xcrun simctl launch "$P" $BID "${ARGS[@]}" >> "$LOG" 2>&1
  sleep 45
  for look in light dark; do
    xcrun simctl ui "$P" appearance $look >/dev/null 2>&1
    for v in a b c d e f; do
      png="shots/back-$v-$look.png"
      xcrun simctl terminate "$P" $BID >/dev/null 2>&1
      xcrun simctl launch "$P" $BID "${ARGS[@]}" -ETVBack $v >> "$LOG" 2>&1
      sleep 8
      for try in 1 2 3 4 5 6 7 8 9 10 11 12; do
        xcrun simctl io "$P" screenshot "$png" >> "$LOG" 2>&1
        [ "$(stat -f%z "$png" 2>/dev/null || echo 0)" -ge 100000 ] && break
        sleep 5
      done
      sleep 3
      xcrun simctl io "$P" screenshot "$png" >> "$LOG" 2>&1 && say "shot $v $look"
    done
  done
  xcrun simctl ui "$P" appearance light >/dev/null 2>&1
  ;;
publish)
  set +e
  rm -rf "$RUNNER_TEMP/out" && mkdir -p "$RUNNER_TEMP/out"
  cp shots/*.png shots/log.txt shots/probe.txt "$RUNNER_TEMP/out/" 2>/dev/null
  for f in shots/build-ios.log shots/test.log; do [ -f "$f" ] && tail -n 400 "$f" > "$RUNNER_TEMP/out/$(basename "$f")"; done
  cd "$RUNNER_TEMP/out"
  git init -q -b ci-shots
  git config user.name "github-actions"
  git config user.email "noreply@example.com"
  git add -A
  git commit -q -m "Back button probe for $GITHUB_SHA"
  git push -q -f "https://x-access-token:${GH_TOKEN}@github.com/$GITHUB_REPOSITORY.git" ci-shots:ci-shots-r5-back-probe
  ;;
test)
  P=$(cat "$RUNNER_TEMP/sim")
  xcodebuild -project EarnTheView.xcodeproj -scheme "EarnTheView iOS" -destination "platform=iOS Simulator,id=$P" \
    -derivedDataPath "$DD" "${FLAGS[@]}" -only-testing:iOSUITests test-without-building > shots/test.log 2>&1
  say "test exit $?"
  grep -E '^ *PROBE|error:' shots/test.log | tee shots/probe.txt
  ;;
esac
