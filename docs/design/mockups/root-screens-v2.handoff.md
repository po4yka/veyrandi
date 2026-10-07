# Root-screen mockup handoff

## Artifact and question

[root-screens-v2.html](root-screens-v2.html) is an offline iPhone design prototype.
It supports review of the five root screens and bounded actions from those screens.
The P1 repair changes URL handling, actual-record fixtures, and review routes.
The P2 repair keeps view scroll state, corrects income styling, and makes
review status explicit.
The design P1 repair makes the budget inclusion rule and source records explicit
and shows income magnitude with exact week selection and a list equivalent.
The design P2 repair adds dated history, complete chart lists, two content widths,
Russian application copy, distinct record and report tasks, and review scenarios.
Harbor, Ink, sticker chips, and the lead hero size remain proposals in DESIGN.md.

## Sources

- [DESIGN.md](../../../DESIGN.md), sections 3–5, 10–13.
- [Product decisions](../../product-decisions.md), [domain model](../../domain-model.md),
  and [data model](../../data-model.md).
- [Private display](../../features/experience/f-077-private-display-lock.md).
- [Development workflow specification](../../../openspec/specs/development-workflow/spec.md):
  exact financial presentation, hidden values, and native handoff.
- [P1 repair change](../../../openspec/changes/fix-root-mockup-p1/proposal.md)
  and its [evidence](../../../openspec/changes/fix-root-mockup-p1/evidence.md).
- [P2 repair change](../../../openspec/changes/fix-root-mockup-p2/proposal.md)
  and its [evidence](../../../openspec/changes/fix-root-mockup-p2/evidence.md).

- [Design P1 repair](../../../openspec/changes/fix-root-mockup-design-p1/proposal.md)
  and its [evidence](../../../openspec/changes/fix-root-mockup-design-p1/evidence.md).

- [Design P2 repair](../../../openspec/changes/fix-root-mockup-design-p2/proposal.md)
  and its [evidence](../../../openspec/changes/fix-root-mockup-design-p2/evidence.md).

## Components and scope

| HTML surface | Native candidate | Native question |
| --- | --- | --- |
| Five root destinations and detail routes | TabView and NavigationStack | Preserve selection and return focus |
| Review overlays and entry chooser | Native sheet, Form, Picker, and TextField | Keyboard, validation, dismissal, and draft ownership |
| Space and More commands | Menu | Reachability and permitted commands |
| Budget reallocation | Review sheet | Exact before/after assignments and failed-save recovery |
| Charts and source rows | Swift Charts and List | Accessible exact values and selected records |
| Overview customization | Native editable list | Reorder, hidden blocks, and menu alternatives |

The HTML offers 375 × 812 and 440 × 956 content containers. Source rules wrap
text and grow controls. They do not prove browser layout or native iPhone and
iPad adaptation. The app minimum remains iOS 26; the visual reference is iOS 27.
CSS material does not prove native Liquid Glass. No Swift or Xcode graph changed.

## States, data, and simulated outcomes

The actual fixture has 23 records with signed decimal-string money and integer
minor-unit aggregates. September income is EUR 3410.00 and expense is EUR 1378.22.
The expenses on 22–24 September are EUR 137.97; the same records supply the current
week. Drafts and planned occurrences do not enter actual totals.

The expense-limit budget includes all September actual expenses in Groceries,
Eating out, and Transport across all accounts through 24 September, once.
Category amounts are EUR 243.10, 168.40, and 96.22. Their EUR 507.72 sum uses the
same actual ledger as reports. Limits total EUR 400.00, so Remaining is EUR -107.72.
Other category expense of EUR 870.50 is outside this budget. The scope detail
names the rule, source records, and excluded categories and opens actual details.
Cover is an unsaved preview: a EUR 5.00 move from Groceries changes proposed
limits from 250.00 to 245.00 and from 120.00 to 125.00, with no ledger effect.

The daily step plot expands its domain to include overspend. Over envelopes have
no pace tick. The even-pace example assumes a limit evenly spread over 30 days:
400.00 × 24 / 30 = 320.00, so spending is 187.72 ahead. This is a synthetic
illustration; the native domain policy for even pace remains to be specified.

