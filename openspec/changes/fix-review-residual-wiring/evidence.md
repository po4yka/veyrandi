# Evidence

Each behavior item records its test, command, observed red and observed green result. Test-only items state that no red is possible.

| item | test | command | red | green |
| --- | --- | --- | --- | --- |
| ExternalAccountBinding.requireUnique | EvidenceMatchingBindingTests (duplicate, inactive duplicate captured, foreign space, repeated id) | swift test --filter EvidenceMatching | after adding the `accountBindings` field without checks: all 4 tests failed with 5 issues (duplicates, repeated id and foreign space accepted; bindings not captured) | 18 tests passed in the EvidenceMatching filter |
| DepositEngine input capture | DepositCaptureTests (8 value variants, flow date, flow amount, fee amount, order independence) | swift test --filter DepositCaptureTests | 11 issues: every variant shared the captured inputs of the base run | `Deposit` filter: 52 tests passed |
