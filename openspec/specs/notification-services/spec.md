# notification-services Specification

## Purpose
Define the native local notifications: the explicit daily logging control, actual system authorization and protected scheduling, the owned notification request, and the reminder kinds and timing that the person chooses.

## Requirements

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
