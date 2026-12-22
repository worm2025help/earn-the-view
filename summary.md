# UI tests, run 49, c5afe49dd373df528de8cd1edc7eab488f8792e9
- Mac: skipped (Intel runner cannot grant UI automation)
- iPhone: failure
Xcode 26.3
Build version 17C529

## mac: failures and test results
```
```

## ios: failures and test results
```
Test Case '-[iOSUITests.iOSUITests testEveryTabAndMoreOpens]' passed (214.701 seconds).
iOSUITests/iOSUITests.swift:65: error: -[iOSUITests.iOSUITests testSafetyPages] : Failed to get matching snapshots: Timed out while evaluating UI query.
Test Case '-[iOSUITests.iOSUITests testSafetyPages]' failed (1705.093 seconds).
iOSUITests/iOSUITests.swift:11: error: -[iOSUITests.iOSUITests testSetupSettings] : Failed to terminate com.example.earntheview:12613: Failed to terminate com.example.earntheview:0
Test Case '-[iOSUITests.iOSUITests testSetupSettings]' failed (76.749 seconds).
iOSUITests/iOSUITests.swift:47: error: -[iOSUITests.iOSUITests testTodayCoreFlow] : Failed to get matching snapshots: Timed out while evaluating UI query.
Test Case '-[iOSUITests.iOSUITests testTodayCoreFlow]' failed (1420.404 seconds).
iOSUITests/iOSUITests.swift:11: error: -[iOSUITests.iOSUITests testWeekPlanCheckIn] : Failed to terminate com.example.earntheview:34964: Failed to terminate com.example.earntheview:0
Test Case '-[iOSUITests.iOSUITests testWeekPlanCheckIn]' failed (72.066 seconds).
	 Executed 5 tests, with 4 failures (0 unexpected) in 3489.012 (3489.053) seconds
	 Executed 5 tests, with 4 failures (0 unexpected) in 3489.012 (3489.059) seconds
	 Executed 5 tests, with 4 failures (0 unexpected) in 3489.012 (3489.066) seconds
```
