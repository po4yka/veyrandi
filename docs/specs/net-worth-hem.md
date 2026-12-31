---
paths:
  - Sources/VeyrandiUI/DesignSystem/LumenHem.swift
  - Sources/VeyrandiPresentation/Charts/LumenHemMath.swift
  - Sources/VeyrandiPresentation/Charts/LumenHemScene.swift
  - Sources/VeyrandiPresentation/Charts/LumenHemMark.swift
  - Sources/VeyrandiUI/NetWorth
  - Sources/VeyrandiUI/Destinations/CapitalRoot.swift
---
# net-worth-hem Specification

## Purpose
The hem is the mark of the net worth history on the Capital root and on the net worth page of Overview. This specification states what the hem shows for each snapshot, its line, its range, its selection, its motion, its hidden form, its accessibility, and what the Capital lead and the light of the Capital root do with it.

The two apps use the same snapshot conversion, scale, rays, gaps and line. The Mac uses the pointer, a table and the keyboard for selection. The touch and root behavior below apply to iPhone and iPad. See [Mac interface](mac-interface.md) for desktop interaction.

## Requirements

### Requirement: The hem shows the net worth history

With three or more complete snapshots, the net worth history SHALL show the hem. Each snapshot of the selected range SHALL have one vertical. On one scale, the length above the zero line SHALL be the assets and the length below the zero line SHALL be the liabilities. The part between the zero line and the net worth SHALL be a neutral fill of the ink color, which is stronger at the net worth, with no color of a mood and no glow. With fewer than three complete snapshots the two-point comparison SHALL show.

#### Scenario: Positive net worth

- **WHEN** a snapshot has assets of 34600 and liabilities of 6500
- **THEN** the filled part goes from the zero line up to 28100 in the neutral ink
- **AND** a part with no light of the length of 6500 shows above it and below the zero line

#### Scenario: Negative net worth

- **WHEN** a snapshot has assets of 4400 and liabilities of 7900
- **THEN** the filled part hangs from the zero line down to -3500 in the same neutral ink

#### Scenario: Net worth with unknown sides

- **WHEN** a snapshot has a net worth, and its assets and liabilities are not known
- **THEN** the lit part and the net worth line show for that snapshot
- **AND** a dashed vertical shows above and below the lit part, and no part states an amount of assets or liabilities

#### Scenario: Fewer than three snapshots

- **WHEN** the history has two complete snapshots
- **THEN** the two-point comparison shows and no hem shows

### Requirement: The net worth line is the trend line

The net worth line SHALL follow the trend-line rule: the current period has the palette mark, a heavier stroke, and an end dot. The earlier periods SHALL be neutral in light and dark appearance. The current period and its end dot SHALL be the only parts of the hem with a color. A snapshot with no net worth SHALL break the line and the light, and SHALL have a dashed vertical.

#### Scenario: Incomplete snapshot

- **WHEN** the snapshot of one month has no net worth
- **THEN** the line and the lit sheet stop before that month and start again after it
- **AND** that month shows a dashed vertical

### Requirement: Range of the hem

The range control SHALL select the snapshots of the hem. The scale SHALL use only the snapshots of the selected range. On a change of range each ray SHALL move from its old place and scale to its new ones, and no ray SHALL pass through zero. With Reduce Motion the new range SHALL show at once. With more than 40 snapshots the parts with no light SHALL be 1 pt lines.

#### Scenario: Change of range

- **WHEN** the person changes the range from All to 3 months
- **THEN** the three newest rays move to the full width and the scale changes to their values

#### Scenario: Reverse a range change

- **WHEN** the person selects All before the move to 3 months ends
- **THEN** each ray continues from its displayed position and height
- **AND** the readout switches to All at once

### Requirement: Selection on the hem

A tap or a press SHALL select the nearest complete snapshot, and a drag after the press SHALL move the selection. The drag SHALL NOT start the back swipe of a pushed page. The selection SHALL show the glass marker on the net worth line, the lit part of that ray as a dotted guide, and a readout with the date, the net worth, the assets, and the liabilities. A tap on the selected snapshot SHALL clear the selection. With hidden amounts a tap SHALL select nothing, and a press and a drag SHALL show no marker and no readout.

#### Scenario: Select a snapshot

