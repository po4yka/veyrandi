## 1. Correct the public dismissal fixture

- [x] 1.1 Inspect the hosted iPad failure and original PNG/AX, record the fixed point versus complete menu frame, and strictly validate the contract before test edits.
- [x] 1.2 Replace only the fixed point with fail-closed measured geometry and original pre-tap evidence; preserve one tap and the original wait, then pass scoped format, lint and diff checks.
- [x] 1.3 Rerun the original iPad Analytics navigation/rotation/sheets journey and existing all-root menu journeys; inspect pre-tap geometry and actual closure without retries or warning filters.

## 2. Integration

- [x] 2.1 Record composed source checks and relevant native results; keep aggregate acceptance open until observed.

## 3. Native status-area exclusion

- [x] 3.1 Bound the measured surface by the exact native root bar, add the one-point narrow-band target and pass scoped checks.

## Absorbed from correct-native-menu-audit-fixtures (2026-11-02)

The duplicate change correct-native-menu-audit-fixtures was merged here. Its open tasks follow.

## Final check

Owner decision (2026-11-13): the check tasks 3.2, 2.2, 2.3 are replaced by the one final check below. The checks that `evidence.md` already records stay valid.

- [x] Final check: run lint, the package or tool tests that cover this change, and only the affected UI test classes on one dedicated Simulator; record the commands and results in `evidence.md`.
