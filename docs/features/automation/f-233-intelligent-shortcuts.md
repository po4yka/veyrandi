# F-233 — Intelligent shortcut composition and model boundaries

Status: Planned.

## Purpose

Use intelligent system actions with minimized finance context and reviewed generated results.

## Scope

- On eligible iOS 27 devices, guide natural-language shortcut creation and inspection of the generated action graph before activation.
- Distinguish external Shortcuts Use Model selection from the app's own AI route; enhanced models, web retrieval, transcript inspection, and system quotas have separate boundaries.
- Expose only approved entity fields. Treat model output as a draft or explanation; validate totals through deterministic services and never let source text grant write authority.
- Warn that returned action content can enter model transcripts or downstream storage beyond app control. Keep ordinary deterministic workflows usable without AI.

## Acceptance

- A generated workflow with an external model or web step needs its own disclosure; local app computation does not make that workflow local-only.
- A fabricated amount, rank, or account reference is rejected or reviewed; model selection cannot silently enable paid app inference or ledger writes.

## Dependencies and decisions

Uses F-014–F-016, F-076, F-140–F-153, F-160–F-167, F-220–F-223, F-232. Exact Core results and stable evidence validate model output; generated writes require separate ordinary review and explicitly selected disclosure. Supported system models, quotas and structured outputs need runtime evidence. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
