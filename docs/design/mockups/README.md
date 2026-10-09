# Application design mockups

Use this catalog to select the current artifact for a design question. The
[design documentation index](../index.html) shows all of them under one shared
review state with the DESIGN.md rules, the open decisions, and the evidence;
[docs/design/README.md](../README.md) is its map. The files are offline HTML
prototypes with synthetic data. They do not establish native iOS acceptance.
[DESIGN.md](../../../DESIGN.md) and the product contracts remain the authority;
a selected review variant does not accept a proposal. Harbor and restrained
sticker accents were accepted on 2026-10-08; Paper stays the default surface.

| Artifact | Current responsibility | Handoff |
| --- | --- | --- |
| [Root screens](root-screens.html) | Current composition of Overview, Transactions, Planning, Capital, and Analytics. Bounded root actions, search, filters, source records, the record detail page, summary details, draft review, agenda selection, and the net worth history. Since 2026-10-07 also the card system in its flows: the subscription, account, category, trip, and insight pages, the AI change preview, the report filter bar, the entry context chip, and the shared-trip Balance and Request status cards. Since 2026-10-08 also the space avatar and Settings by scope, the space switcher, members and invitations, new and joined spaces, first-launch setup, the app lock, and the sync, backup, AI, and data pages. Ask AI also shows the Libraries.dev processing example: nine states, both sizes, pause, Reduce Motion, and explicit completion, failure, and cancellation. Since 2026-10-08 also Records and entry: the Add chooser with the Form, Text card, Voice, Receipt, and File methods, the Expense, Income, Transfer, Planned payment, and Refund forms, AI draft review, a session ledger in memory, Edit record with a preview, swipe, Select and batch actions, account management and reconciliation, categories, payees, rules, templates, entry defaults, attachments, Split, bank file import, export and PDF, search filters, and the currency converter. | [Root handoff](root-screens.handoff.md) |
| [Upcoming calendar](upcoming-calendar.html) | Detailed month-sheet composition, Planned and Recorded views, selected-date entry, and subscription draft transitions. | [Calendar handoff](upcoming-calendar.handoff.md) |
| [Difference card](difference-card.html) | The Overview lead as a catalog: the Difference hero, caption, and summary sentence with one chip in every state, locale, text size, width, and sticker or card style. | Native handoff in its notes panel; the native card is the OpenSpec change `add-summary-card`. |
| [Card use cases](card-use-cases.html) | The card system on its other surfaces: Planning, Capital, trips, insights, widgets, a Live Activity, a notification, and story pages; stickers outside a sentence; the other hero kinds. | Native handoff in its notes panel. |
| [Widgets](widgets.html) | Home Screen, Lock Screen, StandBy, and control surface composition; privacy, context, freshness, and visible row counts. Since 2026-10-07 also the system surfaces: a trip Live Activity, notifications, and the Siri snippet. | [Widget handoff](widgets.handoff.md) |
Every current mockup reads the shared review keys (`mode`, `pal`, and where they
apply `size`, `lang`, and `weekStart`) from its address, follows a changed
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
fixture; budget moves remain unsaved previews. Calendar record save is a separate
in-memory simulation. Each handoff states its specific limits.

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
