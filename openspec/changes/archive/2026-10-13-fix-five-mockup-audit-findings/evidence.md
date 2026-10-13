# Evidence

## Scope and boundary

HTML mockups only. The public checks read rendered widget geometry and generated
root/review content through the existing browser and mockup runtime. No native app,
provider, or financial command was changed. Native TDD is not applicable. The
text and decision-label repairs use content regression and document review.

## F1: visible widget scope

- Red: `python3 -m unittest discover -s tools/tests -p 'test_mockup_audit_oct13.py'`.
  `WidgetScopeTests.test_medium_two_column_scope_stays_visible_at_larger_text`
  failed in EN and RU because the medium header scope had `display:none`.
  The first test draft expected three columns; inspection found a fourth, Trip.
  The corrected test then failed for the intended missing-scope reason.
- First green: the same command passed (1 test, 53.754 s) with compact space
  marks. This intermediate layout was replaced with full visible space names.
- A header-fit assertion then found a Russian Net worth title wider than its
  column (121 px > 119 px). The final layout uses a 4 pt gap and the existing
  short block title, while retaining the full space name. The final browser
  matrix below checks this layout; the full repository gate includes the test.

## F3: small Russian block title

- Red: `PYTHONPATH=tools/tests python3 -m unittest test_mockup_audit_oct13.WidgetTitleTests`.
  The intended failure was 92 px of text in an 82 px header box.
- An earlier launch timed out and another reported no disk space; neither is
  counted as behavior red. The new tests isolate their Chrome profile. Available
  disk space later recovered without deleting unrelated data.
- Green: the same command passed (1 test, 6.541 s). The block header wraps;
  the separate trip-name row keeps its existing behavior.

## F2, F4, and F5: public app and review content

Each command used `PYTHONPATH=tools/tests python3 -m unittest` with the named
class below. Each test failed for the stated defect before its repair and then
passed. These checks use the actual artifact script in the mockup runtime.

| Class | Observed red | Green |
| --- | --- | --- |
| `test_mockup_audit_oct13.AiReviewLayerTests` | EN/RU off and cloud pages contained review copy | Passed |
| `test_mockup_audit_oct13.ReviewPanelTests` | Panel text contained undefined | Passed |
| `test_mockup_audit_oct13.ReviewDecisionTests` | Accepted hero and avatar were proposed | Passed |

Existing fixture tests use the existing review selectors instead of route-off
app suggestions. Their financial and scope assertions remain. A stale Russian
prototype-copy assertion was updated to the new product instruction.

## Final browser checks

- Widgets: 8 states, EN/RU × L/light or xxL/dark × shown/fresh or hidden/stale.
  All four medium space names are visible and their headers fit. The small Cash
  flow title and caption fit. Net worth uses its existing short title. This
  avoids replacing a full medium space name with only a monogram.
- Ask AI off: 4 states, EN/RU × L/light or xxL/dark, compact 375 pt profile.
  No horizontal overflow, prototype notice, or default example controls.
- Explicit review selection still opens the fixture answer. Decision dates and
  monogram proposal status match their sources. Panel undefined output is absent.
- Screenshots and read-only geometry: `.local-output/mockup-fixes-2026-10-13/`.
  Native widget rendering, Dynamic Type, VoiceOver speech, provider access, and
  durable commands are not proved by these browser checks.

## Completion review

- The targeted root suite ran 111 tests. One old RU cloud-caption assertion
  failed and was corrected. A rerun of that test and the new regression module
  passed (6 tests, 18.847 s).
- Autoreview ran with `--mode local --no-web-search` and the bounded five-finding
  prompt. It exited 0 and reported no actionable findings at its default P0
  scope. Its text and JSON outputs are outside the repository.
- `./tools/openspec.sh validate fix-five-mockup-audit-findings --strict --no-interactive`
  passed before the full gate.
- The three delta scenarios were merged into the existing HTML routing
  requirement. Its title, Purpose, prior scenarios, and unrelated requirements
  remain intact. `./tools/openspec.sh validate --specs --strict --no-interactive`
  passed (10 specifications, 0 failures).
- `./tools/check.sh` exited 0: 2,020 Python tests, 0 failed workers, 0 import
  errors; 2,150 Swift package tests passed. Production line coverage was
  93.13 percent (21,178 / 22,740), above the 93.08 percent floor. The gate also
  passed specification, project, skill, privacy, formatting, and secret checks.
- A concurrent session committed device-frame repairs after the suite started.
  Those commits are preserved. Their added tests passed separately with
  `PYTHONPATH=tools/tests python3 -m unittest test_mockup_device_chrome`
  (3 tests, 0.050 s). The frame repairs do not alter the audited content geometry.
- The final scoped diff preserves the concurrent commits and changes only the
  five audit repairs, their handoffs, regression checks, and specification
  evidence. `git diff --check` passed.
- All 9 tasks were complete. The delta was verified against the main requirement.
  `./tools/openspec.sh archive fix-five-mockup-audit-findings --yes --skip-specs`
  archived the change at `2026-10-13-fix-five-mockup-audit-findings` after the
  main-spec merge and successful gate.
- `npm run spec:check` passed after archive (81 items, 0 failures).
- The concurrent session also committed status-bar and scroll-edge repairs.
  The final combined checkout passed `PYTHONPATH=tools/tests python3 -m unittest
  test_mockup_audit_oct13 test_mockup_device_chrome` (12 tests, 88.893 s).
  This includes the five audit regressions and all current device-frame checks.
