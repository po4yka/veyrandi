# F-231 — Action cancellation, undo, and long-running work

Status: Planned.

## Purpose

Make interrupted or reversible action results understandable without pretending to reverse outside effects.

## Scope

- Assess iOS 26 undo, iOS 26.4 cancellation, and conditional iOS 27 long-running intents and localized typed errors.
- Honor structured cancellation; preserve saved-operation identity and reconcile unknown outcomes after timeouts or termination.
- Declare undo only for genuine reversible local operations with access and conflict checks. Do not undo unrelated later edits or external payments.
- Use eligible long-running execution for a bounded selected task; system support is not unlimited background work or guaranteed automatic retries.

## Acceptance

- Cancellation before commit saves nothing; after an uncertain response, query the known operation rather than blindly duplicate it.
- Undo failure leaves an explicit state and preserves current data. Model refusal and authorization failure cannot become success.

## Dependencies and decisions

Uses F-003, F-022, F-073, F-166, F-223, F-230. Use [domain command rules](../../domain-model.md) for atomic manual batches, reviewed import selections, replay and 30-day trash. Undo is a separate version-checked inverse command for an eligible local change; an unsupported or stale inverse remains unavailable. Task limits and OS undo/cancellation surfaces need runtime evidence. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
