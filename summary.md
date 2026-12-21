# UI tests, run 37, fed3701968f8f0e94feb02b7a45cb2b48e88e019
- Mac: skipped (Intel runner cannot grant UI automation)
- iPhone: failure
Xcode 26.3
Build version 17C529

## mac: failures and test results
```
```

## ios: failures and test results
```
Test Case '-[iOSUITests.iOSUITests testEveryTabAndMoreOpens]' passed (219.276 seconds).
iOSUITests/iOSUITests.swift:86: error: -[iOSUITests.iOSUITests testSetupSettings] : Failed to synthesize event: Neither element nor any descendant has keyboard focus. Event dispatch snapshot: TextField, {{22.0, 116.0}, {110.0, 34.0}}, identifier: 'setup-bodyweight', value: 180
Test Case '-[iOSUITests.iOSUITests testSetupSettings]' failed (694.705 seconds).
iOSUITests/iOSUITests.swift:61: error: -[iOSUITests.iOSUITests testTodayCoreFlow] : Failed to get matching snapshot: Timed out while evaluating UI query.
Test Case '-[iOSUITests.iOSUITests testTodayCoreFlow]' failed (694.186 seconds).
Test Case '-[iOSUITests.iOSUITests testWeekPlanCheckIn]' passed (373.651 seconds).
	 Executed 4 tests, with 2 failures (0 unexpected) in 1981.818 (1981.835) seconds
	 Executed 4 tests, with 2 failures (0 unexpected) in 1981.818 (1981.839) seconds
	 Executed 4 tests, with 2 failures (0 unexpected) in 1981.818 (1981.843) seconds
```
