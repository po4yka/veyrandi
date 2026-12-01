## Why

Nine iOS audit findings affect financial data, capture, and system responses.

## What Changes

Enforce book permissions and identity for export and capture. Apply the balance date to settlements. Preserve pending reminders, isolate startup from notification delays, and check the period covered by Siri answers.

## Capabilities

### Modified Capabilities

- `local-data-services` — CSV delivery for a book.
- `ledger-models` — Trip settlement cutoff.
- `planning-models` — Wallet capture identity within a book.
- `source-ingestion` — Durable capture from Shortcuts.
- `notification-services` — Local system reminder updates.
- `app-shell` — Upcoming payment answer coverage.

## Impact

The changes affect the iOS app and its existing Application, Persistence, Integrations, and UI modules.
