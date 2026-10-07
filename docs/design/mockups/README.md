# Application design mockups

Use this catalog to select the current artifact for a design question. The
[design documentation index](../index.html) shows all of them under one shared
review state with the DESIGN.md rules, the open decisions, and the evidence;
[docs/design/README.md](../README.md) is its map. The files are offline HTML
prototypes with synthetic data. They do not establish native iOS acceptance.
[DESIGN.md](../../../DESIGN.md) and the product contracts remain the authority;
a selected review variant does not accept a proposal.

| Artifact | Current responsibility | Handoff |
| --- | --- | --- |
| [Root screens v2](root-screens-v2.html) | Current composition of Overview, Transactions, Planning, Capital, and Analytics. Bounded root actions, search, filters, source records, the record detail page, summary details, draft review, agenda selection, and the net worth history. Since 2026-10-07 also the card system in its flows: the subscription, account, category, trip, and insight pages, the AI change preview, the report filter bar, the entry context chip, and the shared-trip Balance and Request status cards. | [Root handoff](root-screens-v2.handoff.md) |
| [Upcoming calendar](upcoming-calendar.html) | Detailed month-sheet composition, Planned and Recorded views, selected-date entry, and subscription draft transitions. | [Calendar handoff](upcoming-calendar.handoff.md) |
| [Difference card](difference-card.html) | The Overview lead as a catalog: the Difference hero, caption, and summary sentence with one chip in every state, locale, text size, width, and sticker or card style. | Native handoff in its notes panel. |
| [Card use cases](card-use-cases.html) | The card system on its other surfaces: Planning, Capital, trips, insights, widgets, a Live Activity, a notification, and story pages; stickers outside a sentence; the other hero kinds. | Native handoff in its notes panel. |
| [Widgets](widgets.html) | Home Screen, Lock Screen, StandBy, and control surface composition; privacy, context, freshness, and visible row counts. Since 2026-10-07 also the system surfaces: a trip Live Activity, notifications, and the Siri snippet. | [Widget handoff](widgets.handoff.md) |
| [Earlier root screens](root-screens.html) | Reference only for earlier alternatives and broader flow or iPad examples. It does not replace the current root composition or establish native behavior. | Read its review notes with DESIGN.md. |

Every current mockup reads the shared review keys (`mode`, `pal`, and where they
apply `size`, `lang`, and `weekStart`) from its address, follows a changed
address, and links back to the index from its header. The keys and the
checklist for a new artifact are in [docs/design/README.md](../README.md).

The root agenda owns day selection and inline calendar expansion. The detailed
calendar owns the month sheet and its entry tasks. Both demonstrate Monday and
Sunday week starts; Monday is the demo default. The index passes one week start
to both; their standalone panels do not synchronize between files.

Root actual summaries and budget sources share one ledger inside that artifact.
Capital balances, planned items, the calendar, the widgets, and the card catalogs
have separate synthetic fixtures. Do not combine their values as one reconciled
financial book. Root entry and budget moves remain unsaved previews. Calendar
record save is an in-memory simulation. Each handoff states its specific limits.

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
