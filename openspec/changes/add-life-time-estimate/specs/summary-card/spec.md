## MODIFIED Requirements

### Requirement: Inline chip fit rule

A summary text SHALL contain at most one entity chip. When the Overview lead offers the period chip in life-time mode, it SHALL style the existing expense time in place. This numeric chip SHALL have no entity glyph, menu action, or separate accessibility stop. An entity chip SHALL name a category, an account, or a trip. The entity chip SHALL show a glyph and the name in the label color. A category glyph SHALL use the category color, and the capsule SHALL be tinted with the category color; the Uncategorized category, an account, and a trip SHALL use the label color for the glyph on the neutral fill. A category whose glyph is not bundled SHALL use the generic category glyph. The glyph SHALL scale with the text. The chip SHALL show its capsule only when the whole chip and the punctuation after it fit on one line; then the chip SHALL NOT break. When they do not fit, the chip SHALL show its glyph and words without the capsule, the glyph SHALL stay with the first word, and the line can break between the words of the name. The capsule SHALL NOT be taller than the text line. The chip SHALL NOT be a separate control.

#### Scenario: Uncategorized as the largest share

- **WHEN** Uncategorized has the largest expense, 752.50 EUR
- **THEN** the chip shows the Uncategorized glyph in the label color on the neutral fill
- **AND** the menu contains Open Uncategorized

#### Scenario: Account chip

- **WHEN** a summary sentence names the account Main card
- **THEN** the chip shows the account glyph in the label color on the neutral fill

#### Scenario: Short name

- **WHEN** the chip names Housing in the lead sheet on a 375 pt wide screen (335 pt content width) at the default text size
- **THEN** the chip shows its capsule on one line

#### Scenario: Punctuation stays with the capsule

- **WHEN** the Russian text "Больше всего — Жильё: 752,50 €." wraps so that the chip is at the end of a line
- **THEN** the colon stays on the same line as the capsule

#### Scenario: Long name on a narrow screen

- **WHEN** the chip names "Household, utilities and home insurance" with a 335 pt content width
- **THEN** the chip shows the glyph and the name without a capsule, and the name can wrap
- **AND** the amount after the name does not break

#### Scenario: Long name on a wide screen

- **WHEN** the same chip shows with a 400 pt content width (440 pt screen)
- **THEN** the chip shows its capsule on one line

#### Scenario: Accessibility text size

- **WHEN** the chip names Housing at the AX3 text size with a 335 pt content width
- **THEN** the chip keeps its capsule and can move to its own line

#### Scenario: Period chip beside a category

- **WHEN** the Overview lead displays the period chip with an expense total of 5 hours and Housing as the largest category
- **THEN** the expense slot contains one period chip for 5 hours and Housing keeps its entity chip
- **AND** the period chip adds no action and VoiceOver reads the period total once
