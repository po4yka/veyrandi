# Proposal

## Why

When this change started, the native app exposed only the navigation shell. Users can now create durable records and use many native journeys, but much of the audit's Native UI inventory remains open. `tasks.md` and `mockup-gap-audit-2026-11-05.md` record the current boundaries.

## What Changes

- Implement persistent local setup, accounts, financial commands, correction and recovery as the shared native write boundary.
- Implement populated Overview, Transactions, Planning, Capital and Analytics with scoped source navigation and all applicable state recoveries.
- Implement native search/filter/detail, Add method chooser and capture review, scoped Settings, AI conversations and reviewed application of proposals.
- Implement optional system authentication, protected financial presentation, production Difference card and analysis-state integration.
- Implement widgets, App Intents/Siri/Shortcuts and Live Activity using minimal protected reads and host-app write handoff.
- Preserve the current local-first, exact-money, EN/RU, iPhone/iPad and pre-release contracts. Conditional remote access is enabled only with real configured capabilities; explanatory refusals alone do not complete a behavior.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: durable native command acceptance, failure, replay and restart.
- `service-models`: executable native presentation and system-surface contracts for the eight inventory families.

## Impact

Core values and engines remain the financial source of truth. Application gains commands and queries. Persistence gains a local adapter after its evidence gate. Integrations gains platform adapters. UI and App gain native flows and dependency composition. XcodeGen gains required native system targets. Tests cover the public command boundary and actual Simulator journeys. No operator backend, new production dependency, migration, paid account action or publication is included.
