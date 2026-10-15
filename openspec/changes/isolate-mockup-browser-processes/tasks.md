## 1. Implement and validate

- [x] 1.1 Observe focused tool-boundary regression failures.
- [x] 1.2 Implement the smallest correction and pass the same regressions.
- [x] 1.3 Run affected lightweight regression checks and review the diff.
- [x] 1.4 Run the integrated validation gate and record remaining gaps.

## 2. Denied cleanup recovery

- [x] 2.1 Observe actual-process regressions for masked timeout/exit, unreaped launcher and open pipes.
- [x] 2.2 Preserve original errors and clean up directly owned launcher resources after group denial.
- [x] 2.3 Run ownership regressions and unchanged browser failure cases; record integrated gate limits.
- [ ] 2.4 Run the full current Main validation after integrating the cleanup correction.
