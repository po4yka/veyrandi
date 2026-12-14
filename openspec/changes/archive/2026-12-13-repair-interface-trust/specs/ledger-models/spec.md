## MODIFIED Requirements

### Requirement: Review summary sentence

The review SHALL open with one sentence. It SHALL count items neutrally unless all cards are selected, ready and unplanned with an account. For ready cards it SHALL name up to three items or the first two of a longer list, with selected amounts. It SHALL hide amounts in hidden mode and show one shared category chip only for a fully selected, visible batch except income. It SHALL report unresolved passages in a second sentence, "N not understood."

#### Scenario: Two expenses in one category

- **WHEN** coffee 4.50 and lunch 12.00 share Eating out
- **THEN** the sentence reads "Two expenses: coffee €4.50 and lunch €12.00, both Eating out."

#### Scenario: Many items in Russian

- **WHEN** five expenses are live and the language is Russian
- **THEN** the sentence reads "5 расходов: coffee, taxi и ещё 3."

#### Scenario: Review unresolved or planned items

- **WHEN** the amount needs a decision, no card is selected, no account is selected or a card is planned
- **THEN** the summary counts the items and unresolved passages without naming a completed transaction
