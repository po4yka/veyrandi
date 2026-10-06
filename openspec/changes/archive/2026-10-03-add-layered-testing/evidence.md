> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Validation evidence

Historical record. Product labels and command examples use the current naming.
The examples are current-name equivalents of the original commands, not new
executions. Original transcripts are retained in ignored local output. Current
identity validation is recorded in the standardize-product-identity change.


Observed on 2026-10-03. This file records executed checks; framework research
and planned product features are not runtime evidence.

## Environment

Local: Xcode 27.0 (`27A266a`), Simulator SDK 27.0, ARM64; dedicated iPhone 17 Pro
`537C608B-BF3A-4CA7-8CEF-42E903AEBBCE`, iOS 26.5 (`23F77`).
Profile: `xcode27-ios26.5`. Hosted environment: Xcode 26.6 (`17F113`),
SDK 26.5, ARM64, iPhone 17 Pro, iOS 26.5 (`23F77`), profile `xcode26.6-ios26.5`.

## Specification and test-first evidence

`./tools/openspec.sh validate add-layered-testing --strict --no-interactive`
passed before implementation. The readability requirement was added and validated
before its production change.

- Command: `python3 -m unittest discover -s tools/tests -p test_test_lanes.py`.
  Red: unknown lane was ignored, and the command reported a missing device instead
  of a lane error. Green: the same test passed after argument validation.
- Command: `VEYRANDI_SIMULATOR_ID=537C608B-BF3A-4CA7-8CEF-42E903AEBBCE
  ./tools/test-ios.sh snapshot`.
  Red: `testLargestTextTitleIsReadable` reported OCR text `Ready to bui...`.
  Result: `.local-output/tests-snapshot-20261003T111804Z-68332.xcresult`.
  Minimal implementation: allow the empty-state title to wrap and grow vertically.
  Green: the same readability test passed in
  `.local-output/tests-snapshot-20261003T111919Z-69167.xcresult`.
  The old accessibility image then failed exact comparison, as expected.
- Default full command exposed Bash 3.2's empty-array `set -u` error before tests.
  A nonempty argument array fixed it; the actual full run below passed.

Dependency installation, existing-behavior coverage, and initial baseline
recording are setup work, not fabricated production red/green cycles. An initial
wrong API call caused compilation failure; it was corrected to the upstream
`verifySnapshot` custom-directory API and is not counted as behavior red evidence.

## Local observed checks

- `./tools/check.sh`: passed strict current/archived specs, 11 Python tooling tests,
  generated project, 12 skills, privacy plist, SwiftLint, formatting, and one host
  Swift Testing identity test.
- `./tools/build.sh`: passed unsigned Simulator app build with locked packages.
- `./tools/record-snapshots.sh`: generated five candidates. Recording assertions
  failed by design; the independent maximum-text readability test passed.
  `.local-output/recording-20261003T112026Z-69976.xcresult`.
  All five images were viewed; the rejected truncated title was replaced by the
  reviewed two-line title. Phone light/dark and both tablet layouts were inspected.
- `python3 tools/verify_recording.py .local-output/recording-verified.json
  SnapshotTests/Baselines/xcode27-ios26.5`: passed full recording failure inventory,
  candidate names, PNG signatures, and recording timestamps.
- `VEYRANDI_SIMULATOR_ID=537C608B-BF3A-4CA7-8CEF-42E903AEBBCE
  ./tools/test-ios.sh`: passed all four layers. One Swift Testing unit test and
  eight XCTest cases ran: one UI, one lifecycle e2e, five images, one readability.
  `.local-output/tests-all-20261003T112409Z-80596.xcresult`.
- Read-only sub-agent review found the Bash array error, masked profile failure in
  export, and insufficient record failure counting. All three were corrected;
  tooling tests reject extra or unexpected recording failures.

## Scenario coverage

| Contract | Evidence |
| --- | --- |
| Four layers / invalid lane | Full local run and observed tool red/green |
| Real shell lifecycle | Cold launch, background, resume, termination, relaunch test |
| Image differences | New readable title failed comparison with the old reference |
| Controlled environment | Six changed profile fields are rejected by tooling tests |
| Explicit candidates | Recording result inventory and manual image inspection |
| Readable maximum text | Observed OCR failure, wrapping fix, and same-test pass |
| Evidence and coverage limits | This file, testing procedure, and retained result workflow |

