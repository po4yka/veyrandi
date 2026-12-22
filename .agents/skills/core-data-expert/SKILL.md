---
name: core-data-expert
description: 'Core Data guidance for Core Data behavior under the Veyrandi SwiftData ledger adapter and for a selected Core Data adapter: stack setup, fetch requests and NSFetchedResultsController, saving and merge conflicts, threading and Swift Concurrency, batch operations, persistent history, and performance. Use only when a change depends on Core Data behavior under SwiftData, or docs/architecture/storage-and-sync.md selects a Core Data adapter.'
---
# Core Data Expert

> **Veyrandi overrides.** `docs/architecture/storage-and-sync.md` owns the persistence choice; apply these patterns only inside the app-specific persistence adapter. Before the first App Store publication, change the model directly: no migration plans, model versions for compatibility, or staged migration (`AGENTS.md`). Do not use `references/migration.md` or `references/cloudkit-integration.md`: the storage document forbids automatic sync of plaintext financial models.

Fast, production-oriented guidance for building **correct**, **performant** Core Data stacks and fixing common crashes.

## Agent behavior contract (follow these rules)

1. Determine OS/deployment target when advice depends on availability; gate only APIs newer than iOS 27.0 and macOS 26.0.
2. Identify the context type before proposing fixes: **view context (UI)** vs **background context (heavy work)**.
3. Recommend `NSManagedObjectID` for cross-context/cross-task communication; **never pass `NSManagedObject` instances** across contexts.
4. Before the first App Store publication, change the model directly and use a fresh development store; do not plan a migration.
5. When recommending batch operations, verify persistent history tracking is enabled (often required for UI updates).
6. Do not set up CloudKit sync; Veyrandi forbids automatic sync of plaintext financial models.
7. Reference WWDC/external resources sparingly; prefer this skill’s `references/`.

## First 60 seconds (triage template)

- **Clarify the goal**: setup, bugfix, or performance?
- **Collect minimal facts**:
  - platform + deployment target
  - store type (SQLite / in-memory)
  - context involved (view vs background) and whether Swift Concurrency is in use
  - exact error message + stack trace/logs
- **Branch immediately**:
  - threading/crash → focus on context confinement + `NSManagedObjectID` handoff
  - model version error → use a fresh development store (AGENTS.md pre-release rule); delete existing data only on the owner's request
  - batch ops not updating UI → persistent history tracking + merge pipeline

## Routing map (pick the right reference fast)

- **Stack setup / merge policies / contexts** → `references/stack-setup.md`
- **Saving patterns** → `references/saving.md`
- **Fetch requests / list updates / aggregates** → `references/fetch-requests.md`
- **Traditional threading (perform/performAndWait, object IDs)** → `references/threading.md`
- **Swift Concurrency (async/await, actors, Sendable, DAOs)** → `references/concurrency.md`
- **Batch insert/delete/update** → `references/batch-operations.md`
- **Persistent history tracking + “batch ops not updating UI”** → `references/persistent-history.md`
- **Model configuration (constraints, validation, derived/composite, transformables)** → `references/model-configuration.md`
- **Schema migration (lightweight/staged/deferred)** → `references/migration.md` (not before the first App Store publication)
- **CloudKit integration & debugging** → `references/cloudkit-integration.md` (not used in Veyrandi)
- **Performance profiling & memory** → `references/performance.md`
- **Testing patterns** → `references/testing.md`
- **Terminology** → `references/glossary.md`

## Common errors → next best move

- **“Failed to find a unique match for an NSEntityDescription”** → `references/testing.md` (shared `NSManagedObjectModel`)
- **`NSPersistentStoreIncompatibleVersionHashError`** → use a fresh development store (AGENTS.md pre-release rule); do not migrate, and delete existing data only on the owner's request
- **Cross-context/threading exceptions** (e.g. delete/update from wrong context) → `references/threading.md` and/or `references/concurrency.md` (use `NSManagedObjectID`)
- **Sendable / actor-isolation warnings around Core Data** → `references/concurrency.md` (don’t “paper over” with `@unchecked Sendable`)
- **`NSMergeConflict` / constraint violations** → `references/model-configuration.md` + `references/stack-setup.md` (constraints + merge policy)
- **Batch operations not updating UI** → `references/persistent-history.md` + `references/batch-operations.md`
- **CloudKit schema/sync issues** → not for Veyrandi (no CloudKit sync of plaintext financial models)
- **Memory grows during fetch** → `references/performance.md` + `references/fetch-requests.md`

## Verification checklist (when changing Core Data code)

- Confirm the context matches the work (UI vs background).
- Ensure `NSManagedObject` instances never cross contexts; pass `NSManagedObjectID` instead.
- If using batch ops, confirm persistent history tracking + merge pipeline.
- If using constraints, confirm merge policy and conflict resolution strategy.
- If performance-related, profile with Instruments and validate fetch batching/limits.

## Reference files

- `references/_index.md` (navigation)
- `references/stack-setup.md`
- `references/saving.md`
- `references/fetch-requests.md`
- `references/threading.md`
- `references/concurrency.md`
- `references/batch-operations.md`
- `references/persistent-history.md`
- `references/model-configuration.md`
- `references/migration.md`
- `references/cloudkit-integration.md`
- `references/performance.md`
- `references/testing.md`
- `references/glossary.md`
