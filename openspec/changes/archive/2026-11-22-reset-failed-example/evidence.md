# Evidence

Implemented in commit 2f971011. The reset is App target code, so the iOS UI test
covers it; no package test reaches it.

| Scenario | Evidence |
| --- | --- |
| Reset a damaged example | UI test `NativeOverviewTests/testDamagedExampleResetsToAFreshExample`: with `-native-test-damaged-example`, Reset example shows; after the tap, Overview, the Example data label, and Start with my data show. |
| Personal data stays | Source: `NativeStoreConfiguration.discardDemonstration` deletes only `rootURL/example`; personal books, personal preferences, and the start-own key are outside that directory and are not written. No test. |
| Personal error keeps Retry | Source: `NativeFirstLaunchView.open()` sets `example` only after it reaches the example path, and both error states show Retry when no example reset is given. No test. |

## Checks

| Command | Result |
| --- | --- |
| `./tools/openspec.sh validate reset-failed-example --strict --no-interactive` | valid |
| `./tools/build.sh` | passed; no warnings in the changed App files |
| `python3 tools/screen_text_lint.py` | exit 0 |
| `VEYRANDI_SIMULATOR_ID=AF6AC7CA-3B4E-4CEB-BBD0-38FC1A8EC1EC ./tools/test-ios.sh ui VeyrandiUITests/NativeOverviewTests/testDamagedExampleResetsToAFreshExample VeyrandiUITests/NativeOverviewTests/testFirstLaunchDemoIsSeparateAndStartOwnDataPersists` | exit 0, 2/2 passed |

Unrun lanes: the full `ui`, `ipad`, `e2e`, and `snapshot` lanes and `check.sh`.
The error before the app view mounts has no test.
