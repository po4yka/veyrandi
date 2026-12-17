# Module contracts

Use the [architecture overview](../architecture.md) for the document map and
[application structure](application-structure.md) for destinations and task state.
The [product brief](../product-brief.md) and [feature registry](../features/README.md)
set scope. A catalog item does not authorize every module at once.

## Module dependencies

[Package.swift](../../Package.swift) owns shared products, target dependencies,
and module settings. [project.yml](../../project.yml) owns app composition and
Xcode test targets. The iPhone and iPad app starts in [App/](../../App/).
The Mac app starts in [Mac/](../../Mac/) and owns its desktop views. Both apps use
the shared financial modules in [Sources/](../../Sources/). `VeyrandiPresentation`
holds the identity elements that both apps link: the color tokens, the Geist fonts,
the amount text, the category mark, the light, and the veil. The Mac views get the
look of the iPhone app from it with no import of `VeyrandiUI`. The module also holds the book session,
record entry, money input, and the transaction query. Both apps use the same
application commands and financial calculations.

```mermaid
flowchart TD
    Mac[VeyrandiMac] --> Core
    Mac --> Application
    Mac --> Persistence
    Mac --> MCP
    MCP --> Application
    MCP --> Persistence
    MCP --> ExternalMCP[Swift SDK]
    Mac --> Integrations
    Mac --> Presentation[Presentation]
    App[Veyrandi for iPhone and iPad] --> UI[UI]
    App --> Application[Application]
    App --> Persistence[Persistence]
    App --> Integrations[Integrations]
    App --> Core[Core]
    UI --> Presentation
    UI --> Application
    UI --> Core
    Presentation --> Application
    Presentation --> Core
    Persistence --> Application
    Persistence --> Core
    Integrations --> Application
    Integrations --> Core
    Application --> Core
    CLI[CLI] --> Application
    CLI --> Persistence
    CLI --> MCP
    CLI --> Core
```

