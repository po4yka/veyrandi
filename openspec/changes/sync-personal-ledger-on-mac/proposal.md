## Why

A person can record expenses on both a Mac and an iPhone. Today the Mac keeps a separate local book.

## What Changes

- Let the person enable encrypted iCloud sync on the Mac or join the personal book from the iPhone with its recovery kit.
- Keep other local books accessible. Send saved changes and receive new expenses while the app is active.

## Capabilities

### New Capabilities

### Modified Capabilities

- `local-data-services` extends encrypted personal book sync to the native Mac app.

## Impact

The Mac target uses the existing private CloudKit container, device Keychain, sync engine, and local book registry. Both app IDs need access to the same container and environment.
