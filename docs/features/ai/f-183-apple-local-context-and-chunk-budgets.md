# F-183 — Apple local context and chunk budgets

Status: In the app.

## Purpose

Fit authorized evidence into local context with visible coverage and unchanged calculations.

## Scope

- Apply F-164 context selection, then budget instructions, prompts, history, response schemas, tools, tool results, and generated output together.
- Read runtime context capacity. Use available token-count APIs and reserve response and tool capacity.
- Reduce unnecessary fields before generation. Use separate sessions for bounded source chunks when one request cannot fit.
- Keep record identifiers, period boundaries, source totals, and omitted coverage with each chunk and combined explanation.
- Treat generated summaries as derived context. Re-query records for exact amounts and claims; summaries do not replace ledger evidence.

## Acceptance

- A large selection either produces a bounded explanation with visible coverage or asks the user to narrow the task; it never claims to inspect omitted records.
- Context exhaustion, failed chunks, or an unavailable token counter preserve source totals and stop unsupported combined claims.
- Chunk boundaries do not double-count records or split a transfer into false income and expense.

## Dependencies and decisions

F-164 owns provider-independent retrieval. This feature owns Apple local capacity and session budgets. Exact budgets depend on runtime model and SDK availability. Choose retrieval and chunk sizes during implementation. No embedding provider or universal capacity is approved.