Cash flow Over time uses paired Income and Expense columns on one shared
zero-based scale. Income of EUR 3200.00 for 1–6 September and EUR 210.00 for
14–20 September has different magnitudes. A reserved readout above the plot gives
exact dates, Income, Expense, and Difference. The current interval is 21–24 Sep,
with EUR 137.97 expense. The future interval has only tracks and an unavailable
state. Week columns, chips, and the list make the same selection. Show operations
opens the selected actual records, and Clear selection restores the caption.
Hidden mode keeps neutral tracks and removes values, financial marks, and cues;
tracks respect the visible Cash flow block and the Over time mode.

The fixture cutoff is 24 September 2026. All data is synthetic. EUR is the reporting
currency. The original account and conversion example remains an illustration:
GEL 150.71 corresponds to EUR 52.75 at the stated rate of 0.35 EUR per GEL.
Opening balances and historical balance reconciliation are outside this fixture.

Review actions use temporary in-memory state. Entry and reallocation expose a
preview; they do not save an app record. Provider-dependent routes name their
unavailable behavior. AI content is a labeled local example, not a provider answer.
Search, filters, period controls, chart modes, and customization change the review
surface. Each root and the AI page keep separate temporary scroll positions
across navigation and review settings. Overlays preserve the underlying position.
Income rows keep an explicit sign and label plus a surface-specific income color.
These state and CSS source checks do not prove browser scrolling or contrast.
Hidden mode removes displayed amounts and derived financial cues without
changing source records. Its active entry field exception follows DESIGN.md.

## Checked: source and template evidence

Node regression checks load the real script and exercise URL input, generated
templates, and dispatched control events. Independent Python Decimal calculations
check the ledger. The runtime harness has no layout or accessibility engine.
See the change evidence for exact commands and outcomes.
The review notes use Shown for HTML content, Proposed for pending owner
decisions, and Checked for these source and template checks. Selecting Harbor,
Ink, sticker chips, or the 48 pt hero does not accept those proposals.
The first visible Overview block supplies the lead sheet in the temporary
Customize arrangement; hidden mode removes financial values and marks while
keeping neutral Over time tracks.

## Unrun: browser and native checks

Browser render, responsive layout, screen-reader output, touch behavior, focus in
a real browser, keyboard insets, chart readout height, touch-and-hold scrubbing,
and native material checks are unrun. The browser
tool rejected local-file navigation in this conversation; no alternate browser
automation was used to bypass that restriction.

## Native validation plan and first TDD slice

| Scenario | Proposed native check | Status |
| --- | --- | --- |
| Source records match weekly and monthly values | Swift Testing at the report query boundary with independent exact expectations | Proposed, unrun |
| Cash flow scale and exact selection agree with the ledger | Swift Testing for series amounts; UI checks for week/list/source routes and reserved readout; inspect normal and larger text in both appearances | Proposed, unrun |
| Budget source selection reconciles with reports and excluded categories | Swift Testing at the budget query boundary with exact source IDs and EUR 507.72 / -107.72 expectations | Proposed, unrun |
| Root command opens its task and dismissal returns | XCTest UI action and focus checks | Proposed, unrun |
| Hidden mode covers values, charts, details, and spoken text | UI checks plus VoiceOver inspection | Proposed, unrun |
| Entry validates and preserves an unsaved draft | UI failure-path checks; e2e only when persistence is implemented | Proposed, unrun |
| Approved appearance in light, dark, and larger text | Simulator inspection and reviewed SnapshotTesting comparison | Proposed, unrun |

Production TDD is not applicable to this artifact-only repair. The first proposed
native slice is the report query: source expenses of 38.20, 3.60, 18.03, 12.40,
12.99, and 52.75 must produce 137.97 for 22–24 September and the covered week.
A bounded production specification and an observed failing Swift test must precede
that implementation. This handoff does not authorize app integration.

## Design P2 corrections

The Capital history uses exact synthetic dates: 30 Jun, 31 Jul, 31 Aug, and
24 Sep 2026. The current snapshot is an estimate as of 24 Sep. Completed
month-end points and the current point have different markers and text. All
and Jul–Sep select covered ranges. Snapshots opens exact values and dated
read-only details. Hidden mode exposes no financial history.

See [design P2 evidence](../../../openspec/changes/fix-root-mockup-design-p2/evidence.md).
Browser rendering and native acceptance remain unrun.

Category strips have a complete visible semantic list in Overview and Analytics.
The list uses the same ordered totals as the strip, with exact amounts, rounded
shares, period, reporting currency, and all-account scope. Each category opens
source records within that period. The Categories header opens the full list.

