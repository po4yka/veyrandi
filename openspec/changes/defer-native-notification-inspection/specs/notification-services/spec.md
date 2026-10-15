## ADDED Requirements

### Requirement: Local setup is independent of notification inspection

Opening the local ledger and first-account setup SHALL NOT await OS notification authorization or pending-request inspection. The app SHALL inject the notification session without inventing an accepted status. Initial notification inspection SHALL remain owned by the existing Settings task.

#### Scenario: OS status inspection is pending during cold local startup

- **WHEN** a fresh app process opens its local state while the OS notification service has not returned authorization settings
- **THEN** local first-account setup remains reachable and a real EUR zero-balance account can be saved through its native controls
- **AND** startup does not request notification permission or schedule any request

### Requirement: Notification loading is distinct from failed inspection

Settings SHALL show a native localized progress state when its notification session has no status and no failure. It SHALL show accepted controls only after actual status arrives. Actual load failure or missing configuration SHALL retain the existing failure recovery. The change SHALL NOT modify authorization or scheduling commands.

#### Scenario: Initial Settings read is pending

- **WHEN** Settings owns an initial notification read that has not completed
- **THEN** its notification section shows progress with the localized Notifications label
- **AND** it does not claim that loading failed or that permission or scheduling is ready

#### Scenario: First Settings read fails and explicit Retry succeeds

- **WHEN** the isolated test composition accepts exactly one controlled initial Settings preference-read failure and the person selects Retry
- **THEN** the existing actual store can initialize accepted off-state, time and zone controls
- **AND** explicit saving retains the existing scheduling readback checks

#### Scenario: Actual permission and pending request remain explicit

- **WHEN** the person opens Settings, explicitly requests OS authorization, and enables daily logging
- **THEN** the existing real permission and pending-request checks remain valid
- **AND** accepted opt-in persists across relaunch without claiming delivery
