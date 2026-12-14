# F-194 — Model discovery and capability contracts

Status: Implemented without live-key checks (change `add-byok-cloud-ai`, in Git history).

## Purpose

Offer models that satisfy the selected task and privacy policy with explicit capability evidence.

## Scope

- Read bounded model catalogs, retain retrieval time, and distinguish public catalog presence from account permission and successful task support.
- Record input modalities, context and output limits, structured output, read-only tool calls, streaming, reasoning controls, retention, and route restrictions.
- Translate Responses items, Messages blocks, and routed API output into a common result while preserving provider-specific completion and refusal states.
- Reject unsupported required parameters; never silently drop privacy, output-schema, tool, or numerical-grounding constraints.
- Show stale, retired, changed-alias, unavailable, and unknown-capability states; require review before a changed model or route is used.

## Acceptance

- A catalog entry without required structured output remains ineligible for a task that requires it.
- A stale catalog remains readable offline, but cannot prove current authorization or enable an unvalidated remote run.
- A partial provider response preserves its native stop reason and cannot be normalized into a successful complete answer.

## Dependencies and decisions

Depends on F-160, F-164, F-165, and F-190 through F-193. Retain exact requested/returned model identities; a changed alias does not silently alter an approved run. Refresh capabilities before use when stale or invalidated and fail unavailable checks visibly. Current model IDs, catalog limits and adapter behavior require provider evidence. Native HTTP is a candidate; no Swift SDK dependency is selected.
