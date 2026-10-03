# J-133 — Compose a batch with visible partial outcomes

Status: Planned.

## Goal and linked features

Compose a batch with visible partial outcomes. Features: F-223, F-220, F-022, F-024, F-231.

## Preconditions

A selected synthetic batch contains one valid item and one item with unresolved currency.

## Main path

1. Normalize the selected items while retaining source and explicit operation identity.
2. Validate each row and inspect the selected batch atomicity policy.
3. Create eligible drafts or commit only rows authorized by that policy.
4. Inspect saved, rejected, and unresolved results separately; retry only eligible items.

## Result

Partial outcomes do not become a false all-saved response or repeated spending.

## Recovery and alternatives

A save may complete before a response is interrupted; reconcile its operation first. Similar amounts do not prove duplicate identity. Generated input cannot bypass review.

## Decisions

Use [domain batch and replay rules](../../domain-model.md): manual changes are atomic; imports may commit an explicitly reviewed valid selection atomically. Preserve unresolved rows and stable operation/row identities. Runtime payload limits and source retry rules need implementation evidence.
