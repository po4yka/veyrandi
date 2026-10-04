# Cost Of Life (CoL) design

Status: design baseline from the owner's interview on 2026-10-03.
First release: iPhone and iPad. Visual direction: current native Apple design,
with iOS 27 and iPadOS 27 as the design reference.

This document defines the planned experience. The current app is a shell;
the screens below are not implemented or runtime-validated. The owner decisions
are explicit. Details marked **Design default** are selected to make the baseline
concrete and can be refined without replacing the owner decisions.

## 1. Product purpose and confirmed decisions

CoL helps a person understand their overall financial position and cash flow,
where money goes, and what spending means in a personal context. It includes
expenses, income, investments, subscriptions, planning, and AI-supported analysis.
The tone is curious and lively. Clear data, interesting comparisons, expressive
graphics, and responsive motion work together.

| Area | Owner decision |
| --- | --- |
| Identity | Cost Of Life (CoL), consistently throughout the project |
| Devices | iPhone and iPad in the first release |
| Languages and markets | EN/RU; EU, US, Russia and Georgia |
| Infrastructure | Device, iCloud and direct user connections; no application backend |
| Cloud protection | Mandatory E2EE for financial synchronization |
| Priority | Overall financial picture and cash flow |
| Context | Useful category breakdowns and complete event costs, including trips |
| Personal facts | Country/global financial comparisons and earning-time equivalents |
| Home | Modular dashboard; add, hide, and reorder blocks |
| Composition | Expressive main blocks with compact supporting blocks |
| Block size | Determined by content; no manual size presets |
| Navigation | Overview, Transactions, Planning, Capital, Analytics |
| Palette | Selectable palettes; unusual blue-to-turquoise shades by default |
| Gradients | Animated gradients |
| Theme | Follow the system; allow manual light or dark appearance |
| Transaction entry | Input-method chooser by default; amount-first and full-form alternatives |
| Analysis | Insight cards and detailed reports with varied charts and animations |
| Conversation | AI dialogue is an additional analysis route |
| Editing | Add and edit source data from both reports and AI dialogue |
| AI changes | Preview and explicit confirmation of the selected changes |
| Events | Dedicated pages for trips and other life contexts |
| First launch | Short currency, account, and opening-balance setup before dashboard |
| Motion | Soft and spring-like |
| Spaces | Personal and shared spaces with their own data and dashboards |
| Protection | Normal opening; optional lock and quick sensitive-data hiding |
| Cash flow block | Income, expense, and difference summary with Flow / Over time views |

The [product decisions](docs/product-decisions.md) record full-scope defaults and
conditional service gates. Account balances can be negative and multi-currency;
show deficits separately, original currencies and the single app reporting
currency. Financial, local event and bank dates remain distinguishable in detail.
Future accepted actuals are labeled and excluded from today's balance. Optional
categories, recoverable drafts and 30-day trash must remain reachable.

The [product brief](docs/product-brief.md), [feature catalog](docs/features/README.md),
and [journey catalog](docs/journeys/README.md) own the functional scope. This
baseline sets the experience across that scope; it does not declare every catalog
feature ready for release. The [development workflow](docs/development-workflow.md)
requires bounded implementation specifications and observed tests.

## 2. Native foundation and identity

Use native navigation, toolbars, forms, lists, sheets, pickers, menus, search,
keyboard behavior, and system feedback. Put the distinct visual identity in
financial graphics, context artwork, readable comparisons, and meaningful
transitions. Keep controls familiar across sections.

