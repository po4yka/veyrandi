# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F26 | not applicable (dead-code removal) | `rg NumericResultPolicy Sources Tests docs` and `swift build --build-tests --jobs 3 -Xswiftc -warnings-as-errors` | declaration was the only reference | build complete, no matches |
| F40 | `MoneyCalculationTests.conversionDefaultsToTargetPrecisionAndRetainsItsRate` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter MoneyCalculationTests` | not applicable: API removal; the old `policy:` call still compiled before the change | passed after removing the parameter; no caller used it |
| F36 | `NumericUnitTests.countUnitIdentifiers` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter NumericUnitTests` | 7 issues: U+200B, control, embedded U+200B and 257-char identifiers accepted; "item " != "item" | passed (4 tests); full suite also passed |
| F41 | `NumericIntervalTests.moneyIntervalScale` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter NumericIntervalTests` | EUR scale 3 and JPY scale 2 returned an interval instead of throwing (2 issues) | passed; full suite passed |
| F31 | `DecimalQuantizationTests.quantizationIntermediateBound` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter DecimalQuantizationTests` | `(10^4064 + 1) / 10^4064` at scale 127 threw `outOfRange("rational representation")` | passed; value 1, `wasRounded`, ceiling at scale 20 gives 1.00000000000000000001; growth past 4,096 digits still throws |
| F34 | `ExactRationalTests.canonicalReduction` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ExactRationalTests` | not reproduced: the test is missing evidence and passed on unchanged code (500 seeded chains against an independent `Int` Euclid reduction) | passed; `assert(!denominator.isZero)` added to the internal initializer and the test still passes in debug |
