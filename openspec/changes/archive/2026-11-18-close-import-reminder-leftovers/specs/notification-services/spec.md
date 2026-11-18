## MODIFIED Requirements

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
