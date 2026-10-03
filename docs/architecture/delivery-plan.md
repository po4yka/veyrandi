# Architecture delivery plan

Status: candidate implementation order, not a release commitment or completed
implementation. The [feature registry](../features/README.md) has 190 planned
features; the [journey registry](../journeys/README.md) has 141 planned paths as of
2026-10-03. Stable IDs connect slices to scope; ID gaps are reserved.

## Delivery method

Implement one useful path through an authorized OpenSpec change. Select WHEN/THEN
scenarios, resolve decisions, observe the expected red test, add minimal code,
then observe green. Record actual commands and outcomes. Add only modules and
interfaces used by that slice.

Use domain/application tests, durable storage tests, and existing UI/e2e/screenshot
lanes for changed screens. Contract doubles do not prove live access or data.
Follow [development workflow](../development-workflow.md) and [testing](../testing.md).

## Candidate slices

| Slice | Complete path | Feature scope | Main acceptance |
| --- | --- | --- | --- |
| 1. First local record | Setup account/currency/opening balance; add, inspect, edit, relaunch | F-001, F-003–F-007, F-067, F-072 | Exact effects; invalid inputs; failed save preserves draft; offline relaunch restores accepted data |
| 2. Reliable overview | Transfer, classify, inspect cash flow, open source records | F-002, F-009–F-013, F-047–F-049, F-079, F-093 | Transfer principal excluded from expense/income; splits agree; period/rate basis visible |
| 3. Plans/commitments | Create budget/service/purchase; fund a stage; link payment/refund | F-030–F-040, F-060–F-066, F-100–F-105, F-200–F-208 | One allocation/payment effect; paid stages excluded from future need; surviving obligations remain visible |
| 4. Capture/integrations | Import file, review candidates, add first and independent second source | F-014–F-026, F-090–F-092, F-220–F-237, F-240–F-252 | Replay/overlap recovery; durable pages/batches; origin/access checks; late response rejection; second adapter conformance |
| 5. Capital/contexts | Record asset/debt activity, inspect dated values and event costs | F-041–F-046, F-052–F-059, F-106 | Movement differs from valuation; missing prices stay partial; deposits/refunds keep their meaning |
| 6. Facts/analysis | Inspect comparison, explain spending, review model proposal | F-050–F-051, F-140–F-153, F-160–F-195 | Exact calculations; provenance/coverage; readiness/consent; numeric validation; confirmation of selected changes |
| 7. Shared work | Join space, work offline, resolve conflicts, handle revocation | F-069–F-075 | Transport enforces roles; no private leakage; recoverable conflicts; stale authority blocks writes |

Divide slices further when needed. Statistics and reports can precede models.
A first system action can follow the local record without waiting for all sources.
Sharing needs its own decision and acceptance. Do not implement the whole catalog
to complete one slice.

## Other catalog ownership

| Area | Architectural owner and entry condition |
| --- | --- |
| Work, business, shopping, habits, warranty, bill splitting | Core rules and relevant screens; define tax, estimate, settlement semantics per flow |
| Appearance, navigation, accessibility, locales, setup | UI and App; follow current design and inspect changed states |
| Backup, deletion, privacy | Persistence/application commands; verify coverage and consequences |
| Search, widgets, automation, companions | Scoped commands/queries and chosen platform adapter; companions need separate scope |
| Purchases, quotas, service status | Platform adapter/application policy; entitlements do not grant membership |
| Personal API, spreadsheet destinations | Scoped application interface and approved transport; separate tokens/recipients/delivery |
| External cancellation or financial execution | Separate reviewed action/authority; read-only source access grants no execution rights |

The [coverage map](../features/coverage.md) and individual descriptions own details.
This maps scope to architecture without creating new IDs.

## Decisions before implementation

| Decision | Resolve before |
| --- | --- |
| Precision, transfer legs, rate basis, dates/timezone, opening-balance cutoff | First records/totals |
| Transactions, failure/recovery, file protection, backup, replay retention | First persistent flow; verify SwiftData candidate |
| Conflicting iPad release timing | Platform acceptance; keep universal graph meanwhile |
| Execution process, foreground handoff, protected storage, multiple writers | Each write-capable system action or extension |
| Rights, native authorization, coverage, limits, backend prerequisites | Each live financial source |
| Metric/population/year compatibility, license, updates, geography | Each statistical fact family |
| Model languages, capability, native access, recipients, retention, funding | Each model route; conditional routes stay unavailable without evidence |
| Sync transport, enforced roles, identity, conflicts, revocation | Shared spaces or device sync |
| Release scope, success criteria, supported languages | First-release commitment |

These gates do not authorize paid services, production dependencies, credentials,
financial actions, or account changes. Use session authority or obtain the required
approval when the specific action enters scope.

## Validation and pre-release rules

Each slice covers relevant empty, invalid, denied, offline, duplicate, stale,
cancelled, conflict, and failed-storage results. Zero differs from unavailable.
Batch results do not claim full success after partial application. Saved feedback
follows durable acceptance.

Run the small relevant test, then the repository gate. Swift/graph changes also
need documented analysis/build lanes. UI needs interaction and reviewed screenshots.
Check Dynamic Type, VoiceOver, supported keyboard use, Reduce Motion, hidden
values, and external surfaces. Builds and doubles do not prove live providers.

Use the current schema and fresh development/test stores. Add no migrations,
legacy decoders, compatibility adapters, or fallback paths for earlier unreleased
formats. This does not authorize deleting existing local data. Keep the warning
until confirmed App Store publication, as required by [AGENTS.md](../../AGENTS.md).
