# F-011 — Classification rules and suggestions

Status: In the app.

## Purpose

Reduce repeated categorization while keeping the result inspectable. Rules and optional suggestions must identify their basis and must not silently reinterpret saved financial history.

## Scope

- Define merchant-based rules for category, account, tags, or destination space.
- Offer recent or frequently used categories during entry.
- Provide optional category, description, and icon suggestions where supported.
- Preview the proposed classification and permit a user correction.
- Apply changed rules to future drafts; review any requested historical reclassification separately.

## Acceptance

- A matching rule shows its result in the draft and the user can replace it before saving.
- Conflicting rules or an unknown merchant produce a visible choice or unclassified draft.
- A failed or cancelled suggestion does not save a record or change past classifications.

## Dependencies and decisions

Rules have an explicit rank and the lowest rank wins. Contradictory actions at equal rank require review; compatible actions at equal rank merge. Archived rules do not apply. Rules cannot silently rewrite accepted history. Automatic acceptance needs an explicit deterministic route policy; AI suggestions need separate consent and review. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
