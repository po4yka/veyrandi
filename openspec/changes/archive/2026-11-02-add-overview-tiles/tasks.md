# Tasks

## 1. Contract

- [x] 1.1 Add the modified "Dashboard block identity" requirement with scenarios to the `service-models` delta; verify with `./tools/openspec.sh validate add-overview-tiles --strict --no-interactive`.
- [x] 1.2 Update F-079 with the tile kinds and the new default arrangement; verify with `git diff --check` and a review of the text.

## 2. Native implementation (later change)

- [x] 2.1 Write the red test in `ExperienceRecordsTests` for the seventeen kinds and the new default order, and record the observed failure in `evidence.md`. Superseded (2026-11-02): closed by owner decision; see evidence.md.
- [x] 2.2 Add the five enum cases to `DashboardBlockKind` and verify the kinds test is green. Superseded (2026-11-02): closed by owner decision; see evidence.md.
- [x] 2.3 Add the new default arrangement to the dashboard layout and verify the default order test is green. Superseded (2026-11-02): closed by owner decision; see evidence.md.
- [x] 2.4 Run `./tools/check.sh` and record the result in `evidence.md`. Superseded (2026-11-02): closed by owner decision; see evidence.md.

This change defines the contract only. Tasks 2.1 to 2.4 start when the implementation slice is authorized.
