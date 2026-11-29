# Evidence

| Task | Evidence |
| --- | --- |
| 1.1, 1.2, 2.1, 2.2 | The device build of the branch succeeds, and a capture of the Overview root on the iPhone 17 Pro Max in light appearance shows the curtain, the paper page, and the tint in the first card (`.local-output/lumen-audit/real-final-1.png` in the main checkout) |
| 2.3 | The gallery shows the lean of the folds in a scroll; the Overview root uses the same responses object. Not observed on the Overview root: the device takes no touch |
| 3.1 | 12 second traces of the gallery: 12 and 15 hitches in light appearance (19 before), 8, 22, and 37 in dark appearance (14 before); the card in two views had 118. The [research record](../../../docs/design/light-optics-research.md) has the table |
| 4.1 | `./tools/test-ios.sh unit VeyrandiShellTests/LumenAuroraContrastTests VeyrandiShellTests/LumenLoopTests` on the iPhone 17e Simulator: 15 of 15 tests passed (`.local-output/tests-unit-20261129T122035Z-12445.xcresult`) |
| 5.1 | The lint passes with the changed documents |
| Review | An independent review of the patch found two major defects (the optics on an iPad, and the hue of a tile above the optical surface) and four minor ones; each is fixed, and the research record lists them. The reviewer did not read most of the recipe and the body of the card shader |

Open: 3.2 (a trace of the Overview root), 4.2 (dark appearance, Reduce Transparency, a pushed page, a sheet, and a regular width need a touch or a Simulator), and 4.3 (the release string check needs a Release build).
