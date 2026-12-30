# 7. Reports, facts, and AI dialogue

This file holds section 7 of the [Veyrandi design](../../../DESIGN.md) router.

Analysis starts with insight cards and detailed reports. Cards show one useful
statement, enough context to interpret it, and an action to open its explanation.
Reports combine summary, varied charts, category/context breakdowns, and source
records. AI dialogue is reachable from a report or card and from Analytics; it
inherits an explicit, editable data scope. Keep an explanation of missing rates
and the rate action even for a single category. Omit the yearly subscription
row if the plan has no charges or gaps. Only offer a question about a report
when the conversation can use that report's period. For a retained capital
value, keep the estimate marker that applied when the app saved it. Round a
change once, after subtraction.

Personal facts use the [existing statistical contracts](../../insights/README.md)
and [calculation rules](../../insights/calculation-rules.md). Distinguish income
rank from net-wealth rank, earning time from saving time, and covered adults or
households from the entire world population. Explain period, geography, inputs,
source date, estimate status, and unavailable results in detail. A short card
may disclose those details progressively, but must retain the meaning needed to
read its headline. Describe work or salary equivalents as monetary comparisons.

**Owner decision (2026-10-04):** the work-time fact shows an hours bar against the
paid hours of the selected pay period. Its label gives the share of that pay with
its period and basis, for example "0.5 of a monthly net pay". The fact uses no
clock or hourglass imagery. The qualifier of this decision, "A money comparison, not
time lost", is replaced by the next decision.

**Owner decision (2026-10-15):** the qualifier of the work-time fact reads "Shown in
money terms" (RU "Показано в денежном выражении"). It sits on its own caption line.
The purchase work-hours line uses the same words.

**Owner decision (2026-10-16):** each space has its own entry to the work-time
comparison, in that space's Planning. Personal also shows it as the Laptop plan card
in Analytics. The default cost comes from the plans of the same space: a shared
space defaults to its first purchase plan that has a price, or has no default and
the page asks the person to choose a cost. Outside Personal, the comparison never
uses the Laptop plan fixture or any Personal plan. The comparison always uses the
viewing person's own jobs and pay. A Viewer sees the read-only state of the inputs.

