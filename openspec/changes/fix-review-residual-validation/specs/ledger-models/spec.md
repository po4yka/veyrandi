## MODIFIED Requirements

### Requirement: Consistent reconciliation record
A reconciliation SHALL always use the financial date. Its basis SHALL NOT take a date basis input until another basis is supported. An adjustment reference SHALL be accepted only when the statement and ledger values differ.

#### Scenario: Zero difference with an adjustment
- **WHEN** a reconciliation with equal statement and ledger values names an adjustment event
- **THEN** construction fails with an invalid value error

#### Scenario: Other date basis
- **WHEN** a book reconciles a statement at a cutoff
- **THEN** the ledger value is the balance by financial date at that cutoff
- **AND** the reconciliation basis offers no way to name another date basis

## ADDED Requirements

### Requirement: Accepted event annotations
The annotations of an event accepted from a reviewed draft SHALL carry the draft review note. Report exclusion SHALL be on when the draft review sets it or when the matched classification rule action sets it. An explicit exclusion from either source wins, and no source can turn exclusion off for the other.

#### Scenario: Draft review excludes
- **WHEN** a draft review sets report exclusion and the matched rule does not
- **THEN** the accepted annotations are excluded from reports

#### Scenario: Rule excludes
- **WHEN** a draft review does not set report exclusion and the matched rule action does
- **THEN** the accepted annotations are excluded from reports

#### Scenario: Neither excludes
- **WHEN** neither the draft review nor the matched rule sets report exclusion
- **THEN** the accepted annotations are not excluded and carry the note