## Missing-reference and environment checks

A reference PNG was moved to local backup for a negative test. Normal comparison
failed with `No reference was found on disk. New snapshot was not recorded because
recording is disabled`, even when the caller requested recording through the
shell environment. All six test cases finished, but Xcode 27 did not finalize
this failed run's result bundle. Only that owned xcodebuild process was stopped;
its log was retained and the reference was restored. This was not a completed
result bundle or a passing run.

The runner now checks reference presence before invoking Xcode. The same missing
file condition failed immediately with `Missing snapshot baselines` and wrote no
reference. All references were restored. Comparison then passed:
`.local-output/tests-snapshot-20261003T113216Z-89455.xcresult` (six tests).
A nonexistent Simulator ID was also rejected by the recording wrapper before
build, with `The selected Simulator is missing or unavailable`.

Parallel, untracked catalogue changes currently include an incomplete OpenSpec
artifact. They are preserved. Final source validation used the staged snapshot
in a clean temporary directory to test exactly the deliverable files.
`./tools/check.sh` passed there with 11 tooling tests, strict specs, lint,
formatting, project and skill checks, and the host unit test.

## Hosted dependency correction

Initial candidate run [37120262643](https://github.com/po4yka/veyrandi/actions/runs/37120262643)
failed during the unsigned build. Strict resolution rejected an added
`xctest-dynamic-overlay` identity: CustomDump 1.7.3 selects different manifests
on Swift 6.4 and older compilers. The legacy overlay's newest releases also
switch package identities. This was a real hosted failure, not a passing run.

Pin CustomDump 1.7.0 and XCTestDynamicOverlay 1.11.0 at the graph root. Both
use a common manifest for the supported toolchains. Regenerated the Xcode
project and exact lock; SnapshotTesting remains 1.19.6. None of these transitive
products is linked into the app or image test target. `xcodebuild
-resolvePackageDependencies` and `./tools/build.sh` passed locally with strict
resolution flags retained. Hosted candidate generation will be repeated.

## Hosted candidate review

[37120828870](https://github.com/po4yka/veyrandi/actions/runs/37120828870),
revision `4679aa29e3e2154432f6dfb60bbe5b9670230d84`, completed successfully in
explicit candidate mode. The strict package build and fixed Simulator setup
passed. The wrapper accepted exactly five record-mode failures and one passing
readability test. Normal comparison was intentionally not run in this mode.

Downloaded `snapshot-candidates-37120828870-1` and viewed all five images.
Phone light/dark, the fully wrapped maximum-text title and description, and tablet
portrait/landscape were readable and free of clipping. Copied these reviewed PNGs
into `SnapshotTests/Baselines/xcode26.6-ios26.5/`. This establishes references;
a separate normal CI run must now prove comparisons.

## Hosted comparison and delivery

Normal push run [37121250268](https://github.com/po4yka/veyrandi/actions/runs/37121250268),
revision `cae45f8bf3f04c4d61325cc766709575975bcf49`, passed source checks,
strict dependency build, all four test layers, result upload, and Simulator
cleanup. The downloaded result summary reports **9 passed, 0 failed, 0 skipped**.
The logs show one Swift Testing unit test, one UI test, one lifecycle e2e test,
and six image/readability tests. Recording was disabled in this normal run.

Scoped Conventional Commits on `main` were pushed and the remote revision checked:

- `2c58b20`: test targets, local references, scripts, guidance, and TDD title fix.
- `4679aa2`: common strict dependency graph for both supported toolchains.
- `cae45f8`: reviewed hosted references and candidate evidence.

The final archive and canonical-spec documentation do not change application or
test behavior. They receive strict specification and staged-source checks before
push. The final archive-only commit's automatic CI result is reported in the
handoff rather than claimed in advance here.

## Coverage limits

The current shell has no financial transaction, storage, subscription, or AI
journey. These tests do not prove those future features, native iPad interaction,
VoiceOver speech, device signing, macOS, watchOS, or App Store readiness.
No production framework, migration, compatibility adapter, or release capability
was added. Parallel local product catalogue work and the research ignore rule
are outside this change.
