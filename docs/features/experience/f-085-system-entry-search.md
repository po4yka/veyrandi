# F-085 — System entry, queries, and search

Status: In the app.

## Purpose

Expose small approved actions through native system surfaces.

## Scope

- Plan App Shortcuts and Siri entry or queries for available totals, categories, and planned items.
- Consider Control Center, Action Button, app-icon actions, and Back Tap routes.
- Put only the names of accounts and goals into the system search, off by default and with no amounts (owner decision 2026-12-16, [DESIGN.md section 3](../../design/spec/03-information-architecture.md#system-surfaces)).
- Keep preset and prompted fields, currency, and destination space visible.
- Distinguish input shortcuts from screenshot capture and any external AI processing.
- Separate App Shortcuts discovery from donation, Spotlight, visible entity context, and system-model exposure. Minimize private display metadata and withdraw stale entries under F-222/F-230; see [action contracts](../../automation/action-contracts.md).

## Acceptance

- A system action creates the same validated draft or derived answer as its in-app equivalent.
- Unsupported OS, revoked permission, locked data, or missing destination produces a clear failure without a duplicate or wrong-space record.

## Dependencies, defaults and gates

Index only the names of accounts and goals, after the person turns the switch on; index no amount. Typed deterministic actions pass through the same command/replay seam. Ambiguous or locked financial input becomes a protected draft or foreground review. OS availability and duplicate behavior require observed tests.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
