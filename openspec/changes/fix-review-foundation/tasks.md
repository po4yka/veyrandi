# Tasks

Groups follow the issue order of the review file. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. All commands run in the `fix-foundation` worktree. Group 10 reuses the integer decimal helper made in task 16.2, and group 12 reuses the catalog made in task 11.2; write the group 12 tests together with group 11 so both are red first.

## 1. F26 Unused NumericResultPolicy

- [x] 1.1 Confirm with `rg NumericResultPolicy Sources Tests` that only the declaration and docs mention it. TDD is not applicable to dead-code removal; the build is the check.
- [x] 1.2 Delete the enum from `DecimalQuantization.swift`, its sentence in `docs/numerical-contracts.md`, and its name in the `docs/business-models.md` inventory row. Check: `swift build --build-tests` passes and `rg NumericResultPolicy` finds nothing.

## 2. F40 Conversion policy override

- [x] 2.1 Rewrite the explicit-policy case in `Tests/VeyrandiCoreTests/NumericalIntegration/MoneyCalculationTests.swift` to call `quantize(convert(...), using:)` and assert the evidence; add a case that `converted` has no policy argument by compiling the call without one. Red: the old call still compiles.
- [x] 2.2 Remove the `policy` parameter of `MoneyCalculations.converted` and update `docs/numerical-contracts.md` (drop "An explicit policy overrides that default"). Check: focused `MoneyCalculationTests` and `OperationConversionTests` pass.

## 3. F36 CountUnit identifiers

- [x] 3.1 Add tests in `Tests/VeyrandiCoreTests/Numerics/NumericUnitTests.swift`: U+200B only, a control character, a 257-character identifier fail with `invalidValue("count unit")`; "item " equals "item". Red.
- [x] 3.2 Add the `DomainText.label` helper in Primitives and use it in `CountUnit`. Check: focused `NumericUnitTests` and the PPP price alignment tests pass.

## 4. F41 Money interval scale

- [x] 4.1 Add tests in `Tests/VeyrandiCoreTests/Numerics/NumericIntervalTests.swift`: EUR scale 2 and JPY scale 0 succeed, EUR scale 3 and JPY scale 2 throw `outOfRange("interval scale")`, a count-unit interval keeps scale up to 127. Red.
- [x] 4.2 Limit the scale for money units in `QuantityInterval.quantizedOutward`. Check: focused `NumericIntervalTests` and `PopulationReachEngine` tests pass. Update `docs/numerical-contracts.md`.

## 5. F31 Quantization intermediate bound

- [x] 5.1 Add a test in `Tests/VeyrandiCoreTests/Numerics/DecimalQuantizationTests.swift`: quantize `(10^4064 + 1) / 10^4064` at scale 127 returns 1 with `wasRounded`; the 4,096-digit limit still throws `outOfRange("rational representation")`. Red: the first case throws.
- [x] 5.2 Replace the `n * 10^scale` step with long division past the radix point in chunks of at most nine digits (design: Rational and big-integer layer). Check: focused `DecimalQuantizationTests` pass. Update the resource paragraph of `docs/numerical-contracts.md`.

## 6. F34 Reduced rational invariant

- [x] 6.1 Add a seeded randomized test in `Tests/VeyrandiCoreTests/Numerics/ExactRationalTests.swift`: for 500 random small fractions and chains of add, multiply and divide, canonical numerator and denominator equal an independent reduction with `Int` gcd, the denominator is positive, equal values are equal and hash equal. This test passes today; it is the missing evidence, so no red is expected. Record that in evidence.md.
- [x] 6.2 Add `assert(!denominator.isZero)` to the internal `RationalRepresentation` initializers. Check: focused `ExactRationalTests` pass in debug.

## 7. F728 Division and digit-count cost

