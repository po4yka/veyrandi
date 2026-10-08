# Evidence

| item | test | command | red | green |
| --- | --- | --- | --- | --- |
| F590 | PlanningBoundaryTests scheduleClockRejectsLegacyZoneAbbreviations and scheduleClockAcceptsCanonicalZones; DateRolesTests capturedEventZoneIdentifiers | swift test --filter 'scheduleClock\|capturedEventZoneIdentifiers' -Xswiftc -warnings-as-errors | 6 issues: ScheduleClock and CapturedLocalEvent accepted EST, PST and IST | full suite passes (1637 tests in 262 suites) |
| F718 | BudgetRuleRankTests ruleOrderIsARankAndFundingOrderIsAPriority (field names by Mirror); the lower-rank budget tests keep the direction | swift test --filter ruleOrderIsARank -Xswiftc -warnings-as-errors | 2 issues: BudgetRule had no `rank` field and still had `priority` | full suite passes (1638 tests in 262 suites) |
