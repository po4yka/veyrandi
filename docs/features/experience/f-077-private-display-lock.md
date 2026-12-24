# F-077 — Private display and app access

Status: In the app.

## Purpose

Reduce casual exposure of financial information on the device and system surfaces.

## Scope

- Plan biometric authentication with a clearly defined fallback.
- Offer amount blur and privacy-safe previews without changing source values.
- Define lock timing for launch, background return, and sensitive actions.
- Apply display privacy to widgets, notifications, app previews, and shortcuts.
- Provide accessible labels for hidden amounts and authentication states.

## Acceptance

- Enabling amount blur hides displayed values while calculations and stored amounts remain unchanged.
- Unavailable or cancelled biometric authentication follows the approved fallback without bypassing the lock or trapping recoverable user data.

## Dependencies, defaults and gates

Default to normal opening with optional device-authentication lock, protected snapshots and quick value hiding. The first stage covers the app snapshot only while amounts are hidden, and the lock stage widens the trigger. Lock policy covers accessibility, widgets and cached outputs. Key access/recovery follows the security contract; a custom numeric passcode requires its own verified implementation.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
