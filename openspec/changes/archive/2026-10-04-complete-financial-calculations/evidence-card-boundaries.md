> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Card funding link boundaries

Ownership: existing-link validation in CardFundingValidation.swift,
CardFundingBoundaryTests.swift and this file. The parent's engine, models,
payment evidence, capture helper, funding rules and existing tests were preserved.

## Observed public red and green

The seam is `CardFundingEngine.summary`. A stable mirror was created from
`git archive HEAD` at .local-output/card-boundaries/veyrandi, overlaid with a
snapshot of current sources and Card fixtures/tests. After that snapshot, only
owned files were recopied.

Before the validator change, this command compiled and failed:

```sh
swift test --package-path .local-output/card-boundaries/veyrandi \
  --filter CardFundingBoundaryTests
```

Observed .local-output/card-boundary-red.log: two tests, five parameter cases,
five expectation failures. The summary accepted all these inconsistent links:

- Reviewed purchase associated with a released FundingUse.
- Reviewed purchase associated with reassignment to another target.
- Reviewed purchase whose protected-release confirmation differed from the use.
- Reviewed repayment associated with a released FundingUse.
- Reviewed repayment associated with consumption of a different actual component.

The cases retain valid record construction, money and allocation, so the failures
identify the semantic gap. No guard was removed to create red. With the validator
change, the same command and assertions passed: two tests in one suite in
.local-output/card-boundary-green.log. Formatter and throwing-map edits changed
no tested behavior.

## Implemented rule

Effective stored links require an effective source allocation and the exact
FundingUseKind that the reviewed action creates:

- Purchase: source is outside the card target; reassignment goes to the bound
  repayment target and retains the exact protected-release confirmation.
- Repayment: source is the card target; consumption points to the reviewed actual.
- Refund or credit: source is the card target; reassignment goes to the reviewed
  return destination, or release occurs when no destination is specified. The
  protected-release confirmation must match. Returning to the same card target
  fails.

Money, allocation, actual direction and global coverage checks remain in place.
A mismatch throws conflict before a summary or another acceptance can use it.
The helper is private; no public API changed.

## Regression coverage and final validation

Additional public regressions check refund and credit returning 40 of backed
reserve to its envelope without changing total assigned 100. Protected backing
requires explicit protected-release confirmation. Reducing an envelope below its
minimum reserve needs its separate target confirmation; both confirmations
preserve protected backing in the card reserve. These are regression vectors,
not additional claimed red-first cycles.

Signed balance -80 yields debt and unreserved debt 80. Positive balance 10 yields
credit 10 and debt zero. An unknown opening balance keeps debt, credit and
unreserved debt nil with a card-balance gap.

```sh
swift test --package-path .local-output/card-boundaries/veyrandi \
  -Xswiftc -warnings-as-errors --filter 'CardFundingBoundaryTests|CardFundingTests'
```

Observed **11 tests in two suites passed** in
.local-output/card-boundary-accepted-final.log. This includes the parent's six
existing regressions. Exact two-file SwiftLint used SCRIPT_INPUT_FILE_COUNT and
SCRIPT_INPUT_FILE_N, then `swiftlint lint --strict --quiet
--use-script-input-files`; exit 0. `xcrun swift-format lint --strict` on the same
files exited 0. Logs: .local-output/card-boundary-lint.log and
.local-output/card-boundary-format.log.

No suppression, dependency, Git action or repository-wide validation was added.
The parent owns combined checks and publication.
