# Application architecture

This document defines module responsibilities and application boundaries.
[Package.swift](../Package.swift) and [project.yml](../project.yml) own the build
graph. Inspect the affected source and tests for current implementation and
validation evidence; this architecture does not set a first-release feature list.

## Document map

| Document | Responsibility |
| --- | --- |
| [Application structure](architecture/application-structure.md) | Destinations, tasks, scope, navigation, and adaptive UI |
| [Module contracts](architecture/module-contracts.md) | Ownership, dependencies, folders, and public interfaces |
| [Product decisions](product-decisions.md) | Owner answers, delegated defaults and conditional gates |
| [Domain model](domain-model.md) | Business objects and deterministic financial rules |
| [Data model](data-model.md) | Logical records, relations and atomic integrity |
| [Business models in code](business-models.md) | Public Core records, pure checks and runtime limits |
| [Financial calculation runtime](remaining-financial-calculations.md) | Implemented calculation families, retained evidence and formulas |
| [Security and recovery](architecture/security-and-recovery.md) | Mandatory E2EE, key recovery, retention and protected access |
| [Financial model](architecture/financial-model.md) | Money, account effects, evidence, plans, and derived results |
| [Storage and sync](architecture/storage-and-sync.md) | Local persistence, recovery, multiple processes, and shared data |
| [Integrations](architecture/integrations.md) | Capture, compiled connectors, system actions, and transport |
| [Currency rate runtime](currency-rate-integrations.md) | Twelve source routes, queries, exact conversion and credentials |
| [AI and insights](architecture/ai-and-insights.md) | Analysis, reviewed proposals, statistical data, and facts |
| [Execution and privacy](architecture/execution-and-privacy.md) | Command flow, state, cancellation, access, and disclosure |
| [Delivery plan](architecture/delivery-plan.md) | Vertical slices, acceptance gates, and approved defaults |

The [product brief](product-brief.md), [feature registry](features/README.md), and
[journey registry](journeys/README.md) own functional scope. [DESIGN.md](../DESIGN.md)
owns the planned experience. This set connects those contracts; it does not
replace individual acceptance requirements.

## Source of truth and constraints

| Area | Source |
| --- | --- |
| App entry points | [iPhone and iPad](../App/VeyrandiApp.swift), [Mac](../Mac/VeyrandiMacApp.swift) |
| Shared modules and dependencies | [Package.swift](../Package.swift), [Sources/](../Sources/) |
| App targets, deployment, and language settings | [project.yml](../project.yml) |
| Validation and its limits | [Testing guidance](testing.md), affected tests and change evidence |
| Pre-release data policy | [AGENTS.md](../AGENTS.md) |

The confirmed first release targets iPhone and iPad with the interface languages of F-083. Keep
the universal graph and adaptive layouts. The separate native Mac app in [Mac/](../Mac/)
uses the same ledger commands and SwiftData repository. Both apps configure the sync
engine in [NativePersonalSyncComposition.swift](../App/NativePersonalSyncComposition.swift).
Each device keeps its own store and Keychain. With sync enabled, the apps exchange encrypted
changes through the same private CloudKit container. Watch remains a later stage.
The owner permits only device, iCloud and direct user service connections; no
application backend. Financial sync requires E2EE and follows local delivery.

## Main design

Use one native application with modules that have clear responsibilities. Local
use is the initial storage and execution baseline. Optional networks, sync,
sharing, model routes, and system surfaces enter through explicit policies.

```mermaid
flowchart TD
    Manual[Manual input] --> Commands[Application commands]
    Sources[Files, connectors, and Shortcuts] --> Review[Normalize and review]
    Proposals[AI proposals] --> Review
    Review --> Commands
    Commands --> Check[Validate access, versions, money, and identity]
    Check --> Store[Accepted financial data]
    Store --> Derived[Reports, forecasts, valuations, and facts]
    Derived --> Surfaces[Screens, scoped AI context, and system outputs]
```

Commands are the common entry for writes. Queries produce scoped results. Manual
entry, imports, model proposals, and system actions use the same financial rules.
Ambiguous capture remains a draft until reviewed. A configured deterministic
automation policy may authorize complete inputs; a model cannot authorize itself.

