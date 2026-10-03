# F-224 — Automation profiles, setup, and health

Status: Planned.

## Purpose

Set up bounded finance workflows with a visible source, destination, and recording policy.

## Scope

- Guide action selection and trigger configuration in Shortcuts; retain a local profile describing mappings, source, book, account, category, and consent.
- Default uncertain capture to reviewable drafts. Optional deterministic recording requires an explicitly approved complete-input policy.
- Offer synthetic validation before enabling a user-configured workflow. Track observed app invocations and errors separately from user-reported configuration.
- Explain disable, change, and restore steps. Do not claim the app can enumerate, create, or verify all personal system automations.

## Acceptance

- A synthetic run proves only the action path and mappings, not receipt of all future events.
- A deleted destination blocks new writes. No recent invocation means unknown activity, not proof the system automation is disabled.

## Dependencies and decisions

Uses F-019–F-022, F-068, F-089, F-220, F-228, F-230. Decide profile storage, policy review, setup status, and safe local diagnostics. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
