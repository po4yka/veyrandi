## ADDED Requirements

### Requirement: Mockup Ask AI answers cite claims with chips and keep the share strip in Evidence

The root HTML mockup SHALL end each shown claim of an Ask AI answer with a
citation chip in the restrained sticker style, and the answer card MUST NOT open
with the category share strip. The chip text MUST be the citation number and its
accessible name MUST be "Evidence: " followed by the claim text. The category
claim MUST take the identity color of its category and every other claim MUST
take the neutral tone.

#### Scenario: The card leads with its sentences

- **WHEN** an answer with a total claim and a category claim is shown
- **THEN** the answer card holds no share strip and no strip caption
- **AND** the Evidence sheet of the category claim starts with the strip and its caption, above its source rows
- **AND** the Evidence sheet of the total claim holds no strip

#### Scenario: Citations are chips with a number and a tone

- **WHEN** the answer is shown
- **THEN** each citation is a button with a sticker chip whose text is its number
- **AND** the category claim chip uses the color of its category, and the total claim chip uses the neutral tone
- **AND** the accessible name of each citation is "Evidence: " followed by its claim text

### Requirement: Mockup Ask AI citation rows and Evidence sheet

A tap on the chip SHALL open the top three source rows of its claim under the
claim, with a "Show all {count}" button that opens the Evidence sheet, and a
second tap SHALL close them. The share strip and its caption MUST lead the
Evidence sheet of the category claim and MUST NOT appear in the Evidence sheet
of another claim. The open state MUST NOT be stored in the answer result and
MUST reset when a new answer arrives. Hidden mode MUST show no strip, no chip,
and no rows.

#### Scenario: A tap opens the source rows inline

- **WHEN** a person taps the citation of a claim
- **THEN** the top three source rows of that claim appear under it, with "Show all {count}", and the other claims stay closed
- **WHEN** the person taps "Show all {count}"
- **THEN** the Evidence sheet of the claim opens, and closing it returns focus to "Show all {count}"
- **WHEN** the person taps the citation again
- **THEN** the rows close and the chip keeps focus

#### Scenario: A new answer, hidden amounts, and Russian

- **WHEN** a new answer arrives
- **THEN** every citation is closed, and the retained answer holds no open state
- **WHEN** amounts are hidden
- **THEN** the card shows no strip, no chip, and no rows
- **WHEN** the interface language is Russian
- **THEN** the accessible name, the Show all button, and the rows are Russian
