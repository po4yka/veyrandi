# Application design mockups

Use this map to select the current artifact for a design question. The files are
offline HTML prototypes with synthetic data. They do not establish native iOS
acceptance. [DESIGN.md](../../../DESIGN.md) and the product contracts remain the
authority; a selected review variant does not accept a proposal.

| Artifact | Current responsibility | Handoff |
| --- | --- | --- |
| [Root screens v2](root-screens-v2.html) | Current composition of Overview, Transactions, Planning, Capital, and Analytics. Bounded root actions, search, filters, source records, summary details, draft review, and agenda selection. | [Root handoff](root-screens-v2.handoff.md) |
| [Upcoming calendar](upcoming-calendar.html) | Detailed month-sheet composition, Planned and Recorded views, selected-date entry, and subscription draft transitions. | [Calendar handoff](upcoming-calendar.handoff.md) |
| [Widgets](widgets.html) | Home Screen, Lock Screen, StandBy, and control surface composition; privacy, context, freshness, and visible row counts. | [Widget handoff](widgets.handoff.md) |
| [Earlier root screens](root-screens.html) | Reference only for earlier alternatives and broader flow or iPad examples. It does not replace the current root composition or establish native behavior. | Read its review notes with DESIGN.md. |

The root agenda owns day selection and inline calendar expansion. The detailed
calendar owns the month sheet and its entry tasks. Both demonstrate Monday and
Sunday week starts; Monday is the demo default. Their standalone review settings
do not synchronize between files.

Root actual summaries and budget sources share one ledger inside that artifact.
Capital balances, planned items, and other files have separate synthetic fixtures.
Do not combine their values as one reconciled financial book. Root entry and
budget moves remain unsaved previews. Calendar record save is an in-memory
simulation. Each handoff states its specific limits.

## Evidence and remaining checks

The tests execute the actual artifact scripts and inspect generated content,
accessible labels, and dispatched events. They can establish source selection,
privacy projection, draft retention, and requested focus or scrolling. They do
not establish browser geometry or accessibility speech.

Browser navigation was denied with a no-workaround rule. Rendering, clipping,
normal and larger text, touch interaction, browser focus and scrolling, VoiceOver,
native materials, and iPhone/iPad adaptation remain unrun. Native widget privacy
and lock enforcement also need platform validation. An HTML artifact does not
authorize app integration or prove durable financial commands.

See the [P2 repair evidence](../../../openspec/changes/fix-mockup-audit-p2/evidence.md)
and each companion handoff for observed checks and proposed native acceptance.
