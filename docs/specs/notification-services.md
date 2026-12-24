---
paths:
  - Sources/VeyrandiIntegrations/Notifications
  - App/NativeNotificationComposition.swift
  - Sources/VeyrandiUI/Preferences/NativeNotificationEditor.swift
  - Sources/VeyrandiUI/Preferences/NativeNotificationSession.swift
  - Sources/VeyrandiUI/Preferences/NativeNotificationSettings.swift
  - Sources/VeyrandiUI/Preferences/NativeNotifications.swift
---
# notification-services Specification

## Purpose
Define the native local notifications: the explicit daily logging control, actual system authorization and protected scheduling, the owned notification request, and the reminder kinds and timing that the person chooses.

## Requirements

Mac Settings also uses the daily logging session and editor. The Mac reads the current book for due reminders and budget warnings without a widget container. The [Mac interface](mac-interface.md) specifies the disclosure and controls.

### Requirement: Explicit native daily logging notification control
Native Settings SHALL expose a person-owned daily logging opt-in, local wall-clock time and canonical time zone. The default SHALL be off. Daily logging SHALL remain separate from financial event reminders and SHALL NOT invent a financial reminder target. Local preferences SHALL use durable checked acceptance and retain the prior accepted values after storage failure. Loading Settings SHALL NOT request notification permission or schedule a request.

#### Scenario: Persist the person's schedule
- **WHEN** the person enables daily logging at an explicit time and canonical time zone
- **THEN** the local preference is durably accepted before the app requests its corresponding local schedule, and reopening the store retains that preference

#### Scenario: Invalid or failed preference
- **WHEN** a time or time zone is invalid or local storage fails
- **THEN** no schedule is changed and the prior accepted preference remains available

#### Scenario: A change applies at once
- **WHEN** the person changes the daily logging time or time zone
- **THEN** the change is saved with no Save button

#### Scenario: The last change wins
- **WHEN** the person changes the time again while the first change is still saving, and the first save fails
- **THEN** the last time is saved after the first save ends, and the page shows the last time when it opens again
- **AND** a failed last save shows its message once and is not tried again by itself

#### Scenario: A reminder switch with denied permission
- **WHEN** the person turns on a reminder switch and notification permission is denied
- **THEN** the switch returns to off
- **AND** the reminders group says that notifications are off in system settings, so these reminders cannot arrive
- **AND** the page offers Open system settings and no Check permission button beside it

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

### Requirement: Person-chosen reminder kinds and timing

Native Settings SHALL expose separate person-wide switches for upcoming payments, subscription renewals and the monthly review, all off by default. Upcoming payments SHALL fire 1 to 3 days before the due date at the chosen lead time. Renewals SHALL fire three days before the renewal. The monthly review SHALL fire on the first day of each month and SHALL contain no name and no amount. All of them SHALL use the chosen local hour of 08:00, 09:00, 12:00 or 18:00, and the default SHALL be one day before at 09:00. A payment or renewal reminder whose lead day or hour is already past SHALL fire at the chosen hour of the next day that is before the due date, its text SHALL name the distance from that day, and it SHALL fire once for one due date. When no such hour is left, the reminder SHALL fire at the first whole minute that is 15 minutes after the publication, if that time is before the due date; a later publication SHALL NOT move it, and otherwise no reminder SHALL be added. The monthly review SHALL have its one hour only. A reminder whose time came before a publication that found notifications off, and after the last publication that found them on, SHALL NOT count as fired.

#### Scenario: A kind stays off
- **WHEN** the person turns on only one reminder kind
- **THEN** the app schedules no request of the other kinds

#### Scenario: Lead time and hour
- **WHEN** the person chooses three days before at 18:00
- **THEN** an upcoming payment fires at 18:00 three days before its due date and its text names that distance

#### Scenario: Restart
- **WHEN** the person restarts the app after a change of kind, lead time or hour
- **THEN** Settings shows the same choices and the next publication uses them

#### Scenario: Payment added after its lead day
- **WHEN** the lead is three days at 09:00 and the person adds a payment two days before its due date at 10:00
- **THEN** the reminder fires at 09:00 on the day before the due date, and its text says the payment is due tomorrow

#### Scenario: A reminder that fired
- **WHEN** a reminder fired three days before the due date and the app publishes the reminders again on the next day
- **THEN** no second reminder is added for that due date

#### Scenario: Payment added after the last reminder hour
- **WHEN** the lead is one day at 09:00 and the person adds a payment at 21:00 on the day before its due date
- **THEN** the reminder fires at 21:15 on that day, and its text says the payment is due tomorrow

#### Scenario: No time before the due date
- **WHEN** the person adds a payment at 23:50 on the day before its due date
- **THEN** no reminder is added

#### Scenario: Reminder time that came while notifications were off
- **WHEN** a reminder time comes while notifications are off, the app publishes the reminders, and the person then turns notifications on before the due date
- **THEN** the next publication adds the reminder again

