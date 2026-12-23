# Earn the View: project notes for coding agents

SwiftUI multiplatform workout app (macOS 13, iOS 16, watchOS 9) built from a fixed training plan.
Keep the plan exactly as written, the demo-video links, the tough-love tone and the safety rules.

## Layout
- `EarnTheViewCore/` — Foundation-only Swift package: plan engine, data, parity goldens from the original web app. No UI.
- `Shared/` (all platforms), `Mac/`, `iOS/`, `Watch/`, `PhoneSync/` (WatchConnectivity).
- `LiveActivity/` (timer Live Activity), `Complication/` (Watch complication).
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
- The plan engine, data, parity goldens and the Mac, iPhone and Watch apps are in this repo. Core tests: `cd EarnTheViewCore && swift test`.
- Merged into `main`:
  - Iterations 1–3 app work (from `integration-a`).
  - Timer Live Activity and Watch complication (backlog 2.8 and 2.9, in `LiveActivity/` and `Complication/`). A full install needs 5 App IDs. On-device checks are pending.
  - VoiceOver (4.9).
  - Haptics (4.2).
  - Visual QA (4.10), see `docs/design/10-visual-qa.md`.
  - CI fixes: screenshots wait for a drawn frame; Mac screenshots are skipped on Intel runners, because the virtual GPU crashes SwiftUI's Metal loader; UI tests default to Apple-silicon runners; results go to per-branch `ci-*` branches.
  - Motion (4.1).
  - Edge states (4.8).
  - Watch fixes.
  - Triage bug fixes.
- Deferred:
  - The Mac and iPhone UI tests have not been run on the merged code. Run them on an Apple-silicon runner or on the owner's Mac.
  - The fix for the Mac opening no window on relaunch is unverified.
  - The Live Activity, complication and haptics have not been checked on a device.
  - The Reduce Motion fade has not been seen on screen.
- CI on Intel runners is slow, and the iPhone UI suite times out there.

## Known issues
- The Videos and Outdoors screens build all 65 animated thumbnails at once and can stall. Fix with lazy stacks or still thumbnails.
- Watch timer buttons are 44 pt. The design doc says 48 to 56.
- Watch session page dots overlap the first row.
- On the Watch timer, the title is clipped behind the close and stop buttons.
- Watch large text is barely larger than normal text.
- The W4 and W12 labels are missing on the trends chart at large text sizes.

## Next steps
1. Run both UI test suites on the merged code, on Apple silicon or the owner's Mac, and confirm that the Mac app opens a window on relaunch.
2. Check the Live Activity, complication and haptics on real devices.
3. Fix the known issues.
4. Remaining items are in `docs/design/09-backlog.md`.
5. Quality bar: ≤ 2 taps per set; contrast checked in light and dark; 44 pt tap targets.

## Rules
- Never force-push or rewrite history. Never commit `.team`, `.bundle-prefix` or secrets.
- Don't put AI model names in commits or files.
