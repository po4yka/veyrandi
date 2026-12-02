# Simulator evidence

The initial run used Xcode 27.2 and the iOS 27.2 SDK. The unit suite passed 6,129 of 6,131 tests and the E2E suite passed 17 of 18. The targeted checks used dedicated iPhone 17 Simulators with the iOS 27.0 runtime (24A434).

| Boundary | Observation |
| --- | --- |
| Lock and resume | The original recording showed the authentication screen after Unlock. The app log reported 29.80 s to build a custom render pipeline. The entry field assertion failed. |
| Retained entry | The unchanged E2E test passed with the bundled grain tile. It checked the private app-switcher card and the restored amount of 12.50. The test read the entry field 0.94 s after the Unlock tap. |
| Orb pixels | The previous cold image provider timed out during pipeline creation. The fade check and the visible-pattern check failed. Direct rendering into the alpha bitmap passed all five tests on a fresh Simulator. All nine patterns ran at both sizes. |
| Missing stroke | Removing the production stroke during a local control run failed the line visibility check. After the stroke was restored, the suite passed all five tests in 0.958 s. |

The strict iOS semantic analyzer checked both Swift files for the unlock fix. It also checked the final ImageIO resource test on its own. Git LFS verified the grain file, and ImageIO decoded a 128 by 128 image with an alpha channel.

Targeted commands:

```sh
./tools/test-ios.sh e2e VeyrandiE2ETests/ShellPrivacyCoverTests/testLockCoverReplacesTheUnsavedEntryInTheAppSwitcherAndUnlockRestoresIt
./tools/test-ios.sh unit VeyrandiMotionTests/OrbRenderingTests
```
