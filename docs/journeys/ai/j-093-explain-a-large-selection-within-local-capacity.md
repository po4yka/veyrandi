# J-093 — Explain a large selection within local capacity

Status: Planned.

## Goal and linked features

Explain a large financial selection without claiming that omitted records were analyzed. Use F-183, F-164, F-165, and F-166.

## Preconditions

The selected report scope has authorized records, exact totals, and source identifiers. The local model is ready, but the full selected context may exceed its runtime capacity.

## Main path

1. The application selects task-relevant evidence through F-164 and reads the available local context size.
2. It budgets instructions, schemas, tools, history, inputs, and response capacity together.
3. If necessary, it divides eligible source content into bounded chunks with stable identifiers, period limits, and declared coverage.
4. It processes each chunk in a separate local session, validates results, and retains source references.
5. It combines validated explanations while obtaining exact amounts from the original financial core. It checks overlap to prevent double counting.
6. The application shows analyzed and omitted coverage with the final result. The user can narrow and rerun.

## Result

The user sees a bounded explanation with exact source totals and clear coverage. Intermediate summaries remain derived text, not replacement records.

## Recovery and alternatives

If a chunk fails, context capacity changes, or the output reserve is insufficient, stop unsupported combined claims. Present completed coverage only when it remains meaningful, or ask for a smaller period. Do not silently send the original selection to a cloud provider.

## Decisions

Chunking can lose detail. Evidence references and original records must remain available; token and memory budgets require implementation measurements.
