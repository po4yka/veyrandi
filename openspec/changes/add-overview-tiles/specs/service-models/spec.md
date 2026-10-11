# Spec Delta

## MODIFIED Requirements

### Requirement: Dashboard block identity
A dashboard block kind SHALL be one of cash flow, week spending, top spending, net worth change, liabilities, assets, accounts, upcoming payments, categories, context, insights, capital, plans, budget, subscriptions, goals or debt. A dashboard layout SHALL hold at most one block per kind and SHALL identify a block by its kind. The default arrangement SHALL be cash flow, week spending, top spending, net worth change, liabilities, assets, goals, accounts, upcoming payments, categories, context and insights. An empty layout and a layout with every block hidden SHALL be valid, because the design shows a dedicated state for them.

#### Scenario: Duplicate kind
- **WHEN** a layout holds two blocks of the kind accounts
- **THEN** construction fails with a duplicate identity error

#### Scenario: Duplicate tile kind
- **WHEN** a layout holds two blocks of the kind week spending
- **THEN** construction fails with a duplicate identity error

#### Scenario: Tile kinds
- **WHEN** a layout holds one block each of week spending, top spending, net worth change, liabilities, assets and goals
- **THEN** the layout is valid

#### Scenario: Default arrangement
- **WHEN** a layout lists cash flow, week spending, top spending, net worth change, liabilities, assets, goals, accounts, upcoming payments, categories, context and insights in that order
- **THEN** the layout is valid and keeps the order

#### Scenario: Arrangement without tiles
- **WHEN** a layout lists cash flow, accounts, upcoming payments, categories, context and insights in that order
- **THEN** the layout is valid and keeps the order
