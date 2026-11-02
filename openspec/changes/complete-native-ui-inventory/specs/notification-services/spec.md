## ADDED Requirements

### Requirement: Explicit native daily logging notification control
Native Settings SHALL expose a person-owned daily logging opt-in, local wall-clock time and canonical time zone. The default SHALL be off. Daily logging SHALL remain separate from financial event reminders and SHALL NOT invent a financial reminder target. Local preferences SHALL use durable checked acceptance and retain the prior accepted values after storage failure. Loading Settings SHALL NOT request notification permission or schedule a request.

#### Scenario: Persist the person's schedule
- **WHEN** the person enables daily logging at an explicit time and canonical time zone
- **THEN** the local preference is durably accepted before the app requests its corresponding local schedule, and reopening the store retains that preference

#### Scenario: Invalid or failed preference
- **WHEN** a time or time zone is invalid or local storage fails
- **THEN** no schedule is changed and the prior accepted preference remains available

### Requirement: Actual local authorization and protected scheduling

Authorization SHALL use the real UserNotifications service only after an
explicit permission button. Application permission, daily logging opt-in and
pending schedule SHALL remain distinct.

#### Scenario: Real permission and pending request
- **WHEN** the person explicitly grants notification authorization and enables daily logging
- **THEN** the real service accepts the generic repeating request and the page reports its exact pending time and zone after readback

#### Scenario: Denied or changed permission
- **WHEN** notification permission is denied or changed outside the app
- **THEN** rechecking reports the actual authorization and blocked schedule without claiming delivery or losing the person's saved opt-in

### Requirement: Owned daily notification request

The app SHALL schedule only its stable owned daily request with generic
lock-safe text and an explicit repeating calendar time and zone. It SHALL read
back the exact request before reporting it as pending. A pending request SHALL
NOT be described as delivered, seen or acknowledged. The app SHALL NOT change
ledger data, source permissions or financial execution authority.

#### Scenario: Turn off and reconcile an unknown outcome
- **WHEN** the person disables daily logging or retries after an interrupted scheduling acknowledgement
- **THEN** only the original owned request is removed or replaced, current accepted preferences determine the schedule, and exact readback distinguishes absence, pending and unknown outcome

#### Scenario: Protected external text
- **WHEN** a daily logging notification is pending or presented on a locked device
- **THEN** its content contains no account, space, amount, direction, note, location or other financial context
