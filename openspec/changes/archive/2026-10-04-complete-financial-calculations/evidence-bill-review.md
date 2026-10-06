> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Bill relation and lifecycle review

Ownership: BillCalculationEngine.swift, BillSettlementCalculation.swift,
BillBoundaryTests.swift and this evidence file. Other edits were preserved.
The parent owns call-site updates, combined gates and publication.

## Public boundary and test-first result

The public seam is `LifeCalculationEngine.bill`. A stable mirror was made from
`git archive HEAD`, then overlaid with a snapshot of the current sources and the
Bill tests plus their fixture dependencies. It remains at
.local-output/bill-review/veyrandi. Subsequent copies contained the owned files
and the parent's Bill initializer call-site update.

Before the production changes, this command compiled and failed four tests:

```sh
swift test --package-path .local-output/bill-review/veyrandi \
  --filter BillBoundaryTests
```

Observed red: .local-output/bill-review-red.log.

- `removedShareIsIgnoredBeforeParticipantResolution` threw a missing-participant
  error for a trashed share.
- `removedSettlementIsIgnoredBeforeShareResolution` threw a missing-share error
  for a trashed settlement.
- `participantCounterpartyMustResolve` expected a missing-reference error;
  the unresolved counterparty was accepted.
- `shareReceivableMustResolve` expected a missing-reference error; the unresolved
  receivable debt was accepted.

The same four assertions passed after the change with the same command. Observed
result: four tests in one suite passed in .local-output/bill-review-green.log.
No valid guard was removed to create these failures. Later compiler diagnostics
from a new provenance assertion were fixed and are not red behavior evidence.

## Contract and regression coverage

`BillParties` groups participants and captured debts. `BillCalculationRead` now
accepts source, bill, parties, shares and settlements; it exposes participants
and debts as computed values. `BillSummary.read` retains the complete typed read.

Trashed shares and settlements are omitted before financial-link resolution.
Space scope and record-ID uniqueness still apply. Archived records retain their
financial effect. Every effective participant counterparty resolves to an
effective record in the captured ledger catalog. Referenced catalog records are
captured in calculation input revisions.

Each effective share receivable resolves to an effective captured Debt. Its
direction is receivable and its native currency matches the share. All linked
shares are summed by debt reference; total original shares cannot exceed debt
principal. Captured debt revisions remain in the result. Resolving a debt does
not add its principal again to the bill receivable.

Additional retained regressions cover owed debt, wrong currency, removed debt,
insufficient principal, two shares above one debt's principal, accepted linked
debt, active missing settlement share, archived versus trashed counterparties,
and received actual plus forgiveness and dispute. In the settlement vector,
share 40 less received 10 and forgiven 5 leaves receivable 25, with dispute 8
kept separately and personal cost 60 unchanged. The complete read is retained.

## Final observed validation

```sh
swift test --package-path .local-output/bill-review/veyrandi \
  -Xswiftc -warnings-as-errors --filter 'BillBoundaryTests|BillCalculationTests'
```

Observed: **11 tests in two suites passed** in
.local-output/bill-review-final3.log, including the parent's existing forgiveness
regression. Strict SwiftLint used SCRIPT_INPUT_FILE_COUNT and
SCRIPT_INPUT_FILE_N for the exact three owned Swift files, followed by
`swiftlint lint --strict --quiet --use-script-input-files`; exit 0. Formatter used
`xcrun swift-format lint --strict` for the same three files; exit 0. Logs:
.local-output/bill-review-lint.log and .local-output/bill-review-format.log.

No suppression, compatibility layer, dependency, Git action or global validation
was added. The parent must run the combined repository gates.
