# Evidence

## Currency precision

- `swift test --filter HeroFigurePartsTests/pinnedPrecision`: red, 1 parameterized
  test with 7 cases and 8 failed assertions. MGA lost fractional digits in both
  locales; +0.01 and -0.01 lost their sign. JPY, EUR, and KWD controls passed.
- The same hero command passed after explicit currency precision was set.
- `swift test --filter DifferenceRegressionTests/pinnedContentPrecision`: red,
  2 locale cases with 4 failed assertions in summary/accessibility amounts.
- `swift test --filter VeyrandiCardTests`: green, 54 host tests passed after both
  formatter fixes. Hidden currency tests show four dots without digits or signs.

## Motion

- Before the fix, a temporary macOS NSHostingView harness rendered the public
  DifferenceCard with a same-name chip replacement and a two-second owner
  animation. The midpoint showed the new glyph at full opacity, without a
  whole-sentence crossfade. Harness and captures: `/tmp/veyrandi-motion-review/`.
  This is a rendering check, not a unit-test red/green claim.
- After the fix, the same harness shows the whole sentence crossfade with the
  hero unchanged. Sign changes and Values-to-Estimate changes still crossfade;
  an amount-only update rolls the changed hero digit with unchanged words.
  Without an owner animation, midpoint and final PNG files are identical.
- Harness command: `LLVM_PROFILE_FILE=/tmp/veyrandi-motion-review/<mode>.profraw
  /tmp/veyrandi-motion-review/probe /tmp/veyrandi-motion-review/after-fix-<mode> <mode>`,
  for `chip`, `sign`, `state`, `value`, and `no-animation`. The executable links
  the current SwiftPM VeyrandiUI object and VeyrandiCore library.
- Reduce Motion was not rechecked: the macOS environment key is read-only, and
  this check did not change host settings. Spoken VoiceOver was not rechecked.

## Glyph command

- `python3 -m unittest tools.tests.test_lucide_symbol.LucideSymbolTests.test_documented_command_writes_a_symbol_template`:
  red, PermissionError before the command could read its synthetic SVG.
- After setting executable mode, `python3 -m unittest tools.tests.test_lucide_symbol`:
  green, all 4 tests passed. The command test verifies the emitted template,
  descriptive name, and Regular symbol variant.

## Final review

- `autoreview --mode local --max-priority P2`: one proposed finding about nested
  view identities masking state/form transitions. Rejected after inspecting
  real sign and state midpoint captures: both show whole-sentence crossfades.
  No further source changes were needed. Currency precision and executable mode
  had no review findings. The original three PR findings are addressed.

## Integration

- `./tools/check.sh`: passed, including tooling tests, host Swift tests, and
  production line coverage of 96.46%. Raised the tracked floor to 96.45% and
  checked the same coverage report against the new floor with
  `python3 tools/verify-coverage.py .build/out/Products/Debug/codecov/Veyrandi.json`.
- `VEYRANDI_SIMULATOR_ID=B9F57147-FC2B-47A5-AFC4-EB95AA4D3DDC ./tools/test-ios.sh`:
  all four layers passed, 2,042 tests, no failures or skips, on a dedicated
  iPhone 17 Simulator with iOS 27.0 (24A434), profile xcode27-ios27. Snapshots
  compared existing references; no recording or baseline changes.
- iOS 26.5 was not rerun for this correction.
- `./tools/openspec.sh validate fix-summary-card-review --strict --no-interactive`
  and `git diff --check`: passed.
- `./tools/analyze.sh`: the fresh unsigned test build compiled all 627 first-party
  Swift files without warnings. SwiftLint reported zero violations in all 290
  production files, but the wrapper failed because the app and 336 test files
  were omitted from its analyzer inventory. The build uses both `/tmp/...` and
  `/private/tmp/...` aliases for this temporary checkout.
- Focused recovery: expanded the fresh build's response file lists and resolved
  source paths in a separate local compiler-input log. The compiler-evidence
  verifier still covered all 627 files. Ran `swiftlint analyze --strict
  --compiler-log-path .local-output/static-analysis.w94Gwq/canonical-inputs.log`
  with absolute `/private/tmp/veyrandi-pr4-review/veyrandi/` paths to
  `Sources/VeyrandiUI/SummaryCard/HeroFigure.swift`,
  `Tests/VeyrandiCardTests/HeroFigureTests.swift`, and
  `Tests/VeyrandiCardTests/DifferenceRegressionTests.swift`: zero violations in
  all three files. Other changed production files were in the successful
  290-file pass. No analyzer configuration or coverage guard was changed.
- Full semantic coverage remains unverified. Next check: `./tools/analyze.sh`
  from a checkout outside the `/tmp` path alias. Keep this change unarchived until
  that complete gate passes; the focused recovery is not a full-gate pass.

## Completion checks after merge

- Reduce Motion on iOS: a temporary harness in a scratch worktree of `9d60a14`
  ran on a dedicated iPhone 17 Simulator with iOS 27.0 (24A434). Under a 0.8 s
  owner animation it replaced the Uncategorized chip with a category named
  Uncategorized (tag glyph, teal), then changed only the largest-share amount.
  `xcrun simctl io recordVideo` frames at 30 fps: with Reduce Motion on
  (`ReduceMotionEnabled`), each change appears in one frame; with it off, the
  replacement crossfades the whole summary text and the amount-only update
  rolls only the changed digits with the words in place. The harness, the
  worktree, and the Simulator were removed, and the setting was restored.
- `VEYRANDI_SIMULATOR_ID=3283F1A7-4352-4360-B1A9-81536F8B5084 ./tools/test-ios.sh`
  at `b2ceec4`: all four layers passed, 2,044 tests, no failures or skips, on
  iPhone 17 Pro with iOS 26.5 (23F77), profile xcode27-ios26.5, in comparison
  mode.
- Full semantic coverage: Apple CI run 37756938982 on the push of `fe4d344` to
  `main` checked out to `<ci-workspace>/veyrandi/veyrandi`,
  outside the `/tmp` alias. `./tools/check.sh` passed; `./tools/analyze.sh`
  covered all 627 first-party Swift files with compiler evidence and reported 0
  violations in 4 parallel groups (157, 157, 157, and 156 files);
  `./tools/test-ios.sh` passed all four layers on iOS 27.0 (24A434). This is the
  complete gate that the integration notes above required before archive.
- Spoken VoiceOver was not run: no physical device is connected, and the
  Simulator has no VoiceOver.
