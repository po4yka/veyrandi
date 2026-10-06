> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Product identity and Xcode evidence

Date: 2026-10-03. Working branch: main. No commit or push was requested.

## Authorized scope

The owner required Veyrandi throughout the project, then requested
Xcode 27 throughout. AppIdentity, the display name, modules, targets, scheme,
project paths, bundle identifiers, CI/tooling variables, current documents,
and three local project skills use the selected identity. Package dependency
versions, unrelated financial documents, and existing application data remain.
The generated Xcode project was regenerated from project.yml.

## Specification and TDD

- `./tools/openspec.sh validate standardize-product-identity --strict --no-interactive`:
  passed before identity source edits and again after adding the Xcode scope.
- `swift test --filter productIdentity`, after changing only the test expectations:
  exit 1, with two expected value failures for name and bundle identifier.
  Compilation and the test invocation worked. The developer expectation remained.
- The same command after the identity implementation: exit 0, one Swift Testing
  test passed. This is the observed public AppIdentity red/green cycle.
- `python3 -m unittest tools.tests.test_snapshot_environment.SnapshotEnvironmentTests.test_retired_toolchain_is_rejected`:
  exit 1 before removing the retired profile; expected `ValueError` was not raised.
- `python3 -m unittest tools.tests.test_snapshot_environment`: exit 0 after profile
  policy update; four tests passed, including retired-toolchain rejection and
  exact environment matching without fallback.
- `python3 -m unittest discover -s tools/tests`: passed after the configuration
  update; 12 tests passed. The full result is in ignored tooling-final.log.

## Graph and repository checks

- `xcodegen generate`: passed; generated project uses Veyrandi.
- `./tools/build.sh`: passed, unsigned generic Simulator build on Xcode 27.0
  build 27A266a and SDK 27.0.
- `./tools/check.sh`: passed before the Xcode profile addition: 10 current
  specs/changes, two archived changes, 11 tooling tests, generated graph, 12 skill
  integrity entries, privacy, lint/format, and the shared Swift identity test.
- A later gate stopped on a newly created, incomplete parallel change
  define-financial-connector-plugins. It was not altered to bypass the failure.
  Final `./tools/check.sh` passed after that parallel change was complete:
  11 current items and two archived changes validated, 12 tooling tests passed,
  graph, skill integrity, privacy, lint/format, and shared identity passed.
- Current Git-visible text scan: no prior product identity. DESIGN.md has 11
  valid local links and no competitor names or store/social URLs.
- `git diff --check`: passed at review.
- The CI YAML parsed with the existing locked yaml package; the xcode-27 runner
  and Xcode_27.app selection matched the expected configuration.
- The built Info.plist reports Veyrandi and dev.po4yka.veyrandi.

## Xcode 27 profile with iOS 26.5

Dedicated device: Veyrandi Identity Validation,
175DA9BB-D823-45A1-9DF1-4FF3BB087749. Environment: Xcode 27A266a, SDK 27.0,
iOS 26.5 (23F77), iPhone 17 Pro, ARM64. Inventory was inspected before creation.

Commands use `VEYRANDI_SIMULATOR_ID=175DA9BB-D823-45A1-9DF1-4FF3BB087749`:

1. `./tools/record-snapshots.sh`: the first attempt collided with a concurrent
   build in the shared DerivedData directory. Zero tests ran. It is not validation.
2. Sequential retry: wrapper passed; six tests executed, five intentional recording
   failures, one OCR readability pass, zero skips. All five current profile PNGs
   were inspected before running comparison.
3. `./tools/test-ios.sh snapshot`: passed; six tests passed, zero failures/skips.
   Results: tests-snapshot-20261003T131056Z-38912.xcresult.
4. `./tools/test-ios.sh`: passed; nine tests passed, zero failures/skips, covering
   shared identity, installed UI, lifecycle e2e, five renders, and OCR readability.
   Results: tests-all-20261003T131421Z-43871.xcresult.

Image review confirmed the full name in normal phone and tablet layouts and
light/dark phone appearance. At Accessibility 5, the native navigation title
uses an ellipsis; the full empty-state title wraps and passes its OCR contract.
Tablet images are hosted-view renders, not installed iPad interaction tests.
No financial screen, VoiceOver session, or device signing is claimed.

## Xcode 27 and iOS 27

CI now selects the xcode-27 ARM64 image and /Applications/Xcode_27.app.
Build 27A266a and SDK 27.0 are checked explicitly. The official image inventory
lists those values and an iPhone 17 iOS 27 runtime. The exact runtime build still
must be observed on a real hosted run.
[Official image inventory](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md).

`xcodebuild -downloadPlatform iOS -buildVersion 27.0 -architectureVariant arm64`
completed with exit 0. Runtime inventory confirmed iOS 27.0 (24A434). The new
dedicated iPhone 17 device is Veyrandi iOS 27 Validation,
01E29249-CC31-49C5-B1E2-FDE826581239. The exact environment selected xcode27-ios27
without a fallback. A read-only agent review found no material CI/profile
inconsistency. The deployment floor and dependency locks are unchanged.

Commands use `VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239`:

1. Initial `./tools/record-snapshots.sh`: the test log showed six completed tests,
   five intentional recording failures, and one OCR pass. The test process exited
   but xcodebuild did not finalize its result bundle. Only this owned xcodebuild
   was interrupted, then terminated. The incomplete bundle is not accepted as a
   passed recording check. The raw log is retained as record-ios27-interrupted-xcode.log.
2. Boot the dedicated device and wait for `xcrun simctl bootstatus <UDID> -b`:
   completed. No device data was erased and no unrelated process was stopped.
3. Repeat the same `./tools/record-snapshots.sh`: wrapper passed. Six tests,
   five intentional recording failures, one OCR pass, zero skips. All five PNGs
   were inspected before comparison. Results: recording-20261003T135214Z-86445.xcresult.
4. `./tools/test-ios.sh`: passed in normal comparison mode; nine tests passed,
   zero failures, zero skips. All four layers ran, including the five reviewed
   image comparisons and OCR readability. Results:
   tests-all-20261003T135350Z-91132.xcresult.
5. `xcrun simctl launch <UDID> dev.po4yka.veyrandi` succeeded. The first manual
   capture showed the launch transition; a subsequent capture showed the ready
   screen and the full product title. The ready screenshot was inspected and
   retained as ignored ios27-app-ready.png.

Both profile reviews confirmed readable default phone and tablet titles,
light/dark appearance, and the complete empty-state title at Accessibility 5.
The system navigation title truncates its suffix at that maximum size. These
images cover hosted views; installed app and lifecycle results are separate.

Final text/path scan found no previous product identity or reference-application
names in current Git-visible files. Final `git diff --check` passed. The two
changes also passed strict OpenSpec validation after the documentation update.

## Preservation and limits

Retired toolchain image references were moved to ignored local output, preserving
the original files. Historical source evidence originals are also retained there;
normalized historical command examples are labeled as current equivalents.
Current technical documents no longer reference another application. The original
documents are retained under ignored reference-document-originals. Existing source
guidance about migrations was aligned with the explicit pre-release prohibition.
Existing old-bundle application containers and unrelated devices were not removed.
No aliases, migrations, or compatibility adapters were introduced.

Raw logs, result bundles, summaries, original files, and retired images are under
.local-output/identity-rename/ and .local-output/. Research reports and media
remain ignored. No hosted CI run, physical device test, release, or publication
was performed. The future financial design in DESIGN.md remains a documented
baseline, not implemented application behavior.