### Requirement: Pending notification budget

Integrations SHALL keep the pending local notification requests of the app at or below 64, the number that the system keeps. The centers SHALL have these shares, in order of importance: daily logging 1, budget warning 7, upcoming due 32, purchase reminder 16, warranty reminder 8. A center SHALL keep the requests that fire first, and requests with the same fire date SHALL keep the order of the caller.

#### Scenario: Shares in full use
- **WHEN** the purchase center holds 16 requests and the warranty center holds 8 requests
- **THEN** the upcoming-due center schedules at most 32 requests, those that fire first

### Requirement: Unused notification shares are lent

The upcoming-due, purchase and warranty centers SHALL lend their unused shares to each other; the other two shares SHALL NOT be lent. A center that replaces its requests SHALL leave each other lending center the requests that it holds and, below its share, a reserve of one quarter of that share. The same pending requests SHALL always give the same result.

#### Scenario: Unused shares are lent
- **WHEN** the upcoming-due center replaces its requests while the purchase center holds 3 requests and the warranty center holds none
- **THEN** the upcoming-due center schedules at most 47 requests

#### Scenario: Owner takes its share back
- **WHEN** the upcoming-due center holds 41 requests, the warranty center holds 8, and the purchase center, which held 3, replaces its requests with 10
- **THEN** the purchase center schedules 7 requests
- **AND** after the next replacement of the upcoming-due center the purchase center can schedule 11

### Requirement: Lending follows the order of importance

A center SHALL schedule more than its share only when no center of higher importance holds its share or more.

#### Scenario: Center of higher importance at its share
- **WHEN** the upcoming-due center holds 32 requests and the warranty center holds none
- **THEN** the purchase center schedules at most 16 requests

### Requirement: Reminder reconciliation

Reminder updates SHALL preserve unchanged pending requests on failure and remove app-owned detailed output when its disclosure is withdrawn.

#### Scenario: Reminder reconciliation remains correct

- **WHEN** A reminder update fails or the person revokes detailed output
- **THEN** Unchanged valid requests survive failure and the app reconciles its owned pending and delivered content

### Requirement: Local setup is independent of notification inspection

Opening the local ledger and first-account setup SHALL NOT await OS notification authorization or pending-request inspection. The app SHALL inject the notification session without inventing an accepted status. Initial notification inspection SHALL remain owned by the existing Settings task.

#### Scenario: OS status inspection is pending during cold local startup

- **WHEN** a fresh app process opens its local state while the OS notification service has not returned authorization settings
- **THEN** local first-account setup remains reachable and a real EUR zero-balance account can be saved through its native controls
- **AND** startup does not request notification permission or schedule any request

### Requirement: Notification loading is distinct from failed inspection

The Notifications page of Settings SHALL show the placeholder rows of a [wait](../design/spec/13-state-and-recovery-design.md#waits) when its notification session has no status and no failure. It SHALL show accepted controls only after actual status arrives. Actual load failure or missing configuration SHALL retain the existing failure recovery. The change SHALL NOT modify authorization or scheduling commands.

#### Scenario: Initial Settings read is pending

- **WHEN** Settings owns an initial notification read that has not completed
- **THEN** its notification section shows placeholder rows, and VoiceOver reads that they are in progress
- **AND** it does not claim that loading failed or that permission or scheduling is ready

#### Scenario: First Settings read fails and explicit Retry succeeds

- **WHEN** the isolated test composition accepts exactly one controlled initial Settings preference-read failure and the person selects Retry
- **THEN** the existing actual store can initialize accepted off-state, time and zone controls
- **AND** explicit saving retains the existing scheduling readback checks

#### Scenario: Actual permission and pending request remain explicit

- **WHEN** the person opens Settings, explicitly requests OS authorization, and enables daily logging
- **THEN** the existing real permission and pending-request checks remain valid
- **AND** accepted opt-in persists across relaunch without claiming delivery

### Requirement: Notification text in the interface language

Each notification SHALL take its complete title and text from the String Catalog of `VeyrandiIntegrations` in the interface language, with the amounts, numbers, and dates in the format of the display locale. A language without a translation SHALL use the English text. A language picker SHALL offer only the languages whose translation is in the catalog.

#### Scenario: Count of days in Russian

- **WHEN** a planned payment is due in 2 or 5 days and the interface language is Russian
- **THEN** the title has the plural form of that number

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

### Requirement: Local system reminder updates
Purchase and warranty updates SHALL preserve valid requests on failure and allow retry. Local book startup SHALL proceed while notification time zone updates are pending.

#### Scenario: Reminder replacement fails
- **WHEN** the notification center rejects a purchase or warranty request
- **THEN** unchanged requests stay scheduled and the app can retry the failed update

#### Scenario: Notification settings are slow after travel
- **WHEN** the app opens after a time zone change and the notification center delays its settings response
- **THEN** the person can use the app while the settings request is pending
