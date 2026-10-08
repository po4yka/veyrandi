## MODIFIED Requirements

### Requirement: Single-direction coverage components
An active paid coverage link SHALL reference an actual component whose movements all have the sign that matches the obligation direction: outflow for a payable obligation and inflow for a receivable obligation. A balanced `debtPrincipal` or `transferPrincipal` component, whose movements net to zero in every currency, SHALL be judged on its movements outside credit accounts. The movements on credit accounts are the counter side of such a component and MUST NOT count for the direction. After this exclusion at least one movement MUST remain, and all remaining movements MUST have the sign of the obligation direction. Any other component with movements of both signs, such as an own-account transfer without a credit account or an unbalanced mixed component, MUST be rejected as an invalid coverage direction. Planning validation and the forecast run SHALL apply this same rule, so one coverage link has the same direction verdict in both.

#### Scenario: Balanced debt principal component
- **WHEN** an active coverage link references a `debtPrincipal` component with cash -40 and credit card +40 for a payable obligation
- **THEN** planning validation accepts it

#### Scenario: Card repayment does not cover a receivable
- **WHEN** the same component backs a receivable obligation
- **THEN** planning validation fails with an invalid value for the coverage actual direction

#### Scenario: Balanced receipt covers a receivable
- **WHEN** a `debtPrincipal` component has cash +40 and a credit account -40 and backs a receivable obligation
- **THEN** planning validation accepts it, and it fails for a payable obligation

#### Scenario: Own-account transfer
- **WHEN** a `transferPrincipal` component moves 40 between two cash accounts and backs a payable obligation
- **THEN** planning validation fails with an invalid value for the coverage actual direction

#### Scenario: Matching direction
- **WHEN** an active coverage link references an outflow component for a payable obligation
- **THEN** planning validation accepts it

#### Scenario: Forecast run uses the planning rule
- **WHEN** a forecast read built from a ledger holds a `debtPrincipal` or `transferPrincipal` card repayment (cash -40, credit card +40) that backs a payable obligation
- **THEN** the forecast run accepts the coverage, and it fails with an invalid value for the coverage actual direction when the component backs a receivable obligation
- **AND** a balanced receipt (cash +40, credit account -40) is accepted for a receivable and rejected for a payable
- **AND** an own-account transfer between two cash accounts, an unbalanced mixed principal (cash -50, credit card +40) and a retained deposit with a zero movement are rejected for both directions
- **AND** for each of these shapes and directions the forecast run accepts the link exactly when planning validation accepts it

### Requirement: Ledger authority in engine reads
A funding or forecast read built from a ledger SHALL take accounts, units, events and balances from the ledger. A caller-supplied value for those collections is replaced. The read MUST keep every other caller-supplied record. A forecast read MUST hold the account of every unit it holds, so that the forecast run knows each account type. A forecast read MUST reject a repeated account identity and a component identity that is in more than one event.

#### Scenario: Caller balance and events
- **WHEN** a caller supplies a balance of 999 and an unrelated event for a ledger whose balance is 100
- **THEN** the funding read holds the ledger balance of 100 and the ledger events
- **AND** a forecast read replaces supplied accounts, units, events and starting balances in the same way and keeps supplied obligations and assumptions

#### Scenario: Forecast unit without its account
- **WHEN** a caller builds a forecast read directly with a unit whose account is not in the read
- **THEN** the read fails with a missing reference for the forecast unit account
- **AND** a repeated account or a component in two events fails with a duplicate identity
