# J-116 — Cancel, revisit, and delete an AI run

Status: Planned.

## Goal and linked features

Cancel, revisit, and delete an AI run. Features: F-025, F-074–F-078, F-166, F-195.

## Preconditions

A selected route can generate a result. Its retention and cost disclosures are visible.

## Main path

1. Start one reviewed run and inspect preparation, submission, and partial-generation state.
2. Cancel generation. Preserve its cancelled or unknown external outcome without calling it a completed result.
3. Revisit an earlier validated result and inspect scope, input cutoff, route, and stale-source warnings.
4. Delete retained local history or preview a specific export with its evidence and privacy limits.

## Result

Cancelled, failed, partial, and complete attempts remain distinguishable. Local deletion does not promise deletion from an external provider.

## Recovery and alternatives

A late response cannot overwrite cancelled work or expose revoked data. Retrying is a visible new attempt and may incur another charge. A changed input invalidates dependent results.

## Decisions

F-166 owns request/attempt identity, session-only partial text, saved-result retention and 30-day trash. Retain unresolved usage state without raw prompts. Synchronized history follows [security and recovery](../../architecture/security-and-recovery.md); export scope remains explicitly reviewed.
