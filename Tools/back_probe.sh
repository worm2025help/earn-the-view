#!/usr/bin/env bash
# Throwaway: checks the back button. Modes: test, publish.
set -u
mkdir -p shots
case "$1" in
test)
  eval "$(python3 Tools/pick_sims.py)"
  echo "iOS sim: $IOS_NAME" > shots/log.txt
  P=$(xcrun simctl create etv-phone "$IOS_DT" "$IOS_RT") && xcrun simctl boot "$P"
  xcodebuild -project EarnTheView.xcodeproj -scheme "EarnTheView iOS" -destination "platform=iOS Simulator,id=$P" \
    -derivedDataPath "$RUNNER_TEMP/dd/ios" -skipPackagePluginValidation -skipMacroValidation CODE_SIGNING_ALLOWED=NO \
    build > shots/test.log 2>&1 || { grep -E 'error:' shots/test.log | tee shots/probe.txt; exit 1; }
  grep -E 'warning: .*PhoneRootView' shots/test.log > shots/probe.txt
  xcrun simctl bootstatus "$P" -b >/dev/null 2>&1
  xcrun simctl install "$P" "$RUNNER_TEMP/dd/ios/Build/Products/Debug-iphonesimulator/EarnTheView.app"
  BID=com.example.earntheview
  ARGS=(-ETVDemo YES -ETVDate 2026-12-21 -ETVTab back)
  look() { xcrun simctl ui "$P" appearance "$1" >> shots/log.txt 2>&1; }
  snap() { sleep 8; xcrun simctl io "$P" screenshot "shots/$1.png" >> shots/log.txt 2>&1; }
  launch() { xcrun simctl terminate "$P" $BID >/dev/null 2>&1; xcrun simctl launch "$P" $BID "${ARGS[@]}" >> shots/log.txt 2>&1; }
  look light; launch; sleep 45
  launch; snap 1-light
  look dark; snap 2-switched-dark
  look light; snap 3-switched-light
  look dark; launch; snap 4-launched-dark
  look light; snap 5-switched-light
  ;;
publish)
  set +e
  rm -rf "$RUNNER_TEMP/out" && mkdir -p "$RUNNER_TEMP/out"
  cp shots/*.png shots/log.txt shots/probe.txt "$RUNNER_TEMP/out/" 2>/dev/null
  tail -n 600 shots/test.log > "$RUNNER_TEMP/out/test.log"
  cd "$RUNNER_TEMP/out"
  git init -q -b ci-shots
  git config user.name "github-actions"
  git config user.email "noreply@example.com"
  git add -A
  git commit -q -m "Back button check for $GITHUB_SHA"
  for i in 1 2 3 4 5 6; do git push -q -f "https://x-access-token:${GH_TOKEN}@github.com/$GITHUB_REPOSITORY.git" ci-shots:ci-shots-r5-back-probe && break; sleep 20; done
  ;;
esac
