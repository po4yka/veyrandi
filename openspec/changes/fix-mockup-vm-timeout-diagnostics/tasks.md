# Tasks

## 1. Public timeout diagnostics

- [x] 1.1 Add public subprocess regressions and observe real init/run timeouts fail only for missing metadata; retain success and ordinary-error controls.
- [x] 1.2 Implement minimal timeout-only phase/wall/CPU metadata and observe the focused regression module pass with the original deadline and errors intact.

## 2. Integration

- [x] 2.1 Validate this contract, review the bounded diff, and record actual red/green evidence without claiming the hosted timeout cause is fixed.

## Dropped checks

Owner decision (2026-11-13): the final check task 2.2 is removed and not run. The checks that `evidence.md` already records stay valid; this change makes no claim beyond them.
