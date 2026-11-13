## 1. Re-pin the exact toolchain

- [x] 1.1 Validate the bounded contract before editing active pins.
- [x] 1.2 Observe existing public metadata/snapshot tests fail for the approved new tuple while old pins remain.
- [x] 1.3 Update active toolchain pins and generated Xcode version metadata, preserving runtimes, references and unrelated edits.
- [x] 1.4 Pass focused Python tooling tests, project verification and strict spec/diff checks.

## Dropped checks

Owner decision (2026-11-13): the final check task 1.5 is removed and not run. The checks that `evidence.md` already records stay valid; this change makes no claim beyond them.
