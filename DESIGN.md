# Veyrandi design

Status: design baseline from the owner's interview on 2026-10-03, with the dated owner
decisions of the [decision log](docs/design/decision-log.md).
First release: iPhone and iPad. Visual direction: current native Apple design,
with iOS 27 and iPadOS 27 as the design reference.
The Mac app has its own interface with the conventions of macOS and the look and
feel of the iPhone and iPad app ([section 17](docs/design/spec/17-mac.md)). The
[native Mac ledger](docs/features/experience/f-087-mac-companion.md) is the part
that is built: a desktop sidebar, a journal and a separate entry form in each window.

This document defines the planned experience. The app implements part of it with
native flows; a screen counts as validated only when its own check says so. The
owner decisions are explicit. Details marked **Design default** are selected to make the baseline
concrete and can be refined without replacing the owner decisions.

## 1. Product purpose and confirmed decisions

Veyrandi helps a person understand their overall financial position and cash flow,
where money goes, and what spending means in a personal context. It includes
expenses, income, investments, subscriptions, planning, and AI-supported analysis.
The tone is curious and lively. Clear data, interesting comparisons, expressive
graphics, and responsive motion work together. Test for the tone of copy: an insight
names one specific fact with its period and basis. It uses no judging word and
follows the copy rules of section 2. Life-time text names the work time of a
cost as life that the person spent ("6 hours of your life"). No text says or
implies that a purchase shortens life, changes the time of death, or that saving
extends life (2026-11-27).