An arrow means an allowed compile dependency. Runtime calls through an injected
interface do not add a reverse compile dependency. Application declares the seams
that Persistence and Integrations satisfy. UI cannot import those concrete
adapters. Persistence and Integrations do not import each other. No module imports
App. This keeps the graph free of cycles. The [source rules](../code-quality.md#source-rules)
check the imports of each module, frameworks included, and the
[module-graph](../rules.md#repository-rules) check keeps this diagram equal to `Package.swift`.

The widget targets use Core and Application. They compile the shared typography
and palette sources with their own fonts and asset catalogs. The share extension
links Application and compiles the inbox file adapter directly. This keeps
book storage and device preferences out of the extension. The [build boundary tests](../../tools/tests/test_build_boundaries.py)
check the direct imports, target order, shared inputs and Apple target folders.

### Direction inside each target

- **Core.** `Records/Journal` owns event values. `Records/Commitments` owns
  shared obligation and funding values. The book combines planning and capital
  rules in `Ledger`. Evaluation reads only the values each calculation needs.
  `LedgerMonetaryIndex` supplies account balances and refund links. The expense
  path checks references before it selects local validation. Other commands
  still pass through full book validation.
- **Application.** `PlanValues` holds the plan data. Planning consumes the life
  time basis to calculate budget periods. Calendar and Overview use the same
  exact percentage allocation. Report totals and agent policy stay independent
  of display and storage. File, profile and provider interfaces face outward
  from Application.
- **UI.** `Navigation` holds route values. `AppShell` supplies the destination
  renderer to the view hierarchy and the separate entry sheet host. Shared
  controls, state and query results sit below the screens that present them.
  One revision of the ledger session owns a read and its refund projection.
- **Persistence.** The repository owns the transaction and receipt checks.
  Replay and attachment cleanup consume journal and storage operations.
  `NativeSelectedFiles` opens selected documents, checks each block against
  the byte limit, resolves folder bookmarks and verifies spreadsheet writes.
  It checks the sync file again inside the coordinated write. Application
  decides whether a changed file can be replaced.
  A retained command keeps the same operation ID through a retry. A newer
  access revision permits inspection of a matching receipt in the same store.
  It does not authorize execution of an earlier command.

Add a module only when an authorized vertical slice needs it. Platform
declarations alone do not prove another app exists.

## Responsibilities and exclusions

| Module | Owns | Excludes |
| --- | --- | --- |
| Core | Domain values, invariants, exact calculations, financial state transitions | SwiftUI, persistence models, SDK clients, credentials, network scheduling |
| Application | Use cases, scope/authority checks, orchestration, command/query results, adapter interfaces | Concrete database/network clients, views, duplicated finance formulas |
| Persistence | Local store adapter, record loading/commit, attachments and approved durable queues | Financial policy, remote provider SDKs, navigation, UI state |
| Integrations | Platform and remote adapters, authorization, source capture, normalized external evidence | Direct ledger mutation, domain totals, presentation state, authorization bypass |
| UI | Native presentation, scoped observable state, navigation, drafts and review controls | Authoritative balances, database writes, secret storage, raw provider calls, `UserDefaults` and `@AppStorage` |
| MCP | Local stdio, protocol negotiation, per-request access and tool dispatch | Network listeners, stored tokens and financial rules |
| CLI | The `veyrandi` command: JSON commands over a local book folder | Views, network, provider calls |
| App targets | Concrete construction, dependency injection, scene and lifecycle wiring, capability composition | Finance calculations and duplicated use-case orchestration |

UI reads and writes small device preferences, such as a chosen folder or a seen
mark, through `NativeDevicePreferenceStore` from Application. Persistence
implements it with `UserDefaultsPreferenceStore`, and App injects one shared
store into the `nativeDevicePreferences` environment value. A view observes the
value through that environment value. Previews and tests use
`NativeMemoryPreferenceStore`. The [`ui-storage`](../rules.md#source-rules) source rule
fails for each `UserDefaults` or `@AppStorage` in the UI module.

A module can contain several cohesive implementations behind a small interface.
Do not make a module, repository, or protocol for every entity. Add a seam when
an actual use case needs variable behavior, such as storage failure, a provider
route, a clock, or a processing method. Keep internal details internal.

## Logical domain folders

Use these logical folders as domain organization, not additional target requests.
Core owns their rules; Application groups the corresponding use cases. UI groups
features by task and destination without duplicating the rules.

| Folder | Cohesive scope |
| --- | --- |
| Money | Exact amounts, currency/asset identity, quantities, rates, rounding |
| Ledger | Accounts, recorded activity, transfers/fees, classifications, reconciliation |
| Planning | Budgets, services, recurrence, funding, goals, intended costs and scenarios |
| Capital | Holdings, valuations, assets, liabilities and net worth |
| Contexts | Trips, moves and other record/plan groupings |
| Insights | Derived reports, comparison calculations and evidence requirements |
| Spaces | Container identity, membership/authority values and allowed scope |

A folder is not a separate source of account balances. Domain relationships use
stable identifiers and explicit values. Reports and AI reuse Core calculations;
Contexts link records rather than copying them. Detailed invariants belong in the [domain model](../domain-model.md),
[data model](../data-model.md), [financial model](financial-model.md), and
[AI and insights](ai-and-insights.md).

## Public interface rules

Application commands carry typed input, target space, and the authority needed
for the operation. Queries carry explicit scope, period, filters, and calculation
basis. Validate them at the use case before work and at the commit seam when
concurrent changes can invalidate the decision. UI button visibility is not an
authority check.

Use Swift value types for shared inputs and results. Define identity, monetary
precision, dates, provenance, optional fields, and ordering in their interface.
Use `Sendable` where values cross isolation domains. Do not expose SwiftData
objects, HTTP response types, provider SDK models, or platform handles through
Core or Application. Concrete adapters translate them at their seams.

A read result identifies its scope, revision or observation basis where needed,
coverage, freshness, and unavailable inputs. A command result states committed,
unresolved, or rejected work as applicable. Typed errors distinguish validation,
authority, conflict, unavailable dependency, and cancellation. Avoid a generic
success flag that hides a partial import or save.

Use the data contract: manual batches commit atomically; reviewed import may
commit an explicitly selected valid subset. Commands persist their replay result
with related financial effects. Define ordering and command scope per use case. A save acknowledgment follows an actual commit, not a queued intent.
A preview can become stale; revalidate before Apply. Cancellation has an explicit
commit boundary and does not promise rollback of completed work.

## Adapter and isolation rules

Application accepts its adapters through the declared interfaces. App chooses
concrete implementations and configuration. Do not hide a global dependency
container behind use cases or construct a database/client inside a domain rule.

Persistence owns store isolation and atomic operations. Integrations own their
mutable session, cursor, credential-reference, and request state. Use actors or
another explicitly justified isolation model for these responsibilities.
Application is not automatically `MainActor`; UI presentation is. Use structured
work and cancellation rather than detached tasks to escape isolation checks.
A nonisolated `async` function runs on the actor of its caller
(`NonisolatedNonsendingByDefault`). Mark a function `@concurrent` when its work
must leave that actor, for example network reads and parsing that an actor or
the main actor calls.

External capture returns evidence or reviewable drafts to Application. Only an
approved use case can commit accepted records. AI output follows the same review
and validation path; generated text cannot become an authoritative financial rule.
Keep credentials in the approved secret adapter, never shared DTOs or logs.
Adapters use only device, iCloud or direct supported user connections; no
application backend or embedded shared service secret. Financial sync adapters
must satisfy the [E2EE and recovery contract](security-and-recovery.md).

The proposed contribution location is `Integrations/<id>/`, with source under
`Sources/`, a manifest, source-contract notes, and tests under `Tests/`. Shared
host code may live in `Sources/VeyrandiIntegrations/`. The selected slice must
wire these paths explicitly through SwiftPM or XcodeGen; this convention does
not imply automatic source discovery or a separate target for every adapter.
The identifier and its capability contract belong to the reviewed registry. No downloaded
executable plugin or arbitrary endpoint is implied. Source normalization,
permissions, history limits, and retirement are owned by
[integrations](integrations.md); storage behavior by
[storage and sync](storage-and-sync.md).

## Public test seams and delivery

Core tests exercise exact rules with invalid inputs and numeric edges. Application
tests call the same command/query interfaces as UI with controlled adapters for
commit failure, denied authority, cancellation, and stale input. Adapter contract
tests verify mapping, precision, ordering, and failure semantics. Do not copy
business rules into test adapters or prove only calls to private helpers.

UI, end-to-end, and image checks verify the selected user path and recovery with
isolated synthetic data. Use [testing guidance](../testing.md) and
[delivery plan](delivery-plan.md). This architecture work is documentation only;
TDD applies when the approved slice changes behavior. Until confirmed App Store
publication, use fresh development/test stores with the current model; add no
migrations or backward compatibility for unreleased data.

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`task-detached`](../rules.md#source-rules), [`unchecked-sendable`](../rules.md#source-rules), [`nonisolated-unsafe`](../rules.md#source-rules), [`static-shared`](../rules.md#source-rules), [`integrations-ledger-write`](../rules.md#source-rules), [`mac-ui-import`](../rules.md#source-rules), [`module-graph`](../rules.md#repository-rules), [`package-tests`](../rules.md#repository-rules).
