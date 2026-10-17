# Proposal

## Why

Retained graphics and ZIP bundles are ordinary Git blobs. Several review galleries
also duplicate PNG data as base64, so tracking image extensions alone is incomplete.

## What Changes

- Store all raster/vector image files and artwork ZIP bundles with Git LFS.
- Keep galleries as readable HTML with relative links to unchanged image files.
- Install pinned LFS tooling, hydrate Apple CI checkouts, and reject missing payloads.
- Document clone, contribution, and recovery commands and prepare a history rewrite plan.
- First publish the validated current-tree conversion to main without rewriting history.
- Resolve the repository check failures, including the reproduced Node V8 crash.
- Then execute the owner-authorized history transfer with verified backups, explicit
  remote refs, atomic leases, payload identity checks, and a fresh hydrated clone.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: reproducible artwork storage and hydrated checkouts.

## Impact

Git attributes, developer tooling, gallery generators, Apple CI, artwork HTML,
and setup documentation. No app behavior, schemas, or production dependency changes.
