# Tasks

## 1. Example reset

- [x] 1.1 Replace Retry with Reset example on both example error states; delete only the example space, then seed and open a fresh example
- [x] 1.2 Add the Reset example string in English and Russian
- [x] 1.3 Add `testDamagedExampleResetsToAFreshExample` with the DEBUG argument `-native-test-damaged-example`

## 2. Checks

- [x] 2.1 `./tools/openspec.sh validate reset-failed-example --strict --no-interactive` passes
- [x] 2.2 `./tools/build.sh` passes
- [x] 2.3 The new UI test and `testFirstLaunchDemoIsSeparateAndStartOwnDataPersists` pass on the dedicated Simulator

## Evidence (2026-11-22)

- 2.1 `./tools/openspec.sh validate reset-failed-example --strict --no-interactive`: valid.
- 2.2 `./tools/build.sh`: passed, no warnings in the changed App files.
- 2.3 `VEYRANDI_SIMULATOR_ID=AF6AC7CA-3B4E-4CEB-BBD0-38FC1A8EC1EC ./tools/test-ios.sh ui` with the two tests: exit 0, 2/2 passed (`.local-output/tests-ui-20261122T065325Z-81095.xcresult`).
