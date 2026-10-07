# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F827 | AssetHoldingTests: disposal, transfer in and out, oversale, basis cap, conversion treatments | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AssetHoldingTests` | test-only group, no red: all 5 tests pass on current code (distribution and quantity adjustment cases land with F252 and F251) | 5 tests green |
