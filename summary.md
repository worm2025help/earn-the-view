# UI tests, run 103, e80f386a8842c1a083d42541c11e40a276a2bd0e
- Mac: skipped (Intel runner cannot grant UI automation)
- iPhone: failure
Xcode 26.6
Build version 17F113

## mac: failures and test results
```
```

## ios: failures and test results
```
iOSUITests/iOSUITests.swift:11: error: -[iOSUITests.iOSUITests testSetupSettings] : Failed to launch <XCUIApplicationImpl: 0x60000175cf00 com.example.earntheview at /Users/runner/work/_temp/dd/iosui/Build/Products/Debug-iphonesimulator/EarnTheView.app> via Xcode: Timed out while launching application via Xcode.
Test Case '-[iOSUITests.iOSUITests testSetupSettings]' failed (114.290 seconds).
2026-12-24 06:43:59.214 xcodebuild[2059:51029]  IDELaunchReport: 1cd55f672eac67c0:1cd55f672eac67c0: Finished with error: Failed to send signal 19 to process 14922: 3
iOSUITests/iOSUITests.swift:65: error: -[iOSUITests.iOSUITests testWeekPlanCheckIn] : Failed to get matching snapshots: Timed out while evaluating UI query.
Test Case '-[iOSUITests.iOSUITests testWeekPlanCheckIn]' failed (343.162 seconds).
	 Executed 2 tests, with 2 failures (0 unexpected) in 457.453 (457.468) seconds
	 Executed 2 tests, with 2 failures (0 unexpected) in 457.453 (457.476) seconds
	 Executed 2 tests, with 2 failures (0 unexpected) in 457.453 (457.483) seconds
```
