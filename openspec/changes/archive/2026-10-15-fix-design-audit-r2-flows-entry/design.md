# Design

## Context

Findings R2F-05, R2F-06, R2F-10, R2F-12 to R2F-19, R2F-25, and R2F-27 of the round 2 audit. Other lanes edit the same artifact in parallel, so each edit stays inside the code of these flows.

## Decisions

- The AI preview row is a control that opens a native menu of categories. The after value, the Result line, and the sentence follow the chosen target. An edit that equals the current category counts as a conflict, as before.
- The sentence chip is drawn by a shared helper. The sentence period sits outside the chip box in every sentence that ends with a chip.
- Prototype text ("in the app", "share sheet opens") is not allowed in the app layer. The export result says "File ready" with Share and Done.
- A fixture that stands for a failure state leaves the file list and shows in the review panel only.
- Short sheets keep content height. A sheet that DESIGN.md names as large keeps its large detent (the AI change preview is large by owner decision of 2026-10-04).

## Risks

Browser layout checks use the render harness (Chrome headless). Native behavior, VoiceOver, and device checks are not run.
