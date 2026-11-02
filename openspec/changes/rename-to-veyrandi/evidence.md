# Veyrandi rename evidence

Date: 2026-10-06. Branch: main. The initial worktree was clean.

## Contract and public boundary

- `./tools/openspec.sh validate rename-to-veyrandi --strict --no-interactive`:
  passed before implementation and after the document updates.
- `swift test --filter productIdentity`: expected red with two value failures
  after changing only the name and bundle assertions. The initial sandboxed
  invocation failed to load the manifest and is not accepted as TDD evidence.
- The same command after implementation: passed, one test, no failures.
  AppIdentity now reports Veyrandi, po4yka, and dev.po4yka.veyrandi.
- This is an identity change. Financial behavior is unchanged. A comparison of
  all 412 Swift files against HEAD found naming, import order, and whitespace
  changes only. No unexpected source changes were found.

## Repository validation

- `xcodegen generate`, `python3 tools/verify-project.py`, and
  `python3 tools/verify-skills.py`: passed. All 23 skill entries verified.
- Initial `./tools/check.sh` stopped on sorted imports after the module prefix
  changed. Imports were sorted; `./tools/lint.sh` then passed.
- Final `./tools/check.sh`: passed. It validated 28 current items, 12 archived
  changes, 28 Python tooling tests, graph and skill integrity, privacy, formatting,
  lint, and 505 host Swift tests across four targets.
- `git diff --check`: passed.
- The built Info.plist reports Veyrandi and dev.po4yka.veyrandi.

## Simulator and visual validation

Inventory was inspected before creating dedicated devices. Existing devices and
application data were retained. Xcode 27.0 build 27A266a and SDK 27.0 were used.

- iOS 27.0 (24A434), iPhone 17:
  `1B79FC9E-DA19-4874-A110-329EDFFAB942`.
- iOS 26.5 (23F77), iPhone 17 Pro:
  `AEA742E3-B370-4E46-819D-94C8108950E1`.

For each device, `VEYRANDI_SIMULATOR_ID=<UDID> ./tools/record-snapshots.sh`
passed its recording verification: five intentional recording failures and one
readability pass, with no skips. All five candidates in each profile were
inspected before comparison. Veyrandi is fully readable on both phone appearances,
both tablet orientations, and Accessibility 5. Recording is not a regression pass.

- iOS 27: `VEYRANDI_SIMULATOR_ID=<UDID> ./tools/test-ios.sh` passed all four
  layers: 513 tests, zero failures, zero skips. Result:
  `.local-output/tests-all-20261006T114354Z-48649.xcresult`.
- iOS 26.5: `VEYRANDI_SIMULATOR_ID=<UDID> ./tools/test-ios.sh snapshot` passed:
  six tests, zero failures, zero skips. Result:
  `.local-output/tests-snapshot-20261006T114706Z-56896.xcresult`.
- The installed iOS 27 app was launched and its home screenshot was inspected.
  The title is Veyrandi. The existing empty state remains visible and readable.

Images, logs, and summaries are in `.local-output/`. Tablet screenshots are hosted
view renders. No installed iPad interaction, VoiceOver session, hosted CI run,
physical device signing, publication, commit, or push is claimed.

## Preservation and external identity

GitHub now reports `po4yka/veyrandi` at https://github.com/po4yka/veyrandi.
The local origin uses `git@github.com:po4yka/veyrandi.git`.
Historical evidence originals are retained under
`.local-output/veyrandi-rename/originals/`. Each normalized historical evidence
document has a notice; dates and outcomes were not changed.

## Final path and tool validation

- `./tools/analyze.sh`: passed. Fresh unsigned test build and compiler
  coverage checks passed; SwiftLint reported zero violations in 410 files.
- The checkout is now `~/GitHub/veyrandi`. The old checkout
  path no longer exists. Branch main and the existing Git history remain.
- XcodeGen regenerated the project from the new root.
  `python3 tools/verify-project.py` passed from that root.
- Previous SwiftPM and default Xcode build caches were retained in
  `.local-output/veyrandi-rename/pre-move-swift-build` and
  `.local-output/veyrandi-rename/pre-move-DerivedData`. Original LSP state
  was retained in `.local-output/veyrandi-rename/lsp-originals/`.
- `./tools/prepare-swift-lsp.sh`: passed in the new root, with a fresh
  unsigned test build and a new compiler database and index.
- `python3 tools/verify-swift-lsp.py` and `node tools/test-swift-lsp.mjs`:
  passed. Initialization, cross-module definitions, hover, references, and
  diagnostics resolved from the new checkout. Agent sessions need a restart
  to load the new project path and index.
- Final current text scan: no old product names. Generic column and color
  names and immutable Git history are unchanged.
- README contains the owner's exact Russian name origin and product idea.
- Final strict change validation and `git diff --check` passed.

## Archive decision (2026-11-02)

- Owner decision 2026-11-02: keep the `product-identity` capability from
  `standardize-product-identity`. This change states the same public name,
  technical graph, and preservation rules, so it is archived with `--skip-specs`
  and does not create `veyrandi-identity`.
- Its unique "Product idea" requirement moved into the `product-identity` delta
  of `standardize-product-identity` before archive.
