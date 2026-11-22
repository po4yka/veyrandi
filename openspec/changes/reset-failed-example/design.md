# Design

## Context

`NativeFirstLaunchView` owns the example: it creates the example configuration
beside the personal one, seeds it once, and passes it to `NativeAppView`. Both
views show an error state. The example lives in one directory beside the
personal store, with its own identity, registry, preferences, and attachments.

## Goals / Non-Goals

**Goals:**
- Give the example error an action that can succeed.
- Keep personal data and the personal choice unchanged.

**Non-Goals:**
- Recovery for personal stores. Their Retry stays.
- Reading or upgrading an old example store.

## Decisions

- `NativeFirstLaunchView` owns the reset and passes it to `NativeAppView` as a
  closure, so one place deletes and reseeds the example.
- The reset removes the example reminder, the old seed flag, and the whole
  example directory. The next open creates a new identity and seeds again.
  Deleting is simpler than repairing and works for every cause.
- The button text is Reset example, not Retry, because it deletes the records
  that the person added to the example.
- Test boundary: the UI test passes `-native-test-damaged-example`. In DEBUG
  builds this deletes the seeded example ledger once, before the first reset.

## Risks / Trade-offs

- Records added to the example are lost on reset. They are example records,
  and the button text says that the example is reset.
