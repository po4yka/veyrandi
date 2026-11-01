# Tasks

## 1. Public timeout diagnostics

- [x] 1.1 Add public subprocess regressions and observe real init/run timeouts fail only for missing metadata; retain success and ordinary-error controls.
- [x] 1.2 Implement minimal timeout-only phase/wall/CPU metadata and observe the focused regression module pass with the original deadline and errors intact.

## 2. Integration

- [x] 2.1 Validate this contract, review the bounded diff, and record actual red/green evidence without claiming the hosted timeout cause is fixed.
- [ ] 2.2 Run the full repository check after integration and record its actual result.
