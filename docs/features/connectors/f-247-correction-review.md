# F-247 — Connector correction and overlap review

Status: Planned.

## Purpose

Reconcile imported source changes while keeping intended transactions and user corrections.

## Scope

- Use scoped source ID/revision and explicit supersession for pending-to-booked, reversals and corrections.
- Reconcile manual, receipt, Shortcuts, recurring, file and feed records through existing import owners.
- Review uncertain linkage, date/amount changes, conflicting labels, transfers and linked trade effects.
- Treat absence as deletion only with explicit source evidence or a declared complete snapshot.

## Acceptance

- Two equal-value purchases stay distinct without reliable identity or user-approved matching.
- A settled correction keeps traceable evidence and user edits; repeated source pages create no unexplained duplicate.

## Dependencies and decisions

Uses F-003, F-022, F-024, F-041, F-092, F-244–F-246. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
