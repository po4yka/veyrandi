---
paths:
  - Widgets/LifeTimeWidget.swift
  - Sources/VeyrandiIntegrations/Notifications/UserNotificationsLifeTimeReminderCenter.swift
  - Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceLifeTime.swift
  - Sources/VeyrandiUI/Longevity/NativeLongevityOutputs.swift
---
# life-time-outputs Specification

## Purpose

Let a person who opts in see the day count and the work time of the current month outside the app, in a widget and in a weekly local reminder; publish only these display values, never the profile, and revoke them when the person hides amounts, locks the app, turns an output off, or deletes the profile.

## Requirements

### Requirement: Opt-in widget and reminder

Each enabled widget or reminder SHALL show the available counter and period work-time total. The work-time total SHALL use the units of the app: minutes, hours, or work days of 8 hours, with the short forms "wd" and "раб. дн." for work days. Each SHALL have a separate opt-in, off by default, that explains these values can appear on a lock screen or paired device. Each output SHALL follow its own setting when the person hides or restores the day count in Personal facts. The widget SHALL mark them privacy sensitive. The app SHALL schedule the reminder locally and send no life-time data to a server.

#### Scenario: Enable only the widget

- **WHEN** the person enables only the widget with an available counter and period total
- **THEN** the widget shows both values for its timeline date and the app schedules no reminder

#### Scenario: Hide the day count in Personal facts

- **WHEN** the widget is on, the reminder is off, and the person hides the day count in Personal facts and relaunches the app
- **THEN** the widget still shows the counter and no reminder is scheduled

#### Scenario: Widget before opt-in

- **WHEN** a person adds the widget and has not turned on life-time values for widgets
- **THEN** the widget shows no counter and no life-time value

#### Scenario: Reminder turned on

- **WHEN** a person turns on the reminder and selects a weekly schedule
- **THEN** each scheduled notification uses the counter for its delivery date and identifies the period and as-of date of any total
- **AND** a change to the profile, period costs, or earning basis refreshes the affected future values

### Requirement: Revoke published life-time values

The app SHALL revoke an output when its switch turns off. Hide amounts and the app lock SHALL suppress both outputs. Deleting the profile SHALL turn both off. Widget revocation SHALL clear its published values and request a timeline reload. Reminder revocation SHALL remove owned pending and delivered life-time notifications and their values from the app inbox.

#### Scenario: Hide amounts or lock the app

- **WHEN** either protection activates while both outputs are on
- **THEN** the next widget render and its accessibility text contain no life-time value
- **AND** no pending or delivered life-time reminder remains on the source device

#### Scenario: Turn off the reminder

- **WHEN** both outputs are enabled and the person turns off only the reminder
- **THEN** its pending and delivered reminders are removed and the widget stays enabled

#### Scenario: Profile deleted

- **WHEN** the person deletes the profile after a reminder was delivered and a widget was rendered
- **THEN** the app clears the snapshot, requests a widget reload and removes its pending and delivered life-time reminders
- **AND** creating another profile leaves both outputs off
