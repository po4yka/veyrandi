# Owned browser test processes

## Why

The original shared single-page mockup helper used the default Chrome profile. Isolated profiles and owned cleanup now protect browser ownership. Independent check runners still have no shared render limit, so their combined launches can exceed four.

## What Changes

Keep a unique owned profile and process group for every Chrome launch. Clean up only that owned group on completion or failure. Share four render slots across adopting helper processes. Preserve exact assertions and original timeout budgets.

## Capabilities

### Modified Capabilities

- `development-workflow`: correct validation tool context and ownership.

## Impact

Local validation tools and their public Python regression tests only. No app, financial schema, signing, device or production dependency changes.

## Shared render capacity follow-up

Independent Python runners can each start four render workers. The current helper has no shared limit, so combined browser launches can exceed four. Add a per-user four-slot render lease across processes, within each call's original deadline. This corrects unbounded combined capacity; the cause of the observed operating-system timeout and denied cleanup remains unproven.

## Nonzero browser diagnostic follow-up

Preserve captured browser stderr in the printed exception traceback consumed by parallel unittest workers. Existing failed logs contain status 2 but omit the stderr field; this change makes a future focused failure actionable without guessing its cause or retrying it away.

## Pinned dedicated renderer follow-up

Make the layout-test runtime reproducible on the supported macOS ARM64 host. Install an exact official Chrome headless-shell archive into a repository-owned cache. Verify its archive digest and complete installed file manifest. Local and CI checks must fail with setup instructions when it is absent or altered. Do not use the unrelated installed Chrome application or download a runtime during validation. This is test tooling only. A qualified alternative runtime does not identify the original Chrome shutdown cause.

## Stable successful-child fixture

Use the installed `/usr/bin/true` program for successful child exits in the slot-inode and denied-cleanup fixtures. Direct execution of fresh temporary shell scripts can consume their existing three-second budget before the asserted outcome. Keep real child processes, all assertions and original deadlines.
