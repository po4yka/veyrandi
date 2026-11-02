## Why

The widgets mockup, DESIGN.md section 16, and F-084 define widgets, Lock Screen and StandBy output, an Add entry control, a trip Live Activity, an upcoming-due notification, and a Siri snippet. The native app has none of them. On 2026-11-02 the owner asked for an end-to-end native implementation of widgets and system surfaces. This request is the owner decision that DESIGN.md section 15 requires for the Live Activity, the notification, and the Siri snippet.

## What Changes

- The host app writes one privacy-projected snapshot to an App Group file after each financial, currency, trip, hidden-mode, lock, or preference change. Only the host app writes it.
- A WidgetKit extension shows Cash flow, Budget, Accounts, Upcoming, Net worth, and Trip widgets, the Lock Screen accessories for Budget and Upcoming, StandBy output, and the Add entry control.
- The trip Live Activity starts, updates, and ends from the host app with content that is projected before it is submitted.
- An opt-in upcoming-due notification uses generic text by default.
- App Intents answer budget, category spending, and subscription questions with a read-only snippet.
- A `veyrandi://open/...` link opens the destination of each surface.
- Settings adds the Lock Screen and StandBy output choice, the upcoming payment reminder, and the notification amount permission.

## Impact

- New `VeyrandiWidgets` app extension target, new App Group entitlement for the app and the extension, and a URL scheme.
- New code in VeyrandiApplication (snapshot, projections, links), VeyrandiIntegrations (upcoming-due notifications), VeyrandiUI (Settings rows, link routing), and App (composition, Live Activity, intents).
- No ledger write from any extension or intent. No new third-party dependency.
