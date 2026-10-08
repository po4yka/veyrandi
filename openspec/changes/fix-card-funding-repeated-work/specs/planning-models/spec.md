## MODIFIED Requirements

### Requirement: Card funding capture
The captured context of a card read SHALL include the target and period of each allocation, the kind and allocation of each funding use, and each consumption conversion, as named values. It SHALL capture all input records of the read, the events included, in one pass, with one input for each record in the canonical order of the context.

#### Scenario: Different use kind
- **WHEN** two reads hold uses with equal ids, revisions and amounts but different kinds
- **THEN** their captured contexts differ

#### Scenario: Card with two thousand links
- **WHEN** a card has 2000 purchase links of 0.01 USD, each on its own purchase of 1 USD, and one more purchase link of 0.01 USD is accepted
- **THEN** the read has 2001 links
- **AND** the card summary has a reserve of 20.01 USD, a debt of 40 USD, an unreserved debt of 19.99 USD, no funding shortage and no gaps
- **AND** its context has 12014 inputs, one for each captured record, in the canonical order of the context

## ADDED Requirements

### Requirement: Card funding coverage with one conversion per link
Card funding validation SHALL convert each link amount once for each coverage check of its actual and SHALL use that one value for the actual total and the card total. The coverage results and errors MUST equal those of a conversion for each total.

#### Scenario: One purchase paid by two cards
- **WHEN** a purchase of 100 USD is paid 60 USD by the first card and 40 USD by the second card, and links reserve 30 USD and 30 USD for the first card and 40 USD for the second card
- **THEN** the summary of the first card has a reserve of 60 USD
- **AND** a request for 0.01 USD more for the first card fails with the card actual reserve coverage error
- **AND** when the purchase moves 50 USD on each card, the summary of the first card fails with the card actual reserve coverage error

#### Scenario: Purchase cap across two cards
- **WHEN** 30 USD of the same purchase is consumed directly and links reserve 30 USD for the first card and 40 USD for the second card
- **THEN** a request for 0.01 USD more for the first card fails with the card actual reserve coverage error, although the first card holds only 30 USD of its 60 USD
