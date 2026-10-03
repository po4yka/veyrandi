# J-102 — Anthropic workspace and retention eligibility

Status: Planned.

## Goal and linked features

Use the intended Anthropic API workspace only when the selected model meets the user's privacy requirements. Links: [F-192](../../features/ai/f-192-anthropic-direct-analysis.md), [F-194](../../features/ai/f-194-model-capability-contracts.md), [F-195](../../features/ai/f-195-provider-usage-cost-recovery.md), and [F-160](../../features/ai/f-160-provider-selection.md) through [F-166](../../features/ai/f-166-run-history-control.md).

## Preconditions

A synthetic credential can access multiple workspaces. The user approves a remote scope to compare recurring costs. An eligible model has known capability evidence.

## Main path

1. Setup identifies the missing required workspace and asks the user to select its account context before a financial request exists.
2. The app reads model availability using that context and checks the model's documented retention and feature requirements.
3. The preview names Anthropic, the selected workspace, approved records, cost estimate, and relevant privacy limits.
4. The user confirms. Local read-only tools calculate comparable recurring totals.
5. The Messages adapter sends approved context with required version and account headers, then preserves returned blocks and stop reason.
6. A complete grounded answer shows usage and evidence; a suggestion remains a reviewable proposal.

## Result

The intended account receives the authorized request. The app does not equate consumer Claude access with API entitlement or call a routed model direct access.

## Recovery and alternatives

An unavailable workspace preserves setup. A retention-incompatible model is blocked rather than enabled by relaxing policy. Conflicting official policy descriptions remain visible. Truncated output requires review before a new attempt; no automatic provider switch occurs.

## Decisions

Current retention terms, native key handling, model exclusions, and App Attest suitability need review before implementation. No real account was tested.
