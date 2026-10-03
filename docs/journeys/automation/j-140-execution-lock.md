# J-140 — Handle locked or unsupported action execution

Status: Planned.

## Goal and linked features

Handle locked or unsupported action execution. Features: F-230, F-224, F-071, F-077, F-089.

## Preconditions

A trigger or manual action starts while protected data, authentication, or required UI may be unavailable.

## Main path

1. Check OS, action modes, permitted execution target, authentication, and destination access.
2. If needed, request an eligible foreground/unlock handoff; otherwise produce a blocked or deferred result.
3. Validate complete input and authorization again before saving or returning sensitive output.
4. Inspect actual completion status after resuming rather than assuming the trigger succeeded.

## Result

System locked-running settings never bypass app data protection or prove a saved record.

## Recovery and alternatives

Denied unlock, missing foreground capability, revoked book, or unsupported target produces no private result or wrong-space write. Exact unattended behavior needs runtime validation per trigger.

## Decisions

Default to foreground authenticated entry or handoff. Unavailable protected data blocks or defers without exposing values; deferred work rechecks current access and versions. Supported execution targets and lock behavior need runtime evidence under [action contracts](../../automation/action-contracts.md).
