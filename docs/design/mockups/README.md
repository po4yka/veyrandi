# Application design mockups

Use this catalog to select the current artifact for a design question. The
[design documentation index](../index.html) shows all of them under one shared
review state with the DESIGN.md rules, the open decisions, and the evidence;
[docs/design/README.md](../README.md) is its map. The files are offline HTML
prototypes with synthetic data. They do not establish native iOS acceptance.
[DESIGN.md](../../../DESIGN.md) and the product contracts remain the authority;
a selected review variant does not accept a proposal. Restrained sticker accents
were accepted on 2026-10-08; Paper stays the default surface. Since 2026-10-13 the
four muted palettes (Slate by default, then Sage, Stone, and Graphite) come from
the token source [color-tokens.json](../color-tokens.json), and each mockup holds
generated copies of its values (see [AGENTS.md](../AGENTS.md)).

| Artifact | Current responsibility | Handoff |
| --- | --- | --- |
| [Root screens](root-screens.html) | Current composition of Overview, Transactions, Planning, Capital, and Analytics. Fresh Personal and shared session records use the common detail, Edit, Select, attachment, location and supported expense Split/undo flows. Plans also cover scoped search/filters, hold/completed/archive, independent fulfilment and milestones, retained affordability scenarios and aligned option comparisons. Budget workflows cover anchored/custom cycles, rollover/history, cash assignments, unassigned backing, target proposals, protected reallocation and multi-period shortfalls. Capital and life tools own goal funding, debt repayment/payoff, investment trades and valuation, noncash assets/growth, jobs/pay/shifts, business/client summaries, shopping checkout, habit/weekend estimates and owned-item/warranty commands. Bounded root actions, search, filters, source records, the record detail page, summary details, draft review, agenda selection, and the net worth history. Since 2026-10-11 also the daily Over time chart and the six Overview tiles under Cash flow (Week, Top spending, Net worth, Liabilities, Assets, and the first goal). Since 2026-10-07 also the card system in its flows: the subscription, account, category, trip, and insight pages, the AI change preview, the report filter bar, the entry context chip, and the shared-trip Balance and Request status cards. Since 2026-10-08 also the space avatar and Settings by scope, the space switcher, members and invitations, new and joined spaces (since 2026-10-12 these multi-space flows are the Persisted spaces review scenario; the default shows one space, DESIGN.md §3), first-launch setup, the app lock, and the sync, backup, AI, and data pages. Ask AI also shows the Libraries.dev processing example: nine states, both sizes, pause, Reduce Motion, and explicit completion, failure, and cancellation. Since 2026-10-08 also Records and entry: the Add chooser with the Form, Text card, Voice, Receipt, and File methods, the Expense, Income, Transfer, Planned payment, and Refund forms, AI draft review, a session ledger in memory, Edit record with a preview, swipe, Select and batch actions, account management and reconciliation, categories, payees, rules, templates, entry defaults, attachments, Split, bank file import, export and PDF, search filters, and the currency converter. Since 2026-10-10 also the P1 gaps: budget create and edit with allocation warnings; occurrence actions (Approve, Skip, Postpone, Record early, link a record) and the plan lifecycle (edit this or later, pause, resume, end, month-end clamp); add, edit, and the full subscription lifecycle; the Plans screen, summary, plan detail, New purchase, New expense or event, estimate revisions, and plan funding; Ask AI with a per-request review, run states, on-device readiness reasons, an evidence-linked answer, and a scope selector; file import adapters (TSV, XLS, XLSX, OFX, QFX, QIF) with new accounts; and the iPad workspace in five profiles. The new stores (budget, plans, subscriptions, funding) live in the same in-memory session and a reload restores the fixture; no provider or bank is contacted. The handoff section P1 gaps lists each row with its entry points, states, and review-panel rows. Since 2026-10-11 also subscription setup and costs: a service picker before the subscription form, the review of subscriptions found in records, the list search, and the 12-month subscription cost page. Also the subscription review (decisions in the next 60 days, the check against records, the usage check, overlaps, paying accounts) and the price history of a subscription. The cost page also has a renewal calendar, a charge stream, months by type, a comparison with the last 12 months, the share of the month, a month or year switch, and a what-if. Since 2026-10-11 also the Places report in Analytics: a spending map with one annotation per place, a place card, and an equivalent list; the streets are a stand-in for MapKit. The record Location level searches saved places and synthetic Apple Maps results, so a place keeps its address and map position. The map has filters (period, account, category), one card detent, and a user location button. Since 2026-10-14 the iPad workspace also shows the keyboard shortcut overlay (a Keyboard shortcuts row in the review panel), an inset glass sidebar, and the Add label at the largest text size. Since 2026-10-17 also the review key `shaderfx=on`: the frost reveal on Show amounts and the app-lock lift, the ink bleed when an envelope flips over its limit, and the scrub lens while the pointer is down on the Over time chart (the [motion effects](motion-effects.html) catalog is the reference). Since 2026-10-18 a receipt or file run shows the scan sweep on the document and only the Text card and Voice keep the orb. | [Root handoff](root-screens.handoff.md) |
| [Upcoming calendar](upcoming-calendar.html) | Detailed month-sheet composition, Planned and Recorded views, selected-date entry, and subscription draft transitions. Since 2026-10-11 also the subscription review and cost views sheets from the cost card. Since 2026-10-14 the cost card is collapsed: the share strip, ranked rows, and radial plan are in the Cost views sheet; hidden mode (`hidden=1`) masks the amounts. | [Calendar handoff](upcoming-calendar.handoff.md) |
| [Difference card](difference-card.html) | The Overview lead as a catalog: the Difference hero, caption, and summary sentence with one chip in every state, locale, text size, width, and sticker or card style. Since 2026-10-14 both catalogs read one shared fixture that matches the root ledger, and `show=decided` hides the boards with a decision tag. | Native handoff in its notes panel; the native card is the OpenSpec change `add-summary-card`. |
| [Card use cases](card-use-cases.html) | The card system on its other surfaces: Planning, Capital, trips, insights, widgets, a Live Activity, and a notification; stickers outside a sentence; the other hero kinds. It has no story page: the month review story page is in [Root screens](root-screens.html) (Analytics). | Native handoff in its notes panel. |
| [Widgets](widgets.html) | Home Screen, Lock Screen, StandBy, and control surface composition; privacy, context, freshness, and visible row counts. Since 2026-10-07 also the system surfaces: a trip Live Activity, notifications, and the Siri snippet. Since 2026-10-12 in English and Russian (`lang`). Since 2026-10-14 also the Accounts large widget. | [Widget handoff](widgets.handoff.md) |
| [Motion effects](motion-effects.html) | Four shader-grade effects as web prototypes, each bound to one state change: the frost reveal (show amounts, app-lock lift), the scan sweep (recognition run), the scrub lens (the Over time chart while the finger is down), and the ink bleed (an envelope flips over its limit). Each has a live board with trigger controls in the review layer and three frozen beat frames, in English and Russian. The research, the rejected candidates, and the Metal functions are in [shader-motion-research.md](../shader-motion-research.md); the root mockup wires the frost, the bleed, and the lens behind `shaderfx=on`. | Native handoff in its notes panel. |
Every current mockup reads the shared review keys (`mode`, `pal` with `slate`, `sage`, `stone`, or `graphite`, and where they
apply `size`, `lang`, `weekStart`, `motion`, and `glass`) from its address, follows a changed
address, and links back to the index from its header. The keys and the
checklist for a new artifact are in [docs/design/README.md](../README.md).

