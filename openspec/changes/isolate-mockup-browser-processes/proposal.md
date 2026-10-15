# Owned browser test processes

## Why

The shared single-page mockup helper still uses the default Chrome profile. Concurrent checks can attach to another browser session, and a timeout can leave descendants alive.

## What Changes

Use a unique owned profile and process group for every Chrome launch. Clean up only that owned group on completion or failure. Preserve exact assertions and timeout values.

## Capabilities

### Modified Capabilities

- `development-workflow`: correct validation tool context and ownership.

## Impact

Local validation tools and their public Python regression tests only. No app, financial schema, signing, device or production dependency changes.
