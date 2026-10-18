# Application structure

Status: target architecture. The product screens and state contracts below are
planned. This document does not claim implemented or runtime-validated behavior.

The [design baseline](../../DESIGN.md) owns interaction and appearance. The
[product brief](../product-brief.md), [feature registry](../features/README.md),
and [journey registry](../journeys/README.md) own functional scope. The
[architecture overview](../architecture.md) connects the technical documents.

## Current structure and platform scope

The current application opens `AppShell` through `App/VeyrandiApp.swift`.
Core contains product identity. UI contains the app shell, the summary card,
and typography. The shell is one native `TabView` with the five destinations
below: a tab bar on iPhone and a sidebar on iPad. Each destination has its own
navigation stack, and each root states that its section is not available yet.
A root shows no figure, chart, or sample record.

The shell keeps the selected destination, every stack, the open sheet, and the
Hide amounts flag in memory only. A relaunch starts on Overview with amounts
shown. The app declares one scene (`UIApplicationSupportsMultipleScenes` is
`false` in `App/Info.plist`), so an iPad offers one window and all state belongs to it. A later change
that enables several windows creates the shell state for each scene. The space avatar opens the Settings sheet, whose only row is the Hide
amounts switch. The space menu under the large title lists the one in-memory
space and a Settings command. Add, Search on Transactions, and the Ask AI page
are refusal-only hosts: each states that its feature is not available yet and
creates or finds nothing. Spaces cannot be switched. Financial storage and
financial screens are not present. No automated lane drives an iPad, and
tablet-sized renders do not prove iPad interaction.
[Package.swift](../../Package.swift) and [project.yml](../../project.yml)
define the actual module and app graph.

The existing iOS target is universal, with iPhone and iPad device families and
an iOS 26 deployment floor. The iOS 27 visual reference in the design baseline
does not change that floor. Newer controls require availability checks.

The confirmed first release includes iPhone and iPad with EN and RU interfaces.
The application bundle declares both languages through `App/InfoPlist.xcstrings`:
the system takes the language of the process, and of its own controls, from the
languages that the bundle declares, so strings in a package catalog alone leave
a Russian launch in English.
Keep the universal graph and validate adaptive interactions on both. macOS and
watchOS remain future stages. The [product decisions](../product-decisions.md)
record markets, complete target scope and conditional routes.

## Five destinations

| Destination | Main responsibility | Routes to detail |
| --- | --- | --- |
| Overview | Explain the current financial position and the next useful action | Dashboard blocks, accounts, cash flow, upcoming items, contexts, insights |
| Transactions | Inspect, add, review, and correct recorded activity | History, search, filters, source review, record detail, attachments |
| Planning | Manage future commitments and assigned money | Budgets, services, recurrence, goals, planned purchases and expenses |
| Capital | Explain assets and liabilities | Accounts, holdings, valuations, debts, net worth |
| Analytics | Explain financial patterns and their evidence | Reports, period comparisons, category/context breakdowns, personal facts, optional AI dialogue |

Use native tabs on iPhone. Each tab retains its own selection, filters, and
navigation path. On iPad, use a native adaptive sidebar with the same destination
identities. Related list/detail panes can appear when width permits. Collapse,
rotation, and resizing change presentation without resetting the selected task.

Settings, connections, and space selection are common routes from a consistent
account or space menu. They are not a sixth financial destination. Keep the
active space visible in navigation and on every entry or review surface.

The design baseline selects these five destinations. Earlier catalog options for
a task hub or alternative gestures do not replace them. Feature descriptions
still own their actions and decisions; implementation specifications must resolve
any remaining placement details.

## Planning and contexts

Planning contains a dedicated **Planned purchases and expenses** screen. It is a
full task destination reached from Planning, not an additional top-level tab.
It provides All, Purchases, and Expenses views, search, filters, plan creation,
archived plans, and detail. See [F-200](../features/planned-spending/f-200-plans-screen.md)
and the [planned spending family](../planned-spending/README.md).

