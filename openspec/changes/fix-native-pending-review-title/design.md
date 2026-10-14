## Context

The actual installed-app PNG `.local-output/native-inventory/b/retained-quote-failure-last.png` shows a clipped large navigation title. HEAD retains the exact copy “Review unfinished changes”. The native review detail has no explicit title display mode.

Read DESIGN.md navigation and semantic type rules and `docs/design/mockups/root-screens.handoff.md` at the baseline in `base.txt`; the handoff maps review overlays to native sheets. The screenshot, rather than mockup geometry, is the observed failing boundary.

## Decisions

Use native `toolbarTitleDisplayMode(.inline)` on the retained detail. Do not change the text, add a fixed font, reduce its scale or reconstruct any reviewed command. Reuse the existing full-phrase Vision reading helper. The native test must require one exact title, its complete bounds inside both the navigation bar and window, and exact full pixel OCR. Accessibility's full label alone is insufficient.

## Validation

The original screenshot is an observed visual red; child inspection confirms the visible ellipsis. Add the same expected phrase to the real failed-goal-save/relaunch journey, with a reusable helper for Root's retained-quote journey. Root must run and inspect the fixed installed screen before green acceptance. Portable source lint does not prove iOS rendering. If inline mode still truncates, leave the native regression failing and report the remaining width defect.

## Non-goals

No copy rewrite, operation identity change, recovery-state redesign or complete Dynamic Type/iPad acceptance.
