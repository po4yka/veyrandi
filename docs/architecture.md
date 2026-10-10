# Application architecture

Status: target architecture, updated on 2026-10-04. The application
contains a SwiftUI shell, test infrastructure and the complete Core business
model surface, numerical foundation and deterministic financial engines. Core
executes value-based accounting commands, calendars, forecasts and funding rules.
Currency rate queries and direct source adapters are implemented in Application
and Integrations. Persistence, durable commands, account connectors, sync and
model analysis services are not implemented. This document records
the requested planning baseline; it does not set a first-release feature list.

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

## Current implementation and constraints

| Area | Observed state or controlling source |
| --- | --- |
| Entry point | `App/VeyrandiApp.swift` owns the in-memory shell state and shows `AppShell`, the native container of the five destinations |
| Shared packages | `Package.swift` declares Core, Application, Integrations and UI; Application and Integrations implement currency rate acquisition |
| App graph | `project.yml` owns the universal iOS target and four test layers |
| OS and language | iOS 26 deployment floor, Swift 6 language mode, strict concurrency |
| Visual work | Shell and typography work do not implement financial screens |
| Future targets | macOS/watchOS declarations do not establish companion runtime support |
| Data policy | No migrations or backward compatibility before confirmed App Store publication; no authority to delete local data |

The confirmed first release targets iPhone and iPad with EN/RU interfaces. Keep
the universal graph and adaptive layouts. macOS/watchOS remain later stages.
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

## Target modules

| Module | Main responsibility |
| --- | --- |
| `VeyrandiCore` | Exact values, domain rules, and deterministic calculations |
| `VeyrandiApplication` | Commands, queries, authority, and operation coordination |
| `VeyrandiPersistence` | Durable records, attachments, atomic writes, and recovery |
| `VeyrandiIntegrations` | Source adapters, model routes, statistics, and prices |
| `VeyrandiUI` | Views, presentation state, navigation, and graphics |
| `App/` | Concrete dependency composition, scenes, and platform setup |

Core, Application, Integrations and UI exist today. Persistence remains planned.
Add further interfaces only when a selected slice needs them. Domain calculations
do not depend on UI, storage models, or provider DTOs. Assemble concrete adapters in App. The dependency graph and contributor
paths are in [module contracts](architecture/module-contracts.md).

## Decisions and reasons

- A common write path concentrates validation, duplicate prevention, and recovery.
- Plans and valuations stay separate from payments, so forecasts do not change
  recorded balances.
- SwiftData is the initial local candidate behind an application-specific
  interface. Select it after [storage checks](architecture/storage-and-sync.md)
  pass for the first persistent flow.
- Compiled source adapters enter through repository review and app builds. Their
  interfaces limit accidental authority; they are not a code sandbox.
- Financial/statistical results are deterministic. Models explain evidence and
  prepare changes for separate user review.
- Actors control mutable state inside a process. Storage and operation policy
  separately handle entry points that execute in other processes.
- Sync and shared roles need their own contract. Automatic model sync is not proof
  of unique operations, atomic related records, or fine-grained authority.

## Acceptance and remaining decisions

The [delivery plan](architecture/delivery-plan.md) orders candidate slices and
observable tests. A documented interface or synthetic response does not prove a
live integration. No cloud entitlement, paid request, service, new production
dependency, or external financial action is selected by this document.

Before each slice, use the approved money/time, retention and failure defaults
in the domain, data and security contracts. Define its public test boundary.
Shared encrypted sync/role enforcement, statistical rights/coverage and native
conditional provider access require observed evidence before enablement.
Follow [OpenSpec and TDD](development-workflow.md), record observed evidence, and
preserve the pre-release policy.
