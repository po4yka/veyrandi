# Evidence

| Task | Evidence |
| --- | --- |
| 1.1, 1.2, 2.1 | The Simulator build and the device build of the branch succeed. The code is in `App/NativeLightOpticsMotion.swift`, `Sources/VeyrandiUI/DesignSystem/LumenOpticsPage.swift`, and `Sources/VeyrandiUI/DesignSystem/LumenSurface.swift` |
| 3.1 | `./tools/test-ios.sh unit VeyrandiShellTests/LumenAuroraContrastTests VeyrandiShellTests/LumenLoopTests` on the iPhone 17e Simulator: 19 of 19 tests passed (`.local-output/tests-unit-20261130T034739Z-93358.xcresult` in the worktree of the branch). `aTouchGivesOneRingAndAStopClearsTheTilt` covers the ring and the stop; `aPageStopsOnlyItsOwnPlaceInTheSharedReader` covers two pages on one reader |
| 3.2 | The privacy review passed with notes; the [research record](../../../docs/design/light-optics-research.md) lists them. An independent review of the patch gave six findings. Three are fixed: the ring at each touch-down, the stop of the shared reader by one page, and no test of the reader. One is false: the page listens to the change of Low Power Mode (`LumenLight.swift`). Two are not changed: the loop of the page light does not stop in a serious thermal state, and a change of the reader in the environment during a run. The reviewer did not read the shader or the callers of the card |
| 3.3 | The iPhone 17e Simulator, operated with AXe (`.local-output/batch/sim/` in the worktree of the branch). The first build failed this check: a swipe that started on a card did not move the page. With the system long press recognizer: a swipe from the Week card scrolls the page up and down (`evidence-scroll.png`); a tap on the Week card opens the Week page; a hold on the Daily average card shows the ring in the difference of the captures before and during the hold, and no ring three seconds after the release (`evidence-ring.png`) |
| 3.4 | `./tools/lint.sh` exit 0; the targeted tests of 3.1; `./tools/verify-release.sh` exit 0: "Release excludes development galleries and test hooks" (`.local-output/release-build.log`) |

Open: 3.5 (the owner's check of the tilt and the touch on the device).
