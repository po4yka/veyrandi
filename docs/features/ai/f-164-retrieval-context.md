# F-164 — Financial retrieval and context preparation

Status: In the app.

[F-161](f-161-analysis-scope-coverage.md) describes the built scope of Ask AI.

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
