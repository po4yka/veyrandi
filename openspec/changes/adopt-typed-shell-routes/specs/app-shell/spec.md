# App shell delta

## ADDED Requirements

### Requirement: Every pushed page is a route

Every page pushed inside a destination stack SHALL be a route in the modeled stack of that destination. A route SHALL carry stable identifiers and scope only: a space identifier, an entity identifier, a day, a period, or a kind. It SHALL NOT carry a copied record, a calculated result, or a binding.

#### Scenario: Detail pages are modeled

- **WHEN** the user opens a budget, goal, subscription, debt, investment holding, account list, trip, work insight, analysis history run, or any Overview drill-down
- **THEN** the modeled stack of that destination holds exactly one route for the page
- **AND** the route resolves to the same page after a Codable round trip

#### Scenario: Pushed detail survives a tab change

- **WHEN** a budget detail is open in Planning, the user selects Overview, and then selects Planning
- **THEN** the budget detail is still on top

#### Scenario: Route of a page reached from another root

- **WHEN** the user opens a debt detail from the Overview net worth page
- **THEN** the route is pushed in the Overview stack
- **AND** the Capital stack stays unchanged

#### Scenario: Same page not pushed twice

- **WHEN** a route is opened while the same route is already on top of its stack
- **THEN** the stack is unchanged

### Requirement: Overview drill-downs survive recalculation

A pushed Overview page SHALL stay pushed while the Overview recalculates the same month, and SHALL show the recalculated values. When the subject of the page is no longer in the recalculated result, the page SHALL show a recovery state instead of another subject. The page SHALL NOT change subject because the order or the count of categories, days, or trips changed.

#### Scenario: Return to the foreground

- **WHEN** the day records page is open and the app returns from the inactive state
- **THEN** the day records page is still on top with the same day

#### Scenario: Edit behind a drill-down

- **WHEN** a record is edited from the category records page and the user returns to it
- **THEN** the page shows the same category with the recalculated records

#### Scenario: Closed trip

- **WHEN** the trip detail is open and the user closes the trip from it
- **THEN** the detail shows the same trip as closed
- **AND** another open trip is not shown in its place

#### Scenario: Subject removed

- **WHEN** a category records page is open and the recalculated month has no such category
- **THEN** the page shows a recovery state with the system back control

#### Scenario: Unavailable values resolved

- **WHEN** the unavailable values page is open and the user adds the missing currency rate from its own "Currency and rates" sheet
- **THEN** the sheet closes and the page stays open with no remaining unavailable value

### Requirement: Focus returns to the presenting control

After a sheet closes, accessibility focus SHALL return to the control that presented the sheet when that control is still visible on the top page of the selected destination. Otherwise no focus request SHALL be made.

#### Scenario: Sheet from a pushed page

- **WHEN** the Add sheet is presented from the trip detail page and then closed
- **THEN** accessibility focus is on the Add control of the trip detail page
- **AND** the root Add button receives no focus request

#### Scenario: Sheet from the root header

- **WHEN** Settings is presented from the space menu in the root header and then closed
- **THEN** accessibility focus is on the space menu
- **AND** the avatar receives no focus request

#### Scenario: Presenting page left before close

- **WHEN** a sheet is presented from a pushed page, the page is popped programmatically, and the sheet closes
- **THEN** no control receives a focus request

### Requirement: Destination presentation state survives a container rebuild

The Overview month and the Transactions query, filters, search presentation, and record selection SHALL be owned per destination outside the view tree. They SHALL survive a tab change and a size-class change of the container.

#### Scenario: Transactions query after a tab change

- **WHEN** the user types a search query on Transactions, selects Overview, and selects Transactions
- **THEN** the query, the filters, and the selected records are unchanged

#### Scenario: Overview month after a size-class change

- **WHEN** the user selects an earlier month on Overview and the container changes between compact and regular width
- **THEN** the same month stays selected

#### Scenario: Relaunch

- **WHEN** the app relaunches
- **THEN** Overview shows the current month, Transactions has an empty query, and no record is selected

## MODIFIED Requirements

### Requirement: Independent navigation stacks

Each destination SHALL keep its own navigation stack. Selecting a destination SHALL NOT change the stack of another destination. A destination SHALL show its stack as the user left it when the user returns to it from another destination. A stack SHALL hold only routes that belong to its destination. The modeled stack SHALL equal the pages that are shown; no page SHALL be pushed outside the modeled stack.

#### Scenario: Stack of another destination

- **WHEN** a page is open in Analytics, the user selects Planning, and then selects Analytics
- **THEN** the Analytics stack is unchanged
- **AND** the Planning stack stays empty

#### Scenario: Open page after a tab change

- **WHEN** the Ask AI page is open, the user selects Overview, and then selects Analytics
- **THEN** the Ask AI page is still on top

#### Scenario: Route of another destination

- **WHEN** a stack that holds the Ask AI route is set for Planning
- **THEN** the Planning stack stays empty
- **AND** the Analytics stack is unchanged

#### Scenario: Modeled stack equals shown pages

- **WHEN** the user opens Ask AI and then an analysis history run
- **THEN** the Analytics stack holds the Ask AI route followed by the history run route
- **AND** the back control returns to Ask AI without cancelling a running generation
