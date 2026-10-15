## ADDED Requirements

### Requirement: Entry creation waits for readable retained drafts
Native entry SHALL block manual creation, amount-first opening, full-form opening, and Repeat recent after its retained draft family read fails. A successful write of a new draft SHALL NOT clear that read failure. Only a successful retained-family retry SHALL enable those new-entry paths. Existing exact retained inputs and accepted financial state SHALL stay unchanged.

#### Scenario: Failed family read cannot be bypassed by an entry mode
- **WHEN** the retained draft family is unreadable but new-ID writes remain available
- **THEN** each new-entry mode leaves the form closed and creates no draft
- **AND** the recovery error stays visible until a successful read retry

#### Scenario: Recent accepted operation cannot bypass failed draft recovery
- **WHEN** the family read fails and the user selects Repeat recent
- **THEN** no replacement draft is created and the accepted original operation stays unchanged
- **AND** after a successful retry the same operation can populate an unprepared review draft

#### Scenario: Defaults read failure keeps manual entry available
- **WHEN** entry defaults are unreadable but the retained draft family is readable
- **THEN** manual entry remains available without an inferred account selection
