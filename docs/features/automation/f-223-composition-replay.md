# F-223 — Composable results, batch actions, and replay control

Status: Planned.

## Purpose

Connect actions without losing provenance or recording the same event twice.

## Scope

- Return typed draft/record references, outcome, source, warnings, and scope for downstream actions.
- Compose normalize, validate, classify by approved rules, create draft, inspect, and explicit commit steps; generated text is untrusted input.
- Bound batches and distinguish each row's result. Preserve successful items and explain partial failure under the selected atomicity policy.
- Use persistent app-side operation identity for retries; amount/merchant/time similarity produces duplicate candidates, not certain identity.

## Acceptance

- A replay with a known operation identity resolves its recorded result rather than posting again.
- Two distinct purchases of the same amount remain separate; a checkpoint alone cannot guarantee exactly-once processing.

## Dependencies and decisions

Uses F-003, F-011, F-014–F-016, F-022, F-024, F-220, F-227, F-231. Use [command replay and batch rules](../../domain-model.md): manual batches are atomic, and an import commits an explicitly reviewed valid selection atomically. Durable row/command identity prevents replay; uncertain overlap goes to review. Runtime payload/batch limits need observed evidence. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
