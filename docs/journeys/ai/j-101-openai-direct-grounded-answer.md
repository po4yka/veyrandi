# J-101 — Direct OpenAI request to grounded answer

Status: Planned.

## Goal and linked features

Obtain a direct API answer from the user's selected OpenAI account with visible evidence and storage controls. Links: [F-191](../../features/ai/f-191-openai-direct-analysis.md), [F-194](../../features/ai/f-194-model-capability-contracts.md), [F-195](../../features/ai/f-195-provider-usage-cost-recovery.md), and [F-161](../../features/ai/f-161-analysis-scope-coverage.md) through [F-166](../../features/ai/f-166-run-history-control.md).

## Preconditions

A synthetic validated profile can use the selected model. The user permits remote processing and chooses one space and one month. The request asks why spending changed. No payment or ledger-write tool is available.

## Main path

1. The app checks account context, model capability, current privacy requirements, and estimated API cost.
2. The preview identifies OpenAI as recipient and shows the selected records, omissions, and disabled storage request.
3. The user confirms. Deterministic read-only calculations produce totals and evidence identifiers for the approved scope.
4. The adapter sends the minimal context through Responses without unapproved hosted tools or additional recipients.
5. The app distinguishes text, tool requests, refusal, and completion state while a response arrives.
6. A completed answer displays grounded totals, covered dates, exact model identity, usage, and cost status.

## Result

The user can inspect the answer and its source records. Financial values remain unchanged. Disabled response storage is described separately from other provider retention.

## Recovery and alternatives

Missing permission or an incompatible model stops before transmission. A refusal remains visible. A broken stream leaves an incomplete result. A different provider requires a new recipient and cost review; cancellation follows F-166.

## Decisions

Native credential handling and regional API choice remain open. Zero Data Retention requires applicable provider approval and feature eligibility.
