# Evidence

The mockup tests use the pinned browser. The Simulator measurements use a dedicated device created for this change and deleted at the end. TDD does not apply to the Simulator measurement; the token tests and gates cover the generated output.

## Task 1: native tab item (R2S-10)

- Red: `PYTHONPATH=.:tools/tests python3 -m unittest test_mockup_tab_bar test_mockup_design_audit_r2_system.SelectedTabCueTests`: 4 failures (selected label 600, `sf-heavy` class, stroke width differs).
- Green: the same command, then with `test_root_mockup_signature`: 172 tests OK. The Overview lens right edge is now 108.3 pt (native 109.6), so the tab bar test delta is 1.5 pt.
- R2S-10 is decided by the iOS 27 check: the selected item has the lens and the tint only.

## Task 2: Graphite light selected tab label (R3N-01)

Setup: `./tools/build.sh` from this worktree (unsigned Simulator build, `.local-output/DerivedData`); a new device "Veyrandi tab tint" (iPhone 17, iOS 27.0); launch with `-AppleLanguages (en) -AppleLocale en_US_POSIX -native-test-store <uuid> -native-test-auth authenticated`; the account created with Maestro (ids `native.setup.*`); the `appearance` row (`{"format":"veyrandi-appearance","mode":"system","palette":"graphite","revision":1}`) written into that isolated store's `appearance.sqlite` with `sqlite3` (app stopped), then a relaunch. The OS appearance was set with `xcrun simctl ui <device> appearance light|dark`; screenshots with `xcrun simctl io <device> screenshot`. The selected label and symbol ink is the modal non-lens color of the selected item; the ratio is WCAG against the modal lens color of the same region.

| Run | Token (light) | Rendered label | Lens | Ratio |
| --- | --- | --- | --- | --- |
| Earlier check (main) | `#5B5B5B` | `#737274` | `#E5E4EA` | 3.79 |
| Build 1 | `#484848` | `#5C5C5E` | `#E5E4EA` | 5.28 |
| Build 2 (final) | `#4D4D4D` | `#626264` | `#E5E4EA` | 4.82 |

The render is about 1.21 times the token plus 5 (per channel) for these grays, so `#4D4D4D` was predicted and confirmed. Between builds, a catalog compiled with `actool` from the candidate value was swapped into the installed bundle to calibrate; the final value was then rebuilt and measured from a real build (Build 2).

Final check on the Build 2 app, all four appearances (selected label, same method):

| Palette and mode | Rendered label | Lens | Ratio |
| --- | --- | --- | --- |
| Graphite light | `#626264` | `#E5E4EA` | 4.82 |
| Graphite dark | `#949494` | `#0A0A0A` | 6.53 |
| Slate light | `#335371` | `#E5E4EA` | 6.35 |
| Slate dark | `#98BCDB` | `#0A0A0A` | 9.95 |

Screenshots: `scratchpad/r3-tab/real-{graphite,slate}-{light,dark}.png` (session scratchpad), `g48-light.png`, `g4d-light.png`. The device was shut down and deleted.

Gates: `python3 tools/color_tokens.py --check --gate` exit 0; `token-matrix.py --gate --fail-only` on the five mockups and the index: 0 failures; `test_design_md_colors`, `test_color_tokens`, `test_token_matrix`, `test_design_index_palette`, `test_mockup_color_followups`: 80 tests OK; `python3 tools/verify-skills.py` passes after the `skills-lock.json` refresh (file `references/visual-system.md` and the tree hash of `ios-html-mockup`).
