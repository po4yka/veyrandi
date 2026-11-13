## 1. Snapshot and projections

- [x] 1.1 Build the privacy-projected snapshot from the accepted read, with tests for hidden mode, the app lock, the main budget, weeks, accounts, upcoming items, net worth, and the trip
- [x] 1.2 Project Live Activity content and upcoming-due reminders, with tests for generic, permitted, and hidden output
- [x] 1.3 Parse and encode surface links strictly, with tests

## 2. Host app

- [x] 2.1 Write the snapshot to the App Group after each change and reload timelines
- [x] 2.2 Open link destinations from widgets, the control, the Live Activity, and notifications
- [x] 2.3 Add the Lock Screen output, upcoming reminder, and notification amount settings
- [x] 2.4 Start, update, and end the trip Live Activity
- [x] 2.5 Schedule upcoming-due notifications through a strict adapter
- [x] 2.6 Add the App Intents and the read-only snippet

## 3. Extension

- [x] 3.1 Add the widget extension target, entitlements, and tool lists
- [x] 3.2 Render the six widgets, the accessories, StandBy, the locked, unavailable, stale, and hidden states in English and Russian
- [x] 3.3 Add the Add entry control and the Live Activity views

## 4. Validation

- [x] 4.1 Run package tests, lint, and the signed Simulator build, and record the evidence
- [x] 4.2 Render the Home Screen widget families in Xcode previews, including hidden, locked, Russian, dark, and larger text, and fix the defects found

## Dropped checks

Owner decision (2026-11-13): the final check task 4.3 is removed and not run. The checks that `evidence.md` already records stay valid; this change makes no claim beyond them.