Content width controls select real 375 × 812 or 440 × 956 CSS containers. The
compact profile is a synthetic iPhone content review, not measured hardware.
Titles and row explanations wrap; controls grow. A measured oversized sentence
chip loses its capsule and uses plain text. Profile and large-text checks cover
source rules only; browser layout and the adaptive native iPad workspace are unrun.

Transactions starts with visible search, filters, and a compact matching-record
Income / Expense / Difference summary. Analytics explains expense change for
two complete seven-day September periods, with category contributions and source
records. It does not claim an August comparison without fixture records. Report
rows and drilldowns keep their scope. Section headers provide full-list routes.

The review panel offers isolated empty, negative, missing-current-rate, incomplete
valuation, hidden, and long-name fixtures. They pass cloned inputs through the
normal calculation boundary and reset to the original data. Missing current
quotes do not erase accepted historical conversions. Aggregates show Incomplete,
individual missing quotes show Unavailable, and the current history point is
omitted. The negative account shows Deficit with a signed balance. Valid zero
category changes and income-only periods have explicit text. These fixtures do
not implement native recovery, persist data, or connect a provider.

Russian mode localizes application copy, accessible labels, dates, amounts,
original GEL amounts, errors, and tasks. Canonical ledger IDs, dates, money, and
user-entered names stay unchanged. Language changes update open tasks and retain
typed drafts. Numeric search uses strict locale grouping and currency identity.
Hidden mode clears numeric search and removes financial values and chart cues.
The review panel and evidence remain in English. Browser input, clipping, focus,
VoiceOver, and native localization acceptance remain unrun.

## Review setting draft retention

Appearance, palette, text size, lead style, chips, content width, language, and
address settings retain typed entry, budget move, search, and AI question fields.
Selecting a difficult-data scenario still resets the temporary task explicitly.
The audit regression dispatches actual control and hash events and checks generated
fields. It does not establish browser input, focus, keyboard, or native behavior.

Closing a changed Add form or its review asks Keep editing or Discard entry.
Cancel and Escape use the same decision; Escape from the question keeps the task.
Keep editing restores the entered fields and the prior form or review. Discard
clears only the unsaved entry. An unchanged form or chooser closes directly.
The event regression covers these paths, date-only edits, and localized copy.

A record opened from an Overview category, Cash flow source list, or Analytics
source list now has Back to source records. Back restores the source list, its
temporary scroll position, and focus on the opened record. Period and space stay
unchanged. Close still exits the whole task. Hidden mode clears the open route;
it cannot restore a prior financial list. The source harness checks route state
and requested focus, not browser scrolling or screen-reader announcements.

## Planning agenda selection

Planning uses one day-grouped agenda for the six planned items from 24 September
through 7 October. Selecting a calendar day requests a scroll to that day's group
and focuses its heading. A selected day without a fixture item shows an explicit
empty message; it does not change the agenda's source records or totals. Manual
scrolling does not change the selected day.

Expand changes the inline calendar from the selected week to its month. Collapse
keeps the selected date. The review preference supports Monday and Sunday with
the same `weekStart` setting as the detailed calendar artifact; Monday is the
demo default. Appearance, language, and content-width changes retain the selection.
This root view demonstrates agenda selection and calendar extent. The separate
Upcoming calendar remains the reference for detailed month-sheet composition and
Planned/Recorded tasks. Event tests inspect day groups, focus and scroll requests,
scope, and both week starts. Browser geometry and scrolling remain unrun.

## Summary detail routes and artifact ownership

Overview, Planning, and Capital summary sentences are single HTML buttons. They
keep the sentence typography and open, respectively, the full September actual
cash flow, the budget inclusion and source list, and the 31 August to 24 September
net worth change. The Overview sentence keeps its month scope when a chart week
is selected. Close returns focus to the sentence.

The Overview category chip is not a nested control. The sentence context menu,
also available with the context-menu key or Shift+F10, opens that category's source
records. Native VoiceOver custom actions remain proposed and unrun. Hidden, empty,
and incomplete states keep their existing safe or recovery surfaces instead of
an unsupported financial summary action.

The regression checks button semantics, exact detail values and source counts,
the context-menu event, return focus, and hidden/empty/incomplete states. Browser
keyboard activation and visual fit remain unrun. The [artifact map](README.md)
names current composition and detailed interaction sources; the earlier root
prototype is reference material, not a competing current composition.
