## Native Mac checks

| Scenario | Observed result |
| --- | --- |
| Archive the source during expense entry | The native form kept 12.34 and the note. Save stayed disabled until the operator selected Beta. The stored expense referenced Beta. |
| Split an expense across two accounts | The journal displayed −EUR 100.00 for the 60/40 payment. The separate draft appeared as −EUR 12.34. |
| Close the last window during an external write | A second process spent 12.34 from a balance of 100. The first process showed 87.66 as soon as its window reopened. A fresh launch also showed 87.66. |
| Request a test book | The Debug store resolver selected the UUID under UITests. The Release resolver refused the request. The runner rejected non-Debug app plans. |
| Set the system zone to an alias | With Etc/UTC and US/Pacific, the operator created an account and saved an expense. |
| Route a pull request | The path-selection tests covered shared-source changes, moving a file out of the build inputs, Mac unit tests, and a documentation-only change. |
| Switch power modes | The schedule test covers enabled, active sync in both modes and the transition back to polling. |
| Connect an agent | The two commands on the grant screen omitted the issued token. The test revoked the grant. Shell tests checked the client arguments with synthetic credentials. |

The native scenarios used isolated books and macOS Accessibility. Screenshots of the expense form and journal were reviewed in English in light appearance. This Mac required user authentication for XCTest Automation Mode. The grant and window XCTest bundle was compiled. Live iCloud, system power switching, VoiceOver, and other appearance or text-size variants were outside these runs.

## Commands and results

- The VeyrandiMac Debug scheme passed build-for-testing with MacLocal.entitlements. The VeyrandiMacTests bundle passed both tests with test-without-building. The app passed strict code signature verification.
- Swift Testing passed all 13 tests in DateRolesTests and NativeSyncScheduleTests when linked against the Debug products from that build.
- The portable Python suite passed 236 tests. The Xcode project check, repository lint, screen text check, ShellCheck, actionlint, ruff, and the offline workflow security check passed.
- The Mac design review checked the form and journal captures. Follow-up changes explain when the last account is archived and increase the size of the agent command text.
