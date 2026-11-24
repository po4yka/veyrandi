# Evidence

Each entry gives the command, its exit code, and the result. Logs and captures are in the ignored folder
`.local-output/surface-foundation/` of the work tree; they are not in the repository.

## Slice 1: contrast gate and design system (2026-11-24)

Simulator: `Veyrandi surface-foundation`, iPhone 17, iOS 27.0, a dedicated device. Revision: the work tree of
branch `claude/surface-foundation-814742` before its commits.

### 1. Contrast gate

| Task | Command | Exit code | Result |
| --- | --- | --- | --- |
| 1.1, 1.2, 1.3, 1.4 | `./tools/test-ios.sh unit VeyrandiShellTests/LumenAuroraContrastTests VeyrandiShellTests/LumenLoopTests` | 0 | 13 of 13 tests passed |
| 1.1, 1.2, 1.3 | The same command for `LumenAuroraContrastTests` with three lowered inputs: `status.pos` `#057836`, slate `neutral` `#7A8187`, and `LumenBackdrop.increasedContrast = 1.0` | 1 | The test fails and names each pair: "income on the page" 4.11 to 4.14, "slate chart neutral on the page" 2.89 to 2.92, "income on the page with Increase Contrast" 6.87 to 6.95. The inputs were restored after the run |
| 1.2 | `python3 tools/color_tokens.py --write --target colorsets` | 0 | Five color sets written |
| 1.2 | `python3 tools/color_tokens.py --check --gate` | 0 | No finding |
| All | `./tools/test-ios.sh unit VeyrandiShellTests` | 0 | 952 of 952 tests passed |

New colors, light appearance only, because the pair was below its floor on the open page:

| Token | Before | After | Lowest contrast before |
| --- | --- | --- | --- |
| `status.pos` | `#057836` | `#057032` | 4.12 as text on the page |
| Slate `neutral` | `#7A8187` | `#777D83` | 2.90 as a mark on the page |
| Sage `neutral` | `#798281` | `#767E7D` | 2.9 as a mark on the page |
| Stone `neutral` | `#837F7C` | `#7F7B78` | 2.9 as a mark on the page |
| Graphite `neutral` | `#808080` | `#7C7C7C` | 2.9 as a mark on the page |

Notes:

- The track and the category tile mix are checked as grounds: each category color keeps 3:1 on its tile
  (`Lumen.tile`) and on the track (`Lumen.track`), and both come from the opaque card color. Section 9 exempts
  the track against its surface, so the test does not check the track as a mark on the page.
- The aurora strength for Increase Contrast is `LumenBackdrop.increasedContrast` (0.4). The test
  `increaseContrastNeedsTheWeakerAurora` shows that a strength of 1 is below 7:1.
- **Task 1.4 stays open.** The case for the system `.secondary` style exists and runs. In light appearance the
  system secondary label is below 4.5:1 on each surface: 3.04 on the page, 3.20 on the veil, 3.43 on the opaque
  card. A token cannot correct a system color. The test keeps the case as a known issue for light appearance;
  dark appearance passes. The correction is `Lumen.secondaryInk` in place of `.secondary` on each Lumen
  surface. Owner decision (2026-11-24): each screen slice makes this replacement on the screens that it
  moves; about 200 uses exist.

### 2. Design system

| Task | Check | Exit code | Result |
| --- | --- | --- | --- |
| 2.1 | Capture `cap/05-pop-mid.png` during an interactive pop (`axe drag` from the left edge, capture at 3 s of 5 s) | 0 | The neutral light moves with the pushed page; the root keeps its own light below |
| 2.2 | Captures `cap/10-detail-a.png` (pushed page with `lumenPage()`) and `cap/12-sheet-a.png` (sheet with `lumenSheet()`) | 0 | The page shows the neutral light and the veil; the sheet shows the section veil and no backdrop |
| 2.2 | `./tools/analyze.sh --changed-since HEAD` | 1 | One compiler warning in `Sources/VeyrandiUI/Capture/NativeCaptureImageInput.swift:216`, a file that this change does not touch and that has the warning on `main`. No finding in a changed file |
| 2.3 | Captures `cap/10-detail-a.png`, `cap/51-dark-detail.png` | 0 | A rounded rectangle banner and a capsule in one `LumenFloatingGroup`; the text of each is readable |
| 2.4 | Captures `cap/61-overview-2.png` and `cap/63-split-column.png` of the Overview root with the example book | 0 | The gap of the split column (702 EUR) has the pixel value of the veil next to it: (228, 238, 248) in the gap and beside the column |
| 2.5 | `LumenLoopTests` in the first command above | 0 | The stopped loop keeps its frame and continues from it |
| 2.5 | Captures 2 s apart, pixel difference in the area above the sheet | 0 | Pushed page: 2 518 957 changed values (the loop runs). Sheet open: 0 (the loop is stopped). Sheet closed: 2 468 861 (the loop runs again) |
| 2.5 | Captures with Reduce Motion, `cap/20` to `cap/24` | 0 | No change between two captures on the root and on the pushed page: the loop does not run |
| All | Captures with Reduce Transparency (`cap/30`, `cap/31`), Increase Contrast (`cap/40`, `cap/41`), dark appearance (`cap/50` to `cap/52`) | 0 | Opaque cards with Reduce Transparency; a weaker aurora and outlined cards with Increase Contrast |

The captures used a temporary debug screen in the app, with a root, a pushed page, and a sheet from the new
design system API. It is not in the repository. The Lumen previews compile; nobody opened them in Xcode.

**Task 2.2 stays open** until the analysis lane passes. The cause of its failure is outside this change.

Limits of this slice:

- No screen outside the design system uses the new API. The five roots keep `NativeTileMix` and their track;
  `Lumen.tile` and `Lumen.track` are ready for the screen slices.
- With Reduce Motion, the light of a pushed page fades in over the reduced duration and the loop does not
  run. The system transition still moves the page. A cross-fade with no movement needs a decision on the
  navigation transition, in the detail page slice.
- A page finds a presentation above it through the tint dimming of the system. A sheet that does not dim the
  page below (background interaction enabled) does not stop the loop. An alert and a menu also stop it.
- The first try of the two glass forms put the glass in a background, and the glass container drew it above
  the text (`cap/03-detail-a.png`). The forms now apply the glass effect to the content.

### Other checks

| Command | Exit code | Result |
| --- | --- | --- |
| `./tools/lint.sh` | 0 | No finding |
| `./tools/test-ios.sh snapshot` | 0 | 34 of 34 tests passed, comparison mode |
| `MISE_XCODEGEN_VERSION=2.46.0 python3 tools/verify-project.py` | 0 | The project matches `project.yml` |
| `./tools/openspec.sh validate extend-surface-layers --strict --no-interactive` | 0 | The change is valid |

After the merge of `refs/heads/main` (`b79ec1a6`) into the branch: `./tools/lint.sh` 0;
`./tools/test-ios.sh unit VeyrandiShellTests` 0, 953 of 953 tests; `./tools/test-ios.sh snapshot` 0, 34 of 34
tests; the token gate 0; the project check 0; the OpenSpec validation 0. After the second merge (`3ffe4584`),
whose inputs for this change are the project file and the app build: the project check 0; `./tools/lint.sh` 0;
the focused tests of the first table 0, 13 of 13 tests; the OpenSpec validation 0.

Independent review: a static review of the patch found no blocker. Its two findings, a wrong comment about
padding and a wrong comment about `.secondary` in dark appearance, are corrected. Its doubt about the tile
color in dark appearance became a test expectation: the tile equals the card mix of its appearance.
