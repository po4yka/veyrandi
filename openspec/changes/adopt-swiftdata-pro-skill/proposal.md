# Proposal

## Why

The review of `Prisma-Labs-Dev/apple-skills` found that the project has no
SwiftData skill. The storage design evaluates SwiftData for the first local
persistent flow. The user requested the original `twostraws/SwiftData-Agent-Skill`
and a project route for Apple reference skills that stay outside the repository.

## What Changes

- Add `swiftdata-pro` from `twostraws/SwiftData-Agent-Skill` at revision
  `922d989473a9914210b41529a1ac5636aff4b8c1`. Keep all upstream files unchanged.
- Add a copy of the upstream root MIT license to the folder.
- Record the provenance and file hashes in `skills-lock.json`.
- In `docs/skills.md`, add the inventory row and the project route. The route
  keeps the persistence choice, the adapter boundary, the sync prohibition, and
  the pre-release policy with their owning documents.
- In `docs/skills.md`, add a section on optional user-level Apple references.
  The repository does not track them, and no project check depends on them.

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

One shared skill folder, its lock entry, and the skill inventory document.
No app dependency, script, runtime plugin, or global tool changes. The user-level
installation is outside the repository and is not part of this change.
