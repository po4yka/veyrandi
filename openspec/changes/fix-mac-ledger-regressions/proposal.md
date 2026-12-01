## Why

The Mac audit found an expense saved to the wrong account, a partial expense amount, stale windows and a test configuration that can select a personal book.

## What Changes

Fix the four data and isolation defects. Accept system time zone aliases, resume polling after Low Power Mode, keep grant tokens out of shell history and build affected Mac changes on pull requests.

## Capabilities

### New Capabilities

### Modified Capabilities

- `app-shell`: Mac entry, expense display, window refresh, polling and agent connection.
- `development-workflow`: Mac build coverage and isolated test launches.

## Impact

The change affects the Mac app, shared date validation, desktop tests and Apple CI.
