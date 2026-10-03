# Proposal

## Why

The owner selected the financial rules, supported markets, and operating boundaries
needed to design the database and business objects. Existing documents still list
these choices as open and assume a single currency per account.

## What Changes

- Record explicit owner decisions and delegated design defaults in one decision index.
- Define the full catalog's domain model, logical data structure, constraints,
  relationships, and independently worked acceptance examples.
- Reconcile the product, architecture, affected features, and journeys with
  multicurrency accounts, financial dates, balance anchors, refunds, and 30-day trash.
- Document mandatory end-to-end encrypted synchronization, device and key recovery,
  backend-free integrations, and separate user-funded and app-funded service routes.
- Retain staged implementation, planned feature status, and specific runtime,
  permission, source-rights, and provider gates.

## Capabilities

### New Capabilities

None. This is a documentation change. `.openspec.yaml` declares `skip_specs: true`.

### Modified Capabilities

None of the canonical executable capability contracts change. Current connector
planning artifacts may be reconciled with the accepted operating boundaries;
their incomplete implementation tasks stay incomplete.

## Impact

Update documentation and project context only. No Swift source, database, SDK,
production dependency, entitlement, service, key, or external financial operation
is created. The user authorizes a scoped commit on `main` and a push to the configured
remote. Preserve unrelated typography, UI, graph, test, and snapshot work.

Production TDD does not apply because this change adds no executable behavior.
Future implementation changes must specify their public boundaries, observe
red/green tests, and use fresh current-format stores without migration or legacy
compatibility before the first confirmed App Store publication.
