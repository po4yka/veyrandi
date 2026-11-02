## MODIFIED Requirements

### Requirement: Dashboard block identity
A dashboard block kind SHALL be one of cash flow, accounts, upcoming payments, categories, context, insights, capital, plans, budget, subscriptions, goals, debt, week, top spending, net worth, liabilities or assets. A dashboard layout SHALL hold at most one block per kind and SHALL identify a block by its kind. An empty layout and a layout with every block hidden SHALL be valid. The initial native arrangement SHALL be cash flow, week, top spending, net worth, liabilities, assets, goals, accounts, upcoming payments, categories, context and insights.

#### Scenario: Duplicate kind
- **WHEN** a layout holds two blocks of the kind accounts
- **THEN** construction fails with a duplicate identity error

#### Scenario: Default arrangement
- **WHEN** a person first opens Overview in a space
- **THEN** the twelve initial blocks appear in the stated order, and each of the six tiles can be hidden or moved independently

## ADDED Requirements

### Requirement: Separate first-launch demonstration space

On a fresh installation the app SHALL offer the complete Overview in a separate
durable demonstration space labeled Example data. Start with my data SHALL leave
the demonstration namespace and open the ordinary empty account setup. Existing
personal data SHALL open normally and MUST NOT be replaced, seeded or deleted.

#### Scenario: Explore and start personal recording
- **WHEN** a new user opens the app, explores Overview and chooses Start with my data
- **THEN** examples remain isolated, personal setup contains no example transactions, and a relaunch preserves the selected personal path

#### Scenario: Leave an empty replacement example book
- **WHEN** a user replaces the example book and reaches first-account setup before adding an account
- **THEN** Example data and Start with my data remain available, and that action opens personal setup and preserves the personal choice after relaunch

#### Scenario: Leave while example notification work is pending
- **WHEN** a user starts personal recording while an example reminder operation is still pending
- **THEN** the example notification service stops accepting work, drains its accepted operation, and removes its owned reminder before personal recording opens
- **AND** personal notification preferences and requests remain unchanged

#### Scenario: Existing personal installation
- **WHEN** the user already has a local financial store
- **THEN** the app opens that data and does not seed examples into it

### Requirement: Shared synthetic dataset for demonstration and tests

One shared synthetic dataset SHALL supply the demonstration and explicit test
fixtures through the real accepted storage and calculation paths. The fixture
date SHALL be explicit, and examples MUST NOT appear as the person's financial
records.

#### Scenario: Replace the designated example book
- **WHEN** the user replaces the designated example book with another local book inside the demonstration namespace, records an ordinary dated opening balance and expense, and relaunches
- **THEN** Example data and Start with my data remain available, the replacement book uses the actual current month and valuation clock, and its Difference reflects its accepted expense rather than the original example's fixed reference date
- **AND** the designated original example book retains its explicit fixture date, and personal namespaces remain unchanged

### Requirement: Native Overview accepted financial projection

Overview SHALL derive every financial figure from a same-generation accepted
read, explicit dates, currency and rates. Transfers SHALL not become income or
expense. Refunds SHALL reduce recorded expense under the report contract.
Missing opening balances, rates or prices SHALL produce qualified or unavailable
totals rather than fabricated zeroes. Correcting a source SHALL refresh the
affected projection.

#### Scenario: Exact daily and category totals
- **WHEN** an accepted EUR ledger has income 1000, expenses 20 and 30, a refund of 5 and a transfer of 100
- **THEN** Overview shows income 1000, net expense 45 and Difference 955, and its day and category details identify the contributing records without the transfer principal

#### Scenario: Missing conversion
- **WHEN** a selected total needs a missing exchange rate
- **THEN** it is incomplete or unavailable and original-currency source rows remain inspectable

#### Scenario: Nonreporting cash change is not valuation
- **WHEN** an accepted account movement changes net worth but is excluded from reports or is a reconciliation adjustment
- **THEN** balances and net-worth change include it, report exclusions remain intact, and an unproved cash-flow-to-net-worth bridge produces unavailable valuation attribution rather than labeling the residual as a price change

#### Scenario: Repaid credit remains in the liability aggregate comparison
- **GIVEN** EUR 600 owed at the recorded comparison basis, made up of EUR 500 and EUR 100 credit balances
- **WHEN** the second credit balance becomes an asset of EUR 50 while the first still owes EUR 500
- **THEN** current liabilities are EUR 500 and their change is EUR -100, displayed as -17 percent against the same EUR 600 basis
- **AND** the repaid owner's overpayment remains an asset and does not reduce liabilities below zero

