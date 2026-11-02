# Tasks

## 1. Exact numeric boundaries

- [x] 1.1 Observe assertion-red scenarios for exact fractions, canonical equality, signed arithmetic and zero division; record commands in numeric-evidence.md. Signed arithmetic has passing acceptance vectors but no separate pre-implementation red record. Waived by owner 2026-11-02: the red result before implementation cannot be observed after the fact; see evidence.md.
- [x] 1.2 Implement those rational slices and observe focused green, including cross-cancellation and explicit finite resource failures.
- [x] 1.3 Observe assertion-red quantization, near-tie, unit mismatch and outward interval scenarios; record each vertical slice before its fix. Near-tie vectors passed after the half-even fix; their separate pre-implementation red was not observed. Waived by owner 2026-11-02: the red result before implementation cannot be observed after the fact; see evidence.md.
- [x] 1.4 Implement quantization and typed quantities/ratios/intervals, verify independent vectors and strict owned formatting, and document the public numerical contract.

## 2. Bounded analytic boundaries

- [x] 2.1 Observe assertion-red finite-value, error-bound and solver failure scenarios; retain actual commands in analytics-evidence.md.
- [x] 2.2 Implement each analytic slice, verify roots/brackets, uncertain signs, limits and stagnation, and document conditional numerical evidence.

## 3. Unified resolved execution

- [x] 3.1 Observe assertion-red common-read, duplicate field, selected date and dependency coverage scenarios; record them in calculation-evidence.md. Implementation and regression checks are complete; pre-implementation red for date and dependency coverage was not observed. See the process evidence gap. Waived by owner 2026-11-02: the red result before implementation cannot be observed after the fact; see evidence.md.
- [x] 3.2 Implement consistent basis validation and verify focused green for complete, missing and stale read bases.
- [x] 3.3 Observe assertion-red typed program, ordering, unit, cycle and strict/partial missing-input scenarios, one public slice at a time. The evidence records program and coverage red cycles, but does not establish a pre-implementation red for every listed operation and cycle edge. Waived by owner 2026-11-02: the red result before implementation cannot be observed after the fact; see evidence.md.
- [x] 3.4 Implement deterministic arithmetic execution with exact/rounded trace and verify the EUR 12 plus EUR 8 and EUR 10 divided by 3 scenarios.
- [x] 3.5 Observe assertion-red snapshot/freshness scenarios, implement execution-only snapshot creation, and verify preserved immutable results and changed query membership. Implementation and regression checks are complete; pre-implementation saving red was not observed. See the process evidence gap. Waived by owner 2026-11-02: the red result before implementation cannot be observed after the fact; see evidence.md.
- [x] 3.6 Document basis/execution trust and API boundaries, verified against the delivered public code.

## 4. Consumer integration

- [x] 4.1 Observe assertion-red money quotient/FX bridge and snapshot disclosure scenarios, then implement each slice and verify independent public-boundary green.
- [x] 4.2 Update current snapshot fixtures to real execution without legacy adapters; verify all existing Core tests and scoped disclosure regressions.
- [x] 4.3 Update README/model/domain/testing references and generated Xcode inventory; verify intended diff and document TDD applicability for prose/generated changes.

## 5. Combined acceptance and publication

- [x] 5.1 Review combined implementation and run check.sh, analyze.sh, unsigned build and the dedicated all-layer Simulator gate; record exact observed results.
- [x] 5.2 Run structured autoreview, resolve confirmed in-scope findings, and complete scenario-to-test evidence plus strict specification validation.
- [x] 5.3 Verify final task/evidence coverage, intended diff and proposed Git metadata before publication; report the later commit and remote verification separately. Keep this change active while the stated process evidence gaps remain unresolved; do not claim complete test-first acceptance or archive it.
