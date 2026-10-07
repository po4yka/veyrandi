# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F139 | FXCapabilitiesTests | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXCapabilitiesTests` | compile failure: `rateKinds(variant:)` missing (API absent) | 5 tests pass; `rg supportsDate\|supportsRange` finds nothing |
