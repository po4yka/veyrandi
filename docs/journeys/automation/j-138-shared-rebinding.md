# J-138 — Rebind a shared or synchronized automation

Status: Planned.

## Goal and linked features

Rebind a shared or synchronized automation. Features: F-228, F-224, F-222, F-227.

## Preconditions

A reusable shortcut arrives on an approved device with its automation disabled; personal data is not assumed present.

## Main path

1. Inspect the full action graph, triggers, stored values, and downstream recipients.
2. Rebind local book, account, categories, source app/card, and permissions explicitly.
3. Run the synthetic action test and inspect its destination and outcome.
4. Enable the automation in Shortcuts only after review; identify overlapping capture routes.

## Result

An imported workflow becomes usable through deliberate setup rather than guessed account mapping.

## Recovery and alternatives

Missing app/entity, denied access, or unavailable device data leaves it disabled or unusable. Disable duplicates in Shortcuts; synchronization does not prove execution or ledger sync.

## Decisions

Templates contain action structure without private inputs, credentials or assumed grants. Each person binds their own accessible accounts and authorizes a versioned policy. Stable command identities prevent known retries; uncertain cross-source overlap is reviewed under [domain rules](../../domain-model.md). Template transfer and activation behavior need runtime evidence.
