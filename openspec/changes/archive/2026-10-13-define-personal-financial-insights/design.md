# Design

## Context

See `proposal.md` for the requested facts. Current owners cover reports, wealth,
jobs, currencies, goals, privacy, and AI. Their acceptance checks do not define
population comparisons or an external statistical data contract.

## Goals / Non-Goals

**Goals:** Define a separate, traceable fact family and source lifecycle. Make
invalid, incompatible, old, and incomplete inputs observable planning cases.

**Non-Goals:** Implement connectors or calculations, select a production vendor,
infer actual personal rank, approve a new dependency, or add platform targets.

## Decisions

- Keep profile, income position, wealth position, population reach, time-cost,
  savings-time, recurring scenarios, context, presentation, privacy, and source
  lifecycle as distinct feature owners. Reuse existing ledger and job inputs.
- Use deterministic calculations and explicit input snapshots. Optional AI can
  explain established values; it cannot supply missing data or rankings.
- Income is not wealth; consumption is not income. Gross salary, net receipts,
  household resources, adult wealth, and person-weighted statistics require
  compatible definitions before comparison. A mean cannot establish a rank.
- Salary-equivalent time, working hours, and saving time have different
  denominators. Do not describe any of them as actual years of life lost.
- Store observation period, release/vintage where provided, fetch time,
  definitions, population, currency basis, and permitted reuse for each dataset.
  Latest available statistics can lag current personal finances.
- Document official candidate access routes and license gaps. No connector is
  approved or implemented by a successful research request. Honor source cache
  directives, update and revision metadata, errors, and withdrawn series.
- Private calculations remain local by default. Public-statistics queries do not
  need salary, wealth, transactions, or financial identifiers. Use existing
  accessible controls and privacy rules for facts, shares, and notifications.
- Documents use stable F-140 and later / J-070 and later IDs. Source findings stay
  ignored; the public source catalog contains statistical documentation links.

## Risks / Trade-offs

- Sparse distributions or extreme values suggest false precision → use valid
  threshold brackets, uncertainty labels, or an unavailable result.
- Sources have different dates and units → require an explicit comparison basis;
  suppress a result when harmonization has no approved method.
- Dataset revisions appear to change the user's finances → separate personal
  changes from statistical changes and retain the snapshot's basis.
- Open access is mistaken for unrestricted reuse → verify dataset-specific terms
  and attribution before production ingestion or redistribution.
- Facts expose private finances or shame users → use opt-in topics, local data,
  lock-safe summaries, share previews, and descriptive comparison wording.

## Validation boundaries

This change uses document structure, feature ownership, reference, content, and
source-evidence checks, followed by strict OpenSpec and repository validation.
Production TDD and UI rendering do not apply. Later behavior changes must define
public test boundaries for pure calculations and source adapters, including
synthetic edge cases. No actor or production state ownership changes here.

## Open Questions

Production sources, release coverage, formulas within source constraints,
retention, stale-data limits, caching, distribution interpolation, and wording
need implementation decisions. The documents explicitly preserve unavailable
states; these choices do not block this planning-only scope.
