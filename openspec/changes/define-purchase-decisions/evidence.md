# Validation evidence

Observed 2026-10-11. Documentation-only planning change. Production TDD, Simulator execution, and UI rendering are not applicable: no screen, model, or financial behavior was implemented.

## Delivered outcome

- Ten Planned features F-260–F-269 and nine Planned journeys J-170–J-178. Every new feature has at least one journey.
- Family overview, calculation rules with exact-decimal worked examples, and a screen contract in `docs/purchase-decisions/`.
- Catalog totals: 200 features and 150 journeys in all places that state them.
- Owner decisions of 2026-10-11 recorded: selected defaults accepted; Buy now, Wait, and Skip have equal weight.
- Integration with existing owners: F-019, F-038, F-058 (its open goal question resolved), F-059, F-066, F-163, F-234, domain and data model, delivery plan, product decisions, and platform capabilities.

## Observed checks

- `python3 .local-output/purchase-decisions/verify.py`: passed. It checked unique IDs, titles, Planned status, required headings, feature-to-journey coverage, registry row counts, stale totals, relative links, trailing whitespace, and excluded terms in the 42 Markdown files changed since `33febfe4`.
- `./tools/openspec.sh validate define-purchase-decisions --strict --no-interactive`: passed. `skip_specs: true` applies.
- `git diff --check -- docs openspec`: passed.
- An independent review recomputed every worked example and journey number and found no arithmetic error. Its 3 high, 10 medium, and 11 low consistency findings were fixed, then the checks above were run again and passed.
- `./tools/check.sh`: exit 1. OpenSpec (46 items), actionlint, zizmor, and gitleaks passed. `python3 -m unittest discover -s tools/tests` ran 1598 tests with 3 failures: `RootMockupScenarioTests.test_controls_are_review_only_and_reset_restores_all_ordinary_data` and two `test_root_mockup_sub_setup.CostTests` tests. These tests cover `docs/design/mockups/root-screens.html`, which a concurrent session is editing. This change touches no file under `docs/design/` or `tools/tests/`.
- The gate stops at the first failed step, so its later steps were run directly: `python3 tools/verify-project.py`, `python3 tools/verify-skills.py`, and `plutil -lint App/PrivacyInfo.xcprivacy` passed. `./tools/lint.sh` and `swift test` were not run, because this change has no Swift source.

## Remaining implementation decisions

All features remain Planned. Implementation needs a later change for the three new `ReminderTopic` values in Core, the purchase plan wait and decision records, and the commitment and challenge records. Navigation placement, layout, reflection reason lists, and notification copy need the selected journey's specification. `DESIGN.md` defines one prominent action per screen; the check sheet uses three equal-weight actions under the owner decision, and the design work must confirm that reading. No app behavior, dependency, notification, or provider was verified.
