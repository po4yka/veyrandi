# Proposal

## Why

The storage design evaluates SwiftData for the first local persistent flow and
requires proof of the commit contract before a ledger adapter is selected. If
SwiftData cannot satisfy that contract, the design changes the adapter. Core Data
is the underlying framework and the main alternative. The user requested the
`AvdLee/Core-Data-Agent-Skill` skill after a review.

## What Changes

- Add `core-data-expert` from `AvdLee/Core-Data-Agent-Skill` at revision
  `855ca7d0df50e82b00c12881dd9cd23c19ef5f49` (release 1.0.0). Keep all upstream
  files unchanged.
- Add a copy of the upstream root MIT license to the folder.
- Record the provenance and file hashes in `skills-lock.json`.
- In `docs/skills.md`, add the inventory row and the project route. The route
  limits the skill to the commit evaluation and a possible Core Data adapter, and
  excludes its migration and CloudKit guidance.

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

One shared skill folder, its lock entry, and the skill inventory document. No app
dependency, persistence choice, script, runtime plugin, or global tool changes.
