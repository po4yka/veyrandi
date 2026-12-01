# Evidence

| Task | Evidence |
| --- | --- |
| 1.1, 1.2, 1.3 | The code is in `Sources/VeyrandiUI/DesignSystem/LumenHeroMath.swift` (`LumenLoop.Conditions`), `LumenLight.swift` (`LumenPageBackdrop`), `LumenHeroClock.swift`, `LumenOpticsGallery.swift`, and `LumenHem.swift`. No Swift file names `LumenLoop.runs` or `LumenLoop.Hero`. The Release build for the iPhone 17 Pro Max succeeds (`.local-output/device-build.log` in the worktree of the branch) |
| 2.1 | `./tools/test-ios.sh unit VeyrandiShellTests/LumenLoopTests VeyrandiMotionTests/LumenHeroKitTests` on the dedicated Simulator: 18 of 18 tests passed (`.local-output/tests-unit-20261201T031209Z-77133.xcresult` in the worktree of the branch). `aLoopRunsOnlyWithNoStopCondition` has the 64 combinations, and `onlyASeriousOrCriticalThermalStateIsHot` has the four thermal states |
| 2.2 | `mise exec -- ./tools/lint.sh` exit 0; `npm run spec:check` exit 0; `./tools/openspec.sh validate stop-page-light-in-hot-state --strict --no-interactive`: valid |
| 2.3 | The iPhone 17e Simulator (iOS 27.0), Debug build of the branch, the example book, the Overview root. Captures two seconds apart, compared at each fourth pixel below the status bar (`.local-output/thermal-sim/` and `.local-output/framediff.py` in the worktree of the branch). Nominal level: 6.72 % of the samples change. After `notifyutil -s com.apple.system.thermalpressurelevel 30` and `notifyutil -p` of the same name: 0 samples change between three captures in five seconds, and the capture shows the light. After the level returns to 0: 7.11 % and 8.15 % change. The level was put back to 0. The Release build of the branch is on the iPhone 17 Pro Max, and the Overview root shows there with the light; the thermal state was not set on the device |
| 3.1 | `docs/design/overview-visual-foundation.md`, `docs/design/spec/10-motion-and-feedback.md`, `docs/design/decision-log.md`, `docs/design/light-optics-research.md`, `docs/adr/0019-design-system.md`, and `docs/testing.md` |

## Scenarios

| Scenario | Check |
| --- | --- |
| Page light stops in a hot device: serious thermal state; device cools | The rule: task 2.1. The whole path on the Simulator: task 2.3 |
| Light optics follow the settings of the light: serious thermal state | The curtain and each card pane are paused by `light.stopped`, which the page sets from the one value `animated` (`LumenOpticsPage.swift`, `LumenOpticsLight.swift`). Task 2.3: no sample of the screen changes, and the Overview root of that capture has the curtain and a card |
| Responses stop with the light: serious thermal state | `LumenOpticsPage` stops the responses and the motion reader when `animated` is false; a card and the hem send no ring while the light is still (`LumenSurface.swift`, `LumenHem.swift`). `aTouchGivesOneRingAndAStopClearsTheTilt` covers the stop of the tilt. No check of a tilt or of a hold in the hot state was run: the Simulator has no device motion, and the stop is the same code path as Low Power Mode |

## Review

An independent review of the patch gave no defect of high or medium severity and six notes of low severity. Fixed: the hold on the hem with a still light, the read of the state when the page appears, and the copy of the 64 combination test. Recorded and not changed: the tilt goes to rest at a stop, as it does for Low Power Mode; the hero bands of the DEBUG gallery stop in a hot device; the loading pulse of a placeholder does not read the thermal state.

The review asked if the notification, which the system posts off the main thread, can stop the app in the Swift 6 language mode. In the check of task 2.3 the system posted the notification two times to the Debug build, which has the Swift 6 language mode, and the app continued to run and changed its state each time.

## Gaps

- No automatic test mounts the page and changes the thermal state. The unit test bundle has no window scene, and the check of task 2.3 is a manual run.
- The thermal state was not set on a physical device. `devicectl` has no command for it, and the Device Conditions of Xcode need its window, which this session cannot operate.
