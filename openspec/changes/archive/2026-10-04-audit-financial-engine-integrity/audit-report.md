# Financial session audit

## Fixed scope

Reviewed the domain design in 0fc780f and financial implementation commits
3f53c26, 5798d3c, f2a2124 and 3f69424. The implementation inventory contains
232 Core source files and 128 Core test files. Independent typography, visual
design and skill updates are outside this financial review. User-owned DESIGN.md,
.omc, root-screen design work and parallel skill changes are excluded from the fixes and commit.

The parent reviewed primitives, numerics, calculation execution and ledger.
Three bounded workers reviewed planning; capital and analytics; life, reports
and integration. The parent reviewed their combined production and test diffs.
The specification files, approved product choices and current source contracts
are the acceptance basis. No future catalog route is claimed as running code.

## Standards axis

Pure Core rules remain separate from persistence, networking and UI. The review
checked scoped identity, lifecycle, exact values, immutable inputs, checked
failures, deterministic order, dependency boundaries and privacy. Foreign-space
habit recurrence and removed work shifts bypassed complete-read validation;
those failures are fixed and tested. Final quality gates check formatting,
complexity, compiler warnings and semantic imports without weaker exclusions.
No production dependency, schema migration or compatibility path was added.

## Specification axis

Confirmed findings are fixed:

| Boundary | Failure and correction |
| --- | --- |
| Rule resolution | Removed rules could win; losing-priority foreign rules bypassed scope checks. Validate the complete scope, then select effective rules. |
| Ledger interest | Mixed signed interest was accepted but activity/report reads failed. Require one economic direction per component. |
| Account edits | Account type could reinterpret history. Reject type changes after any unit opening or historical movement. Independent review also found a unit-reparenting bypass; preserve owning accounts for historical units using both pre-command and working history. |
| Budgets | Earlier bank dates admitted future financial expenses. Apply the financial cutoff first. |
| Obligation status | Future payments closed current obligations. Validate all claims, then project current payments. |
| Funding | Future consumption could exceed allocation capacity today. Validate all accepted uses before as-of projection. |
| Forecast | Future market observations entered current reporting FX. Reject future observations in the read. |
| Plan comparison | Endpoint differences could invert low/high. Use conservative interval difference bounds. |
| Deposit settlements | Market FX changed accepted native exposure. Use accepted direct/inverse event conversion. |
| Payoff | Segment rounding lost sub-minor interest. Keep accrual exact between economic boundaries. |
| Portfolio returns | TWR/MWR lost the captured FX policy. Pass it to every dated rate selection. |
| Debt settlements | Valid balanced linked-card repayment failed. Resolve the explicit liability side and enforce both component and shared-side caps. |
| Portfolio allocation | Input provenance was lost and incompatible FX policy accepted. Retain merged inputs and require policy alignment. |
| Accepted event FX dates | Independent review found a deposit event-date error; sibling review found it in business, report account shares and card evidence. Select event observations on the actual financial date. Separately reviewed single request conversions retain their stated basis. |
| Bill settlements | Market FX changed native caps; future claims bypassed limits. Use accepted conversion and validate all effective claims before date projection. |
| Archive coverage | Seven implemented record types were absent from the current family map. Add exact planning/life mappings and reject wrong families. |
| User tax | The retained value lost its base, date and full rule. Return a typed request plus the exact calculation, including unavailable conversions. |

Each worker evidence file records public-boundary runtime red and green tests.
Compiler failures are identified separately and are not counted as TDD red.
This review does not recreate missing pre-implementation evidence from earlier
changes. The calculation-foundation change keeps those historical process gaps
visible and remains active.

## Rejected hypotheses and limits

- Event rebasing retains accepted conversion annotations. Ledger dictionaries
  check uniqueness before creation. No confirmed issue was found in these paths.
- Existing exact quantization, rational cancellation, outward bounds and root
  conditional error evidence remain valid at their documented boundaries.
- Bill/business/debt claims without a declared posting quantization cannot use a
  hidden tolerance. An exact claim above native capacity fails. Funding/card
  calculations support an explicit aggregate posting policy and residual.
- Forecast scenario FX is a captured assumption, not a future market quote.
  Existing direct-only execution reads were not given a new public FX policy.
- The last independent review proposed a mixed-currency balanced debt component.
  The existing ledger contract permits balanced same-currency debt components and
  requires separate foreign-currency parts. Public event construction rejects the
  proposed mixed component before debt calculation; a runtime probe confirmed this.
  This finding is rejected, with no remaining accepted review finding.
- Synthetic calculations and the existing app-shell tests do not establish
  persistent restart, database transactions, encryption, provider execution,
  statutory tax accuracy or a complete financial UI journey.

See evidence.md and the four domain evidence files for observed commands,
coverage, final gates and publication boundaries.
