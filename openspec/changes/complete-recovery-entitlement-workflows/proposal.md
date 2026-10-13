# Proposal

## Why
Sync, restore and deletion have incomplete acknowledgement and failure routes. Restore currently reports success without applying snapshot content. Paid access and purchase restoration have no reviewable route.

## What Changes
Complete the offline mockup journeys for F-072–F-075, F-088 and F-115: local storage failure, scoped outbox and device acknowledgements, deferred/full/unknown delivery and conflict recovery, complete current-format snapshots and actual in-session restore, scoped local/cloud/provider deletion, optional encrypted-file setup/recovery, and independent verified entitlement/purchase/restore states. Update handoff, regression tests and coverage.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `service-models`: Reviewable recovery, archive, deletion and purchase verification workflows in the existing HTML artifact.

## Impact
HTML and companion documentation/tests only. No native UI, real encryption, persistence, CloudKit, provider, StoreKit, purchase, credentials, migration or compatibility work. All external states are synthetic review inputs.
