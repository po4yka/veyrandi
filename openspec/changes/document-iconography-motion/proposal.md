# Document icon sources and native motion

## Why

The owner selected the icon sources for Cost Of Life (CoL). Contributors need one
documented boundary between system symbols, category artwork, and custom motion.

## What Changes

- Record SF Symbols for navigation and actions, and Lucide for categories and
  contexts in DESIGN.md.
- Add docs/iconography.md for asset preparation, license notices, native motion,
  interaction states, accessibility, and future implementation checks.
- Link the guide from README.md and record observed documentation validation.

## Capabilities

### New Capabilities

None. This change records approved design policy. It adds no runtime behavior.
The change metadata uses `skip_specs: true` for this documentation scope.

### Modified Capabilities

None. Future screen changes must define and test their own bounded scenarios.

## Impact

Documentation only: DESIGN.md, README.md, docs/iconography.md, and this change.
No asset, runtime dependency, Swift source, build graph, or financial rule changes.
The current request authorizes naming Lucide as the selected technical source;
unrelated research reports and media remain in ignored local output.

Acceptance: the documents agree on icon roles, distinguish whole-icon effects
from prepared internal geometry, define event feedback and Reduce Motion, retain
license requirements, resolve local links, and pass the repository gate.
Production TDD is not applicable because application behavior does not change.
