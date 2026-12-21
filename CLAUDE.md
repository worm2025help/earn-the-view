# Earn the View: project notes for coding agents

SwiftUI multiplatform workout app (macOS 13, iOS 16, watchOS 9) built from a fixed training plan.
Keep the plan exactly as written, the demo-video links, the tough-love tone and the safety rules.

## Layout
- `EarnTheViewCore/` — Foundation-only Swift package: plan engine, data, parity goldens from the original web app. No UI.
- `Shared/` (all platforms), `Mac/`, `iOS/`, `Watch/`, `PhoneSync/` (WatchConnectivity).
- `MacUITests/`, `iOSUITests/` — XCUITests. Launch args: `-ETVFreshStore YES -ETVDate 2026-12-21`.
- `Tools/make_pbxproj.py` generates `EarnTheView.xcodeproj` (hand-written; register new files there, then run `Tools/validate_pbxproj.py`). `Tools/make_icons.py` draws the icons.
- `docs/design/` — design docs: `00-summary.md` first, `09-backlog.md` holds Iterations 1–4. `frontend-design-guidance.md`: no tracked ALL-CAPS eyebrows, no "A · B · C" strings, no generic card kits.
- `update.sh` — installs on the user's Mac / iPhone from `main`. Reads gitignored `.team` and `.bundle-prefix`.

## Build and test locally (on a Mac; do not rely on CI)
```
cd EarnTheViewCore && swift test && cd ..
xcodebuild -project EarnTheView.xcodeproj -scheme "EarnTheView Mac" -destination 'platform=macOS' -skipPackagePluginValidation -skipMacroValidation CODE_SIGNING_ALLOWED=NO build
xcodebuild -project EarnTheView.xcodeproj -scheme "EarnTheView iOS" -destination 'generic/platform=iOS Simulator' -skipPackagePluginValidation -skipMacroValidation CODE_SIGNING_ALLOWED=NO build
xcodebuild -project EarnTheView.xcodeproj -scheme "EarnTheView Watch" -destination 'generic/platform=watchOS Simulator' -skipPackagePluginValidation -skipMacroValidation CODE_SIGNING_ALLOWED=NO build
xcodebuild test -project EarnTheView.xcodeproj -scheme "EarnTheView Mac" -configuration Release -destination 'platform=macOS' -only-testing:MacUITests CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM=
xcodebuild test -project EarnTheView.xcodeproj -scheme "EarnTheView iOS" -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:iOSUITests CODE_SIGNING_ALLOWED=NO
```
(Pick an installed simulator name with `xcrun simctl list devices available`.) Take screenshots with demo args, e.g. `-ETVDemo YES -ETVDate 2026-12-21 -ETVTab today`, to check how screens look.

## Current state
- The plan engine, data, parity goldens and all three apps are in this repo. Core tests: `cd EarnTheViewCore && swift test`.
- Check the SwiftUI targets and both UI-test suites build and pass before relying on a change (commands above).

## Next steps
1. Build all three targets, run both UI test suites, look at screenshots in light and dark.
2. Remaining items are in `docs/design/09-backlog.md`. Build and test each before merging.
3. Quality bar: ≤ 2 taps per set; contrast checked in light and dark; 44 pt tap targets.

## Rules
- Never force-push or rewrite history. Never commit `.team`, `.bundle-prefix` or secrets.
- Don't put AI model names in commits or files.
