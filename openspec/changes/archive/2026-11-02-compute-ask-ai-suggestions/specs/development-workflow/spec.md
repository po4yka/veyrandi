## ADDED Requirements

### Requirement: Mockup Ask AI suggestions come from the scope

The idle Ask AI page of the root HTML mockup SHALL offer three questions computed from the facts of the current scope, each in the summary sentence style with its figure and, where a category is named, one category chip, grouped directly above the composer. The questions MUST show only on an empty conversation, MUST drop their figures in hidden mode, and MUST start a request with their plain sentence as the question. The change request row remains below them.

#### Scenario: The questions follow the scope

- **WHEN** the page opens with the month scope and a week over week comparison exists
- **THEN** the second question names the category with the largest change and its amount
- **AND** the third question names the monthly subscription cost
- **WHEN** the scope is a week and no comparison exists
- **THEN** the second question names the largest category of the scope instead

#### Scenario: A question starts a run

- **WHEN** a person selects a computed question
- **THEN** the question bubble holds that sentence and the run proceeds as any question
- **AND** the group of questions is no longer shown

#### Scenario: Hidden mode and Russian

- **WHEN** amounts are hidden
- **THEN** every question keeps its words and shows no figure
- **WHEN** the interface language is Russian
- **THEN** the questions are Russian sentences
