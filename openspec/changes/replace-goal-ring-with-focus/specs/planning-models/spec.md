# Spec Delta

## ADDED Requirements

### Requirement: Goal mark on the goal detail

Goal detail SHALL show the funded share of a goal with complete progress as the goal mark in its large form: 24 threads that a lens gathers to one target point, in the palette tint, with the compact percent that the Overview tile shows for the same goal. Hidden presentation SHALL conceal the funded share and the reached state in the mark, in visible text, and in accessibility text.

#### Scenario: Goal below its target
- **WHEN** goal detail opens for a goal funded to EUR 1840 of EUR 2000
- **THEN** the mark shows 92 percent, the light stops 10 points or more before the target point and never shows more than the funded share, and the target point is an empty ring
- **AND** the mark is one accessibility element whose value is the spoken percent

#### Scenario: Reached goal on a later view
- **WHEN** goal detail opens for a goal that is funded to its target, or a rate change, a sync, or an import makes it reached
- **THEN** the light is on the whole way, the target point is full, and a check with the word for the reached state replaces the percent
- **AND** no film and no haptic play

#### Scenario: Hidden amounts on the goal detail
- **WHEN** Hide amounts is on
- **THEN** the mark shows no light and an empty target point for each funded share
- **AND** no visible text and no accessibility text states the percent or the reached state

#### Scenario: Incomplete progress
- **WHEN** the source inputs of the goal are incomplete
- **THEN** goal detail shows no mark

### Requirement: Goal reached moment

Goal detail SHALL play the moment "goal reached" one time when the goal was below its target as the funding surface opened and is at its target as that surface closes. The moment SHALL leave no film, no light on the edge of the card, and no other layer after its pass.

#### Scenario: Own funding reaches the target
- **GIVEN** goal detail shows a goal below its target
- **WHEN** the person assigns cash that reaches the target and closes the funding surface
- **THEN** goal detail scrolls to the goal card, the light goes the last part of the way to the target point, the check replaces the percent, and a success haptic plays
- **AND** one film pass of 1.5 seconds in the colors of the neutral light crosses the mark and the edge of the goal card from the target point

#### Scenario: Reduce Motion
- **WHEN** the same funding reaches the target with Reduce Motion on
- **THEN** the reached state shows at once with the haptic, and no film plays

#### Scenario: No film pass
- **WHEN** the same funding reaches the target with Dim Flashing Lights, Increase Contrast, Low Power Mode, or a serious thermal state
- **THEN** the light and the check move, and no film pass plays

#### Scenario: Funding that does not reach the target
- **WHEN** the person assigns cash and the goal stays below its target
- **THEN** the light moves to the new funded share and no moment plays
