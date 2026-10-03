# J-095 — Switch and disconnect ChatGPT sessions

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Switch accounts without mixing credentials, then end local and provider access visibly.

[F-185](../../features/ai/f-185-chatgpt-authorization-sessions.md), [F-186](../../features/ai/f-186-chatgpt-plan-inference-usage.md), [F-072](../../features/experience/f-072-local-record-storage.md), [F-078](../../features/experience/f-078-optional-diagnostics.md).

## Preconditions

An approved integration has separate verified sessions for synthetic accounts A and B. Each session retains its own issued client identifier, workspace, scopes, and credentials.

## Main path

1. Inspect active account A and its workspace before opening analysis.
2. Select account B. Validate B's stored session or complete a separate pending authorization before activation; do not match accounts by email alone.
3. Load B's current model catalog and show B as the usage owner. Keep A's credentials separate and inactive.
4. When B needs renewal, serialize its refresh and atomically replace its credentials. Reject a returned identity or registration mismatch.
5. Choose disconnect. Stop new requests, cancel active work, attempt provider revocation using B's renewable session, and clear B's local credentials.

## Result

The application sends no request with mixed account credentials. Financial records remain local, and the user can distinguish local sign-out from confirmed remote revocation.

## Recovery and alternatives

A temporary outage retains a valid session for bounded recovery. Terminal refresh failure requires authorization. If remote revocation is unconfirmed, show that state and provider settings instructions; do not claim complete disconnection. Do not erase A's separate session.

## Decisions

Define account labels, workspace display, cancellation boundaries, and revocation retry policy. Registration mappings can remain for later approved sign-in.
