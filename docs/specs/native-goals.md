---
paths:
  - Sources/VeyrandiUI/Goals
  - Sources/VeyrandiUI/PlanningDrafts/NativePlanningDraftLifecycle.swift
  - Sources/VeyrandiApplication/Planning/NativeGoalRowFigure.swift
---
# native-goals Specification

## Purpose
Tell a person on iPhone and iPad how far each goal is, and let them set money aside for it in a few taps.

## Requirements

### Requirement: A goal row shows its progress
Each active goal row in Planning SHALL show the name, the percent of the target, a bar and the money set aside of the target, for example "€150.00 of €600.00". When the money set aside is an estimate, for example after a conversion, the amount and the percent SHALL start with "≈". When the progress is not complete, for example with money in another currency and no rate, the row SHALL show the name and the target, such as "Target €10,000.00". When amounts are hidden, the row SHALL show the name only, with each digit of the name as a dot.

#### Scenario: Money set aside for a goal
- **WHEN** 150.00 of a 600.00 goal is set aside
- **THEN** the row figure is 150.00 of 600.00 and 25%
- Test: `NativeGoalRowFigureTests.aGoalRowShowsTheMoneySetAsideOfItsTargetAndThePercent`

#### Scenario: A new goal
- **WHEN** nothing is set aside for a goal
- **THEN** the row figure is 0.00 and 0%
- Test: `NativeGoalRowFigureTests.aNewGoalRowStartsAtZero`

### Requirement: Money goes to a goal in four taps
From Planning, a person SHALL set money aside for a goal with four taps and the amount: the goal row, Set aside, Save and Done. The goal page SHALL show Set aside directly below the progress ring. The Set aside form SHALL open with the amount field ready for input (the form sets the focus half a second after the sheet appears, because a default focus does not reach a field in a presented form) and with the savings account of the goal, or Not set aside, as the source. The form MUST NOT show the space name, the currency row, the decimal separator, the check day or the time zone. Overfunded SHALL show only when the goal has more than its target. After a new goal is saved, the form SHALL offer "Set aside money now".

#### Scenario: Set aside from Planning
- **WHEN** the person opens a 300.00 goal from Planning, chooses Set aside, types 120, and chooses Save and Done
- **THEN** the goal row shows 40%
- Test: `NativePlanningFirstTests.testBudgetsComeFirstAndAGoalTakesFourTapsToSetMoneyAside`

### Requirement: Money set aside can be taken back
Each contribution that still has money SHALL open a menu with Free up and Reverse when the person taps its row. At an accessibility text size, the row SHALL put the amount below the date, with all lines on the leading side, and SHALL keep each amount whole on one line. The goal and Set aside forms SHALL close at Cancel with no question when nothing changed. The draft command SHALL be "Save draft" and SHALL stand on the leading side, away from Save.

#### Scenario: Cancel with no change
- **WHEN** the person opens Edit goal and chooses Cancel with no change
- **THEN** the form closes and asks nothing
- Test: `NativePlanningFirstTests.testUnchangedGoalEditClosesAtCancelWithNoQuestion`

#### Scenario: A contribution at the largest text size
- **WHEN** the person opens a goal with 3,000.00 set aside at the largest text size
- **THEN** the contribution row shows "€3,000.00" whole on one line
- Test: `NativeGoalTests.testSetAsideAmountStaysOnOneLineAtTheLargestTextSize`
