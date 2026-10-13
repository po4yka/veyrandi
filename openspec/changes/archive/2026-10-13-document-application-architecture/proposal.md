# Proposal

## Why

The feature catalog defines a broad financial product, but the architecture
document still describes the initial shell. Contributors need one linked design
for records, plans, capture, analysis, storage, and system entry points.

## What Changes

- Update `docs/architecture.md` as the entry point for the proposed architecture.
- Add eight documents under `docs/architecture/` for application structure,
  module contracts, financial model, storage and sync, integrations, AI and
  insights, execution and privacy, and delivery order.
- Distinguish current code from proposed modules and future acceptance checks.
- Record unresolved platform timing, shared-space authority, persistence checks,
  and conditional provider access without choosing a new release scope.
- Record documentation validation and publish one document per Git commit on
  `main`, as requested by the owner.

## Capabilities

### New Capabilities

None. This change documents the target design; it adds no application behavior.

### Modified Capabilities

None. Existing development and test requirements remain unchanged.
`skip_specs: true` applies because this is a documentation-only change.

## Impact

Affected paths: `docs/architecture.md`, `docs/architecture/*.md`, and this change.
Application code, targets, packages, privacy declarations, credentials, and
external services are outside this change. Parallel work remains intact.

Acceptance: all nine architecture documents exist, local links resolve, ownership
and dependency rules agree, validation outcomes are recorded, and each document
has a separate commit that is pushed to the configured remote `main`.

Production TDD does not apply: this change modifies planning text only. Future
implementation needs bounded specifications and observed scenario tests.
