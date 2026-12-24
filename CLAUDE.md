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
  - Round 2: still thumbnails and lazy rows on Videos, Watch layout, large text and timer fixes, tomorrow and last-synced lines on the Watch, trend week labels, safety chips that jump to their check, Mac Week columns and 12-week grid.
  - Dark back arrow fix (iOS 26, light mode).
  - Denser Mac Today (3.8): compact rows, a picked row shown in the Now panel, hover and focus rings, picked-row shortcuts, chart label fixes.
- Deferred:
  - The Mac UI tests have not been run on the merged code; they need an Apple-silicon runner. Picking rows, hover, focus and shortcuts on the Mac have not been tried by real clicks or keys. For the iPhone UI tests, see Known issues.
  - The dark back arrow (iOS 26, light mode) has been checked only on the iOS 26.5 simulator.
  - The fix for the Mac opening no window on relaunch is unverified.
  - The Live Activity, complication and haptics have not been checked on a device.
  - The Reduce Motion fade has not been seen on screen.
- CI on Intel runners is slow, and the iPhone UI suite times out there.
- GitHub has been short of macOS runners since November 2026: jobs are cancelled after about 15 minutes with "not acquired by Runner". `macos-26-intel` works. Core tests also run on Linux. The `mac-catcher` branch has a Linux job that re-runs a workflow run until a Mac is free.

## Known issues
- The iPhone UI tests stall on `macos-26-intel`: 1 of 6 passed and 5 timed out waiting for the app to go idle. No check found wrong behaviour. The app sat at about 0% CPU while the runner was heavily overloaded, so no app freeze was found; the slow runner is the likely cause, not proven.
- Mac windows cannot be shown on Intel runners. The Mac screens were checked by drawing them offscreen (`NSHostingView` in a window that is never shown, then `cacheDisplay`); see the throwaway `mac-snap` branch, which must not be merged. These drawings do not show real window chrome or clicks.
- Mac lift rows are taller than the 52 pt in the spec, because the weight stepper sits under the name. The right-click row menu and hover callouts in `docs/design/07-mac.md` are not built.

## Next steps
1. Run both UI test suites on the merged code, on Apple silicon or the owner's Mac, and confirm that the Mac app opens a window on relaunch.
2. Check the Live Activity, complication and haptics on real devices.
3. Fix the known issues.
4. Remaining items are in `docs/design/09-backlog.md`.
5. Quality bar: ≤ 2 taps per set; contrast checked in light and dark; 44 pt tap targets.

## Rules
- Never force-push or rewrite history. Never commit `.team`, `.bundle-prefix` or secrets.
- Don't put AI model names in commits or files.
