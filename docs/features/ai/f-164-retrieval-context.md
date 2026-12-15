# F-164 — Financial retrieval and context preparation

Status: Partly implemented (changes `add-ask-ai-spending-explanation` and `extend-ask-ai-spending`, in Git history).

Implemented on 2026-11-03: Ask AI "Spending this month" compares net spending per category of selected accounts in one currency, for the cutoff month through the cutoff and the same days of the previous month. The finance core calculates every amount; the model receives fact identifiers, change kinds, and ranks, and only selects drivers and offsets, which the app validates. All categories shows the full list without the model. Since `extend-ask-ai-spending`: the period is this month, the last 7 or 30 days, or from a chosen day; accounts in several currencies convert at the rates kept with the reviewed request; each category opens its records. Opt-in live tests check the Apple model and a cloud provider (see `docs/testing.md`). Other financial domains are not implemented.

## Purpose

Prepare a relevant, permission-checked context without silently losing important financial coverage.

## Scope

- Query exact aggregates locally and retrieve bounded supporting records; expose the original scope, retrieved subset, and omitted data.
- Plan chunking, summaries, and source-linked indexing for long histories and documents, with model-specific context budgets.
- Keep each derived summary linked to its source version; invalidate it after corrections, revoked access, or changed extraction.
- Preview external fields and recipients. Apply redaction before any remote embeddings, reranking, file upload, or inference; those are separate optional data flows.

## Acceptance

- A context overflow yields a narrower request or labeled partial result; it cannot pretend to analyze the entire selected history.
- An index cannot retrieve a revoked book, and an edited receipt invalidates dependent context without rewriting the actual transaction.

## Dependencies and decisions

Uses F-015–F-017, F-047, F-069–F-076, F-161, and F-183. Local permission-scoped indexing and immutable source revisions are the defaults under [analysis architecture](../../architecture/ai-and-insights.md). Deterministic totals remain authoritative; summaries retain their coverage. Retrieval/token limits and summary evaluations need current model evidence. No vector database, remote store, or embedding provider is selected.
