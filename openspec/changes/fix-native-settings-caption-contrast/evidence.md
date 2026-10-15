# Evidence

The isolated candidate starts at df73a9763311a11756cc99e804cddb191c4f80be. Main and its index are not edited. TDD applies at ShellPrivacyTests through native Settings and unchanged NativeExactValuePixels measurements.

The original E2E Settings app-switcher capture is 73C53B67-008B-43CE-8080-996EEDB108BE.png under the adaptive-lifecycle-fixtures candidate. The parent measured authentication-help core contrast about 4.0041:1 and the privacy footer about 3.28715:1 in that scaled capture. These are diagnostic observations, not full native test results. The actual native red and green are recorded below.

## Native red and minimal correction

Strict specification validation passed before the native test edit. The original queued job did not admit and exited 75 after its verified waiting wrapper was canceled; that is queue evidence, not a native red. The replacement combined command admitted genuinely in slot 2 at 17:57:23 UTC. Its first phase ran the two new native methods on fresh dedicated iPhone 17 02BB5D46-EDCD-4AE5-BB97-31A8BA586EC3 with an exclusive lease. Production SettingsSheet remained unchanged.

`testAuthenticationExplanationMeetsNativeLightContrastFloor` failed at the unchanged 4.5 floor in 30.077 seconds with measured contrast 4.0041069566148515. `testHideAmountsFooterMeetsNativeLightContrastFloor` failed in 25.978 seconds at 3.2871497452479006. The wrapper exited 65 and shut down its device with exit 0. Normal xcresult, screenshots and recordings were retained; only verbose sysdiagnose collection was disabled for these intentional diagnostic reds.

Actual artifacts are under `.local-output/settings-caption/red/attachments/`. The inspected authentication crop `157E888E-F24F-4421-A9B2-DD7BADBCA015.png` and footer crop `B8517CC6-C6BA-43A8-B35A-E58650DA7116.png` show complete captions without a Form separator. The PNGs have sRGB rendering-intent tags. Core-color counts are 6830 pixels of #7F7F7F on white for authentication and 5937 pixels of #85858B on #F2F2F7 for the footer; antialiasing edges are not core measurements. Actual frames are (16,276.3333,370,63.6667) and (16,340,370,45.6667), fully inside the existing inset window. The whole Settings screenshot `16C99AF6-AC99-4F0B-9801-2068FD64E186.png` was also inspected.

The original red helper captured and measured separate reads of the same element. Before green, it was corrected to retain and measure the exact same screenshot object; no floor, pixel algorithm or geometry assertion changed. Both production leaves now use the existing ShellSecondaryLabel asset. Copy, layout, asset contents, controls and six original privacy method bodies are unchanged. Focused swift-format lint, strict specification validation and whitespace checks passed. Native green and full privacy behavior verification follow below.

## Native green and existing privacy behavior

`build-gate -- mise exec -- python3 .local-output/settings-caption/run.py privacy-class` admitted at 18:13:44 UTC on fresh dedicated iPhone 17 E6ACC1E1-D32D-4D43-836E-7A1358605E76, using its exclusive lease. All eight methods passed with zero failures or skips in 449.988 seconds. The wrapper exited 0, then shutdown exited 0 and the lease was released. The six original method bodies are byte-for-byte unchanged.

The authentication test passed in 37.372 seconds at 5.459594595411056:1. The Hide amounts footer test passed in 31.597 seconds at 5.1051809713815475:1. The exact measured screenshots were retained and inspected: `privacy-class/attachments/8D68971C-3E53-449B-A519-4C7EAE9578D9.png` and `154DF171-5CDD-4F3B-A60F-FFAC1FCF525B.png`. Their full Settings screen `C0F5417C-82E4-4983-BFCC-6D56BB49CEC1.png` was inspected for wrapping, spacing and clipping. Both complete native frames remain the same as red. No baseline image was recorded or accepted.

The unchanged pixel helper normalizes its CGImage input into sRGB and excludes antialiasing edges by using actual flat core colors. This is two regular-light caption floors, not a complete accessibility-audit or physical-device acceptance claim. Other modes retain the existing unchanged canonical asset contract. Parent-owned composed source, compiler and full Simulator gates remain separate and are not claimed by this focused delivery.

Full repository `mise exec -- ./tools/lint.sh` passed with exit 0 after the green. Final strict specification validation and `git diff --check` also passed.
