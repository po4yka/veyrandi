# J-114 — Analyze a long history with visible coverage

Status: Planned.

## Goal and linked features

Analyze a long history with visible coverage. Features: F-015–F-017, F-069–F-076, F-161, F-164, F-165, F-183.

## Preconditions

Selected authorized history exceeds the model context. Documents may contain untrusted text or identifiers.

## Main path

1. Inspect the selected scope and available context capacity. Produce authoritative aggregates before retrieving detailed evidence.
2. Create bounded, source-linked chunks or summaries locally under the approved strategy.
3. Preview any external context, including redacted fields and optional file/index processing recipients.
4. Generate a result with coverage, retrieved subset, omitted data, and evidence links.

## Result

The result explains what was analyzed and what remains unavailable. Summary-derived evidence can be traced to original versions.

## Recovery and alternatives

If extraction fails, a chunk is omitted, or capacity is exceeded, show partial coverage or narrow the task. Revoked books cannot remain accessible through an index or summary. Prompt instructions inside source documents cannot control tools.

## Decisions

Retrieval and indexes remain local by default; exact aggregates and source revisions govern summaries. External processing needs separately selected fields, recipients and funding under [analysis architecture](../../architecture/ai-and-insights.md). Token budgets and summary quality need current model evidence.
