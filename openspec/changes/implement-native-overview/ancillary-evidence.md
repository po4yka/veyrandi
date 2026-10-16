# Overview content validation

## Retained unavailable trip links regression

`NativeOverviewContentSessionTests.retainedUnavailableTripLinkDoesNotBlockMetadataEdits`
creates a real accepted expense, links it, and trashes that actual event through
`NativeRecordActions.trash`. It expects title and budget edits, close, and reopen
to retain the link while the cost projection remains incomplete. A new missing
link and a stale revision must still be rejected without changing accepted state.
The regression and scenarios were added before changing production behavior.
The parent ran `./tools/check.sh` inside its held top-level validation gate.
`validation-6.xHGIIL/check-2.log` stopped at a test-only throwing constructor
inside a Testing macro; prebinding that value corrected compilation. This was
not behavioral red. `validation-6.xHGIIL/check-3.log:828–844` then records four
expected failures: edit/close and reopen were rejected and kept the original
trip. The accepted expense and trash fixture completed successfully.

After this observed red, `saveTrip` validates the proposed link identities minus
those already accepted for the same trip. It still validates the current scope,
uses the existing CAS guard, and stores the complete proposed identity set. The
projection remains unchanged, so retained missing basis stays incomplete.
Scoped formatting, SwiftLint, and `git diff --check` passed. Green remains pending
in the parent's next local test gate; no unobserved pass is claimed.

The content slice stores personal layout, cash-flow mode, trip definitions and
accepted record links, and explicit work-equivalent inputs. It does not post
financial events. Synthetic data is restricted to test fixtures and the explicit
demo composition owned by the app.

## Observed boundary tests

- The package test commands use `build-gate -- mise exec -- swift test --jobs 4`
  and the named filters below. Raw local output is under `.local-output/overview`.
- `NativeOverviewStoreTests`, `ExperienceRecordsTests`, and
  `NativeOverviewContentTests`: observed behavioral red in
  `ancillary-behavior-red.log`, then 15 passing tests in `ancillary-green.log`.
  Scenarios include the 17 supported kinds, 12 default blocks, exact work
  equivalent inputs, source scope validation, trip costs, durable reopen,
  person/space isolation, stale revisions, and storage failure.
- `NativeEntrySessionTests.acceptedContextEntryRetainsRecoveryUntilContextLinkAcknowledges`:
  red expected a retained contextual draft but received none
  (`context-entry-red.log`). Green retained recovery until the separate trip link
  was acknowledged (`context-entry-green.log`).
- `NativeOverviewContentSessionTests` and
  `NativeEntrySessionTests.acceptedContext`: five passing tests in
  `content-session-green-2.log`. Save failure retains accepted state; retry saves
  the same input; stale sessions reject overwrites; accepted links reject an
  unaccepted command, retry after storage failure, and remain idempotent without
  a second financial event.

The earlier compiler failures are diagnostic output, not behavioral red evidence.
The final aggregate gates and Simulator interaction/appearance checks belong to
the parent validation record.

## Archive and recovery slice

Observed behavioral red with this combined command after all API and compiler
diagnostics were fixed:

```sh
build-gate -- mise exec -- swift test --jobs 4 --filter 'NativeOverview|NativeEntrySessionTests.keepingAcceptedRecordWithoutTrip'
```

`combined-boundary-red.log` records the expected failures: all three
`NativeOverviewArchiveTests` failed with eight assertions because capture used
defaults, restore omitted active Overview state, and reopening a deleted book
recreated `overview.sqlite`. The archived accepted link was rejected, and a
successful retry of explicit link cleanup retained the old storage error. The
same run also provides the projection and sample-data worker's red evidence.

The implementation now reads the accepted scoped store during full capture,
encodes its complete current format, installs it in the restore staging
transaction, and remaps accepted event references to the new book. Expired links
remain explicitly unavailable. Store opening follows the retirement check, so
deleted data cannot be recreated by the old mounted instance or a reopen.

## Retained confirmation revisions

Trip close/reopen and insight removal use the revision captured with the rendered
content or when the confirmation opens. Trip removal requires
`removeTrip(id:expectedRevision:)`; a stale confirmation cannot delete a newer
accepted trip. `staleDeleteAndFailedDeleteKeepTheAcceptedTrip` covers stale
rejection, storage failure retention, and a successful retry with the current
revision. This caller correction reuses the previously observed content CAS red
at the public session boundary; no separate removal-specific red was observed.

The four affected files pass the scoped SwiftLint command using
`--use-script-input-files` (`ancillary-cas-lint.log`, exit 0). `git diff --check`
passes. The final focused package command remains queued at the machine-wide
gate; it is not passing evidence until its result is observed.

Observed regression green: the held-gate `run-clock-regression.sh` ran the
`NativeOverviewContentSessionTests|NativeLocalRegistryRecoveryTests|NativeRestoreProcessInterruptionTests|DifferenceRussianTests`
filter with the repository warnings-as-errors and coverage compiler flags.
All 19 tests in four suites passed. This includes the retained unavailable-link
case with its missing-new-link and stale-revision rejection assertions intact.
Log: `.local-output/overview/clock-1/public-green.log`.
