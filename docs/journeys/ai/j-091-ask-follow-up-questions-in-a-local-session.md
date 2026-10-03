# J-091 — Ask follow-up questions in a local session

Status: Planned.

## Goal and linked features

Understand a selected financial report through local follow-up questions. Use F-181, F-161, F-162, F-165, F-166, and F-051.

## Preconditions

Local readiness checks passed. The user selected one space, one period, and a declared currency basis. The source snapshot and read-only tool scope are available.

## Main path

1. The user asks why spending changed within the selected period.
2. The application creates a fresh local session with trusted instructions and the authorized evidence scope.
3. It runs one response and validates the explanation against source evidence before display.
4. The user asks a follow-up about one category. The application keeps the same session only while the scope and snapshot remain valid.
5. The user selects another space or period. The application starts a new scoped session instead of carrying unrelated history into the request.
6. The user can cancel generation or remove the derived result under the shared history policy.

## Result

Each answer shows its period, source coverage, and limitations. No explanation changes a record, budget, investment, subscription, or payment.

## Recovery and alternatives

If a response is already active, wait or cancel it before another request in the same session. If evidence changes, invalidate the old result and let the user rerun. A refusal or guardrail failure leaves the report available and offers a narrower supported question. No failure selects an external provider.

## Decisions

F-166 owns saved history and session-only partial output. A follow-up retains the authorized scope; a scope change starts a new permission-checked context. Model/OS session behavior still needs device evidence.