Plan detail separates estimates, assigned funding, paid amounts, remaining need,
dates, stages, and lifecycle status. Linking an actual payment reuses its ledger
identity. A plan total cannot update an account balance by itself.

A trip, move, renovation, or other context has a dedicated detail page. Reach it
from an Overview block, a plan, an Analytics breakdown, or a linked record.
Show actual and planned costs separately, with original currencies and conversion
basis. Add a new record and Link an existing record are different commands.

A context is a grouping inside an authorized space, not another ledger copy or
a permission grant. A shared trip cannot expose unrelated personal records.
A missing cover, map, or location permission leaves the financial page usable.

## Entry, navigation, and draft ownership

A labeled Add command opens the configured input route. The default is an
input-method chooser; amount-first and full-form alternatives remain available.
Show the target space, account, and any prefilled context before Save. Unsupported
capture routes leave the manual route available.

Each entry or review task owns a draft independently from its navigation path.
A tab switch, sheet resize, failed save, or cancelled processing operation must
not silently discard that draft. Dismissal with unfinished work provides an
explicit continuation or discard choice. Manual, correction, import and AI drafts persist under the
[data model](../data-model.md) and [security policy](security-and-recovery.md).
In-memory preservation does not prove recovery after termination.

A route carries stable identifiers and scope, not a copied mutable record or a
credential. Every page pushed inside a destination stack is a typed route in the
shell state; a view-destination link is used only inside the stack of a sheet.
An Overview page resolves its subject from the published Overview result, so a
recalculation of the same month refreshes the page instead of popping it. Returning from a source edit restores the report's selected period
and filters, then refreshes its derived result. A deleted or inaccessible record
shows a recovery state instead of opening a new empty record.

Space switching changes the visible scope as one transition. Cancel or detach
old scoped work, remove old private values, and load the new scope. Preserve
unfinished work under its original space; do not move it by changing a selector.
Access must be checked again when an external route opens and when a change saves.

## Presentation state

Keep SwiftUI composition and observable presentation state on `MainActor`.
Use a small shell state for selected destination, space, and common presentation.
Each destination owns its navigation path and view-specific selection. A task
state owns its draft, validation, progress, and recoverable errors.

Do not use one global observable object for the full ledger, every screen, and
every provider session. Consume scoped Application results through the
[planned module contracts](module-contracts.md). Finance calculations, storage,
networking, and processing execute through their owning modules.

Use structured asynchronous work. Cancel obsolete queries and bind each response
to its requested space, filters, and input revision. A late response from a prior
scope must not replace the current display. Cancellation ends the task; it does
not imply that a previously committed operation was undone.

## Privacy, accessibility, and recovery

Apply hidden-value and lock policies before presenting financial values. Cover
text, accessibility values, detail previews, charts, app previews, and implemented
system surfaces. Presentation privacy changes visibility, not saved money.
Sharing and remote processing require their own preview and authority checks.
See [execution and privacy](execution-and-privacy.md).

Use native controls and semantic localized labels. Follow the design baseline
for typography, content, and system-owned text. Support Dynamic Type,
VoiceOver, keyboard focus, non-color status, Reduce Motion, and chart/map text
alternatives. Drag and custom gestures need visible equivalent commands. A
layout change must retain reachable actions, selection, and focus continuity.

Distinguish no records, a valid zero, insufficient inputs, partial coverage,
stale data, and unavailable data. Keep usable local data visible when offline.
Failed Save preserves the draft; changed shared access explains unresolved work;
permission denial preserves other routes. Show actual saved results after a batch
operation. A partial result must not appear as complete success.

## Acceptance before implementation completion

Select a bounded journey and specify its paths through the
[development workflow](../development-workflow.md). Include first setup, navigation
return, draft preservation, scope changes, save failure, and unavailable routes
as applicable. Verify layout and input on the selected release devices using
[testing guidance](../testing.md). This document records requirements, not tests.
