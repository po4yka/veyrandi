# Proposal

## Why

A real first-launch Settings capture remains on Notifications progress before authorization or scheduling. The session stays busy until its read returns. The adapter currently has two unbounded read awaits. An earlier retained startup trace identifies an unreturned authorization-settings read. A fresh Settings probe returned healthy results; the exact older Settings await remains unproved. No underlying OS cause is asserted.

## What Changes

- Bound each read-only authorization-settings or pending-request wait to five seconds and honor caller cancellation.
- Complete the app wait exactly once; ignore late or duplicate OS callbacks without claiming to cancel the OS query.
- Preserve the existing truthful unknown status and explicit Recheck recovery, strict pending validation, permission and scheduling commands.
- Qualify the positive first-grant and explicit recovery routes through the real adapter, independently of synthetic race tests.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `notification-services`: bounded readback with explicit recovery and unchanged execution authority.

## Impact

Only the notification integration adapter, a narrow callback-read helper, focused integration tests, the existing NativeNotificationTests positive route and required generated project references are planned. NativeNotificationService, UI copy, Settings footers, permission and add/remove commands stay outside this slice. No dependency, schema or compatibility change applies.