Each mockup also reads `frame=1`, which hides its review header and panels so the
index can show it as a live frame on its Screens wall.

The root agenda owns day selection and inline calendar expansion. The detailed
calendar owns the month sheet and its entry tasks. Both demonstrate Monday and
Sunday week starts; Monday is the demo default. The index passes one week start
to both; their standalone panels do not synchronize between files.

Root actual summaries and budget sources share one ledger inside that artifact.
Capital balances, planned items, the calendar, the widgets, and the card catalogs
have separate synthetic fixtures. Do not combine their values as one reconciled
financial book. Root entry, edit, trash, transfer, plan, account, and import
actions write to one in-memory session ledger that a reload restores to the
fixture; budget moves (Cover) remain unsaved previews. Since 2026-10-10 budget
edits, plans, subscriptions, funding, and imported accounts write to the same
session, and Ask AI answers are calculated from it. Calendar record save is a
separate in-memory simulation. Each handoff states its specific limits.

## Evidence and remaining checks

The tests execute the actual artifact scripts and inspect generated content,
accessible labels, and dispatched events. They can establish source selection,
privacy projection, draft retention, requested focus or scrolling, and the
shared review-state contract. They do not establish browser geometry or
accessibility speech.

Browser navigation was denied with a no-workaround rule for the audits recorded
in the evidence files. Rendering, clipping, normal and larger text, touch
interaction, browser focus and scrolling, VoiceOver, native materials, and
iPhone/iPad adaptation remain unrun there. Native widget privacy and lock
enforcement also need platform validation. An HTML artifact does not authorize
app integration or prove durable financial commands.

