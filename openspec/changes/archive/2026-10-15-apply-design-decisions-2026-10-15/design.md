# Design

## Context

Round 2 of the design audit starts from current main with owner decisions 8 to 13 of 2026-10-15. The decisions are quoted in the lane brief; DESIGN.md wins over a mockup when they disagree.

## Decisions

- Qualifier (12): one string, "Shown in money terms", for both the work-time figure (DESIGN.md section 7) and the purchase work-hours figure. RU uses the same sense. The old owner decisions of 2026-10-04 are marked replaced in the decision log, not deleted.
- Planned rows (13): a caption above the list replaces the repeated suffix on each row. The caption belongs to the list, the accessible label of the row keeps "planned, not paid". Taste decision MA-3 of 2026-10-12 is marked superseded.
- iPad account page (11): two panes at about 1100 pt and wider. The chart width comes from the existing helper `ipdChartW()` or `ipdChartWOr()`, so the page adds no new width source.
- Card height (9): the height animates with the settle curve and no overshoot; under Reduce Motion it changes at once. A CSS transition on a measured height is the simplest way in the mockup.
- Row menu (10): the contract fixes no row height because iOS sets it for the native Menu; the mockup draws the 42 pt measured in the iOS 27.0 probe, and the render audit small-target report on those rows is accepted as native.
- Widget catalog (8): a tile of a tracked service reads "Added" and opens the subscription; the widgets mockup is checked first and changed only if it differs.
- Sentence length: each sentence over 25 words is split or shortened, meaning unchanged. Text that a test or an owner decision quotes stays exact, or the test and its source change in the same commit.

## Risks

The two shared mockups change in parallel in another lane; edits stay local. Production TDD is not applicable to the offline artifacts; Node VM tests and renders give the evidence. Native and VoiceOver checks are not run.
