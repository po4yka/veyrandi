# Evidence

All checks ran on 2026-11-04 in the worktree branch `claude/youthful-hellman-b95f98`, on top of `990cd8dc`.

| Check | Command | Result |
| --- | --- | --- |
| Full gate | `mise exec -- ./tools/check.sh` | Exit 0; line coverage 95.49%, floor 95.48% |
| iOS unit lane | `./tools/test-ios.sh unit` on a dedicated iPhone 17 Simulator, iOS 27.0 | Exit 0; 3915/3915 tests passed |
| Form on the Simulator | `./tools/test-ios.sh ui VeyrandiUITests/NativeWaitCommitmentTests` | Exit 0; 1/1 test passed; screenshots inspected |
| Specifications | `./tools/openspec.sh validate add-wait-commitment-days --strict --no-interactive` | Valid |

After the unit lane, only the UI test file and this change's documents changed, so that result stays valid.

## Scenario coverage

| Scenario | Test |
| --- | --- |
| A rule raises the tier: 14 days for 240.00, with the threshold | `ruleDays`; UI `testWaitRuleSetsTheDaysOfTheCheck` shows the line and "Wait 14 days" |
| The tier stays longer: 30 days for 600.00, no rule named | `ruleDays` |
| A rule that can change the wait has no rate | `ruleDaysWithoutRate`, `ruleDaysWithOtherRules` |
| A rule that cannot change the wait has no rate | `ruleDaysWithoutRate` |
| A lower threshold with a shorter wait waits 48 hours; a longer wait applies at once | `waitRuleDays`; UI shows both delay texts |
| The store keeps days from 1 to 365 and rejects other values | `PurchaseWireBookTests.waitRuleDays` |

## Gaps

- The hidden-amount forms of the rule line and the list row were not run on a Simulator. The code leaves out the rule line and the amount of the row while amounts are hidden.
- The Russian copy was not run on a Simulator.
- The waiting list and challenge sections still attach their sheets to a section. They were not changed or run here.
- The cap rows still show an empty amount while amounts are hidden, as before this change.
