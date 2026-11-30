# Spec Delta

## REMOVED Requirements

### Requirement: Native Overview period and charts

**Reason**: The owner replaced the progress ring of a goal with the goal mark on 2026-11-29, so the scenario "Goal ring keeps incomplete progress visibly open" has no subject. A modified requirement cannot drop a scenario.

**Migration**: The period rule and its scenario continue with no change in "Native Overview period scope". The rule that keeps incomplete progress open continues for the goal mark in "Goal tile mark of the native Overview".

## ADDED Requirements

### Requirement: Native Overview period scope

One month control SHALL drive Cash flow, Categories, the last week in that
period and the selected month's Net worth change. Independently scoped blocks
SHALL state their own dates. Overview SHALL begin in the current month and Over
time and remember later mode choices.

#### Scenario: Week at month boundary
- **WHEN** the selected month ends inside a week
- **THEN** Week and Top spending use that last week with the selected week-start policy and compare only the same covered days of the preceding week

### Requirement: Goal tile mark of the native Overview

The goal tile of the native Overview SHALL show the first goal with the compact goal mark: ten threads that a lens gathers to one target point, across the tile, with the caption and the percent in one row below the mark. The mark SHALL have no loop: it moves only with the entrance of the tile and with a change of the funded share.

#### Scenario: Goal mark keeps incomplete progress visibly open
- **GIVEN** a goal funded to EUR 996 of EUR 1000, displayed as 99 percent in the compact tile
- **WHEN** its goal mark has a way of 134 points from its start to its target point
- **THEN** the light on the threads stops 8 points or more before the target point, and the target point is an empty ring
- **AND** the light never shows more than the funded share, only an actually reached target fills the target point, and ordinary 60 percent progress retains its proportion
- **AND** an invalid or nonfinite share draws no light, while exact financial text and accessibility values remain unchanged

#### Scenario: Reached and over-funded goal in the tile
- **WHEN** the first goal is funded to its target or above it
- **THEN** the light is on the whole way, the target point is full, and the caption states that the goal is reached
- **AND** the percent states the exact compact value, also above 100 percent

#### Scenario: Hidden amounts in the tile
- **WHEN** Hide amounts is on
- **THEN** the mark shows no light and an empty target point for each funded share
- **AND** the tile shows no percent and no caption

#### Scenario: The mark is still at rest
- **WHEN** the Overview root is on screen and no data changes
- **THEN** the goal mark draws one time and no timeline drives it

#### Scenario: Reduce Motion in the tile
- **WHEN** the tile enters or the funded share changes with Reduce Motion on
- **THEN** the mark shows the final state at once
