# Evidence

All results come from local runs on 2026-11-15. The code is on `main` at `1558d339`
(pushed). Logs are under `.local-output/retire-web/logs/`.

## Checks

| Command | Result |
| --- | --- |
| `./tools/openspec.sh validate retire-html-mockups --strict --no-interactive` | valid |
| `mise exec -- ./tools/check.sh` (tree of `1558d339`) | exit 0; package tests passed; production line coverage 95.77% (floor 95.75%) |
| `./tools/build.sh` | exit 0; ad-hoc signed Simulator build |
| `python3 tools/verify-skills.py` | exit 0; 43 skills |
| `python3 tools/color_tokens.py --check --gate` | exit 0 |
| `python3 tools/screen_text_lint.py --check` | exit 0 |
| `./tools/lint.sh` (SwiftLint with `native_repeat_forever`, swift-format) | exit 0; no `native_repeat_forever` hit |
| `tools/run-python-tests.py` | 484 tests passed after the `test_xcode_workers` fix |

## Scenarios

| Requirement / scenario | Evidence |
| --- | --- |
| SwiftUI is the only design source / Explore design options | `AGENTS.md` task table and `docs/development-workflow.md` route design options to `ios-ui-prototype`; the HTML skills are deleted (`verify-skills.py` passes without them). |
| … / Review a changed screen | `design-review` and both `design-reviewer` agents name previews, snapshots, and Simulator captures; `test_skill_integrity` and `test_skill_trigger_eval` pass. |
| … / Repository check after the removal | `docs/design/mockups/`, `docs/design/index.html`, and their tools and tests are deleted; `check.sh` and `ci.yml` run no mockup step; `artwork/` and `docs/brand-research/` stay. |
| Financial presentation examples remain exact | Wording only; the existing preview and snapshot tests in the `check.sh` run pass. |
| Layered color roles, Palette family, Contrast floors, Single token source | `test_color_tokens` (with the new `--check` without a target case), `test_color_asset_parity`, and the color gate pass. The Unknown palette id scenario follows `AppearanceWirePreferences.value()` and `NativeAppearanceSession.load()` (reviewed). |
| Connection privacy and recovery | Wording only. |
| 77 removed requirements | Their subject (HTML mockups and their test tools) is deleted; the 64 open native gaps keep their requirements in `complete-native-ui-inventory/open-gap-requirements.md`. |

## Gaps

- The `VeyrandiUITests` target was not built. It lost `ParityTreeExport.swift`; no other
  test referred to that file.
- No Simulator run. The Swift changes are doc comments, one import access level, and two
  `try` marks.
- Two independent static reviews ran (spec removals, skill moves, tool changes). The
  reviewers did not compare every moved skill reference line by line.
