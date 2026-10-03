# Design

## Context

See [proposal.md](proposal.md) for the outcome. The current product brief lists
five broad finance areas. Source evidence is local and ignored. The catalog must
be useful without external product names, links, screenshots, or source files.

## Goals / Non-Goals

**Goals:** stable feature IDs, one concise description per feature, and a complete
functional coverage check. Distinguish ledger records, plans, valuations, and
subscription events throughout the catalog.

**Non-Goals:** application implementation, UI assets, provider selection, prices,
priority ranking, production module design, or new platform targets.

## Decisions

- Use `docs/features/README.md` as the single registry. A large single document
  would make individual feature review and later specification links harder.
- Use three folders for records, planning, and experience. Each feature gets one
  stable ID and one file. Closely related controls stay in the same feature.
- Each description has purpose, scope, observable acceptance checks, and dependencies
  or decisions. These are planning checks; later OpenSpec changes define the
  authorized behavior and public test boundaries before production implementation.
- Mark the whole catalog Planned. Future companion platforms remain future scope.
  Feature inclusion does not approve dependencies, purchases, prices, or schedules.
- Keep the detailed evidence-to-feature mapping and media in ignored local output.
  Tracked documents use task-based product language. A neutral coverage map links
  functional areas to feature IDs.
- Give three agents separate folders and ID ranges. The parent owns the registry,
  product-brief link, coverage review, and final validation.

## Risks / Trade-offs

- Broad scope can hide a small first release → keep implementation order open and
  select a bounded feature change before coding.
- Public evidence contains unknowns and future plans → include known functionality,
  record decisions, and avoid claims that this app implements it.
- Shared concepts can duplicate descriptions → use one owning feature and link
  dependencies during the parent review.
- Neutral wording removes public provenance → retain the private ignored mapping
  for this local planning review; a fresh checkout still has the complete catalog.

No production state, concurrency, data schema, deployment, or migration changes
are part of this documentation change. Repository pre-release rules remain active.
