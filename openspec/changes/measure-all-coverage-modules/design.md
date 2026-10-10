# Design

## Context

See proposal.md for the motivation. The toolchain is Swift 6.4 (Xcode default), and SwiftPM builds the package with the Swift Build backend (`.build/out/Products/Debug`). This backend builds one `.xctest` bundle for each test target, for six bundles on this tree. SwiftPM merges the raw profiles of all bundles into `codecov/default.profdata`. It then exports the JSON report once for each test bundle to the same path, `codecov/Veyrandi.json` (`for product in testProducts` in `SwiftTestCommand.processCodeCoverage`). Each export replaces the previous one, so the gate read the report of one bundle only. Upstream commit swiftlang/swift-package-manager@62c2f8d457 (2026-08-31) changed this to one export with all binaries; the selected toolchain does not include it. The observed report had exactly the files of `VeyrandiApplicationTests`: `VeyrandiCore`, `VeyrandiApplication`, the test files of that target, and its generated `DerivedSources/test_entry_point.swift`.

## Goals / Non-Goals

- Goal: measure every module under `Sources/` with the data of every test bundle, and fail closed when the report omits a module.
- Non-goal: per-module floors, coverage of the Xcode app target or the Simulator lanes, or a coverage report artifact.

## Decisions

- `check.sh` runs `xcrun llvm-cov export -summary-only` with the merged `default.profdata` and one `-object` for each `*.xctest` bundle next to the `codecov` directory. `llvm-cov` loads the coverage mapping of each binary and keeps one record for each function, so library code linked into several bundles counts once, with the merged counts. Alternative: merge the per-bundle JSON reports in Python. SwiftPM keeps only the last report, and a line-level merge would duplicate `llvm-cov` logic. Alternative: depend on the native build system, which builds one combined bundle. That ties the gate to a backend choice that the toolchain can change again.
- The bundle list is the glob of `*.xctest` in the build products directory, so the step works with one combined bundle or with one bundle per target. If no bundle exists, the glob stays unexpanded, and `llvm-cov` fails the step.
- The verifier resolves symbolic links in report paths and counts only files whose path starts with the resolved package `Sources/` directory. The old substring test for `/Sources/` would also count dependency checkouts under `.build/checkouts/*/Sources/`.
- The verifier treats each directory under `Sources/` that contains Swift files as a module and fails when one of them has no file in the report. This makes the export step partly self-checking: a future change that drops every bundle of a module fails the gate instead of passing with a partial value. A file that no bundle compiles is not detected; one module with only declarations and no executable code would fail the check. Neither case exists on this tree.
- The floor is the value measured over all modules on this tree, truncated to two decimals, as in the current floor file: 92.7794 percent (21047 of 22685 lines), floor 92.77. The previous floor described a smaller file set; it is not comparable, so the new value replaces it with evidence in `evidence.md`.
- Public test boundary: the command line of `verify-coverage.py` (exit status and messages), with fixture reports and the repository `Sources/` directory. The export wiring in `check.sh` is checked by running `./tools/check.sh`, because the module check fails when a bundle is missing.

## Risks / Trade-offs

- [Stale bundle of a removed or renamed test target stays in `.build`] → `llvm-cov` skips its functions that do not match the profile hash, and its removed functions count as not covered. The value can only go down, so the gate fails closed. A clean build removes the stale bundle.
- [The floor value goes down] → The measured file set grows by 3,612 lines, mostly UI code at 60.31 percent. The modules that the old report measured keep their coverage. `evidence.md` records the per-module values, so a later change can raise the floor when UI tests are added.

- [A later toolchain includes the upstream fix] → SwiftPM's own report then covers every bundle, and the export step in `check.sh` gives the same result. It can be removed then; the module check keeps the gate closed.

## Migration Plan

None. The gate is local tooling, and CI runs the same script. Rollback is reverting the change.
