# F-077 — Private display and app access

Status: Planned.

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

## Dependencies and decisions

Depends on F-072, F-082, F-084, and F-085. Device-passcode versus app-passcode fallback, credential storage, recovery, and background snapshot handling remain open. A numeric app passcode is a planned option, not an approved credential feature or current implementation.
