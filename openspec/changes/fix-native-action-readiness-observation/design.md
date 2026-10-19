# Design

## Context

See proposal.md. The existing shared UI-test helper evaluates several native accessibility properties inside a ten-second XCTest predicate wait. The retained Budget failure reports only a false helper result and post-wait geometry.

## Decisions

Keep state and trace on the main actor. Preserve action existence, enabled state, actual native hittability, non-null, nonempty frame with a nonnegative origin, actual keyboard existence and exact action/keyboard clearance checks. Preserve the existing ten-second waiter and normal single tap at each call site. No timeout extension, activation fallback or retry is allowed.

Use monotonic elapsed time and record each evaluation's already-read property values and query durations. Retain the first32 evaluations and an overflow count. Preserve the original final geometry attachment and append the actual XCTest waiter result. Reading one frame twice in the same evaluation is unnecessary; use the already-read frame for both frame validity and keyboard clearance.

This is test-only observation and a redundant-query refactor. It does not establish a platform defect or a Budget source fix. A later correction must follow the recorded result; an unsuccessful native run stays unsuccessful. The original phone Budget contrast journey remains the public boundary, including all subsequent pixel and SDK checks.

## Risks

Native accessibility queries can take longer than the waiter deadline. Diagnostics must expose that condition and retain failure; they cannot guarantee a healthy host. Trace output is bounded and contains test geometry, not production logging. Product TDD is not applicable because no application behavior changes. The existing public native failure is retained; the instrumentation must be qualified by the same native method and final repository/compiler checks.
