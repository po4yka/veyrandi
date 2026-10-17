## ADDED Requirements

### Requirement: Mockup review request opens with a data envelope

The Review request sheet of the root HTML mockup SHALL open with a data envelope before its detail groups: one sentence that names the number of records that go to the recipient and states that everything else stays on the iPhone, a two-column ledger of the Sent and Not sent names with their counts, and one neutral track with an ink fill for the share of data kinds that are sent. The envelope MUST keep names and counts in hidden mode and MUST use no gradient.

#### Scenario: A cloud route review

- **WHEN** a question on a cloud route opens the review
- **THEN** the envelope sentence names the record count and the recipient
- **AND** the Sent column lists the sent names and the Not sent column lists every excluded name with its count
- **AND** the track's fill is the sent share of all listed kinds
- **AND** the detail groups follow the envelope in their existing order

#### Scenario: Hidden amounts and Russian

- **WHEN** amounts are hidden
- **THEN** the envelope keeps its names and counts
- **WHEN** the interface language is Russian
- **THEN** the sentence and the column headers are Russian
