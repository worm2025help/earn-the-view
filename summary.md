# UI tests, run 50, cc75b063991d8d50ae69b9298a641b4d11907191
- Mac: skipped (Intel runner cannot grant UI automation)
- iPhone: failure
Xcode 26.3
Build version 17C529

## mac: failures and test results
```
```

## ios: failures and test results
```
iOSUITests/iOSUITests.swift:12: error: -[iOSUITests.iOSUITests testEveryTabAndMoreOpens] : Failed to get matching snapshots: Timed out while evaluating UI query.
Test Case '-[iOSUITests.iOSUITests testEveryTabAndMoreOpens]' failed (277.300 seconds).
iOSUITests/iOSUITests.swift:212: error: -[iOSUITests.iOSUITests testSafetyPages] : Failed to get matching snapshot: Timed out while evaluating UI query.
Test Case '-[iOSUITests.iOSUITests testSafetyPages]' failed (617.208 seconds).
Test Case '-[iOSUITests.iOSUITests testSetupSettings]' passed (1163.515 seconds).
Test Case '-[iOSUITests.iOSUITests testTodayControlsHaveLabels]' passed (249.686 seconds).
iOSUITests/iOSUITests.swift:11: error: -[iOSUITests.iOSUITests testTodayCoreFlow] : Failed to terminate com.example.earntheview:45763: Failed to terminate com.example.earntheview:0
Test Case '-[iOSUITests.iOSUITests testTodayCoreFlow]' failed (62.048 seconds).
iOSUITests/iOSUITests.swift:62: error: -[iOSUITests.iOSUITests testWeekPlanCheckIn] : Failed to get matching snapshot: Timed out while evaluating UI query.
Test Case '-[iOSUITests.iOSUITests testWeekPlanCheckIn]' failed (343.706 seconds).
	 Executed 6 tests, with 4 failures (0 unexpected) in 2713.464 (2713.492) seconds
	 Executed 6 tests, with 4 failures (0 unexpected) in 2713.464 (2713.549) seconds
	 Executed 6 tests, with 4 failures (0 unexpected) in 2713.464 (2713.555) seconds
```
