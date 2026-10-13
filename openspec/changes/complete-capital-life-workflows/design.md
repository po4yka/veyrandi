# Design

## Context

See proposal.md. The root uses one session ledger, PAGES/ACTION_HANDLERS, P1 lifecycle hooks and a shared received-funding read. The requested families need commands rather than summary cards.

## Goals / Non-Goals

Complete the quoted mockup journeys using existing native-style lists, grouped forms, sheets and reviewed commands. Preserve the default root composition. Native adapters and system execution remain outside scope; HTML numbers and renders do not prove native exact arithmetic or durability.

## Decisions

- Add one capital/life lane with per-space typed collections. Reuse PAGES and the existing ledger/write/role boundary rather than isolated demonstration ledgers. Family forms expose meaningful fields, not raw record payloads.
- Use one reviewed command draft with generation capture, idempotent identity and validation. Precompute effects before the single session write; failures retain input. Financial principal rows remain neutral and fees are separate expenses.
- Share the goal objects used by plan funding. Received reserves count once across goals, budgets and plans. Linked account transfers retain provenance; suggestions remain estimates.
- Keep dated trade quantities and lot basis, quote histories and economic identity separate. Exact scaled quantities and rational minor-unit examples retain their method; display quantization is explicit. Missing sources stay missing.
- Work/business/list/habit/warranty records reference actuals instead of copying them. Estimates have no cash effects. Source correction/trash changes current reads, while retained scenario/proof snapshots show divergence.
- Keep the root default appearance and add bounded navigation in More/Add and existing rows. Use existing grouped editors and native component candidates. No unique motion is introduced.

## Risks / Trade-offs

- Nine families share sources: integration checks verify one cash/funding/actual effect and scoped claims.
- Stale or foreign drafts: confirmation validates active key, role and captured source generation.
- Prototype arithmetic: public worked examples are checked; native exact calculations and durable atomic writes remain unverified.
- Large root file: insert one bounded lane and hooks; leave embedded fonts, icons and animation assets unchanged.
- Mobbin goal and list previews were inspected in ignored research notes. 60fps is unavailable; existing motion is retained.

No migration or compatibility layer is introduced.
