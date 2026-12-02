## MODIFIED Requirements

### Requirement: Dashboard block identity
A dashboard block kind SHALL be one of cash flow, accounts, upcoming payments, categories, context, insights, capital, plans, budget, subscriptions, goals, debt, week, top spending, net worth, liabilities, assets or day count. A dashboard layout SHALL hold at most one block per kind and SHALL identify a block by its kind. An empty layout and a layout with every block hidden SHALL be valid. The initial native arrangement SHALL be cash flow, week, top spending, net worth, liabilities, assets, goals, accounts, upcoming payments, categories, context and insights. The day count block SHALL NOT be in the initial arrangement; the `life-time-estimate` capability states when Overview adds it and when the person can add it.

#### Scenario: Duplicate kind
- **WHEN** a layout holds two blocks of the kind accounts
- **THEN** construction fails with a duplicate identity error

#### Scenario: Default arrangement
- **WHEN** a person first opens Overview in a space
- **THEN** the twelve initial blocks appear in the stated order, and each of the six tiles can be hidden or moved independently

#### Scenario: Day count kind
- **WHEN** a person with no life-time profile first opens Overview in a space
- **THEN** the layout holds no day count block