- [x] 7.1 Add `@testable` tests in a new `Tests/VeyrandiCoreTests/Numerics/UnsignedMagnitudeTests.swift`: seeded identity `q*b + r == a` and `r < b` for 1 to 2,000-digit operands, limb-boundary vectors (999999999, 10^9, 10^18 minus 1), and gcd(F(9000), F(6000)) equals F(3000) with `.timeLimit(.minutes(1))`. Red: the Fibonacci case times out or the identity fails on any defect.
- [x] 7.2 Implement Knuth Algorithm D in `UnsignedDivision.swift` and an O(1) digit count used by `init(checked:)`, `multiplied` and `scaledByPowerOfTen`. Check: new tests, `RationalResourceTests` and `ExactRationalTests` pass.
- [x] 7.3 Update the complexity paragraph in `docs/numerical-contracts.md` (replace "at most 30 trial comparisons" with the Algorithm D statement).

## 8. F39 Digit parser

- [x] 8.1 No public test can reach the parser. Confirm with `rg "init(decimalDigits"` that only `scaledByPowerOfTen` calls it. TDD is not applicable to deleting an unreachable path.
- [x] 8.2 Build the power-of-ten shift from limbs and delete `init(decimalDigits:)`. Check: group 7 tests and the 4,096-digit boundary test pass.

## 9. F38 Limb range

- [x] 9.1 Add a `@testable` test: `UnsignedMagnitude(checked: [1_000_000_000])` throws `invalidValue("magnitude limb")`. Red: it traps or returns a wrong value today.
- [x] 9.2 Validate limbs in `init(checked:)`. Check: focused numerics tests pass.

## 10. F13 Allocation precision and sort

- [x] 10.1 Add tests in `Tests/VeyrandiCoreTests/Primitives/MoneyAllocationTests.swift`: weights 1, 1e-21 and 1e18 split EUR 10 returns 0, 0, 10 and sums to 10; equal-remainder ties follow ascending UUID order for 20 shuffled recipients. Red: the extreme-weight case throws `precisionLoss`.
- [x] 10.2 Rewrite `MoneyAllocator` on exact integers using `DecimalCoefficient` from task 16.2, delete `AllocationRemainder.swift`, and sort with a precomputed UUID byte key. Update the allocator sentences in `docs/business-models.md`. Check: focused `MoneyAllocationTests` pass.

## 11. F3 Currency precision

- [x] 11.1 Add tests in `Tests/VeyrandiCoreTests/Primitives/CurrencyTests.swift`: `Currency(code:)` gives EUR 2, JPY 0, KWD 3, BHD 3; EUR with 3 and JPY with 2 throw `invalidValue("currency precision")`. Red.
- [x] 11.2 Add `CurrencyCatalog.swift` (design: Pinned currency catalog), `Currency(code:)` and the validating two-argument initializer. Replace the eight `Currency(code:minorUnits: 0)` FX validation calls in `FXQuery.swift`, `FXNormalization.swift`, `FXProviderClient.swift`, `FXObservation.swift` and `FXConversion.swift` with `Currency(code:)`, and change the three tests that used a 3-digit USD or EUR (`LedgerClassificationTests`, `ManualExchangeRateTests`, `LedgerBoundaryTests`) to a real 3-digit currency. Check: `swift build --build-tests` and the full Core, Application and Integrations tests pass.
- [x] 11.3 Update the currency paragraph in `docs/business-models.md` (catalog is pinned, precision derived, mismatch rejected) and the file inventory rows for the new files.

## 12. F4 Catalog independence from the OS

- [x] 12.1 Add tests in `CurrencyTests.swift`: XFO, XFU, XRE, XEU, XDR, XXX, XAU, CLF and BTC fail; DEM, XAF, XOF, XPF, XCD succeed; the accepted set is compared with a literal list, not with `Locale`. Red: XFO, XFU, XRE and XEU are accepted today.
- [x] 12.2 Confirm the catalog from 11.2 contains none of the excluded codes. Check: focused `CurrencyTests` pass.

## 13. F838 Test depends on OS list

