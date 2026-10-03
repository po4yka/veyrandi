# J-104 — Model refresh to task eligibility

Status: Planned.

## Goal and linked features

Choose a model that can satisfy the task's output and privacy contract, during catalog changes or offline use. Links: [F-194](../../features/ai/f-194-model-capability-contracts.md), [F-191](../../features/ai/f-191-openai-direct-analysis.md), [F-192](../../features/ai/f-192-anthropic-direct-analysis.md), [F-193](../../features/ai/f-193-openrouter-route-policy.md), and [F-160](../../features/ai/f-160-provider-selection.md), [F-164](../../features/ai/f-164-retrieval-context.md), and [F-165](../../features/ai/f-165-grounded-output-quality.md).

## Preconditions

The synthetic user has a validated profile and an older cached model list. A spending explanation requires structured evidence, read-only calculation tools, and a defined output limit.

## Main path

1. The user opens model selection and sees the catalog's retrieval time and account context.
2. A bounded refresh reads available model IDs. The app joins each ID with current documented capability and route evidence.
3. The selector marks a model with unknown structured-output support as ineligible and gives the specific reason.
4. The user selects an eligible model. The preview includes its endpoint, privacy limits, context budget, and dated price basis.
5. Before dispatch, the app checks that required parameters are supported and that the selected model or alias has not changed.
6. The response retains requested and returned identity, native completion state, and normalized evidence fields.

## Result

The selected task has a traceable capability contract. A catalog entry alone is never treated as proof of successful analysis or account permission.

## Recovery and alternatives

Offline mode keeps the cached list readable but blocks unvalidated remote execution. A retired or changed alias prompts review. Unsupported parameters stop dispatch. Partial output remains partial after normalization.

## Decisions

Preserve exact requested/returned model IDs and recheck stale capabilities before use; a changed alias cannot silently substitute a model in a reviewed run. Catalog pagination/rate bounds and capability sources require current provider evidence under [model contracts](../../features/ai/f-194-model-capability-contracts.md).
