# Tasks

## 1. Example reset

- [x] 1.1 Replace Retry with Reset example on both example error states; delete only the example space, then seed and open a fresh example
- [x] 1.2 Add the Reset example string in English and Russian
- [x] 1.3 Add `testDamagedExampleResetsToAFreshExample` with the DEBUG argument `-native-test-damaged-example`

## 2. Checks

- [x] 2.1 `./tools/openspec.sh validate reset-failed-example --strict --no-interactive` passes
- [x] 2.2 `./tools/build.sh` passes
- [x] 2.3 The new UI test and `testFirstLaunchDemoIsSeparateAndStartOwnDataPersists` pass on the dedicated Simulator
