# Evidence

| Task | Evidence |
| --- | --- |
| 1.1, 1.2, 2.1, 2.2 | The device build of the branch succeeds, and a capture of the Overview root on the iPhone 17 Pro Max in light appearance shows the curtain, the paper page, and the tint in the first card (`.local-output/lumen-audit/real-final-1.png` in the main checkout) |
| 2.3 | The lean of the folds with the scroll speed is removed; the page shaders have no input from a scroll. In a video of the Overview root on the Simulator during four swipes, the light in the page margin changes by 0.00 levels in one frame (median) and 0.04 (90th percentile). The owner saw the lean on the device, and confirmed on the device (2026-11-29) that the folds stand still during a scroll in light appearance with the build without it |
| 3.1 | 12 second traces of the gallery: 12 and 15 hitches in light appearance (19 before), 8, 22, and 37 in dark appearance (14 before); the card in two views had 118. The [research record](../../../docs/design/light-optics-research.md) has the table |
| 4.1 | `./tools/test-ios.sh unit VeyrandiShellTests/LumenAuroraContrastTests VeyrandiShellTests/LumenLoopTests` on the iPhone 17e Simulator: 15 of 15 tests passed (`.local-output/tests-unit-20261129T122035Z-12445.xcresult`) |
| 4.2 | Captures of the real Overview root on the iPhone 17e Simulator (`.local-output/overview/` in the worktree of the branch), operated with AXe: light and dark appearance at rest and after a scroll show the curtain and the optical card; a pushed Cash flow page shows the neutral aurora and the veil in both appearances; the Add sheet has the sheet surface, and the light of the root stays under it; Increase Contrast shows the opaque card with its plain edge and no curtain; Reduce Transparency shows the calm aurora and the opaque card in both appearances; with Reduce Motion two captures 3 seconds apart are the same in each pixel of the top of the page. On the iPad Air Simulator (a regular width) the root shows the aurora and the veil in both appearances |
| 4.3 | `./tools/verify-release.sh`: "Release excludes development galleries and test hooks" (`.local-output/release-build.log`); lint exit 0; the math tests pass in the mirror package, 11 of 11 |
| 5.1 | The lint passes with the changed documents |
| Review | An independent review of the patch found two major defects (the optics on an iPad, and the hue of a tile above the optical surface) and four minor ones; each is fixed, and the research record lists them. The reviewer did not read most of the recipe and the body of the card shader |

Open: 3.2 (a trace of the Overview root during a scroll: the device takes no touch, and the trace tool did not find the app process for a trace at rest).
