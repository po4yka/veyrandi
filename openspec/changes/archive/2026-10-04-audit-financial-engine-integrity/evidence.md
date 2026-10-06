> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Combined audit evidence

## Scope and acceptance

Audit baseline: domain design `0fc780f`; financial implementation commits
`3f53c26`, `5798d3c`, `f2a2124`, `3f69424`. The pinned implementation inventory
contains 232 Core source files and 128 Core test files. Three workers reviewed
planning; capital and analytics; life, reporting and integration. The parent
reviewed ledger, numerical contracts, common calculation reads and combined fixes.
`audit-report.md` records the Standards and Spec axes, confirmed corrections and
rejected hypotheses. The four domain evidence files record actual runtime red,
focused green, commands, regression names and scenario coverage.

The acceptance bar is corrected pure Core behavior with public-boundary regression
coverage, strict specifications, repository quality checks, unsigned builds and
the complete dedicated Simulator gate. These checks do not prove durable storage,
cloud encryption, active bank/provider access, statutory tax accuracy or a complete
financial UI. Earlier calculation-foundation TDD evidence gaps are retained in
that active change; this audit does not recreate absent historical red evidence.

## Independent review

The structured helper ran against an isolated local clone with the exact intended
fix bundle. Parallel user-owned design, skills and session files were excluded.
The repository basename was preserved for generated-project checks. The pinned
existing development dependencies were installed with
`npm ci --ignore-scripts --no-audit --no-fund`; no dependency was added.

Each review used the installed autoreview helper with `--mode local --max-priority
P3`, Markdown and JSON output. Broad priority coverage follows the user's deep
review request. Secret scanning passed before each review. Findings were advisory
and were checked against real source paths, canonical contracts and public tests.

- Round one: accepted a deposit accepted-FX date defect. Sibling inspection found
  the same class in business allocations, report account shares and card evidence.
  Each confirmed failure received a validated scenario and runtime red/green.
  Separately reviewed single request conversion retained its approved basis.
- Round two: accepted an account-type guard bypass through ordered unit reparenting.
  The ownership and corrected-movement regressions reproduced it. Historical unit
  ownership now checks both pre-command and working activity. Unused edits remain
  permitted. Before further edits, this finding was reclassified as an in-scope
  ledger integrity defect under the original audit request.
- Final round: proposed permitting mixed denominations in one balanced debt
  component. Rejected after checking the canonical same-currency requirement and
  the public ledger constructor. A compiled isolated probe confirmed the proposed
  event fails before debt evaluation. See `evidence-capital-audit.md` for the exact
  case and result. The helper reported this finding and exited 1; it was not a
  clean automated verdict. No accepted or actionable finding remains after review.

Local artifacts are `.local-output/audit-review/review.md`, `review-final.md`,
`review-closeout.md` and the matching JSON and runner logs. They are local evidence,
not shipped financial data. No extra review was run for a different verdict.

## Observed final gates

| Gate | Command and observed result | Local evidence |
| --- | --- | --- |
| Specifications | `./tools/openspec.sh validate audit-financial-engine-integrity --strict` passed after the last scenario correction | CLI output and domain spec logs |
| Repository check | `./tools/check.sh` passed in the exact intended isolated checkout: strict specs, 25 tool tests, project/skill/privacy checks, lint/format and 462 shared Swift tests in 126 suites with warnings as errors | `.local-output/audit-review/check-closeout.log` |
| Semantic analysis | `./tools/analyze.sh` passed: a fresh unsigned test build covered all 375 first-party Swift files; strict semantic analysis found zero violations and zero serious violations | `.local-output/audit-analyze-closeout.log`; `.local-output/static-analysis.9Ae4CC/` |
| Project graph | `xcodegen generate` completed; generated diff has 24 added lines for six new regression files, with no deletions. `tools/verify-project.py` passed in final gates | `Veyrandi.xcodeproj/project.pbxproj` and gate logs |
| Unsigned app build | `./tools/build.sh` passed after the final behavior fix and after the Simulator run | `.local-output/audit-build-closeout.log` |
| Full Simulator | `VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239 ./tools/test-ios.sh` passed all four layers in comparison mode | `.local-output/audit-ios-closeout.log`; `.local-output/tests-all-20261004T111331Z-98909.xcresult` |
| Diff and formatting | Intended-path `git diff --check` and `./tools/lint.sh` passed after the ownership correction | `.local-output/audit-lint-unit-ownership.log` |

The Simulator inventory was read before each run. The dedicated target was
`Veyrandi iOS 27 Validation`, iPhone 17, iOS 27.0 build 24A434, arm64. The final
xcresult summary reported 471 unique passed tests, zero failed, zero skipped,
zero expected failures and no runtime warnings. The device/configuration total
was 516 runs; 23 parameterized tests produced 68 runs. These counts have different
meanings and are not interchangeable.

The shared Swift total includes the existing typography test; it is not a count
of only financial regressions. Existing shell UI/e2e/snapshot success is not an
acceptance claim for financial screens that are not implemented.

## Validation repairs and workspace boundaries

Initial lint failures in changed files were fixed without rule exclusions. Test
initializer/compiler failures are recorded separately from runtime red. A parallel
unsigned app build encountered a locked shared build database during Simulator
execution; the sequential final build passed. Earlier static-analysis runs were
superseded and stopped when later confirmed behavior fixes changed their inputs.
They are not claimed as completed analysis.

The live checkout's check was blocked by parallel user-owned skill inventory/lock
changes in tool-test fixtures. Those files were preserved. The final complete check
ran in the isolated checkout with the same intended Core, test, graph and financial
documentation changes, and the committed baseline for unrelated skills. It passed.

The commit excludes user-owned DESIGN.md, root-screen design changes, .omc,
parallel skill files, docs/skills.md and skills-lock.json. Source and test changes
are bounded to confirmed financial fixes. No production dependency, migration,
compatibility path, signing capability or external provider was added. The
pre-release warning remains in README.md, AGENTS.md and CLAUDE.md.

The user authorized a commit on main and a push to origin. Publication evidence
will be reported in the handoff after the actual commit and remote SHA check;
no future commit hash is asserted inside this evidence.

## Specification closeout

All ten tasks were complete before archive. The wrapper archive command completed
and synced 18 added requirements across the five existing capabilities. Original
canonical content was preserved; every delta requirement/scenario block was
checked in its main spec. No old requirement or purpose was removed or rewritten.
Strict canonical and archived validation passed after archive. Logs:
`.local-output/audit-archive.log`, `audit-canonical-specs-final.log`,
`audit-archived-specs-final.log`. The non-blocking proposal hint suggested splitting
more than ten deltas; one coordinated audit across existing boundaries was kept
under the user's explicit deep-review scope.

The final source/test/graph bundle was compared byte-for-byte with the last
reviewed isolated checkout: 43 paths matched. Only documentation closeout and
canonical spec sync followed; production behavior did not change after the final
check, build, Simulator and semantic gates.
