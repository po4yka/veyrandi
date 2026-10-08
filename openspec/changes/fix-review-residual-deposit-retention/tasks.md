# Tasks

## 1. F50 Ledger rule: a retained deposit is cash-neutral

- [x] 1.1 Write the failing ledger tests: exposure -500, return +300 and a retained deposit of 200 with a zero movement are accepted and the balance is the opening less 200; the retention leaves the balance unchanged. Observe red.
- [x] 1.2 Write the failing ledger tests: a retained deposit with a -200 or +200 movement is rejected as `retained deposit cash movement`; a retained deposit on a EUR component with a USD unit needs no conversion basis; an expense, fee, exposure and return with a zero movement are rejected as `zero money movement`. Observe red.
- [x] 1.3 Allow a zero amount in `AccountMovement` and move the nonzero rule to `LedgerEvent` validation with the retained deposit exception. Make 1.1 and 1.2 green.
- [x] 1.4 Change the existing assertions that the new rule makes wrong: the old deposit movement test, the zero movement test, the activity classification row and the retained deposit test fixtures. State the reason in the commit body.
- [x] 1.5 Write the failing activity test: a retained deposit adds its component amount to expenses and nothing else. Make it green.

## 2. F50 Reports and budgets read the neutral movement

- [x] 2.1 Write the failing report test: a retained deposit gives one expense row per account with zero cash flow. Observe red, then weight a zero movement as one in `ReportRowSelection.accountShares`. Green.
- [x] 2.2 Write the budget test: an account-restricted budget counts a retained deposit. It passes without a code change, and the evidence says so.

## 3. F50 Plan actuals and funding agree

- [x] 3.1 Write the plan actual test: deposit 500, return 300, retention 200 give gross 500, refunded 300, net cash 200, consumed 200, exposure 0, and the ledger cash balance fell by 200. It passes without a code change, and the evidence says so.
- [x] 3.2 Write the failing funding test: a consumed funding use that names a retained deposit fails with the missing consumption actual error, and one that names the exposure is effective. It passes on arrival because a zero movement is never outgoing; remove the retained deposit from the allowed purposes so that the set states the rule, and keep the test green.

## 4. F50 Cash retention

- [x] 4.1 Write the failing cash retention test: exposure then neutral retention consumes the exposure once, with no gap and no extra consumption; the default request has no retained deposit purpose. Observe red on the default spending set, then drop the purpose from it and skip zero movements in `CashRetentionStep.ordered`. Green.

## 5. Documentation

- [x] 5.1 Replace the retained deposit sentences and remove the `TODO(author)` paragraph in `docs/domain-model.md`. State the nonzero rule exception in `docs/data-model.md`. Check with `rg "TODO\(author\): Design a cash-neutral"`.

## 6. Verification

- [x] 6.1 `swift test --jobs 4 -Xswiftc -warnings-as-errors` passes.
- [x] 6.2 `./tools/lint.sh` passes.
- [x] 6.3 `./tools/openspec.sh validate fix-review-residual-deposit-retention --strict --no-interactive` and `./tools/check-specs.sh` pass.
- [x] 6.4 The working tree is clean.
