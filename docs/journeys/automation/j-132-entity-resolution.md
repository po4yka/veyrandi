# J-132 — Resolve a stored finance entity safely

Status: Planned.

## Goal and linked features

Resolve a stored finance entity safely. Features: F-222, F-227, F-228, F-085.

## Preconditions

A shortcut retains an entity reference; its source book may be local-only, synchronized, deleted, or revoked.

## Main path

1. Choose a stored account, goal, or plan reference and inspect its scope.
2. Resolve it against current access and source identity before returning content.
3. Use the resolved entity only for its permitted query or action.
4. If system indexing needs repair, rebuild only eligible entries through the supported path.

## Result

Stable identity prevents wrong-account substitution without creating cloud sync or another platform target.

## Recovery and alternatives

A missing entity asks for explicit rebinding. Revocation removes query/display access. Ownership metadata cannot grant financial rights. The app cannot resolve local-only data absent from another device.

## Decisions

Stable entity IDs and current space access govern lookup under [data model](../../data-model.md). Expose minimal fields and withdraw invalid index/donation references. Conditional iOS 27 entity APIs need SDK/runtime evidence.
