## MODIFIED Requirements

### Requirement: Spectrum action

A tap on a group of the spectrum or on its label SHALL open the records of that category in the Analytics stack. A tap on the Uncategorized group SHALL open the records that have no category. A tap on the Other group SHALL open the Categories report, because Other has no records page. The spectrum SHALL keep no selection after the tap. A touch and hold, then a drag, SHALL move a focus from group to group and SHALL open no page. VoiceOver SHALL get one button for each group with the name, the amount, and the shown percent.

#### Scenario: Open a category

- **WHEN** the user taps the label of a category in the spectrum
- **THEN** the records of that category are shown in the Analytics stack

#### Scenario: Open the Other group

- **WHEN** the user taps the Other group of the spectrum or its label
- **THEN** the Categories report is shown in the Analytics stack

#### Scenario: Spoken value

- **WHEN** VoiceOver reads a group of the spectrum
- **THEN** it speaks the category name, the amount, and the percent that the label shows

### Requirement: Spectrum states

With hidden amounts, the spectrum SHALL show a neutral fan of equal groups with no color, no name, and no amount, and its geometry SHALL NOT use the amounts. With hidden amounts at an accessibility text size, the spectrum SHALL show neutral threads with no groups. With an incomplete total or a negative category, the spectrum SHALL show no fan and no percent. With an empty period, the spectrum SHALL show neutral threads and no labels. With Increase Contrast, a group SHALL be a solid band with no threads. At an accessibility text size, or when a group would rise at 45 degrees or more, a ranked list SHALL replace the fan.

#### Scenario: Hidden amounts

- **WHEN** Hide amounts is on
- **THEN** the spectrum shows equal neutral groups and one neutral track in the place of each label
- **AND** no category name, amount, or share is visible

#### Scenario: Hidden amounts at an accessibility text size

- **WHEN** Hide amounts is on and the text size is an accessibility size
- **THEN** the spectrum shows neutral threads with no groups, and the caption that amounts are hidden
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

#### Scenario: Steep fan

- **WHEN** the rows of the labels are so high that a group would rise at 45 degrees or more
- **THEN** a ranked list with one row and one bar for each group replaces the fan
