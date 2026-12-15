# F-161 — Whole-data analysis scope and coverage

Status: Partly implemented (changes `add-ask-ai-spending-explanation` and `extend-ask-ai-spending`, in Git history).

Implemented on 2026-11-03: Ask AI "Spending this month" compares net spending per category of selected accounts in one currency, for the cutoff month through the cutoff and the same days of the previous month. The finance core calculates every amount; the model receives fact identifiers, change kinds, and ranks, and only selects drivers and offsets, which the app validates. All categories shows the full list without the model. Since `extend-ask-ai-spending`: the period is this month, the last 7 or 30 days, or from a chosen day; accounts in several currencies convert at the rates kept with the reviewed request; each category opens its records. Opt-in live tests check the Apple model and a cloud provider (see `docs/testing.md`). Other financial domains are not implemented.

## Purpose

Analyze all authorized financial domains while keeping the scope, gaps, and access boundaries inspectable.

## Scope

- Select private or shared books, time range, currencies, and domains; offer a reviewed all-authorized-data scope.
- Include eligible ledger, balances, budgets, services, goals, debts, holdings, valuations, jobs, trips, business records, purchase context, and approved statistical facts.
- Distinguish confirmed records, schedules, estimates, valuations, scenarios, and external observations. Show missing domains and incomplete periods.
- Use permission-checked snapshots; exclude credentials and unrelated identifiers. Documents and images need their own processing selection and disclosure.

## Acceptance

- A selected whole-data scope reports each included and omitted domain; partial history cannot produce a claim about all lifetime spending.
- A revoked shared book is excluded from new retrieval and derived results; another book cannot enter a request through a cached index.

## Dependencies and decisions

Uses F-069–F-076, F-140–F-153, F-160, and F-164. Use an immutable permission-checked [calculation snapshot](../../domain-model.md#life-tools-and-derived-results) with an explicit cutoff. Private documents and fields are excluded until selected; consent is scoped to the run/conversation under [product decisions](../../product-decisions.md). Source-specific input support remains a provider gate. Whole-data availability does not mean every row must leave the device or fit one prompt.