#### Scenario: All liability owners have been repaid
- **GIVEN** EUR 600 owed at a supported recorded comparison basis
- **WHEN** every liability is repaid to zero or becomes a positive credit balance
- **THEN** current liabilities are EUR 0 and their change remains available as EUR -600 and -100 percent with the original basis date

#### Scenario: Liability change uses the first complete balance basis
- **GIVEN** a credit balance of EUR -500 on 1 September, an expense of EUR 50 that day, and a positive checking opening on 10 September
- **WHEN** Overview compares current liabilities on 24 September
- **THEN** the comparison basis is 10 September, both complete liability totals are EUR 550, and the change is EUR 0
- **AND** the earlier unknown checking balance is not treated as an absent account or a proved zero

#### Scenario: Variable upcoming subscription charge
- **WHEN** a scheduled subscription charge has a variable range around its target
- **THEN** its target amount remains qualified as an estimate in visible and spoken Overview rows, while an explicit fixed charge remains exact

#### Scenario: Goal conversion recovery
- **WHEN** a foreign-currency cash assignment cannot be valued for a goal and the user supplies an eligible dated exchange rate
- **THEN** the goal tile and goal detail recover the same exact funded and needed amounts, mark converted values as estimates, and exclude future observations

#### Scenario: Inspect unavailable values
- **WHEN** Overview has a missing or incomplete financial basis
- **THEN** affected values remain qualified, and Review unavailable values opens the affected cash flow, capital or goal sources plus Currency and rates

#### Scenario: Correction and period replacement
- **WHEN** a source is corrected or the user chooses another month
- **THEN** the screen replaces stale results and selections with figures for the new accepted basis and selected month

### Requirement: Native Overview monthly capital history

Monthly capital history SHALL use the actual historical cutoff and dated prices,
not repeat today's balance into earlier months.

#### Scenario: Historical overdraft after a positive opening
- **GIVEN** a bank opening of EUR 100 on 1 August, an expense of EUR 150 on 5 September, a card opening of EUR -500 on 10 September, and an income of EUR 100 on 20 September
- **WHEN** Overview compares liabilities on 24 September with the first complete balance basis on 10 September
- **THEN** the historical bank overdraft of EUR 50 contributes to the EUR 550 baseline, current liabilities are EUR 500, and the change is EUR -50
- **AND** the bank's current positive balance of EUR 50 remains an asset

### Requirement: Native Overview period and charts

One month control SHALL drive Cash flow, Categories, the last week in that
period and the selected month's Net worth change. Independently scoped blocks
SHALL state their own dates. Overview SHALL begin in the current month and Over
time and remember later mode choices.

#### Scenario: Week at month boundary
- **WHEN** the selected month ends inside a week
- **THEN** Week and Top spending use that last week with the selected week-start policy and compare only the same covered days of the preceding week

#### Scenario: Goal ring keeps incomplete progress visibly open
- **GIVEN** a goal funded to EUR 996 of EUR 1000, displayed as 99 percent in the compact tile
- **WHEN** its progress ring has an 88 point centerline diameter and a 10 point stroke with round caps
- **THEN** its centerline gap is at least 20 points, leaving at least one stroke width of visible track between the caps
- **AND** a progress arc shorter than its cap stays hidden, only an actually reached target closes the ring, and ordinary 60 percent progress retains its proportion
- **AND** an invalid or nonfinite diameter draws no progress arc, while exact financial text and accessibility values remain unchanged

### Requirement: Native Overview Over time and Flow charts

Over time SHALL show expense columns on one scale, a daily average, income dots,
future stubs, outlier breaks and exact selected-day values. Future days SHALL
not be selectable. Flow SHALL pool Income into category groups and Difference or
Shortfall without inventing source-income attribution. Both modes SHALL provide
equivalent lists and original-record navigation.

#### Scenario: Select and inspect a day
- **WHEN** the user selects a covered day by touch or the accessible selection control
- **THEN** the readout shows that day's exact amount and categories, Show operations opens its source records, and Clear selection restores the period readout

#### Scenario: Flow and an overspending period
- **WHEN** recorded expense exceeds income and the user selects Flow
- **THEN** a labeled Shortfall remains distinct from income and the exact list agrees with the financial report

