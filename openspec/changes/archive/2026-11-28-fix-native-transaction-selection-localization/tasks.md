# Tasks

## 1. Localized native selection action

- [x] 1.1 Add the public English/Russian selection-label regression and observe the expected missing-translation red through the genuine build gate.
- [x] 1.2 Add only the missing package-catalog entry and observe the same command pass with warnings as errors.
- [x] 1.3 Verify actual Select/Done/restored labels through the native English and largest-Russian rotation flows; inspect captures and preserve all original oracles.

## 2. Integration

## Final check

Owner decision (2026-11-13): the check task 2.1 is replaced by the one final check below. The checks that `evidence.md` already records stay valid.

- [x] Final check: run lint, the package or tool tests that cover this change, and only the affected UI test classes on one dedicated Simulator; record the commands and results in `evidence.md`.
