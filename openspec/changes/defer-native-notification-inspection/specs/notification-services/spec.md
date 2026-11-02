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

### Requirement: Bounded real notification readback

The real notification adapter SHALL bound each read-only authorization-settings and pending-request wait to five seconds and honor caller cancellation. The first callback, timeout or cancellation SHALL complete the app wait once. Late and duplicate callbacks SHALL NOT resume it again or alter accepted application state. The app SHALL NOT claim that canceling its wait cancels the OS query.

#### Scenario: OS read does not complete

- **WHEN** the OS has not completed a read within five seconds
- **THEN** the adapter returns a read failure and releases its active app wait
- **AND** Settings can expose the existing truthful unknown state and explicit Recheck command
- **AND** no authorization, schedule, delivery or success is fabricated

#### Scenario: Caller cancels a read

- **WHEN** the caller cancels before the read completes
- **THEN** the app wait completes with cancellation
- **AND** cancellation before the atomic registration claim inside the read queue issues no OS read
- **AND** a later callback cannot overwrite the terminal result

#### Scenario: Callback races with registration or a deadline

- **WHEN** a callback, timeout or cancellation arrives immediately, during continuation registration or after another terminal event
- **THEN** exactly the first terminal event is accepted and the deadline resource is released
- **AND** duplicate or late events are inert

#### Scenario: Explicit recovery and positive scheduling

- **WHEN** the user chooses the existing Recheck command and the OS service responds
- **THEN** the app reads actual authorization and pending requests again with the same bound
- **AND** a real first-grant flow can authorize, opt in, verify the exact pending request, relaunch and disable
- **AND** strict pending validation and explicit permission/add/remove authority remain unchanged

#### Scenario: SDK registration blocks synchronously

- **WHEN** a claimed SDK registration call has not returned when the read expires or is canceled
- **THEN** the app wait still completes independently
- **AND** queued reads that expire before their claim do not register later
- **AND** a blocked SDK call can keep the dedicated read queue occupied without a claim that the app repaired the OS service

#### Scenario: Non-Sendable SDK values stay inside callbacks

- **WHEN** the current-app center returns settings or pending requests
- **THEN** the callback maps them to immutable application values before completing the bounded wait
- **AND** the original request identity, content, calendar, time zone, repeat and badge validation remains intact

#### Scenario: First-grant qualification in both supported languages

- **WHEN** each English and Russian positive route runs on its own fresh dedicated Simulator
- **THEN** the test confirms no unsolicited prompt before the explicit permission command
- **AND** the actual system Allow control must appear within the existing three-second prompt window and be tapped
- **AND** actual localized authorization, exact pending state, healthy explicit Recheck, relaunch persistence and disable remain required
- **AND** a healthy Recheck is not credited as live recovery from an earlier unknown result

#### Scenario: A supported-language form virtualizes the opt-in row

- **WHEN** the first Settings read completes while the test positions the opt-in row
- **THEN** positioning uses the actual named Settings form viewport and visible later-row anchors to choose direction
- **AND** it retains eight positioning attempts and all original state, permission and scheduling assertions and deadlines
- **AND** the original hierarchy and screenshot are attached before any missing-control guard returns

#### Scenario: A notification control remains hittable under sheet chrome

- **WHEN** a control reports hittable but its original tap point intersects the navigation bar
- **THEN** every notification-control positioning step uses the same bounded named-Settings-form geometry helper
- **AND** the helper places the complete target row and original tap point in the unobscured viewport
- **AND** each caller retains its original four- or eight-attempt limit and all original state assertions and read/Allow deadlines
- **AND** no failed command is retried and no success is inferred from hittability

#### Scenario: Relaunch virtualizes the pending status below the restored switch

- **WHEN** the restored opt-in row is visible but the pending status is outside the Settings viewport
- **THEN** the test positions the status with the same bounded geometry helper before checking its original exact label
- **AND** it positions the switch before the single disable command and the status before the original off assertion
- **AND** the relaunch, command and status positioning retain eight, four and four movement limits respectively
- **AND** every original state assertion and read deadline remains unchanged

#### Scenario: The Settings form container does not report hittable
- **WHEN** the visible native.settings.form has a valid viewport while its collection container reports not hittable
- **THEN** positioning uses the exact named form geometry and still requires the target control and its original tap point to be fully unobscured and hittable
- **AND** the original attempt bounds, permission command, deadlines and result assertions remain unchanged
