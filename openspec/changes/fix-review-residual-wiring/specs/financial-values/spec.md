## MODIFIED Requirements

### Requirement: Single-direction coverage components
An active paid coverage link SHALL reference an actual component whose movements all have the sign that matches the obligation direction: outflow for a payable obligation and inflow for a receivable obligation. A balanced `debtPrincipal` or `transferPrincipal` component, whose movements net to zero in every currency, SHALL be judged on its movements outside credit accounts. The movements on credit accounts are the counter side of such a component and MUST NOT count for the direction. After this exclusion at least one movement MUST remain, and all remaining movements MUST have the sign of the obligation direction. Any other component with movements of both signs, such as an own-account transfer without a credit account or an unbalanced mixed component, MUST be rejected as an invalid coverage direction.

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