- **WHEN** the person taps the fourth of twelve snapshots
- **THEN** the marker shows on the net worth line of that snapshot
- **AND** the readout shows its date and its three amounts

### Requirement: The Capital page under the finger

On the Capital root, while a press holds the hem, the complete page SHALL show the snapshot under the finger: the net worth, the assets, the liabilities, and each account, investment, other asset, and debt with its value on that date. The date SHALL stand where "As of" stands. The step SHALL be one complete snapshot, which is a month end; the page SHALL NOT show a value between two snapshots. A saved snapshot holds totals only, so on its month the page SHALL show today; a tap shows it in the readout. A row that the read values but has no value on that date SHALL say "No value on" and the date, except with hidden amounts; an account with no balance on that date SHALL say "Unavailable". When the finger lifts, at any moment, the page SHALL show today and the selection SHALL clear. A tap SHALL select a snapshot for the readout only and SHALL NOT change the page.

While the page shows a past date, a row SHALL NOT open its page, the Capital commands of the More menu SHALL NOT show, Portfolio review SHALL NOT show, and a debt SHALL NOT show its next payment. The content above the hem SHALL keep its height, so the hem does not move under the finger. While the press holds, the readout SHALL keep its one line and the selection actions under the hem SHALL NOT show, because the page shows the values; so the hem and the rows keep their place when the press starts and ends. Each move SHALL only choose a value that the root read already has: the read keeps the rows of each month end that it calculates for the hem. With hidden amounts the date SHALL change and every amount SHALL stay hidden. With Reduce Motion the page SHALL change in steps with no spring. The adjustable action and the left and right arrow keys SHALL step the page date too; a step to the newest snapshot, or the Escape key, SHALL show today. After a step, a tap on another snapshot, or a range or history that no longer covers the page date, SHALL show today.

#### Scenario: Hold the hem on an earlier month

- **WHEN** the person holds the hem on the snapshot of 31 October
- **THEN** the lead shows "Net worth · 31 Oct" and the net worth, the assets, and the liabilities of that date
- **AND** each row shows its value of 31 October, and no row opens a page

#### Scenario: Lift the finger

- **WHEN** the person lifts the finger
- **THEN** the page shows the values of today, "As of" and today's date, and no selection

#### Scenario: Hold the hem with hidden amounts

- **WHEN** amounts are hidden and the person holds the hem on an earlier snapshot
- **THEN** the lead shows that date, and the hem shows no marker and the page shows no amount

### Requirement: Motion of the hem

At rest the hem SHALL NOT move: it has no loop and no running light. The hem SHALL move only on a change of range and on a selection. The speed of a scroll SHALL NOT move the hem. On the Capital root the lead SHALL fall back as it leaves the top of the screen.

#### Scenario: At rest

- **WHEN** the hem is on screen and the person does not touch it
- **THEN** two captures at different times are the same

### Requirement: Hidden amounts on the hem

With hidden amounts the hem SHALL show tracks of one height and a rule at the foot, with no line, no marker, no light, and no amount. The tracks SHALL be the same for a complete and for an incomplete snapshot. The light of the Capital root SHALL take the neutral mood.

#### Scenario: Hidden amounts

- **WHEN** the person hides amounts
- **THEN** the mark shows tracks of one height and does not show a ratio of the liabilities to the assets

### Requirement: Accessibility of the hem

The hem SHALL be one accessibility element with the label of the chart. Its value SHALL speak the date, the net worth, the assets, and the liabilities of the selected snapshot, or of the newest snapshot with no selection. An adjustable action SHALL move the selection by one snapshot. With Increase Contrast the rays SHALL be heavier, the lower parts SHALL have a square end, and no glow SHALL show. In a right-to-left layout the newest snapshot SHALL be at the left.

#### Scenario: VoiceOver reads the newest snapshot

- **WHEN** VoiceOver focuses the hem with no selection
- **THEN** it speaks the date and the amounts of the newest snapshot

### Requirement: The Capital lead has no balance bar

The Capital lead SHALL NOT show the balance bar. The Capital root SHALL have the neutral page with no light, and the sign of the net worth SHALL show in the figure and in the hem only.

#### Scenario: Negative net worth on the Capital root

- **WHEN** the net worth is negative and amounts are not hidden
- **THEN** the page of the Capital root is the neutral page, and the hem hangs below the zero line
