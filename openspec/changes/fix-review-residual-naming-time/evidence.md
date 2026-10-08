# Evidence

| item | test | command | red | green |
| --- | --- | --- | --- | --- |
| F590 | PlanningBoundaryTests scheduleClockRejectsLegacyZoneAbbreviations and scheduleClockAcceptsCanonicalZones; DateRolesTests capturedEventZoneIdentifiers | swift test --filter 'scheduleClock\|capturedEventZoneIdentifiers' -Xswiftc -warnings-as-errors | 6 issues: ScheduleClock and CapturedLocalEvent accepted EST, PST and IST | full suite passes (1637 tests in 262 suites) |
| F718 | BudgetRuleRankTests ruleOrderIsARankAndFundingOrderIsAPriority (field names by Mirror); the lower-rank budget tests keep the direction | swift test --filter ruleOrderIsARank -Xswiftc -warnings-as-errors | 2 issues: BudgetRule had no `rank` field and still had `priority` | full suite passes (1638 tests in 262 suites) |
| F94 | n/a (behavior-preserving removal, TDD not applicable: Account.init already rejects liquidFunding for credit and investment; pinned by LedgerAccountPolicyTests and FundingEngineBoundaryTests) | swift test -Xswiftc -warnings-as-errors | n/a | full suite passes before (1638 tests) and after (1638 tests) the removal |
| F23 | EntityStableTagTests orderIgnoresTypeNames (two test entity types whose tags sort opposite to their names; basis input order and strict-sum gap text, three permutations) | swift test --filter EntityStableTagTests -Xswiftc -warnings-as-errors | 4 issues: input order and gap text followed the reflected type names | passes after calculationOrder uses stableTag |
| F23 | EntityStableTagTests tagsMatchTypeNamesAndAreUnique (source scan, 133 entity declarations) | swift test --filter tagsMatchTypeNames -Xswiftc -warnings-as-errors | 1 issue when the Account tag was temporarily set to "Accounts" | passes with the restored tag; the build also fails for any entity without a stableTag |

## Final gate

| command | result |
| --- | --- |
| swift test --jobs 4 -Xswiftc -warnings-as-errors | pass: 1641 tests in 263 suites, plus 9, 178 and 84 tests in the other targets |
| ./tools/lint.sh | pass, exit 0 |
| ./tools/openspec.sh validate fix-review-residual-naming-time --strict --no-interactive | valid |
| ./tools/check-specs.sh | 31 of 32 items pass; the failing item is the archived fix-review-reporting-ui-app (tasks 30.5 and 30.6 open by design), not this change; the same failure exists on origin/main and is outside this change |
