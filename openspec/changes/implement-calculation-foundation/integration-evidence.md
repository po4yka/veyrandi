# Consumer integration evidence

Observed on 2026-10-04. The parent owns MoneyCalculations, QuantizedMoney,
ResolvedContextInput, NumericalIntegration tests and current snapshot fixtures.
The ignored money-calculation-package symlinks the actual Core source tree and
these actual tests. It supplies no copied implementation or substitute service.
Focused runs support TDD and do not replace repository acceptance.

Common command:

```sh
swift test --package-path .local-output/money-calculation-package -Xswiftc -warnings-as-errors
```

## Observed assertion red and green

| Public test | Red | Green |
| --- | --- | --- |
| moneyQuotientKeepsItsCurrencyAndRecurringExactBasis | Identity quotient returned EUR 10 and accepted zero divisor; 2 assertion failures | Exact division retains EUR 10/3; zero divisor fails; 1 test passed |
| conversionUsesTheAcceptedDirectionWithoutEarlyRounding | Identity conversion retained EUR 2 and accepted reversed source; 3 failures | Source currency check and exact multiplication return USD 2.01; 2 tests passed |
| moneyOutputRequiresAnExplicitPolicyAndMoneyUnit | Money output was zero and scalar unit was accepted; 2 failures | Explicit quantization projects the same unit and retains 10/3, policy and rounded flag; 3 tests passed |
| conversionDefaultsToTargetPrecisionAndRetainsItsRate | Default scale zero and missing retained rate; 3 failures | Target minor units and half-even default, retained rate and explicit override; 4 tests passed |
| snapshotDisclosureMatchesAllCapturedFields | Narrow activity disclosure accepted an unused retained plans field; 1 failure | All captured input disclosure domains are required; 14 tests in 3 suites passed |

The disclosure red command added `--filter snapshotDisclosureMatchesAllCapturedFields`.
A first default-FX run encountered a concurrent source syntax error; a first
disclosure run encountered an incorrect test domain name. These compiler failures
are not red evidence. Both were corrected before the observed assertion-red runs.
Ignored logs use money-quotient, money-fx, money-quantization, money-default-fx and
context-disclosure names with red/green suffixes under .local-output.

## Independent composition and current fixtures

recurringMoneyIsConvertedBeforeOneFinalRounding executes an unsorted program over
one resolved read basis: EUR 1 divided by 3, accepted EUR/USD rate 3, then two-place
rounding. The result is USD 1. Pre-rounding the quotient would instead yield USD
0.99. The test checks ordered trace, retained 1/3, rate, final policy, no rounding
loss and executed snapshot inputs. The common command then passed 15 tests in
4 suites. LifeBoundaryTests and AnalysisRecordsTests now create snapshots from
actual public execution. No legacy initializer or manually attached result is used.
The current lifecycle, revision, bounded-period and attachment-scope checks passed.

## Trust and documentation

Context disclosure includes all retained inputs, even unused fields, and dependency
references. Captured private-document assertions cannot be weakened by a caller.
The adapter and caller still classify unstructured content. This pure Core boundary
does not prove remote authorization, E2EE or a consistent database transaction.
Prose and regenerated source inventory do not change behavior; production TDD does
not apply to those changes. Their checks are recorded in the combined evidence.

Final focused integration run after two additional boundary checks passed 17 tests
in four suites. defaultPrecisionUsesTheTargetCatalogAndSignedHalfEven checks JPY
zero-place precision and positive/negative 1.5 and 4.5 ties.
capturedPrivateFieldsCannotBeReclassifiedAsPublic checks private captured fields
without an Attachment root. Scoped SwiftLint and swift-format lint then passed
for the seven parent-owned Swift files. No shared lint configuration was changed.
