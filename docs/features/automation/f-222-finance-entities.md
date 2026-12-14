# F-222 — Finance entity identity and system context

Status: Partly implemented (change `complete-native-ui-inventory`, in Git history): book, account, category, and result entities exist with stable identifiers; actual Siri and Shortcuts execution is not verified.

## Purpose

Keep saved action references stable and authorized across system surfaces.

## Scope

- Model accounts, categories, books, transactions, goals, and plans as entities with stable scoped identity and minimal display properties.
- Resolve each reference against current access and source state; distinguish deleted, revoked, unavailable, and unresolved entities.
- Conditionally assess iOS 27 syncable identity, ownership, richer collections, and Spotlight reindex callbacks; none creates app sync or access rights.
- If selected, associate the app's own notifications with persistent entity context. This does not read notifications from other apps.
- Minimize on-screen/index/donation display data and remove stale exposure after source or access changes; masking must protect system properties as well as app labels.

## Acceptance

- A synced reference never maps to a different account merely because local row identifiers differ.
- Deleted or inaccessible entities fail resolution without a replacement, private display text, or write.

## Dependencies and decisions

Uses F-069–F-073, F-085, F-220–F-221, F-228. Stable [domain identifiers](../../data-model.md) and current space access govern every entity lookup. Expose minimal fields; index/donation withdrawal follows access and deletion. Supported entity APIs require OS/SDK evidence. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
