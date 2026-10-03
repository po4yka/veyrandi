# Design

## Context

See `proposal.md` for the requested outcome. Current descriptions own AI drafts,
budget suggestions, selected-report explanation, consent, financial facts, and
privacy. The app has no approved production AI client. Its minimum platform stays
iOS 26; newer APIs require separate runtime eligibility and availability handling.

## Goals / Non-Goals

**Goals:** Define complete analysis and provider paths with clear data authority,
capability, account, cost, context, evidence, and recovery boundaries.

**Non-Goals:** Implement a client, choose a production SDK or transport, register an
OAuth app, request an entitlement, run inference, use credentials, or change targets.

## Decisions

- Keep shared analysis contracts separate from provider adapters. Reuse current
  monetary rules, reports, AI drafts, fact calculations, permissions, and privacy.
- Treat whole-data scope as authorized coverage, not an unbounded prompt. Build
  snapshots and exact aggregates locally, retrieve bounded evidence, and expose
  omissions, index versions, and document-processing recipients.
- Use read-only analysis tools. Existing reviewed domain flows own any accepted
  proposal. Model text and source documents cannot grant tools new authority.
- Validate output structure and financial meaning separately. Deterministic core
  calculations own money, rates, ranks, and scenarios; generation explains them.
- Keep on-device Foundation Models, conditional platform cloud, ChatGPT plan
  usage, direct user-key APIs, and aggregator routing as distinct recipient and
  funding routes. Listing a model is not an access check. No silent external or
  paid fallback is permitted.
- Separate identity from inference permission. Current official ChatGPT plan
  documentation establishes an eligible route with registration and preview
  constraints; it does not prove our native iOS callback or distribution eligibility.
- Keep BYOK keys and OAuth tokens out of the model, logs, URLs, exports, and normal
  sync. Native direct-key handling, approved proxy handling, and attested-token
  alternatives require architecture and provider-policy decisions before use.
- Cancellation stops local work and delivery where supported; it cannot promise
  to undo remote processing, retention, or charges. Retries remain visible attempts.
- Record official source review dates in implementation notes. Detailed source
  research stays ignored. Requested provider names are authorized in this family;
  unrelated comparative-product references remain excluded.

## State and future test boundaries

Future pure core rules own query authorization, exact aggregates, context coverage,
result validation, and cost policy. Persistence and retrieval own source snapshots;
provider adapters own credentials, capability discovery, streams, cancellation,
usage, and transport errors. UI state remains on the main actor; background work
uses bounded structured tasks with cancellation and permission checks.

Implementation changes must test through these public boundaries with synthetic
records: mixed currencies, refunds/transfers, planned versus actual values, revoked
books, malicious document text, overflow, schema-valid fabricated numbers, partial
streams, late responses, provider refusals, expired access, and retries. Task/model
regression evaluations are required after relevant model or OS changes.

## Risks / Trade-offs

- New provider features imply universal availability → gate by OS, account,
  entitlement, native callback, task capability, and current source policy.
- Context summaries hide gaps → retain evidence versions and publish coverage;
  narrow or withhold results when required evidence does not fit.
- Private data or credentials escape → use explicit recipient/payload review,
  local processing where chosen, secret isolation, and privacy-safe diagnostics.
- Provider defaults or docs conflict → record uncertainty; avoid zero-retention,
  zero-cost, fixed-token, or exact availability guarantees without evidence.
- Generated suggestions become financial actions → keep analysis read-only and
  require separate review through the approved feature owner.

## Open Questions

Native ChatGPT eligibility/callback support, platform cloud access, direct-key or
proxy architecture, provider terms, model task coverage, retention, costs, and
release subset remain gates for future implementation. No selection is needed to
document conditional routes and their unavailable states.
