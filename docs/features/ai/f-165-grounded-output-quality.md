# F-165 — Evidence-backed AI output and quality controls

Status: Partly implemented (changes `add-ask-ai-spending-explanation` and `extend-ask-ai-spending`, in Git history).

Implemented on 2026-11-03: Ask AI "Spending this month" compares net spending per category of selected accounts in one currency, for the cutoff month through the cutoff and the same days of the previous month. The finance core calculates every amount; the model receives fact identifiers, change kinds, and ranks, and only selects drivers and offsets, which the app validates. All categories shows the full list without the model. Since `extend-ask-ai-spending`: the period is this month, the last 7 or 30 days, or from a chosen day; accounts in several currencies convert at the rates kept with the reviewed request; each category opens its records. Opt-in live tests check the Apple model and a cloud provider (see `docs/testing.md`). Other financial domains are not implemented.

## Purpose

Keep generated explanations consistent with authoritative financial data and make unsupported claims visible.

## Scope

- Use a common result structure for claims, evidence, calculation references, scope, assumptions, warnings, and proposals.
- Validate syntax and semantics separately; compare numerical claims with deterministic money and statistical calculations.
- Reject fabricated references, unsupported ranks, wrong currencies, incompatible periods, and claims that a planned item was paid.
- Define synthetic evaluations for missing data, refusals, prompt injection, misleading documents, large histories, and changed model behavior.

## Acceptance

- A generated total that disagrees with the authoritative result is corrected from evidence or withheld; schema conformity alone cannot pass it.
- After a model or OS change, its approved task evaluations must pass before the same behavior is treated as supported.

## Dependencies and decisions

Uses F-007, F-047, F-140–F-153, F-162–F-164, and F-182. Validate monetary claims against Core results and citations against scoped record/snapshot identities under [analysis architecture](../../architecture/ai-and-insights.md). Missing, stale or incompatible evidence stays explicit. Task-specific quality thresholds require synthetic evaluation and supported-model evidence. No hidden chain of thought is requested or stored.
