## ADDED Requirements

### Requirement: Artwork checkouts preserve verifiable source assets

The repository SHALL store graphics and artwork download bundles as Git LFS objects.
Review HTML SHALL reference repository image files instead of embedding their base64
payloads. Metadata and generators SHALL remain readable Git text. Setup and Apple CI
SHALL hydrate required files before validation, and validation SHALL reject unresolved
pointers, missing files, incorrect attributes, or content that differs from staged objects.
The initial storage conversion SHALL preserve image and archive bytes and existing
Git history. An explicitly authorized subsequent history transfer SHALL preserve
payload bytes, back up original refs, and update only inventoried remote refs with
atomic explicit leases. Existing uncommitted work SHALL remain intact.

#### Scenario: Add or update artwork

- **WHEN** a contributor stages a graphics file or an artwork ZIP bundle
- **THEN** Git stores a canonical LFS pointer and the checkout retains the original bytes
- **AND** ordinary metadata remains Git text

#### Scenario: Open a hydrated gallery

- **WHEN** a contributor opens a review gallery after LFS hydration
- **THEN** its images, previews, and downloads resolve to repository files
- **AND** the gallery does not duplicate image bytes as base64

#### Scenario: Payload is missing or damaged

- **WHEN** checkout hydration is incomplete or a staged asset has different local bytes
- **THEN** the local validation command fails with a path and recovery instructions

#### Scenario: Prepare a full history transfer

- **WHEN** the current tree moves to LFS
- **THEN** existing commit IDs remain unchanged
- **AND** the separate history plan identifies backups, ref scope, quota checks, validation,
  and worktree recovery before any authorized rewrite or force push

#### Scenario: Execute an authorized history transfer

- **WHEN** the owner authorizes publishing the conversion and rewriting history
- **THEN** the current-tree integration passes the repository gate before publication
- **AND** a separate clone transfers historical media and embedded artwork HTML to LFS
- **AND** decoded payloads match original Git blobs and current galleries remain Git text
- **AND** a fresh remote clone hydrates successfully after the atomic ref update
- **AND** an unexpected remote ref change prevents publication instead of overwriting it
