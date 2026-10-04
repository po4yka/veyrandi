# Proposal

## Why

The user requested an update of the vendored `swiftui-expert-skill` from
upstream release 4.2.0 to release 5.2.1. The 4.2.0 pin was a setup decision.
Release 5.2.1 adds guidance for resizable layouts, safe areas, display scale,
toolbars, environment values, and soft deprecation.

## What Changes

- Replace the skill folder with upstream release 5.2.1 at revision
  `9897311e3e42cc77e87603226e74bea711092fbd`. Keep all upstream files unchanged.
- Keep the upstream MIT license in the folder.
- Record the new revision and file hashes in `skills-lock.json`.
- Update the inventory version and the pin rationale in `docs/skills.md`.

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

One shared skill folder, its lock entry, and the skill inventory document.
Local skills link only to the `SKILL.md` entry point, which remains.
No app dependency, script, runtime plugin, or global tool changes.
