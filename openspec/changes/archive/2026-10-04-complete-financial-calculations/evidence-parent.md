> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Parent integration evidence

## Scope and method

The requested outcome is the complete remaining pure Core financial model and
calculation catalog, followed by a commit on main and a push to the configured
remote. UI, durable stores, encrypted sync, retrieval and provider activation
are outside this calculation stage. No production dependency was added.

The initial read was main at f2a2124ae8642af98f4725edcce1ce2bd73857ba. DESIGN.md,
.omc and add-root-screen-wireframes were owner work. A concurrent skill update
commit was preserved. Parent and workers used explicit ownership. The parent
owns common context, life kernels, cards, funding integration and combined gates.
The workers own capital, planning, analytics, reports and bounded relation fixes.
Their separate evidence documents record their actual commands and process limits.

The wrapper strictly validated complete-financial-calculations before behavior
changes. The ledger-models delta was validated before balanced card principal
behavior changed. The stable parent mirror was created from Git archive with
basename veyrandi; intended source/tests were overlaid with shutil.copy2.
Focused runs do not replace the combined repository and Simulator gates.

## Compiling red and green observations

Each command below has the prefix:

```sh
swift test --package-path .local-output/remaining-parent-tdd/veyrandi --filter '<filter>'
```

Logs are in .local-output. The table records runtime assertion failures, not
compiler failures. No working guard was removed to manufacture red.

| Public boundary | Runtime red log | Subsequent green log |
| --- | --- | --- |
| Full common read freshness | remaining-context-red.log | remaining-context-green.log |
| Dated inverse FX | remaining-fx-red.log | remaining-fx-green.log |
| Scoped input capture | remaining-capture-red.log | remaining-capture-green.log |
| Shopping quantity, discount and tax | remaining-shopping-red.log | remaining-shopping-green.log |
| User rate on exact 100/3 base | remaining-tax-red.log | remaining-tax-green-valid.log |
| Report income 100, expense 40, refund 10 | remaining-report-red.log | remaining-life-green-valid.log |
| Business operating profit excludes asset principal | remaining-business-red-valid.log | remaining-life-green-valid.log |
| Bill forgiveness reduces receivable, not personal cost | remaining-bill-red.log | remaining-life-green-valid.log |
| Habit unknown slots and inclusive warranty date | remaining-habit-warranty-red.log | remaining-life-green-valid.log |
| Card purchase reassigns existing backing | remaining-card-red.log | remaining-card-green-valid.log |
| Balanced principal repayment does not add expense | remaining-card-repayment-red.log | remaining-card-repayment-green.log |
| Cash/card portions cap backing separately | remaining-card-portion-red.log | remaining-card-portion-green.log |
| Separate foreign principal parts use accepted conversion | remaining-card-foreign-red.log | remaining-card-foreign-green-final.log |
| Every business client resolves; irrelevant missing report date; accepted card FX | remaining-review-red.log | remaining-review-green.log |
| Compatible same-revision fields merge; aggregate posting cap | remaining-capture-rounding-red.log | remaining-review-green.log |
| Future reporting rate cannot value present funding | remaining-funding-future-red.log | remaining-funding-proof-green.log |
| Business native cap uses accepted FX; reserve view uses reporting FX | remaining-business-card-fx-red-valid.log | remaining-business-card-fx-green.log |
| Future actual is excluded from current profit | remaining-business-future-red.log | remaining-business-future-green.log |
| Future actual still has a global allocation cap | remaining-business-future-cap-red.log | remaining-parent-accepted-final.log |
| Empty mutation rejects orphan conversion metadata | remaining-funding-orphan-red.log | remaining-parent-accepted-final.log |

The initial hourly work attempt failed to compile because a test expression
missed try. The work implementation preceded its valid assertion run. This is
a test-first process gap; no earlier runtime red is claimed. The valid worked
vector is 8 paid hours, 2 overtime hours, rate 10, multiplier 1.5 and user deduction
0.1: gross 90 and net 81. Later regressions cover fixed pay 200, fractional piece
pay 7.5, unpaid break duration and missing FX. Report comparison was added with
regression coverage; no historical red is claimed for its first implementation.
Compiler failures during API/fixture setup and a mirror overlay mismatch were
corrected; they are not behavior evidence. Additional boundary assertions are
regression checks, not separate claimed initial red cycles.

The final focused parent command added -Xswiftc -warnings-as-errors and selected
BusinessBoundaryTests, LifeWorkTests, FundingConversionTests, CardFundingTests and
FinancialSnapshotIntegrationTests. Observed result in
remaining-parent-accepted-final.log: 19 tests in 5 suites passed.

## Integration contract evidence

- Common freshness checks all space/principal/store/generation/access fields.
  Same-revision disjoint fields merge; different revisions or field values fail.
- Record results retain typed requests. Financial ledger reads capture accounts,
  units, openings, category/counterparty catalog, events, components, movements
  and splits. Card reads retain balances, allocations, uses and reviewed links.
- Foreign linked native caps use accepted transaction evidence. Reporting FX
  values views separately. Observations after a funding cutoff cannot value cash.
- Four EUR 0.01 claims at rate 0.4 sum to USD 0.016 and post USD 0.02, which
  exceeds actual USD 0.01 and fails. Three claims sum to USD 0.012 and post USD
  0.01; the exact USD 0.002 residual and common policy remain in actualCoverage.
- Future business claims are capped globally but do not affect current profit.
  Stored card links must match their actual FundingUse action exactly.
- Bill links resolve participants, counterparties and optional receivable debts;
  shared debt claims cannot exceed principal. Trash is excluded before lookup.
- FinancialSnapshotIntegrationTests execute a typed program over a complete
  derived exact field, then call makeSnapshot with fresh read identity. Partial
  kernel coverage emits missing. This traces projection, not internal kernel steps.

## Documentation and quality

Markdown-only work uses scoped link/whitespace checks; executable TDD does not
apply to prose. Owned parent SwiftLint strict passed after format with no baseline
or suppression changes. Worker evidence records exact owned strict checks.
The combined acceptance document records repository, semantic, build, Simulator,
structured review, archive and publication outcomes after they occur.
