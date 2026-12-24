# F-181 — Apple local analysis sessions

Status: In the app.

## Purpose

Explain selected financial evidence through bounded, read-only local sessions.

## Scope

- Start a fresh SystemLanguageModel session for a separate analysis. Keep a session only for follow-up questions within the same authorized scope.
- Bind each session to its financial snapshot, period, currency basis, input language, and allowed tools.
- Permit one active response per session. Support cancellation and discard late output from an obsolete request.
- Treat record notes and imported text as untrusted content. Keep app instructions separate from those inputs.
- Present refusals, guardrail failures, and unavailable states without changing the ledger or silently switching to cloud processing.

## Acceptance

- A follow-up uses the declared session scope and shows the evidence required by F-165; a scope change starts a new session or requires an explicit new selection.
- Cancellation, conflicting requests, or readiness loss cannot publish a stale response or write financial records.
- A local request uses local read-only tools; no tool transmits financial context to an external service.

## Dependencies and decisions

Reuse F-051 explanations, F-161 scopes, F-162 questions, and F-166 run history. Session transcripts consume context and may contain private data. Storage and removal follow the shared history policy. Model output provides explanation; deterministic services own calculations and financial facts.
