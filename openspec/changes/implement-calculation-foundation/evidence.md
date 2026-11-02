> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Calculation foundation acceptance evidence

Observed on 2026-10-04. This change implements pure Core numerical contracts and
unified resolved execution. It adds no production dependency, store, network,
service grant, posting command, UI, transport decoder or migration. The new Xcode
entries are the actual test inventory generated from project.yml.

## Public behavior and worker evidence

Read [numeric evidence](numeric-evidence.md), [analytic evidence](analytics-evidence.md),
[calculation evidence](calculation-evidence.md) and [consumer evidence](integration-evidence.md).
Workers owned separate source and test directories. The parent reviewed their
combined code, added public composition and scope checks, updated current snapshot
fixtures, generated the Xcode project and ran repository acceptance.

Each worker's focused package links real source and tests. These runs support
implementation; they are not evidence of full application acceptance. No skipped
test, service stub, substitute implementation or generated fake result is used
for completion. Snapshot fixtures now execute the public calculation program.

## Scenario coverage

| Authorized scenario | Public test evidence |
| --- | --- |
| Recurring fractions and canonical equality | recurringFractionSum, canonicalFraction, signedArithmetic |
| Explicit arithmetic resource and zero failures | zeroDivision, checkedBoundary, cancellationBeforeGrowth, comparisonWithoutGrowth |
| Half-even quotients, signed ties, target precision | exactHalfEven, directedRounding, defaultPrecisionUsesTheTargetCatalogAndSignedHalfEven |
| Near ties without double rounding | recurringNearTie, recurringMoneyIsConvertedBeforeOneFinalRounding |
| Typed quantities and outward intervals | incompatibleUnits, sameUnitsAndRatios, thirdsAndTypedBounds, outwardContainment |
| Bounded root estimate and invalid bracket | rootsRetainConditionalNumericalEvidence, failuresKeepSearchEvidenceWithoutGlobalClaims |
| Evaluation uncertainty and bounded search failures | uncertainMidpointCannotClaimAnExactRoot, representationStagnationAndLimitsAreExplicit, overflowingBoundsAndToleranceCannotProduceInfiniteRootEvidence |
| One common read, revision, lifecycle and access basis | commonReadRejectsMixedGeneration, recordAndReadIdentityCannotBeSubstituted |
| Missing selected records and all date roles | missingBankDateAndMissingSelectionRemainVisible, everyRequestedDateRoleRemainsExplicit |
| Explicit bounded forecast eligibility | forecastRequiresAnExplicitBound, forecastFinancialAndReportDatesBothRespectTheExplicitHorizon |
| Reproducible EUR 12 plus EUR 8 | sameBasisProducesEUR20RegardlessOfCaptureAndProgramOrder; four input/instruction permutations retain equal evaluation and EUR 20 |
| Exact EUR 10/3 with named rounding | exactDivisionAndNamedRoundingHaveAnExecutionTrace, moneyOutputRequiresAnExplicitPolicyAndMoneyUnit |
| Invalid field, cycle, currency and resource program | unknownFieldFailsButExplicitMissingCanBeOmitted, cyclesAndForeignAssetUnitsFail, currenciesAndZeroDivisionFailAtThePublicBoundary, callerCannotDisableTheExecutionResourceCeiling |
| Strict and explicit partial coverage | aLiteralCannotHideSelectedMissingData, aMissingSiblingFieldDoesNotEraseKnownValuesInAnExplicitPartialSum, snapshotRetainsRevisionsValuesAndMissingCoverage |
| Stale query membership and access; immutable retained result | savedResultStaysHistoricalAfterQueryInsertionsOrAuthorityChanges |
| Scope of declared asset units and missing pointers | missingInputsDoNotHideForeignDeclaredSumUnits, missingDependencyMustValidateBothReferenceScopes |
| Captured unused and private field disclosure | snapshotDisclosureMatchesAllCapturedFields, capturedPrivateFieldsCannotBeReclassifiedAsPublic, resolvedPrivateAttachment |
| Snapshot retained execution and metadata/output scope | sameBasisProducesEUR20RegardlessOfCaptureAndProgramOrder, savedResultStaysHistoricalAfterQueryInsertionsOrAuthorityChanges |

The final parent identity and permutation tests were added as acceptance
regressions after their behavior existed. They are not extra test-first claims.
The EUR 1/3 to USD 1 composition is an independent single-rounding example; an
intermediate EUR 0.33 would instead produce USD 0.99 at the supplied rate 3.

## Observed gates

The final results below apply to this source/test inventory. Large logs remain
under ignored .local-output. No remote CI or signed-device result is claimed.

- `xcodegen generate`: passed; generated inventory reviewed. project.yml and
  Package.swift have no dependency or target change.
- `./tools/check.sh`: passed; 25 tooling tests, strict specifications, project,
  skill/privacy inventory, SwiftLint/formatter and 180 Swift tests in 49 suites.
  The initial runs found formatting violations; these were fixed without changing
  lint policy. The final log is calculation-foundation-check.log.
- `./tools/build.sh`: passed; unsigned iOS Simulator app build. Log:
  calculation-foundation-build.log, with the detailed build.log.
- `./tools/analyze.sh`: passed; clean unsigned build-for-testing and semantic
  coverage of all 154 first-party Swift files; 0 analyzer violations.
  An initial semantic run identified two unused Foundation imports. Both were
  removed; no analyzer suppression or quality-policy change was made.
- `VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239 ./tools/test-ios.sh`:
  passed for all five test targets and four layers: 189 tests, 213 parameterized
  executions, 0 failures and 0 skips. Result: tests-all-20261004T071257Z-97728.xcresult.
  The dedicated
  Veyrandi iOS 27 Validation device uses iOS 27.0 build 24A434 and xcode27-ios27
  screenshot profile. Normal validation compares images; recording remains 0.
- Structured autoreview: exit 0, no actionable P0 finding, TruffleHog clean.
  It reviewed an isolated copy of only the intended 71-file scope, excluding
  .omc and add-root-screen-wireframes. The later changes removed two unused imports
  and added parent acceptance assertions; the parent reviewed that final diff.
  This is the skill's default P0 gate, not a full-severity review claim.

Unit tests verify the executed Core boundary. UI, e2e and screenshot tests verify
the current shell. They do not prove future financial screens, external providers, storage isolation, E2EE,
physical-device signing or App Store readiness.

## Process evidence gap and active change

The implementation and final regressions are complete. Pre-implementation
assertion-red was not observed for separate signed/near-tie vectors, every listed
program edge, date/dependency coverage and snapshot saving.
The calculation worker's evidence separates mutation verification from real TDD.
Tasks 1.1, 1.3, 3.1, 3.3 and 3.5 retain the precise process evidence gaps. A compiling green
regression or a removed/restored guard cannot repair that historical observation.
The change remains active and is not archived. This record does not claim full
test-first acceptance. No production behavior is intentionally deferred inside
the specified numerical and execution boundary.

## Publication boundary

The requested commit targets main and only intended files. Remote main matched
the inspected local base 7df534ca51952b91ee675049a18147252a25b811 before publication.
The parent will record the actual commit and verified remote SHA in the handoff.
Unrelated .omc and add-root-screen-wireframes remain user-owned and excluded.

## Owner waiver (2026-11-02)

- Waived by owner 2026-11-02: tasks 1.1, 1.3, 3.1, 3.3 and 3.5 ask for an assertion-red result before implementation. The implementation exists, so that red cannot be observed now. The task notes record that implementation and regression checks are complete.
- No red result is claimed for these tasks.
