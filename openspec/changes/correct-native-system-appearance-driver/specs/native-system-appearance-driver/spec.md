## ADDED Requirements

### Requirement: Native appearance fixtures use actual operating-system authority

Native UI appearance fixtures SHALL use observed native Simulator Settings controls for OS mode changes and restoration. They SHALL NOT assign XCUIDevice.appearance, including restoration or the unspecified case. Read-only getter values SHALL NOT establish OS delivery.

#### Scenario: Select an appearance before app launch

- **WHEN** a fixture needs a fixed Light or Dark OS appearance
- **THEN** the shared helper captures the actual original mode and the Automatic state when its native control is available and selects the requested native Settings mode before launch
- **AND** the existing actual canvas, pixel, OCR, geometry and value assertions remain

#### Scenario: Change appearance while preserving an existing app journey

- **WHEN** the original fixture changes appearance after app launch
- **THEN** the helper changes real Settings and returns to the same application
- **AND** the original app state, test-store namespace, financial facts and native rendering assertions remain required

#### Scenario: Review fresh authentication feedback after Settings delivery

- **WHEN** a lock fixture returns from real system Settings after an appearance change
- **THEN** it requires the locked foreground state and the absence of the invalidated prior authentication status
- **AND** it makes one fresh explicit unavailable-authentication attempt for that appearance before reviewing the feedback
- **AND** all original language, size, pixel, geometry and protected-setup assertions remain
- **AND** it does not restore stale authentication feedback or retry conditionally after a failure

#### Scenario: Traverse the complete largest-text Settings form

- **WHEN** the Russian Data fixture must reach its later sections at the largest supported text size
- **THEN** it locates the existing Settings Form by the stable `native.settings.form` accessibility identifier
- **AND** it scrolls that native collection within the original eight-movement bound
- **AND** it uses deliberate native traversal for a virtualized target and actual frame direction when the target exists
- **AND** the viewport uses the actual Settings navigation bar, excluding the obscured root bar
- **AND** once the existing first Data header is materialized, its stable native identifier selects the actual anchor directly; no export-row existence or shared-edge comparison may suppress measured placement
- **AND** a measured placement replaces another fast fling, with both drag endpoints inside the actual Form viewport
- **AND** the real local-books row, both exact Russian headers, absence of the English key and complete header frames remain required
- **AND** original failure captures remain available without more movements, smaller text or skipped content

#### Scenario: Measure an empty-state phrase without its decorative native icon

- **WHEN** the native accessibility text crop also contains the empty-state decorative image
- **THEN** the fixture identifies the exact native image within the accepted root and requires one nonempty measured frame inside the content
- **AND** it passes that frame to the existing decorative-image exclusion before exact full-phrase OCR
- **AND** missing or ambiguous native identity fails with the actual hierarchy and geometry
- **AND** all original appearances, orientations, viewport, phrase and selected-root assertions remain
- **AND** no inferred pixel rectangle, ignored OCR character or shortened phrase establishes acceptance

#### Scenario: Measure the Manual chooser phrase without its leading native icon

- **WHEN** the Manual chooser accessibility text crop includes its decorative keyboard image
- **THEN** the fixture resolves the exact Manual button and one native keyboard image within that button
- **AND** the nonempty finite image frame lies inside both the button and complete title crop
- **AND** the existing display-grid recognition region excludes only the leading area through that measured image edge
- **AND** missing or ambiguous native image identity fails with the actual hierarchy and geometry
- **AND** exact complete English and Russian phrase OCR, space-name OCR, full window bounds, both appearances and both orientations remain required
- **AND** no inferred pixel rectangle, OCR character filter, smaller text or shortened phrase establishes acceptance

#### Scenario: Restore the original OS state

- **WHEN** a fixture exits normally or with a failure
- **THEN** restoration attempts the original selected mode before the original Automatic state when its native control is available
- **AND** restoration failures remain test failures
- **AND** no SDK appearance setter is used

#### Scenario: Restore available native state after requested rotation

- **GIVEN** the actual Settings Appearance page with Light, Dark and Automatic, or the Simulator Developer page with its Dark Appearance switch
- **WHEN** the fixture captures actual state, requests landscape, changes the native mode and restores the captured state
- **THEN** every available native mode and schedule value is read back exactly after restoration
- **AND** the Automatic route retains its full scheduled-to-manual-to-scheduled cycle
- **AND** the Developer route requires its real named switch and verifies Light, Dark, Light and restored Dark without inventing an Automatic state
- **AND** both routes retain actual full-screen and hierarchy captures, outer original-state restoration and portrait cleanup without skipped execution or SDK appearance writes

#### Scenario: Reject future SDK writer regressions

- **WHEN** the normal Shell Swift Testing suite scans UITests
- **THEN** executable appearance property assignments fail with their offender paths
- **AND** comments and read-only appearance expressions remain permitted
- **AND** an actual deliberate-break red and restored green establish the scanner before completion credit

#### Scenario: Preserve unresolved route and native acceptance

- **WHEN** client driver replacements are composed with current native route fixtures
- **THEN** driver substitutions and route hunks are listed separately
- **AND** no Menu, dark rendering, largest-text, iPad, hosted CI or full native acceptance is claimed without its actual result
