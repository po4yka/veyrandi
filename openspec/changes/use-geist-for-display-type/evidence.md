# Evidence

Date: 2026-10-06. Toolchain: Xcode 27.0 (27A266a). Logs are in ignored
`.local-output/display-type/`.

## TDD

| Step | Command | Result |
| --- | --- | --- |
| Red | `swift test --filter VeyrandiTypographyTests` after the new tests | Build failed as expected: `VeyrandiTypography` has no member `face`; `Style` has no members `hero` and `summary` (`red.log`) |
| Green | same command after the change | 3 tests passed: "Content styles use the system font", "Display styles use the bundled Geist faces", "Display text registers each bundled Geist face" (`green.log`) |
| Review fix, red | same command after a parameterized test of face, text style, and weight for all 8 styles | 1 issue: `headline` expected SemiBold, got Regular (`red2.log`); an independent review found this weight loss |
| Review fix, green | same command after `headline` maps to SemiBold | 2 tests (8 cases) passed (`green2.log`) |

Scenario coverage: "Open the home screen offline" — content styles return system
fonts with their earlier text styles and weights (unit test) and the home references show the system face (snapshot review);
the four faces and the license stay bundled (registration test, resources
unchanged). "Display text" — display styles name their Geist faces, and requesting
them registers all four faces with Cyrillic glyphs ("Cyrillic content", now scoped to display text).

## Screenshot references

| Profile | Simulator | Before recording | Recording | After recording |
| --- | --- | --- | --- | --- |
| `xcode27-ios27` | Veyrandi iOS 27 Validation, iPhone 17, iOS 27.0 | 5 image failures, OCR test passed (`snapshot-before-ios27.log`) | 5 candidates, OCR passed (`record-ios27.log`) | Comparison passed (`snapshot-after-ios27.log`) |
| `xcode27-ios26.5` | Veyrandi iOS 26.5 Validation, iPhone 17 Pro, iOS 26.5 | 5 image failures, OCR test passed (`snapshot-before-ios26.5.log`) | 5 candidates, OCR passed (`record-ios26.5.log`) | Comparison passed (`snapshot-after-ios26.5.log`) |

All ten candidates were inspected next to the earlier references
(`review-ios27/`, `review-ios26.5/`). Only the face of the home title and
description changed from Geist to the system font. Layout, weight, color, and
the navigation title are the same; at the largest text size the description
wraps at a different word.

## Repository checks

| Check | Result |
| --- | --- |
| `./tools/openspec.sh validate use-geist-for-display-type --strict --no-interactive` | Valid |
| `./tools/check.sh` | Exit 0 |
| `./tools/analyze.sh` | Exit 0; 0 violations in 410 files; unsigned test build and semantic analysis passed |
| `./tools/build.sh` | Exit 0; unsigned Simulator build passed |

## Limits

The UI and e2e lanes did not run; this change does not touch app navigation or
lifecycle. Summary sentence and hero components are not built; screens that use
the display styles need their own specifications.
