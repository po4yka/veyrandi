## 1. Correct the accessible amount

- [x] 1.1 Retain the installed-app failing semantic audit, exact element and full-device capture before changing production behavior.
- [x] 1.2 Add the shared spoken formatter and Overview call site; verify exact EN/RU and pinned-precision regressions while preserving visible strings.
- [x] 1.3 Repeat the unchanged native semantic audit and inspect the affected accessible value and pixels.

## 2. Preserve currency-name punctuation

- [x] 2.1 Observe the positive and negative signed BAM spoken-name regression before production edits.
- [x] 2.2 Normalize only a leading numeric minus, pass the same twelve cases with warnings as errors, and review the bounded diff without changing visible formatting.

## Final check

Owner decision (2026-11-13): the check task 1.4 is replaced by the one final check below. The checks that `evidence.md` already records stay valid.

- [ ] Final check: run lint, the package or tool tests that cover this change, and only the affected UI test classes on one dedicated Simulator; record the commands and results in `evidence.md`.
