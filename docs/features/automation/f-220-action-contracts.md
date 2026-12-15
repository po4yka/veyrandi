# F-220 — Typed finance action contracts

Status: Partly implemented (change `complete-native-ui-inventory`, in Git history): record expense, income, and transfer actions open a draft for review; actual Siri and Shortcuts execution is not verified.

## Purpose

Make finance actions predictable building blocks in Shortcuts.

## Scope

- Expose localized actions with typed amount, currency, date, destination, account, category, and result fields; preserve exact decimal semantics.
- Distinguish creating a draft, explicitly recording complete input, and read-only queries. Reuse F-021 ledger validation and F-085 discovery.
- Use visible fixed values or prompts. Never infer a destination from whichever book happens to be open.
- Gate newer parameter types by OS; collections and union values still require explicit finance validation.

## Acceptance

- Invalid amounts, unresolved currency, or stale account identifiers create no record.
- An unattended action with missing required input stops or creates a clearly labeled draft under its approved policy; it cannot wait on a hidden prompt.

## Dependencies and decisions

Uses F-001–F-007, F-021, F-069, F-222–F-224. Use the shared command/replay boundary and default reviewed foreground write policy. Each action needs its typed schema and supported-mode evidence in its implementation specification. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
