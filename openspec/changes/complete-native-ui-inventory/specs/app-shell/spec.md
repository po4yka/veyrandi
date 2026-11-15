## MODIFIED Requirements

### Requirement: Ask AI page

The Ask AI item on Analytics SHALL push a page in the Analytics stack. The page SHALL offer the free conversation of `DESIGN.md` section 7: a composer, a data scope, a message list, evidence chips and a change preview as a large sheet. It SHALL state the route, and it SHALL NOT use the network until the person sends a reviewed question on a cloud route.

#### Scenario: Open Ask AI

- **WHEN** the user activates Ask AI on Analytics
- **THEN** a page is pushed with a back control, the data scope and the composer, and nothing is sent

#### Scenario: Return

- **WHEN** the user activates the back control
- **THEN** the Analytics root is shown

## REMOVED Requirements

### Requirement: Honest empty roots

**Reason**: Each root now shows its real content: records, plans, capital, analytics, and the Overview blocks. A not-available-yet state is no longer a state of any root, and the snapshot placeholder that showed it is removed.
**Migration**: The empty state of each root is the empty state of its own content, which the root specifications and the installed-app UI tests define.
