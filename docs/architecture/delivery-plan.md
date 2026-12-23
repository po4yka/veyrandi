# Architecture delivery plan

Status: approved target scope and staged implementation order. This is not a
release commitment or completed implementation. The [feature registry](../features/README.md) has 200 planned
features; the [journey registry](../journeys/README.md) has 150 planned paths as of
2026-10-11. Stable IDs connect slices to scope; ID gaps are reserved.

## Delivery method

Implement one useful path through an authorized change with its spec update. Select WHEN/THEN
scenarios, use the [product defaults](../product-decisions.md), observe the expected
red test, add minimal code,
then observe green. Record actual commands and outcomes. Add only modules and
interfaces used by that slice.

Use domain/application tests, durable storage tests, and existing UI/e2e/screenshot
lanes for changed screens. Contract doubles do not prove live access or data.
Follow [development workflow](../development-workflow.md) and [testing](../testing.md).

## Candidate slices

| Slice | Complete path | Feature scope | Main acceptance |
| --- | --- | --- | --- |
| 1. Complete first local stage | Account/opening record; add, inspect, edit, relaunch; transfers, optional categories, fiat balance units, attachments and reviewed file import | F-001–F-007, F-009–F-014, F-017, F-020, F-024, F-067, F-072, F-074–F-075, F-083 | Exact/as-of effects; negative balances; no zero movements; failed save preserves durable draft; import replay and selected subset; grouped trash restore; offline relaunch |
| 2. Reliable overview | Transfer, classify, inspect cash flow, open source records | F-002, F-009–F-013, F-047–F-049, F-079, F-093 | Transfer principal excluded from expense/income; splits agree; period/rate basis visible |
| 3. Plans/commitments | Create budget/service/purchase; fund a stage; link payment/refund | F-030–F-040, F-060–F-066, F-100–F-105, F-200–F-208, F-260–F-266, F-269 | One allocation/payment effect; paid stages excluded from future need; surviving obligations remain visible |
| 4. Capture/integrations | Extend file import and capture; add first and independent second direct source | F-014–F-026, F-090–F-092, F-220–F-237, F-240–F-252, F-267–F-268 | Replay/overlap recovery; durable pages/batches; origin/access checks; late response rejection; second adapter conformance |
| 5. Capital/contexts | Record asset/debt activity, inspect dated values and event costs | F-041–F-046, F-052–F-059, F-106 | Movement differs from valuation; missing prices stay partial; deposits/refunds keep their meaning |
| 6. Facts/analysis | Inspect comparison, explain spending, review model proposal | F-050–F-051, F-140–F-153, F-160–F-195 | Exact calculations; provenance/coverage; readiness/consent; numeric validation; confirmation of selected changes |
| 7. Personal encrypted sync | Enroll iCloud; authorize a second device; recover keys; reconcile offline revisions | F-067, F-069, F-072–F-075, F-115 | E2EE without assuming ADP; protected attachment sync; wrong/lost key behavior; interrupted commits; no duplication or silent conflict |
| 8. Shared work | Join space, work offline, resolve conflicts, handle revocation | F-069–F-075 | Transport enforces roles; no private leakage; recoverable conflicts; stale authority blocks writes |

The first local stage is a set of vertical slices, not one large implementation.
Start with account/opening/expense/edit/relaunch, then extend transfers,
classification, attachments and reviewed file import. Divide later slices further
when needed. Statistics and reports can precede models.
A first system action can follow the local record without waiting for all sources.
Sharing follows the approved E2EE/role baseline and needs observed acceptance.
Do not implement the whole catalog
to complete one slice.

## Other catalog ownership

| Area | Architectural owner and entry condition |
| --- | --- |
| Work, shopping, habits, warranty | Not in the first version ([Life tools](../product-decisions.md#explicit-owner-decisions), 2026-12-16). The Core rules stay; define tax and estimate semantics per flow before a screen |
| Bill splitting | Core rules and relevant screens; define settlement semantics per flow |
| Appearance, navigation, accessibility, locales, setup | UI and App; follow current design and inspect changed states |
| Backup, deletion, privacy | Persistence/application commands; verify coverage and consequences |
| Search, widgets, automation, companions | Scoped commands/queries and chosen platform adapter; companions need separate scope |
| Purchases, quotas, service status | Platform adapter/application policy; entitlements do not grant membership |
| Personal API, spreadsheet destinations | Scoped application interface and approved transport; separate tokens/recipients/delivery |
| External cancellation or financial execution | Separate reviewed action/authority; read-only source access grants no execution rights |
| Purchase decision lines owned by later slices | Owning slice; F-260 lines that use F-144–F-146 (slice 6) or the F-018 share route (slice 4), and F-264 AI candidates from F-163 (slice 6), stay unavailable until that slice ships |

The [coverage map](../features/coverage.md) and individual descriptions own details.
This maps scope to architecture without creating new IDs.

## Feasibility and acceptance gates

The [product baseline](../product-decisions.md), [domain model](../domain-model.md),
[data model](../data-model.md) and [security contract](security-and-recovery.md)
resolve delegated product choices. A gate below needs implementation evidence,
not another general product interview.

| Gate | Required before |
| --- | --- |
| Atomic related effects, command replay, failed save, restore, protected files | First persistent flow; verify SwiftData candidate |
| Complete strings in each language of F-083 and adaptive interaction on iPhone/iPad | First release; no store-listing-only language claim |
| Execution process, protected handoff and concurrent writers | Each write-capable system action/extension |
| Direct native authorization, regional rights, coverage and bounded requests | Each financial source; no application backend allowed |
| Metric/population/year compatibility, license, cadence and declared maximum payload | Each statistical series |
| Language/capability, consent, native credentials and funding enforcement | Each AI route; user-funded and app-funded are separate eligibility states |
| Device encryption, key delivery/recovery, roles, conflicts and revocation | iCloud/device sync and later shared work |
| Purchase configuration, prices, quotas and restore behavior | Paid offer activation; no data loss or local read/export lockout on expiry |
| Backend-free protected transport and scheduling | Browser/API/report delivery and external financial assistance or execution |

Markets are EU, US, Russia and Georgia. Provider/statistical coverage is proven
per country and route. Tax support is recordkeeping, user rates, scenarios and
export. Local use remains complete when conditional services are unavailable.
These gates do not authorize purchases, credentials, production dependencies,
financial execution or account changes.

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
