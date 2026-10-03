# J-031 — Review a business period

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Inspect client-related income and costs in a separate context, then produce a user-entered summary.

[F-001](../../features/records/f-001-manual-transactions.md), [F-010](../../features/records/f-010-tags-payees-and-merchants.md), [F-026](../../features/records/f-026-pdf-receipts-and-statements.md), [F-047](../../features/planning/f-047-reports-filters-drilldown.md), [F-055](../../features/planning/f-055-business-client-summaries.md), [F-069](../../features/experience/f-069-private-spaces.md).

## Preconditions

A business context contains client income of 100 and related costs of 30. Personal records use another context. Tax classification is supplied by the user.

## Main path

1. Choose the business period and confirm its account and category inclusion.
2. Assign client labels and user-entered tax classifications to the relevant records.
3. Inspect totals of 100 income and 30 costs, then drill into each source record.
4. Export a readable statement and summary for the chosen context and period.

## Result

The selected difference is 70 under those inputs. Can the user explain it from included records? Yes. Personal activity stays outside the summary; the artifact names its currency, dates, and classification basis.

## Recovery and alternatives

A missing classification remains visible as incomplete. Unavailable rates prevent a complete converted total. A failed export leaves the saved ledger intact and provides a retry path.

## Decisions

Use exact client allocations, optional user labels/rates and record-linked exports. Incomplete classification is visible; space rights apply. No tax filing, invoice issuance, payroll or jurisdiction-specific liability calculation is included. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
