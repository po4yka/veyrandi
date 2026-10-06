> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Validation evidence

Date: 2026-10-03. Scope: the owner-selected Geist typeface in Veyrandi.
No financial screen, data format, permission, dependency package, signing,
commit, push, or publication is part of this change.

## Specification and TDD

- `./tools/openspec.sh validate adopt-geist-typography --strict --no-interactive`
  passed before implementation.
- `swift test --filter homeRegistersGeist` first built successfully and failed
  four expectations: Core Text selected Helvetica for each missing Geist face.
  Log: `.local-output/geist/red-font.log`.
- The same command passed after resources and HomeView typography were added.
  Log: `.local-output/geist/green-font.log`.
- The expanded check passed for four actual PostScript faces, repeated HomeView
  composition, and all glyphs in synthetic Cyrillic text `Расходы Доходы`.
  Log: `.local-output/geist/green-font-glyphs.log`.
- Font selection is tested through the public HomeView boundary. Existing image
  and OCR tests cover visible content and maximum text. Resource notices and
  asset acquisition do not have a production TDD cycle.

## Resource provenance

The four TTF files and OFL.txt match the unchanged official v1.7.2 release archive.
SHA-256 values and exact sizes are recorded in `docs/typography.md`. SwiftPM
processes the files inside its UI resource bundle. There is no runtime download,
network client, protected resource, collected data, or new privacy declaration.

## Scenario coverage

| Scenario | Boundary |
| --- | --- |
| Open home offline | Bundled faces and license; installed shell and render checks |
| Largest accessibility size | Existing OCR and phone accessibility image |
| Cyrillic content | Core Text glyph checks for all four faces |
| Repeated presentation | Two HomeView compositions and shell lifecycle tests |

## Integration

- `./tools/build.sh` passed the unsigned Simulator build. Log:
  `.local-output/geist/build.log`. The final app source also built in both full
  Simulator runs with code signing disabled.
- Initial `./tools/check.sh` found a Boolean-reduce lint error. The registration
  check now uses allSatisfy. `./tools/check.sh` then passed; the final run after
  the recording configuration change also passed. Logs:
  `.local-output/geist/check-after-lint.log` and `check-final.log`.
  The final gate includes 17 tooling tests, strict spec and archive checks,
  generated graph, skill integrity, privacy, lint, formatting, and two Swift
  Testing tests. Concurrent code-quality work was present and kept intact.
- `VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239
  ./tools/test-ios.sh snapshot` observed five old-image differences and a passed
  maximum-text OCR assertion. The verbose diagnosis collector then stalled.
  The owned Xcode process was interrupted after the test suite finished. This
  first bundle is not used as a completed gate. Raw output is retained in
  `.local-output/geist/red-snapshot-ios27-xcode.log`.
- The first recording also entered `simctl diagnose` with `--timeout=600` after
  the five intentional failures. Its diagnosis process was stopped. Editing the
  running shell script produced a command error in that wrapper; that run is
  excluded from final acceptance. Fresh recording runs below use the corrected
  script and completed without that error.
- Official `xcodebuild -help` supports `-collect-test-diagnostics on-failure|never`.
  The recording script alone now uses `never`. No assertion, count validation,
  result bundle, or normal comparison diagnostic setting was removed.
- `VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239
  ./tools/record-snapshots.sh` completed with five verified recording failures
  and one passed OCR assertion. Result:
  `.local-output/recording-20261003T142658Z-67340.xcresult`.
- `VEYRANDI_SIMULATOR_ID=175DA9BB-D823-45A1-9DF1-4FF3BB087749
  ./tools/record-snapshots.sh` completed with the same verified inventory. Result:
  `.local-output/recording-20261003T142839Z-70671.xcresult`.
- All five final PNGs in each profile were directly inspected: phone light,
  phone dark, phone accessibility5, tablet portrait, and tablet landscape. The
  changed title and description are readable. The large title wraps at maximum
  text. Native navigation keeps its earlier system ellipsis at that category.
- `VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239
  ./tools/test-ios.sh all` passed all four layers in comparison mode:
  10 passed, 0 failed, 0 skipped. Result:
  `.local-output/tests-all-20261003T142958Z-78767.xcresult`.
- `VEYRANDI_SIMULATOR_ID=175DA9BB-D823-45A1-9DF1-4FF3BB087749
  ./tools/test-ios.sh all` passed with the same counts. Result:
  `.local-output/tests-all-20261003T143217Z-84155.xcresult`.
- The four font files and license inside the unsigned application resource
  bundle match the release archive, source resources, and documented SHA-256
  values byte for byte.
- Structured review returned no actionable P0 findings. It reviewed the exact
  owned text snapshot in a temporary repository. Binary fonts and PNGs were
  excluded because the helper rejects binary diffs; provenance, runtime font
  tests, manual image inspection, and exact comparison cover them separately.
  TruffleHog passed that text snapshot. Report:
  `.local-output/geist/autoreview-final.json`.

- The installed app was launched on the dedicated iOS 27 Simulator after the
  test gate. Its home screen was directly inspected; title and description are
  readable. Image: `.local-output/geist/installed-ios27.png`.

## Limits

Tablet evidence is a hosted-view render, not an installed iPad interaction flow.
VoiceOver speech, physical devices, Mac and Watch app execution, remote CI,
account signing, and App Store publication were not tested or performed.
The source and asset changes remain local; unrelated concurrent edits are intact.