#### Scenario: Fractional converted chart weights
- **WHEN** income is EUR0.02 and two separately categorized USD0.01 expenses convert at0.5 EUR per USD
- **THEN** Flow derives its geometric proportions from exact EUR0.005 category values and EUR0.01 Difference before display-money quantization
- **AND** both expense bands remain nonzero and the income source fits the200point track
- **AND** final floating-point conversion is limited to geometry and cannot change accepted amounts or exact labels
- **AND** an exactly zero category has no allocation band even when its readable row has a minimum visual marker size

#### Scenario: Safe final chart conversion
- **WHEN** an exact rational has large numerator and denominator values with a finite geometric ratio
- **THEN** conversion preserves that finite ratio without currency-minor-unit rounding or an intermediate infinity
- **AND** an unavailable or unrepresentable geometric value does not create a nonfinite frame or a claimed exact financial value

### Requirement: Native Overview blocks and details

All default blocks and available optional blocks SHALL have functional native
presentation and detail routes. Six tiles SHALL show recorded weekly spending,
weekly categories, dated net-worth change, dated liabilities, assets and the
first goal. Accounts SHALL open account detail. Upcoming SHALL show
next-fourteen-day supported obligations and future accepted records without
claiming payment.

#### Scenario: Tile source routes
- **WHEN** the user opens each tile
- **THEN** its detail shows the same amount, scope and source identities as the tile, with a route to the relevant owner or records

#### Scenario: Add an account from the scrolled dashboard
- **WHEN** the user scrolls Overview past its charts, chooses Add account and accepts a second account
- **THEN** the native account form opens without blocking the dashboard, both accounts retain distinct source identities and balances, hidden labels remain private, and a relaunch preserves the accepted accounts

### Requirement: Native Overview detail and empty routes

Category, week, day and context details SHALL open the correct scoped source
records and return to the same Overview scope. Optional capital, budget,
subscription, debt and plan blocks SHALL open relevant owner views or their real
creation route. A lack of data SHALL offer the relevant creation/input route,
not a sample fact.

#### Scenario: Empty selected period
- **WHEN** a past month has no records
- **THEN** weekly blocks show empty results while current accounts, assets, liabilities, goals, upcoming events and independently scoped contexts retain their actual data

### Requirement: Durable native Overview content

Trip/event definitions, budgets, selected linked event identities and
work-equivalent inputs SHALL be durable and scoped to their local person and
space. Newly added trip links SHALL accept only existing permitted events in
that space and SHALL not change ledger balances. Work equivalents SHALL use
explicit purchase price, net earnings, paid hours and period through exact Core
calculations. Inputs and missing basis SHALL remain inspectable.

#### Scenario: Trip creation and linked expense
- **WHEN** a user creates a trip, links accepted expenses and relaunches
- **THEN** its dates, budget and links remain, its recorded cost agrees with those events, and the account balances are unchanged by the links

#### Scenario: Linked records outside the trip expense
- **WHEN** a trip links an accepted expense dated after today, or one excluded from reports
- **THEN** the recorded expense counts only the reported records, and the trip card and detail state that later-dated and excluded records are not counted

#### Scenario: Earnings equivalent
- **WHEN** the user supplies a purchase price of EUR 100, net earnings EUR 1000 and 160 paid hours for the stated period
- **THEN** the insight is 16 work hours, labels its basis, and survives relaunch

#### Scenario: Reject a newly added unavailable link
- **WHEN** the user retains an old unavailable link and also adds a missing, trashed, or wrong-space record identity
- **THEN** the new link is rejected, accepted trip data remains unchanged, and the proposed editor input remains available for correction

### Requirement: Retained Overview links and failed writes

Previously accepted link identities MAY remain when their records are later
trashed or unavailable; retaining those identities SHALL not block edits, close,
or reopen. Their missing financial basis SHALL remain unavailable, and all
writes SHALL still require the current owner, space, and accepted revision.
Create, edit, link and remove actions SHALL be available; failed storage SHALL
retain the editor and SHALL not claim success.

#### Scenario: Edit a trip with a retained unavailable link
- **WHEN** an accepted linked record is later trashed or unavailable, and the user changes the trip title or budget, closes it, or reopens it while retaining that link identity
- **THEN** the trip changes are saved against the current revision, the link remains inspectable as unavailable, its recorded cost stays incomplete, and the edit makes no financial write

#### Scenario: Wrong space or failed save
- **WHEN** a link names an event from another space, or durable saving fails
- **THEN** it is rejected, accepted data stays unchanged and entered values remain available for correction or retry

### Requirement: Durable native Overview customization

