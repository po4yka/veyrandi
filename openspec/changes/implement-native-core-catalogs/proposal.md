# Proposal

## Why

The native app can record money but cannot manage its classification catalogs from Settings. Implement the daily setup and reuse routes already shown in the root mockup.

## What Changes

- Add native category and tag creation, correction, archive and restore with stable identities.
- Add payee correction and ranked classification-rule management; apply rules to new drafts only, with explicit conflict review.
- Add named entry templates that create editable unsaved drafts and never post money on selection.
- Keep failed entry saves visible in the shared manual/template form while retaining the draft and reviewed operation.
- Resolve native integration blockers in Goal spoken values, Investment input and recovery, native transaction hit regions and readability checks and active Settings controls. Retain original financial and restart checks.
- Group Settings by current space, person in that space and person across spaces, with native detail navigation.
- Extend current-format durable catalog and command representations directly. No migration or old-format decoder is added.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: durable native catalog management and scoped Settings journeys.

## Impact

Core catalog commands, Application preparation, typed Persistence archives, SwiftUI Settings, transactions and entry, EN/RU strings, public-boundary and installed UI tests. No new dependency, network, entitlement, signing account or external service.
