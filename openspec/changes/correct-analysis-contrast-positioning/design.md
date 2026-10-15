# Design

## Context

The public boundary is `NativeAnalysisContrastTests` on the installed app. The Russian test also selects AX5. The current helper makes up to eight whole-app swipes, chooses direction from the target top edge, and requires its full frame inside the window inset by 100 points. The failing full-gate result has not yet supplied readable attachments.

## Goals / Non-Goals

**Goals:** Preserve a real complete-text contrast measurement and diagnose any positioning failure from the actual Simulator run.

**Non-Goals:** Product layout changes, palette changes, screenshot baselines, relaxed geometry or contrast assertions, extra test retries, and changes to Simulator or browser capacity.

## Decisions

First add diagnostic attachments around the unchanged helper. Run the original Russian AX5 method once on the released dedicated iPhone 17. Keep each original swipe, loop bound and assertion unchanged for that run. Compare the actual screenshot, target frame and scroll hierarchy before selecting a correction. If the evidence proves a fixture positioning defect, correct only bounded scrolling and verify the same Russian method plus the English method. If evidence implicates production layout, report it before changing scope.

The fixture runs on the main actor and uses synthetic financial data. The shared full-gate Simulator remains untouched. No storage schema or compatibility work applies.

## Risks / Trade-offs

Diagnostic snapshots add observation overhead; they do not change the scroll policy. A green diagnostic run alone cannot identify the original cause. Retain that limitation and request the original full-gate capture if the failure does not reproduce.
