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

Choose action authentication, execution targets, protected storage, handoff, and deferred-work policy.
