## ADDED Requirements

### Requirement: Mockup Ask AI answers state their provenance

The root HTML mockup SHALL end every Ask AI answer that holds a claim with one provenance line that names the number of records the claims were checked against, states when a claim was corrected, and names the route that answered. The line MUST be a status for assistive technology, MUST sit after the claims and before the Details control, and MUST keep its counts in hidden mode. Its checkmark MUST draw once when the answer first appears and stay static on later renders and under Reduce Motion. Rendering MUST NOT change the answer data or the retained history result.

#### Scenario: Presentation preserves the retained answer

- **WHEN** an answer is rendered, hidden, shown in another language, or restored from history
- **THEN** its retained result is unchanged
- **AND** rendering the same answer again keeps the provenance check static

#### Scenario: A checked answer on the device route

- **WHEN** a question completes on the device route with claims that pass the check
- **THEN** the footer reads "Checked against {count} · On this iPhone"
- **AND** the checkmark draws once, and a later render of the same answer shows it static

#### Scenario: A corrected answer on a cloud route

- **WHEN** a claim is corrected from the records and the route is a cloud recipient
- **THEN** the footer reads "Checked and corrected against {count} · {recipient}"

#### Scenario: No claim, hidden amounts, and Russian

- **WHEN** the scope holds no records or every claim is withheld
- **THEN** no footer is shown
- **WHEN** amounts are hidden
- **THEN** the footer keeps the count and the route
- **WHEN** the interface language is Russian
- **THEN** the footer and its count are Russian