- [x] 13.1 Replace the `DEM` assertion that relied on platform data by the literal-list tests from 12.1. TDD note: the new test is the fix; record that it passes with the pinned catalog and would fail if the catalog dropped DEM.
- [x] 13.2 Record in evidence.md that the FX feed handling of rejected codes is left to the Integrations area, with the reason in the design.

## 14. F697 Captured event consistency

- [x] 14.1 Add tests in `Tests/VeyrandiCoreTests/Primitives/DateRolesTests.swift`: the Asia/Tokyo scenarios of the spec (matching instant accepted; instant on the next local day rejected; date-only instant check; time mismatch rejected). Red: the mismatch cases are accepted.
- [x] 14.2 Validate the instant against the zone in `CapturedLocalEvent.init` (design: Dates and metadata). Check: focused `DateRolesTests` and `LedgerProjection` date-basis tests pass. Update `docs/domain-model.md` with the consistency rule.

## 15. F682 Clock and ID defaults

- [x] 15.1 No behavior test applies: the defaults are the documented entry-time capture. Confirm with `rg "Date()" Sources/VeyrandiCore/Domain/Primitives` that only `DateRoles` and `RecordMetadata` defaults remain.
- [x] 15.2 Add the sentence on explicit instants and entry-time defaults to `docs/domain-model.md`. In the handoff, report the `CardFundingEngine` default metadata as a Planning-area item. Check: `git diff --check`.

## 16. F1 Subtraction and multiplication loss

- [x] 16.1 Add tests in `Tests/VeyrandiCoreTests/Primitives/ExactDecimalTests.swift`: `10^39 - 0.001` and `12345678901234567890123 * 1234567890123456789` throw `precisionLoss`; a 38-digit exact product succeeds. Red: both return rounded values.
- [x] 16.2 Add `DecimalCoefficient.swift` and route add, subtract and multiply through it; make `negated()` flip the sign directly. Check: focused `ExactDecimalTests` and `swift build --build-tests`.

## 17. F2 Exponent wrap

- [x] 17.1 Add tests: `1e-65 * 1e-65` and `1e-100 * 1e-100` throw `outOfRange("decimal")`; `1e-65 * 1e65` equals 1. Red: the first two return wrong values.
- [x] 17.2 Enforce the exponent range -128 through 127 in `ExactDecimal.init(_:)`. Check: focused `ExactDecimalTests`.

## 18. F10 Division by zero

- [x] 18.1 Add a test: `ExactDecimal.one.divided(by: .zero)` throws `invalidValue("division by zero")`. Red: it throws `outOfRange("decimal arithmetic")`.
- [x] 18.2 Guard a zero divisor in `divided(by:)`. Check: focused `ExactDecimalTests`.

## 19. F12 Hash strength

- [x] 19.1 Add a test: two 38-digit values that differ in the last digit have different `hashValue`; "1.50" and "1.5" are equal with equal hashes; a `Set` of 5,000 such values has 5,000 members. Red: the hash values are equal.
- [x] 19.2 Implement `hash(into:)` from the canonical string. Check: focused `ExactDecimalTests`.

## 20. F9 Values at or above 2^128

- [x] 20.1 Add tests: parsing `340282366920938463463374607431768211455` throws `precisionLoss`; `99999999999999999999999999999999999999 + 1` equals 10^38 exactly; parsing `170141183460469231731687303715884105728` (2^127, 39 digits) throws `precisionLoss`. Red: both 39-digit parses are accepted today.
- [x] 20.2 Enforce the 38 significant digit limit in `ExactDecimal.init(_:)`. Check: focused `ExactDecimalTests`. Update the "Exact values" sentences in `docs/business-models.md` and `docs/numerical-contracts.md` with both decimal bounds.

## 21. F654 Allocation policy scope

- [x] 21.1 TDD is not applicable: documentation of an existing design choice. Confirm with `rg "MoneyAllocator" Sources` the callers listed in the doc.
- [x] 21.2 Add the scope statement for the allocator and the scheduled-slot residual rule to `docs/domain-model.md`. Check: link check by reading, and `git diff --check`.

