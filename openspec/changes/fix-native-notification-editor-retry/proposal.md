## Why

A successful initial-load retry initializes the notification editor.

## What Changes

- Fix the bounded Settings view state and its visible and accessible projection.
- Add public boundary and installed-app regression tests.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: Notification editor recovers from initial load failure.

## Impact

Only the affected Settings UI and focused tests change. No data format, financial rule, dependency or production authority changes. The DEBUG App composition adds a controlled read-failure adapter only for an explicit validated isolated test namespace.
