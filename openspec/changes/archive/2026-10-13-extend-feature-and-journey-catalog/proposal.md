# Proposal

## Why

The existing catalog has 86 planned features but no complete user journeys. A further source audit found functions with no owning feature and recovery paths that need explicit documentation.

## What Changes

- Add concise descriptions for confirmed functional gaps, with stable IDs and acceptance checks.
- Extend existing descriptions when a detail belongs to their current scope.
- Add linked user journeys with preconditions, steps, results, recovery, and open decisions.
- Update the registry and coverage map; keep source material and comparison notes in ignored local output.

## Capabilities

### New Capabilities

None. This change updates planning documents only and sets `skip_specs: true`.

### Modified Capabilities

None. No implemented behavior or canonical requirement changes.

## Impact

Affects `docs/features/`, `docs/journeys/`, and their product-brief links. Source names and links stay outside published project documents. Conditional provider actions remain future planning scope and grant no execution authority. No application code, targets, dependencies, database schema, or external services change.
