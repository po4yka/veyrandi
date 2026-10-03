# J-115 — Reject a fabricated total or statistical claim

Status: Planned.

## Goal and linked features

Reject a fabricated total or statistical claim. Features: F-007, F-047, F-140–F-153, F-162, F-165, F-182.

## Preconditions

A generated draft result and its source/calculation references are available; the example data is synthetic.

## Main path

1. Compare a generated expense total with the deterministic selected ledger total.
2. Check claimed currency, period, paid/planned basis, and referenced records.
3. If a country or wealth statement appears, verify it against the compatible statistical result and source year.
4. Display only validated claims; show a corrected sourced value, qualification, or withheld conclusion for failures.

## Result

A schema-valid answer is not enough. The final explanation retains authoritative values and rejects unsupported ranks.

## Recovery and alternatives

If evidence is missing or incompatible, preserve the original report and identify the unavailable claim. After a model/OS update, rerun the approved synthetic task evaluations before claiming continued support.

## Decisions

Validate money against Core results and citations against scoped stable evidence IDs. Missing, stale and incompatible evidence stays explicit under [output quality](../../features/ai/f-165-grounded-output-quality.md). Model-specific quality thresholds and unsupported task behavior need synthetic evaluation and provider evidence.