**Owner decision (2026-12-21):** jobs are in the first version
([product decisions](../../product-decisions.md#explicit-owner-decisions)), so the basis
is a job or the pay that the person enters. **Design default:** that pay is an hourly rate, or the
net pay of a period with its paid hours. One line on the page and in its inputs says "Uses your own pay".
This replaces "Uses your own jobs and pay".

**Owner decision (2026-11-27, life-time estimate):** the life-time estimate is a
group estimate for a person who opts in. It shows a median and a 10th to 90th
percentile range in whole years, with the statement that it is a group average and
not a personal forecast. The day count carries "≈" before the figure, and its
accessible value says "about"; the range with its calculation date is next to
it. No screen shows a date of death or a timer in hours, minutes, or seconds. The
life-time share of a cost is a range in percent; a share below 0.01% shows the
work time only. The estimate, like the work-time fact, uses no clock or hourglass
imagery.

**Owner decision (2026-10-16):** each space has its own Purchase decisions entry in
that space's Planning, with Reviews to answer and Purchase patterns in that space's
Analytics. The entry counts only the plans and records of its own space, and the
wait tiers are editable for each space, as
[product decisions](../../product-decisions.md) says. Personal data never fills the
Purchase decisions of another space.

The person can configure topics and comparison inputs, correct underlying data,
and control sensitive wording and sharing. Request optional profile fields at
the relevant feature. Ordinary reports and eligible local calculations remain
useful when optional AI or statistical data is unavailable.

Follow the [AI analysis contract](../../ai/README.md) for authorized scope,
processing choice, consent, source access, and provider failure. This document
selects no production provider. Display evidence-linked results and missing data.
Keep the conversation's processing and progress states visible and cancellable.

**Owner decision (2026-10-04):** Ask AI is a pushed page in the Analytics stack, and
the change preview is a large sheet over it.

**Owner decision (2026-10-17):** the Thinking Orb is the AI mark. One static frame of
the orb at 20 points marks Ask AI in the toolbar and the device route on the AI analysis
page. **Owner decision (2026-12-24):** the AI analysis row in the root of Settings has a
drawn icon, a speech bubble with three bars, because the static orb is almost invisible
between the other icons.
The toolbar pairs it with "AI" (RU "ИИ"). The orb is beside the word at compact
width or height. At regular width and height it is above the word, because the top
tab bar of an iPad mini leaves too little width for the two side by side. The
sparkle symbol is not used for AI. A data-path line carries the glyph of its subject:
a lock on the device route, an outward arrow on a cloud route. The Norn companion
stays out of UI surfaces (section 9).

**Owner decision (2026-10-17):** a question can be spoken from the Ask AI composer. A
microphone before the send arrow opens the Voice sheet in a question mode: the title
reads "Ask by voice", the stage, the heard marks, and the transcript are those of Voice,
and the docked action reads "Ask". The sheet saves nothing and shows no draft review.
The spoken question enters the same request path as a typed one, so a cloud route opens
the Review request first and the device route runs on this iPhone.

**Owner decision (2026-12-22):** the Analytics root has one Ask action, the AI item in
the toolbar. Its cards have no "Ask about this". **Design default:** the page behind
a card has the action, one time, near the figure that it asks about.

**Design default:** the start of Ask AI is an invitation to ask. From the top it has
the Thinking Orb at 64 points beside the scope, and the example questions, each on its
own card in the summary font. The question is the lead of this page, so it does not use
the body style. The composer carries one line with the place of processing; it shows
also while the model state loads. On the device route this line also names the model language. On a cloud
route it states the recipient in full before the first question, and becomes the names
of the provider and the model after it. On a cloud route that is not ready it names the
language only and claims no recipient. A tap on the line opens the details: the model,
the language, the readiness, and the rule that answers change no records. For OpenRouter,
the details and the review of the request also state that it forwards each request; the
line does not repeat it. At an accessibility text size the line moves from the composer
to the page, below the scope.

**Design default:** when the model cannot answer, the particles of the orb lie in a flat
line, the page states the reason and the actions that change it, and the example
questions stay in the secondary ink and are not available. An empty book has no example
question; it offers to add a record.

**Design default:** from a card outside Analytics, Ask AI opens Analytics and pushes
the page there. The preview never opens as a sheet on a sheet.

**Design default:** the orb is the one drawing of the page, and only an event moves it.
The opening of the page has no motion. Each change plays once and uses the settle curve:

- The state of the model changes: the particles rise from the flat line to the orb, or
  lie down, in the Lumen duration. The example questions change their ink and language
  in order, and show the send arrow only when the model can answer.
- A question starts: the tapped example becomes the question bubble, the other questions
  leave, and the orb moves below the bubble and weaves while the run is active. The
  asked question stays visible during the run.
- The first text of the answer arrives: the particles travel to the lines of the text,
  and each line shows as its particles land. The arrival uses the long duration, because
  it must not hold back an answer. VoiceOver gets the whole text at once.

With Reduce Motion each state shows at once with a static orb, and the answer fades in
over the reduced duration.

**Design default:** the answer takes the place of the progress row and appears in
reading order. A streamed answer shows complete sentences in order and marks them as
provisional. An amount shows only after financial validation; if validation fails,
the answer shows the failure state. The AI contract must define amounts as structured
values, so hidden mode can mask them before they show. Cancel states what changed;
for a local route with no applied change, it reads "Canceled. Nothing changed."

### Story pages

**Owner decision (2026-10-06):** story pages enter the product scope. A story page
explains one result as a short story: a month review (F-049), a debt payoff
plan (F-104), and a trip summary (F-052).

**Design defaults:**

- Route: the related report, plan, or trip page opens the story with native
  navigation. A story never opens by itself, never plays automatically, and has no
  timed slides.
- Layout: a cover, then three to five short paragraphs, then the source rows or a
  route to the report. A trip summary uses the context cover in solid palette cover
  colors. A month review or a debt payoff uses a neutral cover with a neutral icon,
  because the palette colors only context covers (section 9). Cover text is
  white and sits only on the deep cover color. No gradient.
- Paragraphs: the summary sentence style of section 4. Data spans use the label
  color, connective words use the secondary label color, and one paragraph can hold
  at most three amounts or counts. A chip follows the chip rules of section 4.
  Every paragraph states a fact from saved inputs. It keeps the word Planned or
  Incomplete where it applies, and "≈" on an estimated figure. A story does not judge
  the person.
- Each value in a story has its exact equivalent in the source rows or the report.
- Hidden mode: the cover stays, and one sentence states that the story shows amounts
  and that amounts are hidden. Paragraphs with amounts, signs, direction words, or
  an entity chosen by rank do not show.
- Partial data: a partial period or missing input gives a qualified paragraph, not a
  fabricated result.
- Motion: native navigation only; no typing, reveal, or stagger. VoiceOver reads the
  title, then the paragraphs in order; the cover artwork is decorative.
- Sharing: no image sharing in the first release (owner decision of 2026-10-05).
- Life time: when an earning basis is set, the month review has one paragraph after
  the flow paragraph: "You spent 30 work days of your life. Was it worth the time?".
  A day is a work day of 8 hours, so the example is 240 hours of work (owner decision
  2026-12-16, [product decisions](../../product-decisions.md#explicit-owner-decisions)).
  The time is a data span. The paragraph shows in both display units and only when each
  cost of the month has a time equivalent (`add-life-time-reports`).

**Owner decision (2026-12-16):** the detail of a cost shows the question "Was it worth
the time?" when the cost is more than one work day, which is 8 hours of work time. A
cost of 8 hours or less shows no question. This replaces the limit of 24 hours.

The category report follows the display unit. In the life-time unit, each category
row and the expense total of the period show time, the rows rank by time, and the
bands and percents are the share of the time expense. The total, its rows, and their
changes are one block: when one figure has no time equivalent that follows its money,
all of them show money, with the order, bands, and percents of the money expense.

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

**Design default:** the preview has a pinned footer with Cancel and "Apply N changes".
An excluded change stays visible as excluded by the person. On Apply, the controls
lock, and each row then shows its real result: Saved, Not saved with the reason, or
Not changed. Derived rows show recomputed values only. The preview closes with Done.
