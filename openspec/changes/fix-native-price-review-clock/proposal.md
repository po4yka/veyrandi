# Preserve the reviewed quote clock during native submission

## Why
Native price preparation sets observation time before the later Save action. Retention currently uses Save time, so exact retained price reconstruction returns nil and original20/proposed25 facts disappear after failed save/relaunch.

## What Changes
Add a typed price-only submission boundary that retains the exact original quote observation clock before financial dispatch, uses actual dispatch time for acceptance, and reconciles exact existing receipts/reviews without regenerating identity or weakening authority.

## Impact
New native public UI boundary, one save call, real temporary SwiftData/session tests. No general commit contract, catalogs, schema, dependencies, App or provider changes.