See the [P2 repair evidence](../../../openspec/changes/fix-mockup-audit-p2/evidence.md)
and each companion handoff for observed checks and proposed native acceptance.

The [Thinking Orbs evidence](../../../openspec/changes/add-mockup-thinking-orbs/evidence.md)
adds a bounded browser check for the root Ask AI processing example: all patterns
and sizes, EN/light and RU/dark larger text, pause, reduced motion, and outcomes.
The previous audit gaps above remain for other flows. Native integration will
use VeyrandiUI; Libraries.dev is confined to the offline HTML artifact.
Since 2026-10-17 the same orb is the one indicator of every AI run (the Text card,
receipt and file reading, and Voice listening with a level input); see the root
handoff section of that date and `openspec/changes/unify-ai-processing-indicator/`.

### Purchase decisions (2026-10-13)

The root artifact now owns F-260–F-269: Check, Waiting and outcomes, actual matching and goal funding, Worth it/return reviews, patterns, commitments, challenges, system handoff previews, and exact stated-term financing. See the dated root handoff and `test_purchase_decision_workflows.py`. These are current-book session routes. Native intents, Wallet, notifications, persistence and accessibility acceptance remain unrun.

### Connections and delivery (2026-10-13)

The root owns capability discovery and authorization, identity-based binding, staged source/history/correction review, health/recovery, revocation/retained history/retirement, scoped foreground personal-interface requests, and reviewed spreadsheet copies with partial/unknown recovery. See the dated handoff and `test_connection_workflows.py`. All providers, handles and delivery outcomes are synthetic session inputs. No native transport, bank access, token, cloud copy or external sharing is created.

### Provider actions and AI sessions (2026-10-13)

The root now routes separate execution grants, provider action confirmation/unknown recovery, mandate/card/dispute lifecycles and evidence-linked ledger reconciliation. AI completed/terminal requests enter current-book history with follow-up threads, model/profile detail, usage/unknown-charge recovery, explicit conditional cloud and bounded periodic review policies. See the dated handoff and `test_provider_action_workflows.py` / `test_ai_session_workflows.py`. All providers, models, credentials and system outcomes are synthetic session inputs; no native UI, live execution/inference or scheduling is established.

### Statistical facts (2026-10-13)

The root now owns reviewed statistical profiles, compatible income/wealth bands and weighted ties, matched country/world/cohort reach, CPI/PPP/published-mean context, bounded public-release retrieval/import/recovery, source rights/cadence/freshness and retained fact controls. Search, favorites, hide/revisit, Trash, recalculation, sharing and notification privacy have session routes. The source catalog is synthetic; real series approval, native UI, protected persistence, retrieval and system scheduling remain deferred. See the dated handoff and `test_statistical_fact_workflows.py`.

### Automation (2026-10-13)

The root owns F-220–F-237 through Settings > Connections > Shortcuts and Siri: local installation and explicit bindings, synthetic validation and profile lifecycle, typed ledger/capture/query review, replay/unknown recovery, background/protected execution, rebinding, owner planning/funding/model/context routes, checkpoint/template controls, opaque widget configuration, URL run/edit and pending-return validation, scoped report/fact output and separate recipient delivery/cleanup. See the dated handoff and `test_automation_workflows.py`. All system states and copies are simulated in memory. Native UI, installation, durable command storage, App Intents, background tasks, widget launch, real callbacks and external delivery remain deferred.

### Recovery and purchase access (2026-10-13)

The root now owns scoped outbox/upload/device acknowledgement, storage-full/deferred/protected/unknown recovery, full current-format snapshot coverage and actual new-space/replacement restore with a recovery copy. Local/cloud/provider deletion, selected user-owned file access and independent purchase/restore/expiry/grace/refund/family/payer flows are reviewable. Existing Settings restore and deletion commands use the same session executors. See the dated handoff and `test_recovery_entitlement_workflows.py`. Files, cryptographic material, cloud/provider outcomes and Store receipts remain synthetic; native UI, durability, encryption, external deletion, transport and StoreKit are unimplemented.
