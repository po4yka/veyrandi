# J-149 — Launch and return from a reviewed shortcut

Status: Planned.

## Goal and linked features

Run a selected workflow from the app and understand its return state. Features: F-068, F-223, F-224, F-237.

## Preconditions

The user has installed a shortcut, selected its name, and reviewed the workflow and any outbound input.

## Main path

1. Select Run or Edit for the configured shortcut and inspect the limited input disclosure.
2. Open the encoded system URL through a deliberate foreground handoff.
3. Complete or cancel the workflow in Shortcuts.
4. Validate the returning route and pending request; show the callback state as unverified workflow output.
5. Resolve any app-owned operation to its current saved or draft state before displaying financial success.

## Result

The user can launch a selected workflow and recover without turning a callback into write authority.

## Recovery and alternatives

A renamed or absent shortcut requires rebinding. No callback leaves an unknown state with safe manual return. Errors disclose no private input. A malformed or unsolicited callback cannot mutate data. Inspect current records before any retry.

## Decisions

Select callback route validation, request identity and expiry, allowed input, no-return handling, and real-device foreground tests.
