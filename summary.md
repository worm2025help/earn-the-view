# CI run 3 — 4e6cb7f58b3004d621a29935d01d5e76d757377e

| step | result |
|---|---|
| swift test | failure |
| macOS build | success |
| iOS build | success |
| watchOS build | success |

## First 200 errors / deprecation warnings
```
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - combo 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - combo 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - combo 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - combo 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - dst_crossing 2027-04-01 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - dst_crossing 2027-04-08 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - dst_crossing 2027-04-15 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - dst_crossing 2027-04-22 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - extra_easy_weeks 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - extra_easy_weeks 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - extra_easy_weeks 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - extra_easy_weeks 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hike_override_sat 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hike_override_sat 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hike_override_sat 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hike_override_sat 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hike_override_sun 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hike_override_sun 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hike_override_sun 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hike_override_sun 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_1 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_1 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_1 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_1 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_2 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_2 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_2 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_2 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_3 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_3 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_3 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_3 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_4 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_4 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_4 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_4 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_4_kg 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_4_kg 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_4_kg 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - hinge_stage_4_kg 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_hinge3_sun 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_hinge3_sun 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_hinge3_sun 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_hinge3_sun 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_kg_mixed_units 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_kg_mixed_units 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_kg_mixed_units 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_kg_mixed_units 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_lb 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_lb 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_lb 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - history_lb 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - kg_units 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - kg_units 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - kg_units 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - kg_units 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - kg_units_lb_bodyweight 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - kg_units_lb_bodyweight 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - kg_units_lb_bodyweight 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - kg_units_lb_bodyweight 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - lb_units_kg_bodyweight 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - lb_units_kg_bodyweight 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - lb_units_kg_bodyweight 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - lb_units_kg_bodyweight 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - missing_start_mon 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - missing_start_mon 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - missing_start_mon 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - missing_start_mon 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - missing_start_wed 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - missing_start_wed 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - missing_start_wed 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - missing_start_wed 2027-03-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - monday_start 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - monday_start 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - monday_start 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - monday_start 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - pyramid_642 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - pyramid_642 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - pyramid_642 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - pyramid_642 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_dropped_back 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_dropped_back 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_dropped_back 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_dropped_back 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_held_back 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_held_back 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_held_back 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_held_back 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_held_back_early 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_held_back_early 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_held_back_early 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - run_held_back_early 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - saturday_start 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - saturday_start 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - saturday_start 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - saturday_start 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - sunday_hike 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - sunday_hike 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - sunday_hike 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - sunday_hike 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - sunday_start 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - sunday_start 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - sunday_start 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - sunday_start 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - wednesday_start 2027-02-04 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - wednesday_start 2027-02-11 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - wednesday_start 2027-02-18 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - wednesday_start 2027-02-25 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - year_and_leap 2028-01-27 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - year_and_leap 2028-02-03 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - year_and_leap 2028-02-10 plan
[swift-test] EarnTheViewCore/Tests/EarnTheViewCoreTests/PlanParityTests.swift:37: error: -[EarnTheViewCoreTests.PlanParityTests testEveryScenarioMatchesTheJavaScript] : failed - year_and_leap 2028-02-17 plan
```
