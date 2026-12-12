## ADDED Requirements

### Requirement: Stable actions and explanations on financial screens

The shell SHALL keep a first goal confirmation available until the person closes it. The sparse Overview SHALL show its hidden sentence. An accessible calendar day SHALL communicate recorded activity even when the grid uses a dot in place of the amount.

#### Scenario: Save from the first goal tile

- **WHEN** the first goal is saved from Overview and the tile updates
- **THEN** the person can still read the confirmation and choose Done to return to the goal tile

#### Scenario: Hide a sparse summary

- **WHEN** the person hides amounts with one expense
- **THEN** the summary explains that amounts are hidden without a sign or a ranked name

#### Scenario: Read a day with no spending

- **WHEN** a recorded day has income but no expense
- **THEN** the accessible day indicates activity without giving an amount or direction

#### Scenario: Open history with a stable balance

- **WHEN** a sparse Overview has an account and no change in net worth
- **THEN** its account area still opens net worth history

#### Scenario: Compare converted spending

- **WHEN** only one week has a converted expense or refund
- **THEN** that week and the change carry the estimate in money and time, while converted income does not qualify spending

#### Scenario: Read a compact peak

- **WHEN** a peak has more precision than the currency permits
- **THEN** the compact figure rounds the original quantity once to whole units and the spoken amount keeps the currency precision

#### Scenario: Read a group on the category chart

- **WHEN** a group shows a compact money or time amount
- **THEN** its accessible value gives the amount with a full unit, the estimate when applicable and the displayed share
