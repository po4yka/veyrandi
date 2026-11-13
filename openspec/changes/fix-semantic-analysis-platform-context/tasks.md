## 1. Implement and validate

- [x] 1.1 Observe focused tool-boundary regression failures.
- [x] 1.2 Implement the smallest correction and pass the same regressions.
- [x] 1.3 Run affected lightweight regression checks and review the diff.

## 2. Actual host argument correction

- [x] 2.1 Reproduce linker forwarding and current macOS target failures at the parser boundary.
- [x] 2.2 Preserve opaque linker operands while retaining strict Swift response-file validation.
- [x] 2.3 Pass focused tool regressions and plan the exact inventory from both successful compiler logs.
- [x] 2.4 Run the full fresh composed semantic analyzer after Root integration.

## Dropped checks

Owner decision (2026-11-13): the final check task 1.4 is removed and not run. The checks that `evidence.md` already records stay valid; this change makes no claim beyond them.
