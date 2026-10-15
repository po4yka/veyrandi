# Abandon failed native restore preparation

## Why
A failed protected-intent retention keeps the original restore candidate and disables file/name changes, but native discard requires a published review. Before-save failure also leaves no store row for the old cancellation API. The person is trapped.

## What Changes
- Expose an explicit discard route for the exact original candidate after failed preparation.
- Authoritatively abandon a typed original review under source/registry/intent gates, including exact absent-intent cancellation.
- Reconcile accepted/deleted original receipts; preserve the candidate on blocked writes or changed scope.

## Capabilities
### Modified Capabilities
- `local-data-services`: native restore preparation recovery and exact cancellation.

## Impact
UI Session/input plus Application/Persistence cancellation contract and tests. App adds only the UUID-restricted DEBUG real-store fault wrapper; no catalog/graph/device/parent-Git edits; no migration or new dependency. Existing nil-protectedInput marker format retains only opaque identity/digest.

## Receipt destination follow-up
An accepted original remains Saved after another book is selected. Explicit Open restored space selects an exact receipt destination through the checked registry selection boundary. It never opens an unrelated current selection.
