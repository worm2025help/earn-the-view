# EarnTheViewCore

Foundation-only Swift package: a port of the "Earn the View" web app's plan logic (macOS 13+, iOS 16+, watchOS 9+, Linux).
No UI. Saved data keeps the web app's JSON shape (`localStorage['etv-v1']`), so `AppData(jsonString:)` / `jsonString()` move data between the web app and native.

## Run the tests (Linux box)
    export PATH=/opt/swiftroot/usr/bin:$PATH      # Swift 6.0.3 extracted from the swift:6.0-noble image
    cd EarnTheViewCore && swift test

## Regenerate the generated pieces from the web app
    Tools/regenerate.sh "path/to/original-web-app.html"   # needs node + playwright (chromium)

* `Sources/.../Content.generated.swift` — static text, extracted from the JS by `Tools/gen_content.js`. Do not hand-edit.
* `Tests/.../Golden/*.json` — output of the *original JavaScript* (via `window.__etv`, see `Tools/build_test_html.js`) under fixed clocks and states (`Tools/make_golden.js`).

## Phone ⇄ watch sync (Foundation-only logic, tested)
* `ActionCoding.swift` — `UserAction: Codable`, `{"v":1,"t":"toggleTick","k":…,"d":"YYYY-MM-DD"}`. Names are the wire format; never rename.
* `Sync.swift` — `ActionRecord` (watch → phone, `transferUserInfo`), `SyncEnvelope` (phone → watch, `updateApplicationContext`; settings + ±14 days of ticks/swaps, shrunk to fit 40 KB), `AppliedLog`, `SyncEngine.applyIncoming` (order + dedup), `WatchReplica` (apply locally, queue, reconcile) and `ReplicaStore`.
* `WatchToday.swift` — `PlanEngine.watchToday(for:)`, a plain-text projection for the small screen; `HapticCue` maps timer beeps to haptics.
* `AppCore.applyRemote(_:log:)` — the phone applies watch actions.