Keep these meanings distinct: a recorded payment, an expected charge, assigned
funding, an investment value, and a derived total. Their links permit matching
without another account movement. Reports explain scope, currency, period,
inputs, and exclusions.

## Book commands and results

`NativeBookCommands` prepares the review for a native edit. It verifies the
store, space, principal and access revision. A new review requires the exact
source generation. The executor checks the retained review and the current
permissions at the write. If an acknowledgement fails, the service reads the
book again. An exact receipt confirms the save. A failed read leaves the
outcome unknown. The editor keeps the draft and its operation ID.

`NativeEntryReceipt` reads the accepted command. Later edits cannot change
the amounts on its confirmation. `NativeAnalyticsResult` keeps the selected
period, currency, import choice and source revision with the result. The chart
and Places can fail independently. A card carries its period and data selection
to the analysis review. A weekly comparison includes historical units and
rounds each total and the change once. A forecast covers future charges only.
A work comparison uses the selected cost and calculated hours. It excludes
other spending. A changed book requires fresh review of the selected period
or a new comparison from Overview.

`NativeRecordExport` checks the current book and the export right before and
after it prepares the selected output. Each share request supplies its own
bytes. The app does not write a common temporary share file.

## Module responsibilities

| Module | Main responsibility |
| --- | --- |
| `VeyrandiCore` | Exact values, domain rules, and deterministic calculations |
| `VeyrandiApplication` | Commands, queries, authority, and operation coordination |
| `VeyrandiPersistence` | Durable records, attachments, atomic writes, and recovery |
| `VeyrandiIntegrations` | Source adapters, model routes, statistics, and prices |
| `VeyrandiPresentation` | The identity elements that the iOS and Mac apps share: color tokens, Allo, the amount text, the category mark, the light, and the veil |
| `VeyrandiUI` | Views, presentation state, navigation, and graphics of the iPhone and iPad app |
| `VeyrandiMCP` | Local Model Context Protocol server for the Mac app and CLI |
| `VeyrandiCLI` | The `veyrandi` command over a local book folder |
| `App/` | Concrete dependency composition, scenes, and platform setup |

Add interfaces only when a selected slice needs them. Domain calculations do not
depend on UI, storage models, or provider DTOs. Assemble concrete adapters in App.
The dependency rules and contributor paths are in
[module contracts](architecture/module-contracts.md).

## Decisions and reasons

- A common write path concentrates validation, duplicate prevention, and recovery.
- Plans and valuations stay separate from payments, so forecasts do not change
  recorded balances.
- Keep local storage behind Application interfaces. Verify the affected adapter
  against the [storage contract](architecture/storage-and-sync.md).
- Compiled source adapters enter through repository review and app builds. Their
  interfaces limit accidental authority; they are not a code sandbox.
- Financial/statistical results are deterministic. Models explain evidence and
  prepare changes for separate user review.
- Actors control mutable state inside a process. Storage and operation policy
  separately handle entry points that execute in other processes.
- Sync and shared roles need their own contract. Automatic model sync is not proof
  of unique operations, atomic related records, or fine-grained authority.
- A local agent reaches the book through `NativeAgentServer` in
  `VeyrandiPersistence`, the lowest module that sees the repository, the command
  builders, and the canonical JSON. The server maps one JSON-RPC message to at
  most one reply and writes only through `LedgerRepository`. Its hosts, the Mac
  app in agent mode and the `veyrandi` tool, own the standard streams. It opens
  no network listener.

## Acceptance and remaining decisions

The [delivery plan](architecture/delivery-plan.md) orders candidate slices and
observable tests. A documented interface or synthetic response does not prove a
live integration. No cloud entitlement, paid request, service, new production
dependency, or external financial action is selected by this document.

Before each slice, use the approved money/time, retention and failure defaults
in the domain, data and security contracts. Define its public test boundary.
Shared encrypted sync/role enforcement, statistical rights/coverage and native
conditional provider access require observed evidence before enablement.
Follow the [development workflow](development-workflow.md), record observed evidence, and
preserve the pre-release policy.
