# J-131 — Query an exact scoped finance summary

Status: Planned.

## Goal and linked features

Query an exact scoped finance summary. Features: F-221, F-222, F-230, F-236.

## Preconditions

An authorized book has synthetic transactions and a selected currency basis.

## Main path

1. Configure period, book, actual/planned basis, and permitted returned fields.
2. Run a read-only query and inspect exact totals, coverage, currency, and evidence.
3. Pass the approved result to a local display step or choose another disclosed downstream step.
4. Change filters and rerun without changing the underlying ledger.

## Result

A scoped result remains distinct from an account balance, forecast, or unlabeled number.

## Recovery and alternatives

No records gives a defined empty result; missing rates gives unavailable affected totals. Revoked access stops resolution and output. Previously emitted downstream copies cannot be recalled.

## Decisions

Queries use explicit scoped filters and deterministic Core results; disclose only reviewed minimal fields under [action contracts](../../automation/action-contracts.md). Limits, result types and protected output require SDK/runtime evidence.
