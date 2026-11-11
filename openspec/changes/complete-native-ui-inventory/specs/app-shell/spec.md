## MODIFIED Requirements

### Requirement: Ask AI page

The Ask AI item on Analytics SHALL push a page in the Analytics stack. The page SHALL offer the free conversation of `DESIGN.md` section 7: a composer, a data scope, a message list, evidence chips and a change preview as a large sheet. It SHALL state the route, and it SHALL NOT use the network until the person sends a reviewed question on a cloud route.

#### Scenario: Open Ask AI

- **WHEN** the user activates Ask AI on Analytics
- **THEN** a page is pushed with a back control, the data scope and the composer, and nothing is sent

#### Scenario: Return

- **WHEN** the user activates the back control
- **THEN** the Analytics root is shown

### Requirement: More menu

The More menu of every root SHALL list Hide amounts or Show amounts as its first item. Overview SHALL add Customize Overview after it. Planning SHALL add Set a budget (New budget once the space has a budget), Add subscription, New purchase, and New expense or event after it, in that order. Analytics SHALL add Compare periods and Places report after it, in that order. The other roots SHALL hold only that item. Choosing the item SHALL close the menu and change the state at once.

#### Scenario: First item on every root

- **WHEN** the More menu opens on each of the five roots
- **THEN** its first item is "Hide amounts" while amounts are shown
- **AND** Overview also has "Customize Overview", Planning also has "Set a budget", "Add subscription", "New purchase" and "New expense or event", Analytics also has "Compare periods" and "Places report", and the other roots have no other item

#### Scenario: Choose the item

- **WHEN** the user chooses "Hide amounts"
- **THEN** the menu closes
- **AND** the item now reads "Show amounts" on every root

#### Scenario: Privacy action reachable on every root

- **WHEN** any root is shown
- **THEN** Hide amounts or Show amounts is reachable from that root without a pushed page
- **AND** the Settings switch offers the same state

## REMOVED Requirements

### Requirement: Honest empty roots

**Reason**: Each root now shows its real content: records, plans, capital, analytics, and the Overview blocks. A not-available-yet state is no longer a state of any root, and the snapshot placeholder that showed it is removed.
**Migration**: The empty state of each root is the empty state of its own content, which the root specifications and the installed-app UI tests define.
