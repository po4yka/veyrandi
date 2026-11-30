# Spec Delta

## ADDED Requirements

### Requirement: Spectrum on the Analytics root

The lead of the Analytics root SHALL show the spectrum below the expense figure when the report has an expense category. The spectrum SHALL draw 24 threads that divide into one group for each of the four largest categories and Other, from the grouping that the category strip and the Flow chart use. Each group SHALL end at a label with the name, the amount, and a whole percent. The whole percents SHALL add up to 100. Each category with an amount SHALL have one thread or more.

#### Scenario: Five groups

- **WHEN** the Analytics root shows a period with more than five expense categories
- **THEN** the spectrum shows the four largest categories and Other, in the order of the category strip
- **AND** each label shows its amount and a whole percent, and the percents add up to 100

#### Scenario: One category

- **WHEN** the period has one expense category
- **THEN** the spectrum shows one level group of 24 threads with one label

#### Scenario: Small category

- **WHEN** a category has less than one part in 24 of the expense
- **THEN** its group has one thread

### Requirement: Spectrum action

A tap on a group of the spectrum or on its label SHALL open the records of that category in the Analytics stack. The spectrum SHALL keep no selection after the tap. A touch and hold, then a drag, SHALL move a focus from group to group and SHALL open no page. VoiceOver SHALL get one button for each group with the name, the amount, and the shown percent.

#### Scenario: Open a category

- **WHEN** the user taps the label of a category in the spectrum
- **THEN** the records of that category are shown in the Analytics stack

#### Scenario: Spoken value

- **WHEN** VoiceOver reads a group of the spectrum
- **THEN** it speaks the category name, the amount, and the percent that the label shows

### Requirement: Spectrum states

With hidden amounts, the spectrum SHALL show a neutral fan of equal groups with no color, no name, and no amount, and its geometry SHALL NOT use the amounts. With an incomplete total or a negative category, the spectrum SHALL show no fan and no percent. With an empty period, the spectrum SHALL show neutral threads and no labels. With Increase Contrast, a group SHALL be a solid band with no threads. At an accessibility text size, a ranked list SHALL replace the fan.

#### Scenario: Hidden amounts

- **WHEN** Hide amounts is on
- **THEN** the spectrum shows equal neutral groups and one neutral track in the place of each label
- **AND** no category name, amount, or share is visible

#### Scenario: Incomplete total

- **WHEN** an amount of a category cannot be calculated
- **THEN** the spectrum shows dashed neutral threads, the known amounts with no percent, and the word Incomplete

#### Scenario: Negative category

- **WHEN** a category has a negative amount
- **THEN** the spectrum shows neutral threads and a ranked list with signed amounts and no percent

#### Scenario: Accessibility text size

- **WHEN** the text size is an accessibility size
- **THEN** a ranked list with one row and one bar for each group replaces the fan

### Requirement: Spectrum motion

The spectrum SHALL have one loop: a front of light for each group. The loop SHALL stop when the spectrum is off screen, the scene is not active, Reduce Motion is on, Low Power Mode is on, or the thermal state is serious or more. No other mark of the Analytics root SHALL move in a loop. A period change SHALL move the threads to the new groups with no pass through zero, and with Reduce Motion it SHALL be a fade.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on
- **THEN** the spectrum shows its static form with no light

#### Scenario: Period change

- **WHEN** the user selects another period
- **THEN** the threads move to their new groups and the labels change to the new categories