Liquid Glass serves navigation and controls. Use native material for the tab bar,
sidebar, toolbar, and suitable control groups. Financial content uses stable,
readable surfaces. A chart, ledger row, or amount card does not become glass merely
because the app uses Liquid Glass. Related custom glass controls may form one
functional group; keep content hierarchy and contrast clear. Follow
[Apple Materials guidance](https://developer.apple.com/design/human-interface-guidelines/materials)
and [Apple brand guidance](https://developer.apple.com/videos/play/wwdc2026/251/).

Use **Geist** as the product content typeface. Bundle the Regular, Medium,
SemiBold, and Bold faces locally with the original OFL 1.1 license; see the
[font resource notice](docs/typography.md). Use semantic text styles
and Dynamic Type through `CoLTypography.font`. Native navigation, system-owned
controls, and SF Symbols retain system typography and behavior. Keep native
glyph fallback enabled for scripts outside the bundled font coverage.
**Design default:** emphasize a main amount with size and weight,
use aligned digits where figures are compared, and keep currency and period
visible. Use short, useful copy. A lively insight explains something specific;
it does not judge the person's worth or present an estimate as certainty.

The technical identity is `CostOfLife`, with bundle identifier
`dev.po4yka.costoflife`. SDK availability and the deployment floor remain manifest
concerns. An iOS 27 visual reference does not itself change supported OS versions.

### Icon roles

Use **SF Symbols** for navigation and actions, including tabs, toolbars, menus,
and native controls. Use **Lucide** for category and context identity, including
expense categories and trips. Keep one icon family within category and context
collections. These content icons do not replace the symbols of native controls.

An icon supports a readable name; it does not carry essential meaning through
shape, color, or movement alone. Match optical size, stroke weight, and alignment
to the surrounding content. See [iconography](docs/iconography.md) for asset
preparation, licenses, and native integration requirements.

## 3. Information architecture

| Destination | Primary job | Important content |
| --- | --- | --- |
| Overview / Обзор | Understand the current position and next action | Configurable dashboard, cash flow, accounts, upcoming commitments, contexts, insights |
| Transactions / Операции | Inspect and correct recorded activity | History, search, filters, entry, details, source review |
| Planning / Планирование | Understand future commitments and allocations | Budgets, subscriptions, recurring payments, goals, planned spending |
| Capital / Капитал | Understand assets and liabilities | Accounts, investments, asset values, debts, net worth |
| Analytics / Аналитика | Explain financial patterns | Reports, categories, cash flow, contexts, comparisons, personal facts, optional AI dialogue |

The section names above are semantic labels; localize interface strings.
Actions such as Add, Search, and Ask AI are commands within those destinations.

On iPhone, use five native tabs and preserve each section's navigation state.
On iPad, use a native sidebar with the same destinations. The current space stays
visible near the navigation title or sidebar header. Settings, appearance,
privacy, and membership controls remain accessible from a consistent account or
space menu.

**Design default:** expose a labeled Add action in the native toolbar. Contextual
Add actions prefill the current account, event, or space visibly. A shortcut
gesture can supplement the visible action. Reports keep their selected scope
when opening and returning from source records.

## 4. Modular dashboard

The dashboard is a personal arrangement of content blocks. Each block has a
clear question, title, data scope, and route to detail. Content determines its
height and suitable width. Users select blocks and order; the app selects layout.
At larger text sizes, compact blocks can become full-width rows.

**Design default:** the initial arrangement is cash flow, accounts, upcoming
payments, category breakdown, an active context, then personal insights. Show a
useful empty state where input is missing. Optional investment, subscription,
goal, and other blocks are available through customization. Their lack of data
must not become a fabricated financial result.

| Block | Main result | Presentation |
| --- | --- | --- |
| Cash flow | Income, expense, difference for a selected period | Expressive summary and two chart modes |
| Accounts | Named balances with currencies | Compact readable rows |
| Upcoming payments | What is due, when, and why | Compact event list |
| Categories | Where spending is concentrated | Ranked chart and exact values |
| Context | Cost, budget, and progress of a trip or event | Expressive cover and summary |
| Insights | One supported personal observation | Fact, visual explanation, detail action |
| Capital | Reviewed assets, liabilities, and net worth | Optional summary and trend |
| Plans | Budget or goal position | Optional progress and next action |

Expose a visible Customize action. In edit mode, offer Add, Hide, and Reorder.
Drag has a clear handle and soft settling feedback. Menu-based movement and
keyboard/VoiceOver equivalents offer the same result. Hiding a block changes
presentation only; it retains source records.

**Design default:** layout preferences belong to the person and selected space.
A participant's rearrangement does not rearrange another person's dashboard.
Space changes are explicit and replace the visible scope together. Avoid showing
stale values from the previous space during loading.

## 5. Cash flow and chart language

The main block shows income, expense, and their difference, with period, scope,
and reporting currency. Its segmented mode control selects **Flow** or
**Over time**. Keep the summary and calculation scope stable while the chart
changes. **Design default:** start with the current month and Flow; remember a
user's subsequent mode choice.

Flow shows source-to-destination relationships. It can connect income sources
to categories or contexts without representing an expense twice in one total.
Over time shows recorded income and expense over a readable time axis. Selecting
a period, category, or context opens the relevant breakdown and source records.

Recorded cash movement, planned payments, transfers, investment valuations,
available spending, and net worth have different meanings. Keep their labels
and calculation bases distinct. Finance rules own aggregation and conversion;
a diagram does not define those rules. Reports explain included and excluded
records and indicate missing or stale valuation/rate inputs.

**Design defaults for charts:**

- Use bars or ranked rows for category comparison, lines for trends, and calendar
  or timeline views for due events. Use a flow diagram where it explains allocation
  or movement. Rings support a single clear progress measure.
- Give each chart a title, period, units, legend where needed, and exact-value
  detail. Data labels remain readable in the supported layout.
- A selected mark reveals a value and relevant records. Provide visible actions
  for filtering, reset, and detail; gestures can accelerate them.
- Supply a text summary and list/table equivalent. A custom flow chart needs its
  own accessible node order and relationships.
- Use empty, insufficient-data, partial, and unavailable states with correct
  meanings. A valid zero differs from a missing value.

## 6. Entry, editing, and review

The default Add flow opens an input-method chooser. Manual, voice, receipt/image,
and supported file routes lead to a clear entry or review surface. Availability
and permissions determine which routes can run. A declined permission leaves
other input routes available.

Settings expose three default entry modes:

| Mode | Opening surface |
| --- | --- |
| Choose method | Input-method chooser |
| Amount first | Focused amount entry with common fields |
| Full form | Complete transaction form |

A visible Choose method action remains available after selecting a different
default. Show current space and account before saving. Use localized exact amount
entry with currency. Category, date, context, and optional details remain editable.
Income, expense, transfer, and planning records retain distinct semantics.

From a report or insight, open related records, edit them, or add a record with
visible prefilled context. Recompute the derived result from saved inputs. An
amount in a derived chart is changed through its source record or stated
calculation input, rather than by dragging a mark to invent a ledger value.

AI or capture output enters a review state. Show extracted fields, source,
uncertainty, missing values, and possible duplicates. The user can correct or
remove draft entries. Save feedback follows actual success. On failure, preserve
the draft and offer a clear retry or correction route.

## 7. Reports, facts, and AI dialogue

Analysis starts with insight cards and detailed reports. Cards show one useful
statement, enough context to interpret it, and an action to open its explanation.
Reports combine summary, varied charts, category/context breakdowns, and source
records. AI dialogue is reachable from a report or card and from Analytics; it
inherits an explicit, editable data scope.

Personal facts use the [existing statistical contracts](docs/insights/README.md)
and [calculation rules](docs/insights/calculation-rules.md). Distinguish income
rank from net-wealth rank, earning time from saving time, and covered adults or
households from the entire world population. Explain period, geography, inputs,
source date, estimate status, and unavailable results in detail. A short card
may disclose those details progressively, but must retain the meaning needed to
read its headline. Describe work or salary equivalents as monetary comparisons.

The person can configure topics and comparison inputs, correct underlying data,
and control sensitive wording and sharing. Request optional profile fields at
the relevant feature. Ordinary reports and eligible local calculations remain
useful when optional AI or statistical data is unavailable.

Follow the [AI analysis contract](docs/ai/README.md) for authorized scope,
processing choice, consent, source access, and provider failure. This document
selects no production provider. Display evidence-linked results and missing data.
Keep the conversation's processing and progress states visible and cancellable.

### AI change preview

An AI request can prepare additions, edits, or other supported changes. It must
not apply its proposal before confirmation. The preview shows:

1. The affected space and records.
2. Before/after values and newly proposed entries.
3. Any missing fields, conflicts, or permission limits.
4. Controls to edit the proposal and exclude individual changes.
5. A named Apply action for the selected package and a Cancel action.

Validate the proposal against current records and authority before applying it.
If inputs changed during review, explain the conflict and refresh the preview.
Show which entries were actually saved and which remain unresolved. The batch
atomicity policy belongs to its implementation contract; the interface must never
report a complete package as saved after partial failure.

## 8. Trips and other contexts

A context such as a trip, move, or renovation has its own page. Show name, dates,
space, budget, actual cost, linked operations, category breakdown, reports, and
supported insights. Show planned or projected costs separately from actual costs.
**Design default:** a clear summary precedes detail; Add and Link existing records
are distinct visible actions.

Trips can have a cover and map. They enhance place and memory while text carries
the financial meaning. A missing cover or denied location permission leaves the
page usable. Multiple currencies retain original values and expose conversion
basis when showing a total. Maps have a location/list equivalent.

A context is not a second ledger copy. Access, linking, and moving records across
spaces follow the book and record contracts. A shared trip does not expose a
participant's unrelated personal transactions.

## 9. Visual system

### Palette and appearance

Use system semantic backgrounds, foregrounds, separators, and native control
states. System appearance is the default; Settings permits Light or Dark.
The selected palette adapts to both appearances and the system material settings.

The following are **selected design defaults** for decorative gradient stops.
They are not pre-approved text/background contrast pairs.

| Palette | First stop | Middle stop | Final stop | Character |
| --- | --- | --- | --- | --- |
| Lagoon, default | `#4358D8` | `#087F8C` | `#78DEC7` | Cobalt, deep turquoise, pale aquamarine |
| Verdant | `#356B53` | `#76B798` | `#C1E3B8` | Forest green, muted mint, pale leaf |
| Twilight | `#6554C0` | `#526CCB` | `#BDA9E8` | Violet, periwinkle, pale lilac |
| Copper | `#A45C43` | `#BD7E60` | `#E5BA96` | Copper, warm clay, pale apricot |

Settings provides palette previews. Apply selection consistently to accents,
expressive illustrations, and suitable chart emphasis. Select readable control
tints from each palette during rendered contrast validation. Keep chart series
identifiable and status meanings stable across palette changes.

Financial text sits on a surface with reliable contrast. Gradients may occupy a
cover, an illustration, or a separated part of an expressive block. Where text
shares that region, provide a stable, validated backing. Slow movement must not
change the readability of an amount or legend.

### Hierarchy, shape, and artwork

**Design defaults:** use a restrained spacing scale of 4, 8, 12, 16, 24, and 32
points as layout inputs. Let native controls determine their metrics. Use continuous
content corners and concentric nested geometry. Let control shape reflect its
function. Precise corner radii are tuned in the actual adaptive layout.

The main figure and chart have the strongest hierarchy. Supporting values use
aligned labels and figures. Add whitespace around expressive content and compact
rows where comparison benefits from proximity. Permit wrapping and vertical growth.

Use original, context-relevant artwork. Category identity combines icon, name,
and color. Income/expense direction, due/paid status, warnings, and errors retain
text or symbol equivalents. Artwork and palette never determine access or the
calculation result.

## 10. Motion and feedback

Motion is soft and spring-like. It explains cause, selection, changed data, and
navigation continuity. Conventional interactions use native motion. Custom motion
is local, interruptible, and tied to a state transition. Follow
[Apple Motion guidance](https://developer.apple.com/design/human-interface-guidelines/motion).

| Interaction | Standard motion | Reduce Motion equivalent |
| --- | --- | --- |
| Card to detail | Source-linked expansion or native navigation | Native reduced transition or short fade |
| Dashboard reorder | Direct drag response and soft settling | Immediate position update with clear target |
| Palette change | Local color transition and updated preview | Immediate palette change |
| Animated gradient | Slow, low-amplitude color/position movement | Static gradient |
| Cash flow mode | Local transition preserving summary and scope | Immediate chart replacement or short fade |
| Period/filter change | Smooth chart update with stable identities | Immediate values and selection update |
| Category selection | Emphasis of the selected part and linked records | Static selection and text explanation |
| Amount update | Brief numeric transition to the computed value | Immediate final value |
| Context opening | Continuity between cover/summary and detail | Static cover and native reduced transition |
| Confirmed save | Short result feedback and optional semantic haptic | Clear saved state; optional haptic remains |
| AI package preview | Local highlighting of changed fields | Before/after text and static emphasis |

### Icon motion and interactive feedback

Use modest icon feedback for a selection, a relevant touch action, or a changed
state. Inspect native feedback first; do not add a second press effect to a control
that already supplies it. Frequent actions need restraint. Provide the same action
and visible state through keyboard, pointer, and assistive input where applicable.

Animate a whole Lucide icon with native SwiftUI scale, rotation, position, or
opacity changes. Motion within the icon requires prepared native shapes or
separate layers, or a custom symbol with the required animation annotations.
An ordinary SVG does not gain SF Symbols effects automatically. Choose richer
sequences for a small set of meaningful events, such as a trip, a saved expense,
or an achieved goal. Do not loop category icons as decoration.

Feedback must follow the actual state: show save success only after the save
succeeds. Handle interruption, rapid repeated actions, cancellation, and task exit
without stale or repeated feedback. An animation never blocks a financial action;
canceling the visual effect does not undo a confirmed operation.

With Reduce Motion, show a static final icon and clear state, or use a small fade
when it helps explain the change. Remove nonessential spatial, spring, path, and
3D movement.
Meaning remains available without movement or haptics. Tune any proposed motion
on the affected iPhone and iPad screens before acceptance.

Present final calculated values to accessibility and actions immediately. A visual
transition does not determine a financial result or delay saving. Errors and
cancellation have clear states without relying on motion or haptics.

Pause decorative gradients when offscreen or inactive. Keep their movement calm
while financial text and chart marks remain stable. Avoid multiple competing
loops. Respect Reduce Transparency and Increase Contrast with readable surfaces.
Exact spring tuning, timing, and gradient paths require real-screen inspection;
this baseline does not claim measured frame rates or approved timing constants.

## 11. iPhone, iPad, accessibility, and localization

| Surface | iPhone | iPad |
| --- | --- | --- |
| Navigation | Native five-tab shell | Sidebar, collapsing with available width |
| Dashboard | Primary blocks full width; compact grouping where readable | Adaptive columns based on content and window width |
| Records | List and native detail navigation | Related list/detail panes when space permits |
| Entry/review | Native sheet or task destination | Native sheet or contained task surface with keyboard support |
| Reports | Progressive detail with readable summaries | More simultaneous chart and source context |
| Customization | Visible edit controls and optional drag | Same commands, with pointer and keyboard equivalents |

The iPad is an adaptive workspace, not a fixed enlarged phone canvas. Preserve
selection and drafts on resizing, rotation, keyboard appearance, and sidebar
collapse. Large text can reduce the number of dashboard columns.

Accessibility is part of every screen contract:

- Dynamic Type through accessibility sizes; readable titles, wrapped labels,
  growing controls, reachable primary actions.
- Logical VoiceOver order: title and scope, result, chart summary, detail, actions.
  Focus enters tasks predictably and returns to the initiating control.
- Accessible chart values and relationships, a list/table equivalent, and a map
  equivalent. Drag, custom gestures, and color have usable alternatives.
- Contrast validation in both themes, all palettes, material settings, and
  accessibility combinations. Respect Reduce Motion, Reduce Transparency,
  Increase Contrast, and differentiation without color.
- Keyboard and pointer operation on iPad, visible focus, and standard editing
  behavior. No essential action depends on a touch-only gesture.
- Localized dates, number separators, currency, plurals, reading direction, and
  calendar conventions. Preserve ISO currency meaning behind localized display.

## 12. Setup, spaces, and privacy

First launch selects the primary currency, creates the first account, and records
its opening balance before showing the dashboard. Validate input and explain
which date the balance belongs to. **Design default:** start in a personal space.
Shared-space creation and joining are accessible after setup.

Space membership follows [shared-book authority](docs/features/experience/f-070-shared-books.md).
Show members and permitted actions. Invite previews identify the exact space and
rights. Read-only or revoked access changes the available controls and explains
unresolved edits. Optional collaboration does not expose unrelated personal data.
Role matrices, invitation transport, ownership transfer, and synchronization
mechanisms remain implementation decisions owned by those contracts.

Normal app opening is the default. Settings offers optional protection and
clearly explains its timing and system-authentication fallback. A visible privacy
action hides amounts and sensitive derived facts across the relevant surfaces.
Apply privacy to accessibility values, detail popovers, app previews, widgets,
notifications, and share previews where implemented. A percentile remains
sensitive even if exact money is hidden.

Follow [display privacy](docs/features/experience/f-077-private-display-lock.md)
and [fact privacy](docs/features/insights/f-149-fact-privacy-controls.md).
Hidden values do not alter stored inputs. Shares have an explicit preview.
Country/profile disclosure and optional remote processing remain controlled
choices; a provider failure does not authorize another recipient.

## 13. State and recovery design

| State | Required presentation and next action |
| --- | --- |
| No transactions | Explain the selected period and offer Add or supported import |
| Missing comparison inputs | Name the missing basis and open its optional setup |
| Unsupported or stale statistics | Show availability/freshness and retain ordinary reports |
| Chart has too little data | Show exact available values; avoid a fabricated trend |
| Offline | Distinguish usable local data from queued or unavailable operations |
| Permission denied | Explain the affected route and keep alternatives available |
| Capture uncertain or duplicate | Keep a reviewable draft with source and corrections |
| Save/apply failure | Preserve unsaved work and show actual saved/unresolved results |
| Shared access changed | Explain scope and permissions; retain recoverable pending work |
| Hidden or locked data | Safe placeholders, accessible state, deliberate reveal/unlock |
| Empty context | Name the context and offer Add or Link existing records |
| Canceled task | Return to the prior context without falsely reporting success |

## 14. Implementation acceptance flows

These are future acceptance requirements, not test results from this document.
Use synthetic data and the [testing procedure](docs/testing.md) for each bounded
implementation change.

1. Complete short setup, reach the initial dashboard, and add the first operation.
2. Add, hide, and reorder blocks; relaunch; verify the selected space's arrangement.
3. Switch cash flow modes and periods; inspect underlying records; keep summary
   and scope consistent, including zero, missing, negative, and multi-currency data.
4. Select a different entry default, use another input method, correct a draft,
   and exercise invalid input, permission refusal, cancellation, and failed save.
5. Inspect a trip/event cost, linked records, currency basis, and missing map data.
6. Read an insight, inspect its basis/source, correct an input, and see a valid
   recalculation or an honest unavailable state.
7. Ask AI for changes, inspect/edit/exclude the proposal, cancel once, confirm
   once, and exercise changed inputs, permissions, and partial application failure.
8. Switch personal/shared spaces and membership states; verify data isolation and
   unresolved offline edits.
9. Change palette and theme; exercise large text, contrast/material settings,
   Reduce Motion, VoiceOver, keyboard, and pointer use.
10. Hide sensitive values and enable optional protection; verify detail, spoken
    values, previews, and implemented external surfaces.

Inspect real iPhone and iPad screens at compact/regular widths and both iPad
orientations. Record reviewed screenshot candidates and verify comparison mode.
Native material, a screenshot, or a build alone does not prove these flows.

## 15. Remaining implementation decisions

Owner design decisions above and the [product baseline](docs/product-decisions.md)
are settled. Use the [domain](docs/domain-model.md), [data](docs/data-model.md) and
[security](docs/architecture/security-and-recovery.md) contracts for implementation.
Source-specific statistical rights/coverage, provider routes, encrypted sync and
remote role enforcement remain evidence gates. Rendering and external surfaces
need bounded specifications and observed accessible interaction before release.

Research reports and source media remain in ignored local output. This design
contains no reference-product names, links, or copied marketing material. No
production financial feature is added by documenting the experience.
