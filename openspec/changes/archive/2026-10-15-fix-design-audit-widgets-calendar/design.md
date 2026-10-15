# Design

## Context

The audit reviewers rendered all widget looks and privacy states and the whole calendar flow. Each finding keeps its reviewer ID (WC-01 to WC-30). The authority order is DESIGN.md, then `docs/design/AGENTS.md`, the design README files, and each handoff.

## Decisions

- Budget fixture: the root ledger is the source. Groceries 243.10 of 250, Eating out 168.40 of 120, Transport 96.22 of 30. The main budget is 507.72 of 400.00, Remaining −107.72. The widget therefore shows the over state for the main budget, as the Planning screen does. The Cash flow widget already holds these category values.
- Percents (owner decision 3): compact surfaces show whole percents with largest remainder (sum 100); full views show two decimals with largest remainder at 0.01 (sum 100.00); the spoken value equals the shown value; the detail shows the exact ratio.
- Estimates (owner decision 4): every estimated or converted figure carries "≈". The word "Estimate" appears once, in the hero caption, and its detail says why. Sentences do not repeat "estimated".
- Summary sentence (owner decision 5): "…went to Housing: €752.50" with a colon flush to the chip in EN; RU keeps its colon flush to the chip.
- Copy (owner decision 7): EN and RU sentence case; no em dash in EN; no "!"; no emoji.
- Coverage gaps WC-26 and WC-27 are added only if DESIGN.md defines the state. Otherwise they are declined in `evidence.md` with the reason.

## Scenarios and checks

Template tests run the real artifact script through `tools/tests/mockup_runtime.cjs`. They check generated content, labels, and events. They do not check layout. Layout-only defects are checked with the render harness before and after; the render file names are in `evidence.md`.

## Risks

Changing the Budget fixture changes every Budget surface (small, medium, large, Lock Screen, StandBy, Siri, accessible labels). Existing tests that name the old values are updated to the independently checked values; assertions are not weakened.