| Area | Owner decision |
| --- | --- |
| Simplicity | Simple purpose, architecture, design, and implementation; each word on a screen carries content; each decision serves the user, the developer, and the next agent (2026-11-03) |
| Life-time estimate | Opt-in group estimate: a median with a 10th to 90th percentile range; "≈" on the day count; no date of death and no timer to the second ([section 7](docs/design/spec/07-reports-facts-and-ai-dialogue.md), 2026-11-27) |
| Identity | Veyrandi, consistently throughout the project |
| Devices | iPhone and iPad in the first release; the Mac app has its own interface and the same look and feel ([section 17](docs/design/spec/17-mac.md), 2026-12-14) |
| Languages and markets | The languages of F-083; EU, US, Russia and Georgia |
| Infrastructure | Device, iCloud and direct user connections; no application backend |
| Cloud protection | Mandatory E2EE for financial synchronization |
| Priority | Overall financial picture and cash flow |
| Context | Useful category breakdowns and complete event costs, including trips |
| Personal facts | Country/global financial comparisons and earning-time equivalents |
| Home | Modular dashboard; add, hide, and reorder blocks |
| Composition | Expressive main blocks with compact supporting blocks |
| Block size | Determined by content; no manual size presets |
| Navigation | Overview, Transactions, Planning, Capital, Analytics |
| Palette | Four muted palettes from one recipe: Slate (default), Sage, Stone, and Graphite; Slate has the label ink for controls and one ink blue for data; the tint and the mark meet the text floor (2026-10-13, 2026-12-25) |
| Color use | Neutral first: content color marks categories, income, errors, and warnings; the palette tint marks interactive controls, and the palette mark shows the one lit part of a chart or a thread mark; each color cue has a non-color cue (2026-10-05, 2026-10-13) |
| Surfaces | Light and uncluttered in the whole app: a neutral page, opaque cards and list sections for content, and Liquid Glass for controls and each element that floats; the light is in the hero zone of the Overview root only; glass is not a content surface (2026-11-22, 2026-12-21, section 9) |
| Typography | Allo for all app text: hero figures, summary sentences, and content (2026-12-21; Geist retired, replaces the 2026-10-06 split); text uses Footnote, Subheadline, and Body in Regular or Medium, with label and secondary label colors (2026-11-15, section 2) |
| Interface metrics | Spacing scale 4–32 pt with 20 and 28; 12 pt label gap, 28 pt section gap, 12/20 pt row padding, 24/28 pt icons, 44 pt buttons; custom views only (2026-11-15, section 9); a Lumen card keeps its own padding, gap, and radii (2026-11-22, section 9) |
| Summary sentence | At most one summary sentence card per screen, with optional inline chips (2026-10-06) |
| Block content | One question per block; scope once per screen; explanations in detail (2026-10-06) |
| Story pages | Month review, debt payoff, and trip summary as story pages (2026-10-06) |
| Gradients | None in app surfaces, except the light of the Lumen foundation in the hero zone of the Overview root and the Lumen marks that section 9 names (2026-11-16, 2026-11-22, 2026-12-21); launcher material studies and the selected Norn companion have narrow exceptions in section 9 (2026-10-16); a transient monochrome mask is not a gradient (2026-10-17) |
| Theme | Follow the system; allow manual light or dark appearance; each custom color has light, dark, and Increase Contrast values that pass the contrast gate (2026-10-13) |
| Transaction entry | Add opens the amount at once; each other way of entry is in the same form; no "Saved" screen ([section 6](docs/design/spec/06-entry-editing-and-review.md), 2026-12-16) |
| Analysis | Insight cards and detailed reports with varied charts and animations |
| Conversation | AI dialogue is an additional analysis route |
| Editing | Add and edit source data from both reports and AI dialogue |
| AI changes | Preview and explicit confirmation of the selected changes |
| Events | Dedicated pages for trips and other life contexts |
| First launch | One welcome screen with two ways in, own data or the example; own data opens a short currency, account, and opening-balance setup before the dashboard ([section 12](docs/design/spec/12-setup-spaces-and-privacy.md), 2026-12-24) |
| Drawings | A thread mark shows money, time, a state, or a process; a flat scene shows a real place or thing; one line, one set of colors, one motion curve ([section 9](docs/design/spec/09-visual-system.md#threads-and-scenes), 2026-12-23) |
| Motion | Keep the object in view. Follow the gesture and let the person reverse it. See [Continuous motion](docs/design/spec/10-motion-and-feedback.md#continuous-motion). |
| Spaces | Personal and shared spaces with their own data and dashboards |
| Protection | Normal opening; optional lock and quick sensitive-data hiding |
| Planning order | An overspent budget first, then the next payment ([section 3](docs/design/spec/03-information-architecture.md), 2026-12-16) |
| Cash flow block | Income, Spent, and Difference summary with Flow / Over time views; Over time first on Overview (2026-10-06) |

Each section marks its owner decisions as **Owner decision (date)** and keeps them in
force. The [decision log](docs/design/decision-log.md) lists by date what each round of
decisions covered, from 2026-10-03 to 2026-12-16.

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

The lead of a root screen holds the large title, the period control, the hero
figure, the summary sentence where section 4 allows one, and the chart. It is the
first block in the Customize order. The owner accepted restrained sticker accents
on 2026-10-08; since 2026-11-29 the sticker is on the trip cover only, and the chip
of a summary sentence is a round bead in a neutral capsule (sections 4 and 9; the
trail of light went on 2026-12-21).
Slate is the default palette since 2026-10-13, with the ink and clay values since
2026-12-25. The daily Over time
chart with income dots replaced the income marker proposal on 2026-10-11
(section 5).

History: until 2026-11-22 each root had one grouped-background lead sheet (Paper,
with an Ink proposal) and plain sections with inset hairlines below it. The three
layers below replaced that surface on each screen that shows the light. No root
uses the lead sheet now.

**Owner decision (2026-11-22):** the whole app is light, translucent, and
uncluttered. Each screen has three layers: the light behind the page, a
translucent veil for content, and Liquid Glass for controls and each element that
floats. [Section 9](docs/design/spec/09-visual-system.md#surfaces-glass-and-light)
owns the rules. Each screen shows the layers; the parts that are not built are in
the [stage boundary](docs/design/spec/09-visual-system.md#stage-boundary).

**Owner decision (2026-11-22, Lumen wins):** where the
[Lumen foundation](docs/design/overview-visual-foundation.md) and sections 2, 9,
and 10 conflict, the Lumen value is the current rule on a screen that shows the
light. The older rule stays for each other screen. The section that owns the topic
names the exception and links to the Lumen foundation, which is the one home of
the value.

**Owner decision (2026-11-28, light optics):** the next stage of the three
layers makes the light quieter on the open page and more effective in the
surfaces above it. The veil refracts the light, and the light and the veil
respond to the tilt of the device, to a touch, and to a scroll. The technical
level of the shaders and of the procedural generation goes up, and the app stays
native to iOS 27. The Overview root in a compact width has the light and the
veil (2026-11-29); for each other part the current rules stay in
force until that part is built and accepted. The
[Lumen foundation](docs/design/overview-visual-foundation.md#light-optics) owns
the direction, [section 9](docs/design/spec/09-visual-system.md#stage-boundary)
owns the stages, and the
[light optics research](docs/design/light-optics-research.md) holds the audit.

**Owner decision (2026-12-21, light in the hero only):** the light is in the
hero zone of the Overview root only. Each other root, each pushed page, and
each list has the neutral page. A card and a list section have the opaque card
color, with no light in them and no color wash. This decision replaces the
light on each screen and the translucent veil of 2026-11-22, and the optical
veil of 2026-11-28; the curtain of the light optics and its responses to a
tilt and to a touch stay in the hero zone. The same decision removes three
marks that add color with no meaning: the color gradient and the glow of the
net worth history, the round symbol badge in the header of an Overview card
and section, and the trail of light of a summary chip.
[Section 9](docs/design/spec/09-visual-system.md#surfaces-glass-and-light)
owns the rules. Where an older paragraph of this baseline or of a section
names the light behind each screen or the veil, this decision is the current
rule. The Mac app has the neutral page and the opaque card, with no light
([section 17](docs/design/spec/17-mac.md)).

**Owner decision (2026-12-14, Mac):** the Mac app has its own interface. It does
not show the iPhone and iPad screens in a window: its windows, navigation, forms,
and commands follow the conventions of macOS. The two apps have one look and
feel: the same destinations, palette, figures, charts, surfaces, and copy.
[Section 17](docs/design/spec/17-mac.md) owns the rules that are different on the
Mac; each other rule of this document applies to the Mac app as it stands.

**Owner decision (2026-11-15):** SwiftUI code is the only design source. Design
and review a screen in SwiftUI previews, snapshot tests, and the Simulator. The
repository keeps no HTML, CSS, or JavaScript screen mockups. This document and
the linked contracts own the decisions;
[docs/design/README.md](docs/design/README.md) maps the design documents.

### Simplicity standard

**Owner decision (2026-11-03):** Veyrandi aims for the finish of Linear's website
and Apple Notes: a simple purpose, a simple architecture, a simple design, and a
simple implementation. Three readers open every screen: the user (UX), the
developer who maintains it (DX), and the agent that edits it next (AX). Each
decision makes the experience better for all three at once and breaks no current
behavior. A decision that helps one reader at the cost of another is incomplete.

Each word on a screen carries content: a value, a name, a state, a choice, or an
action. Apply this screen text test to each new screen and to each screen that a change touches:

- Layout captions: a label that only explains the layout is a defect, and so is a
  note that only repeats what the label or the standard behavior of a control already
  tells. When a screen needs a caption to make sense, the layout is broken. Change the
  order, the grouping, the title, or the control, and remove the caption. A content
  caption stays: it explains a consequence, a privacy effect, or a fallback, for
  example the app-lock timing and fallback of
  [section 12](docs/design/spec/12-setup-spaces-and-privacy.md).
- Wayfinding: the title, the structure, and the controls tell where the person is,
  what is on the screen, where the person can go, and how to go back, with no
  caption. [Section 3](docs/design/spec/03-information-architecture.md) owns Back
  and Close.
- Taglines and helper text: remove them. A field shows its purpose with its label,
  its placeholder, and its keyboard; a block shows it with its title and its result.
- Secondary labels: keep a secondary line that carries a value, such as a converted
  amount, a date, or an account. Remove a secondary label that repeats or describes
  the primary one.
- Content captions stay. The scope phrase, the as-of date, a status word such as
  Estimate, and the reason that a value is absent or hidden tell what the data is,
  not how to read the screen.
- Rule and calculation notes move to the detail ([Block content](docs/design/spec/04-modular-dashboard.md#block-content),
  section 4).

## Section map

Sections 2 to 17 are in `docs/design/spec/`, one file per section. Read section 1 above for
every UI task. Then read only the files whose trigger matches the change. A citation such as
"DESIGN.md §5" means the row with that number.

| § | Section | File | Read when |
| --- | --- | --- | --- |
| 2 | Native foundation and identity | [spec/02-native-foundation-and-identity.md](docs/design/spec/02-native-foundation-and-identity.md) | a change touches native controls, navigation style, identity, or copy tone |
| — | Word list: one English and one Russian word for each money idea | [word-list.md](docs/design/word-list.md) | a change adds or edits a visible word for money, a debt, a budget, or a goal |
| 3 | Information architecture | [spec/03-information-architecture.md](docs/design/spec/03-information-architecture.md) | a change adds or moves a tab, a space, a system surface, or navigation |
| 4 | Modular dashboard | [spec/04-modular-dashboard.md](docs/design/spec/04-modular-dashboard.md) | a change adds or edits a dashboard block, a card, or block content |
| 5 | Cash flow and chart language | [spec/05-cash-flow-and-chart-language.md](docs/design/spec/05-cash-flow-and-chart-language.md) | a change adds or edits a chart or the cash flow view |
| 6 | Entry, editing, and review | [spec/06-entry-editing-and-review.md](docs/design/spec/06-entry-editing-and-review.md) | a change touches entry, editing, review, or a form |
| 7 | Reports, facts, and AI dialogue | [spec/07-reports-facts-and-ai-dialogue.md](docs/design/spec/07-reports-facts-and-ai-dialogue.md) | a change touches reports, facts, stories, or AI dialogue |
| 8 | Trips and other contexts | [spec/08-trips-and-other-contexts.md](docs/design/spec/08-trips-and-other-contexts.md) | a change touches a trip or another context |
| 9 | Visual system | [spec/09-visual-system.md](docs/design/spec/09-visual-system.md) | a change touches color, type, icon, cover, sticker, or any visual token |
| — | Lumen foundation: the light, the veil, the surface components, and the Lumen values that replace values of sections 2, 9, and 10 | [overview-visual-foundation.md](docs/design/overview-visual-foundation.md) | a change touches a screen that shows the light, a card, a list surface, the aurora, or the hero; a shader, Metal, or device motion change of the light or the veil (also read the [light optics research](docs/design/light-optics-research.md)) |
| 10 | Motion and feedback | [spec/10-motion-and-feedback.md](docs/design/spec/10-motion-and-feedback.md) | a change affects motion, a gesture, a loading state, haptics, or feedback. Check each motion iteration on both iPhone and iPad |
| 11 | iPhone, iPad, accessibility, and localization | [spec/11-iphone-ipad-accessibility-and-localization.md](docs/design/spec/11-iphone-ipad-accessibility-and-localization.md) | a change touches layout size, iPad, accessibility, or localization |
| 12 | Setup, spaces, and privacy | [spec/12-setup-spaces-and-privacy.md](docs/design/spec/12-setup-spaces-and-privacy.md) | a change touches setup, spaces, sharing, or private display |
| 13 | State and recovery design | [spec/13-state-and-recovery-design.md](docs/design/spec/13-state-and-recovery-design.md) | a change touches a wait or an empty, error, locked, or recovery state |
| 14 | Implementation acceptance flows | [spec/14-implementation-acceptance-flows.md](docs/design/spec/14-implementation-acceptance-flows.md) | you plan or check an acceptance flow |
| 15 | Remaining implementation decisions | [spec/15-remaining-implementation-decisions.md](docs/design/spec/15-remaining-implementation-decisions.md) | you look for an open implementation decision |
| 16 | Widgets | [spec/16-widgets.md](docs/design/spec/16-widgets.md) | a change adds or edits a widget, a Live Activity, or Lock Screen output |
| 17 | Mac | [spec/17-mac.md](docs/design/spec/17-mac.md) | a change touches a view, a window, a menu, or a command of the Mac app |

[Rules and their checks](docs/rules.md) maps the design rules to their checks, for example [`spacing-scale`](docs/rules.md#source-rules).