## 22. F8 Trash recovery window

- [x] 22.1 Add a test in `RecordMetadataTests.swift`: `LifecycleState.recoveryWindow` equals 30 days in seconds. Red: the symbol does not exist (compile failure counts as red).
- [x] 22.2 Add `LifecycleState.recoveryWindow` and use it in the two places of `CommandRecoveryModels.swift`. Check: focused `RecordMetadataTests` and the ledger trash tests.

## 23. F21 Space names

- [x] 23.1 Add tests in `RecordMetadataTests.swift`: "  Home  " stores "Home"; U+200B only, whitespace only and 101 characters throw `invalidValue("space name")`. Red.
- [x] 23.2 Use `DomainText.label` in `Space.init` with a 100 character bound. Check: focused `RecordMetadataTests`.

## 24. F742 Large-operand rational tests

- [x] 24.1 Add seeded 500 to 2,000-digit operand tests to `RationalResourceTests.swift` through the public API: build large fractions as products of random 38-digit decimals, then check `(x + y) - y == x`, `(x * y) / y == x`, comparison consistency and a quantization identity. Record that these pass after group 7 and would time out before it.
- [x] 24.2 Report to the orchestrator that the Capital engine horizon tests (10-year monthly payoff, 1-year daily deposit, 360-period annuity) belong to the Capital area. Check: `swift test --filter RationalResourceTests`.

## 25. F29 Numeric contract coverage

- [x] 25.1 Add parameterized tests in `Tests/VeyrandiCoreTests/Numerics/`: carry and borrow around 10^9 and 10^18; add, subtract, divide and quantize at the 4,096-digit limit; negative ties (-3/8 half-even is -0.38); directed modes with exact (4/8) and non-unit (3/8, -3/8) numerators; a seeded differential test against vectors precomputed with Python `fractions`; a KWD (3-digit) `converted` case in `MoneyCalculationTests.swift`.
- [x] 25.2 Fix any defect these tests expose, with a failing test first. Check: `swift test --filter 'Numerics|MoneyCalculationTests'`.

## 26. F661 Allocator and decimal-loss coverage

- [ ] 26.1 Add allocator tests: negative total, JPY and KWD, weighted ties, large totals, duplicate recipient and empty share list failures. Add `ExactDecimal` multiply and subtract loss tests at 38 and 39 digits (covered by 16.1 and 20.1; reference them).
- [ ] 26.2 Fix any defect exposed, with a failing test first. Check: `swift test --filter 'MoneyAllocationTests|ExactDecimalTests'`.

## 27. F24 Primitive coverage

- [ ] 27.1 Add tests in `FinancialDateTests.swift` and `RecordMetadataTests.swift`: `FinancialDateRange` rejects start after end and includes both boundaries; day-index round trip with `adding(days:)` and `days(to:)` for 1-1-1, 1582-10-04, 2000-02-29 and 9999-12-31; `LifecycleState` flags for active, archived and trashed.
- [ ] 27.2 Fix any defect exposed, with a failing test first. Check: `swift test --filter 'FinancialDateTests|RecordMetadataTests'`.

## 28. Closeout

- [ ] 28.1 Regenerate the Xcode project with `xcodegen generate` (version 2.46.0) if new test files were added, then run `python3 tools/verify-project.py`.
- [ ] 28.2 Run the full tests: `swift test --jobs 3 -Xswiftc -warnings-as-errors 2>&1 | grep -E 'Test run with|failed|error:' | head -40`; all pass, and compare total time with the pre-change run in evidence.md.
- [ ] 28.3 Format changed Swift files with `xcrun swift-format format -i <files>` and run `./tools/lint.sh`; it passes.
- [ ] 28.4 Run `./tools/openspec.sh validate fix-review-foundation --strict --no-interactive`; it passes. Fill evidence.md for every issue.
