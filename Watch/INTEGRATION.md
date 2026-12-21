# Adding the watch app to the Xcode project (next step)

Everything in `Watch/` and `PhoneSync/` is written but has **not been compiled** (no SwiftUI/WatchKit on the Linux box).
All the logic lives in `EarnTheViewCore` and is tested there (56 tests). Expect a few compile fixes on the first build.

## 1. The watch target

Add a target: **watchOS ▸ App** (single-target "Watch App", not the old WatchKit app + extension pair). Name `EarnTheViewWatch`, product name `Earn the View`.

| Setting | Value |
|---|---|
| Bundle identifier (`PRODUCT_BUNDLE_IDENTIFIER`) | `com.example.earntheview.watchkitapp` (must start with the iPhone app's id) |
| `SDKROOT` / `TARGETED_DEVICE_FAMILY` | `watchos` / `4` |
| Deployment target (`WATCHOS_DEPLOYMENT_TARGET`) | `9.0` |
| `SWIFT_VERSION` | `5.0` |
| `GENERATE_INFOPLIST_FILE` | `YES` |
| `INFOPLIST_FILE` | `Watch/Info.plist` (merged with the generated keys) |
| `INFOPLIST_KEY_CFBundleDisplayName` | `Earn the View` |
| `ASSETCATALOG_COMPILER_APPICON_NAME` | `AppIcon` |
| `CODE_SIGN_STYLE` / team | Automatic / your free "Personal Team" |

`Watch/Info.plist` already holds: `WKApplication = YES`, `WKCompanionAppBundleIdentifier = com.example.earntheview`,
`WKRunsIndependentlyOfCompanionApp = YES` (the app works with the phone out of reach), and
`WKBackgroundModes = [physical-therapy]` (needed by `WKExtendedRuntimeSession`; no capability or paid entitlement involved).

**Files in the target** (Compile Sources): `WatchApp.swift`, `WatchModel.swift`, `TodayList.swift`, `SessionView.swift`,
`ItemRowWatch.swift`, `TimerView.swift`. **Resources:** `Assets.xcassets` (it holds the 1024 px `AppIcon`, copied from the old app).
Do not add `Info.plist` to Compile/Copy Resources; it is only referenced through `INFOPLIST_FILE`.

**Frameworks:** link the local package product **EarnTheViewCore** (Target ▸ General ▸ Frameworks, Libraries) — the same
package the iOS and Mac targets use. WatchConnectivity and WatchKit link automatically through `import`.

If you change the iPhone bundle id (free accounts need a unique one), change all three together: the iPhone id,
`PRODUCT_BUNDLE_IDENTIFIER` here (`<iphone id>.watchkitapp`) and `WKCompanionAppBundleIdentifier` in `Watch/Info.plist`.

## 2. Embed the watch app in the iPhone app

In the **iOS** target:
1. Build Phases ▸ **+ ▸ New Copy Files Phase**, rename it **Embed Watch Content**.
2. Destination: **Products Directory** (`dstSubfolderSpec = 16`), Subpath: `$(CONTENTS_FOLDER_PATH)/Watch`.
   (In the pbxproj: `PBXCopyFilesBuildPhase`, `dstSubfolderSpec = 16`, `dstPath = "$(CONTENTS_FOLDER_PATH)/Watch"`.)
3. Add the watch app product (`Earn the View.app`) with *Code Sign On Copy* ticked and *Copy only when installing* off.
4. Build Phases ▸ Target Dependencies: add the watch target (so it builds first).

Keep the phase ordered before "Embed Frameworks"/any script phase only if Xcode complains about a dependency cycle.

## 3. Wire `PhoneSync` into the iPhone app

Add `PhoneSync/PhoneSync.swift` to the **iOS** target (it is `#if os(iOS)`, so it compiles to nothing elsewhere).
In `AppModel` (the `@MainActor` `ObservableObject` that owns `AppCore`):

```swift
let sync = PhoneSync()                                   // stored property

// in init, after `core` exists:
sync.dataProvider = { [weak self] in self?.core.data ?? AppData() }
sync.onActions = { [weak self] recs, log in self?.core.applyRemote(recs, log: &log); self?.objectWillChange.send() }

// after every save (end of act(_:), after import / reset / timer auto-tick):
sync.push()
```

`AppCore.applyRemote` (already in the core) replays the watch's actions oldest-first, once each, and saves. `push()` is debounced
(1 s), also fires on activation and when the watch app is installed. Optionally show `sync.status` in Setup.

## 4. Installing on a real watch with a free Apple ID

1. Pair the Apple Watch to the iPhone in the Watch app, as usual. Keep the watch on the wrist, unlocked, near the phone.
2. iPhone: Settings ▸ Privacy & Security ▸ **Developer Mode** on (restart). Plug the iPhone into the Mac, trust the computer.
3. **Watch Developer Mode:** the switch only appears after Xcode has seen the watch. With the iPhone connected and the watch
   paired, open Xcode ▸ Window ▸ Devices and Simulators and wait for the watch to show up under the iPhone. Then on the watch:
   Settings ▸ Privacy & Security ▸ **Developer Mode** ▸ on, and let it restart.
4. Xcode: scheme **iOS app**, destination = your iPhone, Run. Xcode signs both apps with your Personal Team and installs the
   watch app through the phone. If it doesn't appear on the watch: iPhone ▸ Watch app ▸ Available Apps ▸ Install Earn the View.
5. First launch on the iPhone: Settings ▸ General ▸ VPN & Device Management ▸ trust your developer certificate.
6. **7-day expiry:** free-account profiles last 7 days. After that both apps stop launching until you press Run in Xcode again
   (data is kept: it is on the device). At most 3 apps per device and 10 new App IDs per week on a free account, so don't
   keep changing bundle ids.
7. Open the iPhone app once so it pushes data; the watch then shows today's plan instead of "Not synced yet".

## How it behaves (for testing)

* Tick on the watch with the phone off: tick shows at once, "1 waiting for iPhone" appears at the bottom of the list; when the
  phone app next runs (or WatchConnectivity wakes it) the action is applied and the watch updates after the next push.
* Edit on the phone: the watch updates about a second later (applicationContext is only delivered when the watch app is
  running or next launches; it arrives on launch from `receivedApplicationContext`).
* Timer: tap the timer row, the sheet opens full-screen, haptics fire on phase changes, 3-2-1 `.click`, and the timer keeps
  going with the wrist down thanks to the physical-therapy extended runtime session (max about 1 hour).

Note: bundle ids derive from the build setting `EARN_ID_PREFIX` (default `com.example`); `WK_COMPANION_BUNDLE_ID` feeds the watch Info.plist. `update.sh` overrides the prefix from `.bundle-prefix`.
