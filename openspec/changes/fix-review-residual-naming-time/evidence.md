# Evidence

| item | test | command | red | green |
| --- | --- | --- | --- | --- |
| F590 | PlanningBoundaryTests scheduleClockRejectsLegacyZoneAbbreviations and scheduleClockAcceptsCanonicalZones; DateRolesTests capturedEventZoneIdentifiers | swift test --filter 'scheduleClock\|capturedEventZoneIdentifiers' -Xswiftc -warnings-as-errors | 6 issues: ScheduleClock and CapturedLocalEvent accepted EST, PST and IST | full suite passes (1637 tests in 262 suites) |