Overview SHALL keep block visibility, order and chart mode per person and space.
Customize SHALL use an ordered native list with On the dashboard, Hidden and Add
blocks, Cancel and Done. Drag, menu and accessibility movement SHALL have
equivalent outcomes. An all-hidden dashboard SHALL provide Customize. Layout
preferences SHALL not change financial data.

#### Scenario: Save and relaunch
- **WHEN** a user hides a block, moves another and confirms Done, then relaunches
- **THEN** the same space restores that arrangement and another space keeps its own preferences

#### Scenario: Initial arrangement is still loading
- **WHEN** Customize opens before its first accepted arrangement is available
- **THEN** block editing and Done remain disabled until the initial draft is ready, while Cancel and recovery stay available

### Requirement: Overview customization saves durably

Cancel SHALL preserve accepted preferences. Done SHALL report success only after
durable storage. Concurrent stale edits SHALL not overwrite a newer accepted
revision.

#### Scenario: Cancel or stale revision
- **WHEN** the user cancels edits or saves against an outdated revision
- **THEN** the previous or newer accepted arrangement remains, and a rejected save retains the draft with recovery

#### Scenario: Repeated trip-link conflict review
- **WHEN** a trip editor preserves a concurrent link during explicit conflict review, the user unlinks that record, and another unrelated change causes a second conflict
- **THEN** the next explicit review preserves additions since the last reviewed revision and keeps the user's unlink

### Requirement: Native Overview accessible private presentation

Overview and its details SHALL support EN/RU, Dynamic Type, iPad widths, native
keyboard and accessible alternatives to chart gestures and drag. Reduce Motion
SHALL preserve final state without overshoot. Financial data SHALL remain local;
no new permission or network route is needed.

#### Scenario: Return from privacy settings at a scrolled account section
- **WHEN** the user scrolls to Accounts, hides amounts in Settings and returns to Overview
- **THEN** navigation remains responsive, distinct account rows retain their identities and original balances stay hidden until explicitly revealed

#### Scenario: Russian accessibility size on iPad
- **WHEN** Overview uses Russian, an accessibility text size and a narrow iPad window
- **THEN** tiles use readable full-width rows, amounts and titles remain complete, and every required route remains reachable

#### Scenario: Accessibility layout keeps the result before secondary example controls
- **GIVEN** a labelled example book at an accessibility text size
- **WHEN** Overview is opened
- **THEN** the example identity and date remain visible in a native disclosure, its exact Start with my data action remains available on expansion, and financial text keeps the selected Dynamic Type size
- **AND** hidden chart geometry is compact and independent of text scaling, with equal neutral marks and safe day selection controls

#### Scenario: Current accessibility chart and row defaults
- **WHEN** Overview uses an accessibility text size
- **THEN** Over time and Flow are vertical native choices with an explicit selected state and the same persisted mode across relaunch
- **AND** daily and tile charts omit axis ticks and labels, the daily average capsule is absent, and an outlier callout scales at about half the body size
- **AND** an Upcoming row places its amount below its descriptive text
- **AND** work-input copy identifies the viewing person's own supplied earnings and hours without claiming automatic job data
- **AND** week tiles state the actual covered date interval from their projection

#### Scenario: Daily average has a meaningful accessible name
- **WHEN** an unselected period has an exact zero daily average
- **THEN** its spoken element combines the localized Daily average role with the unchanged formatted value
- **AND** the selected-day amount retains its own identifier and exact value

#### Scenario: Overview More includes its working customization command
- **WHEN** the user opens More on Overview
- **THEN** Hide amounts or Show amounts is first and Customize Overview is second
- **AND** the other roots retain their existing single privacy command

#### Scenario: Opening correction reports a failed save beside its action
- **WHEN** a reviewed investment opening correction receives a known save failure
- **THEN** the unchanged failure message and Review again action are visible beside Save without scrolling
- **AND** the original and corrected facts, retained command and exact amounts remain available

### Requirement: Hidden Overview amounts and share rounding

Hidden mode SHALL remove amounts, category-derived labels, shares, directions
and chart marks from both visible and spoken output while keeping safe tracks
and dates. Compact shares SHALL sum to 100 and full category shares to 100.00 by
largest remainder, with spoken values equal to shown values.

#### Scenario: Hidden details and charts
- **WHEN** Hide amounts is enabled on a populated dashboard and the user opens details
- **THEN** neither dashboard nor detail accessibility text exposes an amount, share, rank or financial direction, and controls remain usable
