# Design

## Context

See `proposal.md`. The app has a SwiftUI shell and shared identity, not an accepted
financial store. The owner answered the financial-model questionnaire and delegated
the remaining reversible choices. Documentation covers all 190 planned features
and 141 journeys while executable delivery remains staged.

## Goals / Non-Goals

**Goals:** A single decision index, precise domain language, an implementation-ready
logical data model, and consistent product and integration boundaries. Future
tests can use stated commands, invariants, and synthetic expected values.

**Non-Goals:** Implement Swift business objects, select an untested persistence
framework, create cloud containers, invent a cryptographic protocol, register a
provider, or change unrelated UI and typography work.

## Decisions

- `docs/product-decisions.md` indexes owner requirements and delegated defaults.
  Domain rules, logical storage, and security have separate authoritative documents.
  Catalog entries link to them instead of maintaining different financial formulas.
- Model one account with multiple currency units. An opening is a dated anchor;
  signed movements, classifications, evidence, obligations, funding, and derived
  snapshots keep distinct identities and responsibilities.
- Preserve all supplied date roles and captured zones. Financial date is the
  default as-of basis. A future-dated accepted event differs from a plan and does
  not change today's balance. Pre-anchor history cannot double-count the anchor.
- Keep exact monetary parsing and checked precision. Allow negative balances,
  explicit shortages, optional detailed audit, and required technical revisions.
  Trash has a 30-day recovery window and grouped financial effects.
- Local durable commands own idempotency, versions, atomic manual changes, and
  explicitly partial reviewed imports. No framework method name proves this contract.
- Synchronization requires client-protected financial payloads and attachment
  contents, device/key authorization, and recovery. iCloud is transport, not a
  blanket proof of end-to-end confidentiality. No own server is selected.
- User-funded and app-funded routes have separate payer identities, native
  authorization, usage, and capability gates. A shared publisher secret cannot be
  embedded in the app. Unsupported backend-dependent routes remain unavailable.
- Resolve stale catalog decisions only where the accepted rules settle them.
  Keep runtime, rights, geography, and provider prerequisites visible. Preserve
  historical evidence and incomplete connector implementation tasks.

## Risks / Trade-offs

- Broad target scope can look like completed behavior -> each document states
  planned status and maps delivery to bounded OpenSpec/TDD slices.
- Rich financial relations can count the same value twice -> shared identities,
  explicit ownership, and independent worked examples define the expected effects.
- Account-wide currency references become ambiguous -> movements and bindings
  reference the chosen account unit; consolidated totals identify their rates.
- Encryption, shared rights, and app-funded APIs exceed a local documentation
  check -> retain specific device, provider, permission, and failure evidence gates.
- Dirty typography and app work can enter the commit -> preserve a baseline,
  stage intended documentation only, preserve independent concurrent commits,
  and validate the exact candidate before publication.
- Pre-release templates can introduce compatibility work -> use the current
  format and fresh test stores; keep the publication warning in all three guides.

## Validation boundaries

Review every questionnaire area against the decision index and domain coverage.
Verify registry counts/IDs, relative file links, changed-document consistency,
OpenSpec structure, and the exact staged diff. Run `./tools/check.sh` and the
structured review helper on the documentation candidate. Record actual outcomes
in `evidence.md` before completion. Production TDD and Simulator behavior testing
are not applicable to this documentation-only change.
