# Design decision log

This log lists, by date, which rounds of owner decisions shaped [DESIGN.md](../../DESIGN.md). It moved here from section 1 of DESIGN.md on 2026-10-14. DESIGN.md owns every rule. Each section there marks its owner decisions as **Owner decision (date)**, and that text stays in force. This log only tells you when a round happened and what it covered.

## 2026-10-03

The owner's interview set the design baseline.

## 2026-10-04

The owner accepted refinements from the design reference research. The owner also removed gradients from in-app surfaces (the Gradients row of the table in section 1); this removal replaces the gradient refinement. The sections of DESIGN.md mark these decisions **Owner decision (2026-10-04)**.

## 2026-10-05

The owner accepted decisions from a reference study. They cover neutral-first color, concentric corners, the chart language of section 5, the system surfaces of section 3, and answers to twelve open questions. The sections mark them **Owner decision (2026-10-05)**. Neutral first changes where the palette shows. The palette colors controls, the current period of a trend line, and context covers. It colors no other chart marks or content blocks.

## 2026-10-06

The owner accepted four decisions from a reference study of calm, native tracker apps: the summary sentence card (section 4), Over time as the first Cash flow mode on Overview (section 5), one tint hue in both appearances (section 9), and Geist only for hero figures and summary sentences (section 2). The sections mark them **Owner decision (2026-10-06)**. After a native prototype on the same date, the owner also accepted the chip fit rule and the hidden-mode rule of section 4. Later the same day, the owner kept the Overview difference as a hero figure, accepted the block content rule (section 4), and added story pages to the product scope (section 7). The contrast decision of the same date was replaced on 2026-10-13.

## 2026-10-13

The owner accepted a rebuilt color system (section 9): four muted palettes with Slate as the default, tuned secondary label colors, a new category identity set, Increase Contrast values, and contrast floors with a failing gate (sections 9 and 11). It replaces the palettes of 2026-10-06 and 2026-10-08, the contrast decision of 2026-10-06, and the hue reasoning of the Fees decision of 2026-10-12.

## 2026-10-14

The owner answered the questions of the design audit of 2026-10-14. The decisions are marked **Owner decision (2026-10-14)** in these places:

- The selected tab item uses the tint (section 9).
- The Overview follows its one period control, with the scope of Week, Top spending, and Net worth (section 4).
- Percent precision: whole percents on compact surfaces, two decimals in full views, and a spoken value equal to the shown value (section 4).
- Estimates: every estimated or converted figure carries "≈", and the word Estimate appears once, in the hero caption (Number display, section 2).
- The connector between a summary chip and its amount is a colon (section 4).
- English text uses sentence case and no em dash (section 2, decided earlier on the same date).

## 2026-10-15

The owner answered the open items of the second round of the design audit. The decisions are marked **Owner decision (2026-10-15)** in these places:

- The work-time and purchase work-hours qualifier reads "Shown in money terms". It replaces "A money comparison, not time lost" of 2026-10-04 and "An earnings comparison, not time lost" (section 7 and the purchase decision documents).
- Planned rows: a list of planned payments shows one caption, "Planned payments are not paid yet", and each planned row shows the category only. It replaces the row line of the taste decision MA-3 of 2026-10-12 (section 5).
- The account page on iPad at about 1100 pt and wider shows its records on the left and a trailing balance-history column on the right. It replaces the one-column default of the account page (section 11).
- Card height when amounts are hidden: the card animates to its new height with the settle curve and no overshoot, and changes at once under Reduce Motion (sections 4 and 10). It closes the open decision of section 15.
- Row menu: it is the native SwiftUI Menu, and iOS sets the height of its rows. The iOS 27.0 probe measured 42 pt, and the mockup draws that height (section 4, Customize; section 11, touch targets).
- Add subscription picker: a service that the space already tracks is a tile that reads "Added" and opens that subscription, so the picker cannot create a duplicate (section 5, Upcoming). The decision named a widget catalog tile; the mockup that holds the picker is the upcoming calendar, so the rule sits in section 5.

## 2026-10-17

The owner answered the questions of the shader motion research ([shader-motion-research.md](shader-motion-research.md), the retired HTML catalog `motion-effects.html`). The decisions are marked **Owner decision (2026-10-17)** in these places:

- A transient monochrome mask that adds no color and leaves with its animation is not a gradient or a texture (section 9).
- Show amounts returns the hero, the sentence values, and the tile figures through the frost reveal; the app-lock lift returns the page through it; the chart marks keep their fade (section 10, Hide or show amounts and App lock).
- The scrub lens is the one exception to stable chart marks: a 36 pt lens above the axis while the finger is down, none with Reduce Motion (section 10, Chart scrub).
- The main budget block gains a 14 pt spent-versus-limit bar under its figures; the ink bleed plays there once when the budget flips over its limit; envelope rows update at once (sections 5 and 10, Budget over the limit).
- The processing indicator follows the input kind: the Thinking Orb for text and voice, the scan sweep on the document for a receipt, a photo, or a bank file (section 10). The root document run moves to the sweep in a separate change.
- The native build gets one shared Motion namespace for the section 10 tokens before any effect is ported; the frost reveal is the first native effect, measured on a device.

## 2026-11-03

The owner set the simplicity standard (section 1): a simple purpose, architecture, design, and implementation, with each decision made better for the user, the developer, and the next agent at once. Each word on a screen carries content; a label that only explains the layout is a defect, and the layout changes instead. `AGENTS.md` applies the standard to all agent work, and `docs/design/AGENTS.md` applies it to the app layer of the mockups.

Later on 2026-11-03, the owner accepted two additions from the review of external UI skills, when the owner asked to implement every suggestion of that review. The screen text test of section 1 gains a wayfinding bullet, and its layout-caption bullet now also covers a note that only repeats what the label or the standard behavior of a control already tells; a content caption that explains a consequence, a privacy effect, or a fallback stays. Section 2 gains the Geist tracking of hero figures and summary sentences as a **Design default (2026-11-03)**: -0.03 em for the 48 pt lead hero, -0.02 em for the 34 pt card hero and the widget heroes, and -0.012 em for the summary sentence. The 48 pt and summary values come from the mockups; the card, widget, and index mockups changed their card-size hero from -0.03 em to -0.02 em to agree with the native `VeyrandiTypography`. Native evidence: snapshot candidates recorded and inspected on 2026-11-03; an L/xxL RU Dynamic Type render on a device stays open. Source: Apple guidance as summarized in [emilkowalski/skills](https://github.com/emilkowalski/skills) `skills/apple-design/SKILL.md` (wayfinding, grouping and mapping, size-specific tracking) at commit `f1090bec277140d02ed202440185ad9d02ac1490`, MIT license, restated in Veyrandi words.

Also on 2026-11-03, the chart design defaults of section 5 gain a comparator rule: a signed delta names its comparison period, for example "+12% vs August". A signed transaction amount is not a delta. `tools/screen_text_lint.py` enforces the rule on static copy that holds a literal signed percent (`delta-no-comparator`).

Also on 2026-11-03, the owner accepted five additions from a review of an external mobile anti-slop rule set. Section 3 gains the navigation contract: each screen states what opens it and what Back, Close, and the edge swipe do; Back undoes navigation and not data; Back is blocked in two cases only. Section 10 gains the frequency gate for custom motion. Section 6 makes copyable detail values selectable. Reference research starts from three measurable problems of the current screen. One command uses one label; `tools/screen_text_lint.py` enforces the intent groups in `tools/screen-text-rules.json`, and Try again became Retry.

## 2026-11-08

The owner decided that the first release has no merchant logos. Each merchant and subscription uses its category tile and glyph (section 9), with no logo source and no brand color. This replaces the logo disc of the decision of 2026-10-07 in section 5. The record is in `docs/product-decisions.md` (Merchant logos).

## 2026-11-13

The owner decided that the settle motion token stays a timing curve (section 10). The mockups and the native build read one token source, and "spring-like" names the feel of the motion, not the mechanism. A spring that keeps velocity is considered again only for a custom gesture that settles on release. The record is in `docs/design/spec/10-motion-and-feedback.md`.

## 2026-11-15

The owner decided that SwiftUI code is the only design source (section 1, the paragraph after the root-screen lead sheet). The HTML, CSS, and JavaScript screen mockups, the design documentation index, and their tools are retired (the change `retire-html-mockups` (Git history)). The image review pages under `docs/brand-research/` stay. The motion tokens stay as the table of section 10, without a token file. The requirements of the open native gaps moved to the change `implement-open-native-gaps` (Git history).

The owner set a constrained interface baseline. System text uses Footnote, Subheadline, and Body in Regular or Medium, with the label and secondary label colors; Geist display styles, navigation typography, the compact tile figure, and chart axis labels stay as exceptions, and other existing styles are recorded debt (section 2). The spacing scale adds 20 and 28 points, and custom views use fixed values for label and section gaps, row padding, icon sizes, and buttons; native controls keep their own metrics (section 9). Add a style, weight, or value only when a screen needs it.

## 2026-11-16

The owner asked for a redesign of the Overview root with rich color, depth, Metal shaders, materials, and fluid motion, as a foundation for the other screens. The [Lumen foundation](overview-visual-foundation.md) records the result. On the Overview root it replaces the no-gradient rule of section 9 for one element only: the Lumen light, whose color shows the state of the month. It also permits the card shadow of light mode. Screens that do not yet use Lumen keep the earlier rules.

The owner asked for a second redesign of the Overview root from the ground up on the same day. The second edition ("Halo") of the [Lumen foundation](overview-visual-foundation.md) replaces the first: a deep page, an aurora shader in the colors of the month behind an open hero with no plate, an arc that shows the spending as a part of the income with a tick for today, and slabs with a lit edge and a wash in the color of their subject.

## 2026-11-18

The owner asked for a less conspicuous aurora that is made at random, flows and seeps slowly, stays behind the page during a scroll, and is stronger at the top. The owner selected all five root screens. The aurora of the [Lumen foundation](overview-visual-foundation.md) is now fixed to the screen behind each root: a strong crown under the bars and a weak floor on the rest of the page. Noise with a new seed at each launch replaces the fixed sine field. The Overview root keeps the mood colors; the other four roots use the neutral mood. This replaces two rules of 2026-11-16: the first card no longer starts on a plain page, and the aurora drifts while its root is on screen, not only while the hero is. The owner then found the field too strong and "like just vertical lines". The aurora is now a set of soft curtains that lean and change their form, on a weak tint of the same colors. The neutral mood has azure and violet only, because mint tells a surplus. A review of the five roots then found the neutral field flat, because two of its three stops were the same azure; a sky blue that no other mood has is now its third stop. The device tilt no longer moves the aurora: its effect was too small to see.

The owner asked for a hero element that is not an arc or a ring, reflects the app, and gives a quick visual understanding of the cash flow. The owner rejected a flat fork, a two-line chart, and a stream of polygons, and selected the current: 24 fine threads of light in which the lit threads are the difference. The current replaces the hero arc, its today tick, and the `lumenArcGlow` shader. The [Lumen foundation](overview-visual-foundation.md) records the form.

On the same day the owner asked for motion in the current, so that it flows and is not static. The current is the second loop of the Overview root, with the same stop conditions as the aurora. This is an exception to the rule of section 10 against loops and moving chart marks, for this mark only.

The owner then asked that the flow, its color, and its strength agree with the summary sentence. More spending makes the flow faster, the threads that go out take the category colors by share, and a larger difference has a stronger glow. For this mark only, the category colors replace the ink of spending.

## 2026-11-22

The owner liked the direction of the Overview root: a light aurora behind the page and translucent elements. The owner asked for more Liquid Glass, more translucent elements, and a less crowded interface in the whole app. Section 9 (Surfaces, glass, and light) records the result as three layers: the light behind each root and each pushed page, a translucent veil for content, and Liquid Glass for controls and each element that floats. This replaces three rules: glass on navigation and controls only (section 2), opaque content cards (the [Lumen foundation](overview-visual-foundation.md)), and the solid surface of the summary card (section 4). Glass is still not a content surface, and neutral first stays in force. The code draws opaque cards until a change adds the veil; that change also replaces the "Tint and glass" requirement of the app-shell contract.

After the first captures of the veil, the owner made these decisions on the same day. The veil is 40 % of the card color in light appearance and 35 % in dark appearance. A list section has the same lit edge as a card, and a row in the sidebar column of iPad has a rounded veil. The lead of the Analytics root and the example-data band sit on the open page. An element that floats above a map is glass also when it shows a value: the card and the pin labels of the Places report. The four edge bars with the system bar material move to glass with the pushed pages and sheets.

Later on 2026-11-22, after a review of the design documents, the owner made two decisions.

- Lumen wins. Where the [Lumen foundation](overview-visual-foundation.md) and sections 2, 9, and 10 conflict, the Lumen value is the current rule on a screen that shows the light. This covers the hero and card type, the card title style, the card padding, gap, and radii, the aurora loop, `lumenShimmer`, the card scroll entrance, the durations that are not in the token table, the chart and tile gradients, and the tile wash. Each older rule stays for the other screens. The section that owns the topic names the exception and links to the Lumen foundation, which is the one home of the value.
- One glass action in a sheet. A sheet can have one primary action with the system glass button style, docked at the bottom. A sheet has no other glass and no custom glass panel (section 9, No glass on glass).

The same review changed the documents without a new decision. Section 9 has the stage boundary: the five roots and the Places report show the three layers; pushed pages, sheets, forms, the space-name Menu, and the four edge bars keep the system surface until stage 2. Section 9 now holds the two rules that were only in this log: the veil of a row in the sidebar column of iPad, and the four edge bars. The lead sheet, Paper, and the Ink lead are history (section 1, section 9). The Lumen foundation names the surface modifiers. The conflicts and gaps that need an owner decision are in the open table of section 15.

Also on 2026-11-22, the owner answered the open rows of section 15. Each rule is in the section named, marked **Owner decision (2026-11-22)**.

- The disc of a day tile has an ordinary rim, a thin line in the tint or the neutral color, and no glass (section 5).
- The tint also marks the account monogram and the selected day of Over time (section 9).
- A selection follows the Lumen foundation on a screen that shows the light: the selected day is in the tint, and a selected strip segment grows and glows (section 5).
- "Lumen wins" covers the Lumen press and tile motion (section 10).
- Widgets show real amounts and names; on a locked device and in hidden mode the system mask covers the values (section 16; `docs/product-decisions.md`). Not built.
- The Lumen page, the card, and the veil over the aurora are in the contrast gate: text 4.5:1, graphic marks 3:1; a mark that fails gets a new color (section 9). Not built.
- With Increase Contrast, text keeps 7:1 everywhere, also on the open page; the aurora weakens as much as needed, down to off, so the 40 % value can change (section 9). Not built.
- A chart stays on the veil; a gap is transparent, and the category tile mix and the track contrast are calculated from the opaque card color (section 9).
- A sheet shows no light, and its form and list sections have the veil; the Settings cover counts as a page with the neutral light and the veil (section 9). Not built.
- Stage 2 goes by frequency in three changes: the detail pages (transaction, account, budget, goal), then the Analytics reports and the Overview details, then the rest; forms and lists on a pushed page get the section veil (section 9, Stage boundary).
- An edge bar is its own glass element, inset from the edges; the space name is a glass capsule; in a sheet the bar becomes the one glass action (section 9). Not built.
- An iPad window has one light that does not break between columns; the sidebar is system glass and its rows have no veil; the list column and the detail pane use the veil; a popover stays a system popover (section 9).
- Dark appearance is the aurora in the night; "light" in the first decision of this date means the aurora (section 9).
- Each page has its own light, and it moves with the page in a transition (section 10). Not built: the code fixes the aurora to the screen. The loop on a pushed page and the effect of a sheet stay open.
- An empty state or an error of the whole screen sits on the open page; an empty state of one block stays in its veil (section 13).
- A custom glass element with one line is a capsule; with more lines it is a rounded rectangle with the Lumen row radius; padding from the scale; adjacent elements share one container (section 9).
- After Approve, the glass undo banner shows; Undo deletes the created record and returns the occurrence to pending (section 5; `docs/product-decisions.md`). Not built.
- The category chips of a form are in order of frequency, computed from the records (section 6; `docs/product-decisions.md`). The code counts all records; the period of "recently" is open.
- The sign of a difference stays with the digits, in widgets too (sections 2 and 16).

Corrections of 2026-11-22 to earlier entries of this log. The entries above stay as written.

- 2026-11-03: `docs/design/AGENTS.md` no longer applies the simplicity standard to mockups. The mockups were retired on 2026-11-15; the root `AGENTS.md` and section 1 hold the standard.
- 2026-11-15: the change `retire-html-mockups` is in Git history.
- 2026-11-16: the card shadow of light mode is replaced. A veil has no shadow (section 9, owner decision 2026-11-22).
- 2026-11-22, first entry: the veil is built. The change `add-veil-and-glass-surfaces` is in Git history. It added the `surface-layers` contract and changed the "Tint and glass" requirement of the app-shell contract; it did not replace that requirement.
- 2026-11-22, second entry: "the sidebar column of iPad" means a list that iPad shows in the sidebar column, such as Transactions. The navigation sidebar is glass (section 3).
- Rounds with no entry: sections mark owner decisions of 2026-10-07, 2026-10-08, 2026-10-11, 2026-10-12, 2026-10-16, 2026-10-19, 2026-10-22, 2026-10-29, and 2026-11-11. This log has no entry for them; the section text is the record.

## 2026-11-23

The owner answered the last four open rows of section 15.

- The aurora loop also runs on a pushed page, as on a root (section 10; the [Lumen foundation](overview-visual-foundation.md)). Not built.
- While a sheet is open, the light of the page below stays visible and its loop stops. It continues from the same frame when the sheet closes (sections 9 and 10).
- With Reduce Motion, the light of the old page cross-fades to the light of the new page with no movement, in the reduced duration (section 10). Not built.
- "Recently" for the category chips is the last 90 days. Categories with an equal count are in order of their names; with no record in the period, the order is by name (section 6; `docs/product-decisions.md`).
- The owner asked for the glass marker of the reference images on line charts. A selected value on the net worth chart, and on each trend line that takes a selection, shows a small round marker of floating glass on the line, with a solid dot in the tint and a dotted guide down to the baseline (sections 5 and 10). From the decision of 2026-10-17, these stay: the 36 pt magnifier of the Over time columns while the finger is down, the readout as the source of truth, the fast duration, and no lens with Reduce Motion. A column has no line for the marker to sit on, so Over time keeps the magnifier. Built.

The owner reviewed SwiftUI prototypes of the top of a root and selected the plain type period row.

- The avatar is the one place that shows the space. With one space it opens Settings; with more than one space it is the space menu. No root shows the space name below the large title. This replaces the decision of 2026-10-16 (section 3).
- Overview, Transactions, and Analytics show a period row below the large title in place of the period stepper: the selected period first, the earlier periods after it, a drag or a tap to select, and a menu on the selected period (sections 3 and 5).
- A control and a text row draw no glow, gradient, or colored mark. The owner rejected three prototypes with light in the period control; the light stays behind the page (section 3).
- An earlier month shows its net result in the reporting currency as a caption, only when the result is complete (section 3). Not built: the row shows names and years.
- Transactions shows the record count and one tile for each currency, with the net result first (section 3; the `app-shell` contract).
- The collapsed navigation bar shows the selected period, not the space name (section 3).
- The period names of the row use the Title 2 style, as in the accepted prototype. This is an exception to the system text styles of section 2 for this row.
- The space-name glass capsule of 2026-11-22 has no subject now (section 9).

## 2026-11-24

The owner answered the open point of the widget amounts decision of 2026-11-22.

- Hidden mode and the app lock reach a widget at its next render. When one of them comes on, the app removes the snapshot and requests a reload of the widget timelines at once. The system gives no confirmation of a reload, so an earlier render with amounts can stay visible on an unlocked device until the system renders the widget again. On a locked device the system mask covers the values (section 16, Privacy; `docs/product-decisions.md`).
- The widget amounts of 2026-11-22 are built. The Budget widget shows the name of its budget in its header (section 16, Header).

The owner answered the open questions of the design review of the period row (section 3).

- Only the period names are fainter with distance. A result caption keeps the full secondary ink at every distance.
- The trailing edge of the row keeps its fade. A mask that fades text out at a scroll edge is allowed: it draws no color, so it is not a gradient of the rule of 2026-11-23.
- A period keeps one width in both states, so the row does not move when the selection changes. The gaps between the names stay slightly uneven.
- The current month, when it is not selected, shows its result to date with the words "in progress" after it. A month after today shows no result.

The owner answered the open defect of the collapsed navigation bar (section 3; the `app-shell` contract).

- When the collapsed navigation bar of a root has no room for its title and the period, Add shows its "+" symbol with no word. Its accessibility label stays.
- The rule applies to all five roots.
- The room of the bar makes the selection, for each language and device. A text size alone does not make it: Add keeps its word where the title and the period fit.

The owner answered the question of the contrast gate about the system secondary style (section 9).

- Text on the page, the veil, and the card uses the secondary ink (`Lumen.secondaryInk`), not the system `.secondary` style, which is below 4.5:1 there in light appearance.
- Each screen slice of `extend-surface-layers` makes this replacement on the screens that it moves. No separate change replaces all uses at once.

## 2026-11-25

The owner answered the question of the contrast UI tests on a page with the veil (section 9; `docs/testing.md`).

- On a page that uses the veil, a contrast UI test does not run the system contrast audit. It measures each visible text of the page from its pixels, with the same floor of 4.5:1.
- The floor is not lowered. The measurement runs on the real veil, not with Reduce Transparency.
- A text that the measurement cannot read fails the test.
- The system audit stays for the audit types other than contrast, and for a page with no veil.

The owner answered the open questions of the period row change (section 3; the `app-shell` contract).

- With more than one space, the avatar keeps the label "Space: <name>", because it is the space menu. With one space, the label stays "Settings · <name>".
- The header of the iPad sidebar keeps the label "Space: <name>" as an exception.
- Overview, Transactions, and Analytics use one clock for "today", so they name the same current month after midnight.
- A currency that has only transfers in the period has a summary tile on Transactions, with an income of zero and an expense of zero.
- After a rotation or a text size change, Add in the collapsed bar gets its form again; it does not wait for the top of the root.
- The by-hand VoiceOver check is the evidence for the adjustable action of the period row; XCUITest cannot send that adjustment.
- The collapsed bar shows the period as the system navigation subtitle: small and in the secondary style, below the title. The owner compared five SwiftUI variants; the earlier toolbar subtitle item drew the period larger than the title.

## 2026-11-26

The owner answered the question of how UI test fixtures reach an accepted book (`docs/testing.md`; the `test-validation` and `development-workflow` contracts; the change `prepare-ui-test-books`).

- The accepted shell fixture, the accepted-root audits, and the toolbar and Search fixtures open a prepared book. The DEBUG app writes that book through the same commands as the setup screen.
- The real first-account setup stays in the e2e bundle and in the UI tests that check the setup itself.

## 2026-11-27

The owner answered the open item of the iPad slice of `extend-surface-layers` (section 9, iPad).

- On iOS 27, `NavigationSplitView` puts a system glass panel behind the list column. The owner accepts it: the
  native split view stays, and the one light of the window shows through that glass. The soft edge at the column
  divider is not a defect.

The owner changed the positioning of work-time values and added the display unit (change `add-life-time-display`, in Git history).

- Section 1, tone test: life-time text names the work time of a cost as life that the person spent ("6 hours of your life"). No text says or implies that a purchase shortens life, changes the time of death, or that saving extends life. The question "Was it worth this time?" shows only after the fact.
- Lumen foundation, moods: a fourth mood `life` (violet, orchid, cool silver; Plum in the SwiftUI comparison) shows on each of the five roots while the life-time unit is selected and amounts are visible. This changes "the other four roots show the neutral mood". Hidden amounts keep the neutral mood.
- Lumen foundation, light appearance: with the 4.5:1 text floor the `life` mood is a pale lavender-grey. The unit on each value and the unit switch carry the state.
- Section 10: the display unit change is the one effect that covers the whole screen: a band of light from the unit switch, with a cross-fade for Reduce Motion and Low Power Mode. The band does not refract the content, because a SwiftUI layer effect does not draw a `ScrollView` or a `List`.
- The unit switch is a glass capsule with two glyphs, the currency sign and the hourglass, above the period row of Overview. While the life-time unit is selected, each root shows it in the same place.
- A life-time value shows whole minutes below 1 hour, hours below 48 hours, and days from 48 hours.

## 2026-11-28

The owner accepted a known defect at the largest text size and gave its tests a lower priority (`docs/testing.md`).

- In landscape at the largest text size, the keyboard can cover the focused field of three forms: the investment
  quantity, the account opening during an edit, and the goal amount. The owner accepts this as known behavior.
- The UI tests at the largest text size move to the `large-text` lane. The `ui` lane leaves them out. Run the
  `large-text` lane on the owner's request or for release validation.

The owner set the next visual direction, light optics, after a review of three research reports and an audit on the
owner's iPhone 17 Pro Max ([light optics research](light-optics-research.md)).

- The aurora becomes less distracting and less bright, and more effective where it reflects and refracts in the
  surfaces above it.
- The cards and the light respond to the movement of the phone, to a touch, and to a scroll. This reverses the
  verdict of 2026-10-17 against a device motion read, for the light and the veil only (section 10).
- The technical level of the algorithms, the Metal effects, and the procedural generation goes up. The owner set no
  limit on the complexity of an idea or on the size of a change, and permits changes to `AGENTS.md`, `DESIGN.md`,
  and the color palette for this work.
- The owner asked to record the proposal that came from the audit: one light function that each surface reads, an
  optical veil, mood colors from the aurora lines, and a Metal layer only by measurement. The
  [Lumen foundation](overview-visual-foundation.md#light-optics) holds it. It is planned and not built, and its
  values are open until the owner selects a prototype variant (section 9, stage 3; section 15).
- The owner's iPhone 17 Pro Max is the check device for this work.

The owner selected the light of light appearance from the prototype on that device (option "Both" of the gallery).

- In light appearance the light adds brightness and not color: it has a color that is brighter than white on a display
  with a high dynamic range, and the page is a little darker than white, so a white card stands above it. A color above
  white is only darker; the first builds of the prototype showed that as a card that looks dirty or as a light that a
  person cannot see.
- The values of the prototype are the start values: a page 4.5 % darker than the page token, a card with 85 % of the
  card color, and a light of 1.2 stops above white. They become token values in the production stage.
- Open after this selection: the form of the light (Rays and Curtain differ by 2 to 3 levels), dark appearance, and the
  points of section 15. The [Lumen foundation](overview-visual-foundation.md#light-optics) holds the rule.

## 2026-11-29

The owner asked for one form of the light in place of the two prototype variants, which differed by 2 to 3 levels.

- The light has one form: a soft lower edge, more light near that edge than at the top, and clear rays. The values are
  in the [light optics research](light-optics-research.md).

The owner looked at light appearance of the prototype on the device and said that the light is too weak: its color is pale, its rays do not show, and the glass of the cards is weak.

- In light appearance the light has color and brightness together: a curtain in the colors of the mood with clear rays, and the cores of the rays are brighter than white on a display with the range. The [Lumen foundation](overview-visual-foundation.md#light-optics) holds the rule.
- The rays are soft folds of the curtain, not lines, and they do not flicker.
- The owner selected the values of light appearance at the device: a strength of 5, the rays at 0.7, 65 % of white in the bright color, and 1.4 stops. The [light optics research](light-optics-research.md) holds them.
- The owner selected the values of dark appearance at the device: a strength of 1, the rays at 0.8, and a glow of 3. The glow moves the light to the alpha that the text limit permits.
- The owner asked to move the selected look to the real Overview root. The Overview root in a compact width has the light and the optical veil; the responses to a tilt and to a touch stay in the gallery until their own stage.
- The owner asked for the responses to a tilt and to a touch on the Overview root. The App target reads the device motion sensor only while the light moves, and the values stay in memory. A short hold on a card sends the ring, with no haptic.
- The owner looked at the Overview root on the device and said that the light jumps to each side during a scroll and does not feel native. The lean of the folds with the speed of the scroll is removed: the light stays in place while its page scrolls, and a card changes as it moves under the light.

On 2026-11-30 the owner looked at the light on the device and said that the bright long streaks can look like defects of the display, and asked for a light that is more like an aurora: more of a background, more fill, and the structure of an aurora in the sky.

- The light is an aurora in a lit sky: a soft glow that fills the sky, bands with a clear lower edge, and rays as a fine texture in a band. The [Lumen foundation](overview-visual-foundation.md#light-optics) holds the rule, and the [light optics research](light-optics-research.md) holds the values.

The owner also decided that each screen supports a right-to-left layout and long text before a language needs it, so that languages such as Arabic, Japanese, and Chinese can enter later with their translation only (section 11).

The owner answered three open questions of the life-time display review (2026-11-28).

- With Hide amounts in the life-time unit, the mask stays the currency mask ("€••••"). A hidden screen does not show which unit is selected.
- In the record detail, the question "Was it worth the time?" is the footer of the time section, in secondary ink. It is not a row, because a row with no value reads as a field.
- In the money unit, the unit switch shows on Overview only. In the life-time unit, each root shows it. This stays.

The owner looked at the Simulator images of the hem, the hero mark of the Capital root in the Lumen lab, and answered the questions of the [hem record](lumen-elements-hem.md#part-5-owner-decisions-2026-11-29). The hem is a prototype; these answers set its form and change three rules.

- The hem is the Sheet: the light is the net worth. The part of each ray between the zero line and the hem has the mood colors, and the other parts have no light. The liabilities stay below the zero line.
- On the hem in dark appearance the earlier periods of the trend line take the bright color of the light, so the hem is the brightest part of the mark. Light appearance keeps the neutral color, and the current period keeps the tint, the heavier stroke, and the end dot ([section 5](spec/05-cash-flow-and-chart-language.md)).
- A thread of a hero bundle can have a fall of brightness that is not data, the two mood colors along its length, and a glow in dark appearance. This is a named exception of the grammar of the [Lumen elements plan](lumen-elements-plan.md#13-the-shared-grammar).
- The highlight band of a tilt changes a hero thread by 30 % at most. This is a start value; the final value comes from the device. The first limit was 15 %.
- On the hem the lit part of the selected ray is the dotted guide of the scrub marker.

The owner answered the questions of the [integration record](lumen-elements-integration.md#9-owner-answers-2026-11-29) of the Lumen elements. Two answers change a rule.

- The highlight band of a tilt changes a hero thread by 25 % at most, for each hero bundle. This is one value. It replaces the start value of 30 % of the entry above, the 15 % of the first limit, and the separate value of the spectrum. The [Lumen foundation](overview-visual-foundation.md#motion) has the rule; `LumenHeroBand.limit` has the value.
- Only the hero of a root moves in a loop. Each other mark moves only as the result of an event. The aurora stays a loop: it is the light, not a mark. The [Lumen foundation](overview-visual-foundation.md#motion) and [section 10](spec/10-motion-and-feedback.md) have the rule.

The owner looked at the sentence chip in the Lumen lab over six rounds and answered the questions of the [chip record](lumen-elements-chip.md) and of the [integration record](lumen-elements-integration.md#9-owner-answers-2026-11-29). The chip of a summary sentence gets a new form in production (section 4, Chip; section 9; section 10, Chip change).

- The chip is not a sticker. Its mark is a round bead with a trail of light that has no trailing edge (look J of the record). The sticker stays on the trip cover.
- The owner looked at the glass bead of the record in the production sentence and found it out of the style of the app. The reflection, the colored edge, the inner light, and the focus spot of Part 7 of the record are not in the app. The built bead is a solid disc of the category color with a thin rim of light; the owner has not yet said if this disc agrees with the style, so the disc is not an owner decision.
- The gem in the chip is round and has no tilt. The tilt of 6 degrees stays only on a trip cover. This replaces decision 1 of the Lumen elements plan for the chip.
- A change of the chip plays the cast: one motion with one front. It takes 0.45 s, the long duration, not the 0.9 s of the Lumen duration.
- The chip moves only as the result of an event, as the loop rule of the entry above states.
- The name in a chip uses the size and the weight of the sentence. This replaces Geist Medium at 0.86 of the sentence size (2026-10-07).
- When an amount follows a chip, the English strings use the colon of the decision of 2026-10-14, as the Russian strings do.

The owner compared four SwiftUI variants of the Overview header on the Simulator and selected the header with no row that holds one control only (change `compact-root-header`, in Git history). On an iPhone 18 Pro the caption of the hero moves from 398 points to 257 points from the top.

- The display unit switch is at the trailing edge of the period row. This replaces "above the period row" of 2026-11-27. A root with no visible period row, and each root at an accessibility text size, keeps the switch in a row of its own.
- The owner then selected the switch in the large title row, which gives the period row its full width. It was built and is not used: on iOS 27.0 assistive technology cannot reach a control in that place.
- The example notice and its exit are in the bottom accessory of the tab bar, and no root holds the notice in its content. This replaces the rule of 2026-11-23 for the example banner. [Section 3](spec/03-information-architecture.md) holds the two rules.
- A variant with the period row in the large subtitle of the navigation bar was not selected: its text does not grow at an accessibility text size.

The owner looked at the Simulator images of the spectrum, the hero mark of the Analytics root, and answered the questions of the [spectrum record](lumen-elements-spectrum.md#owner-decisions-2026-11-29). The spectrum is in the Analytics lead; these answers set its form and change two rules.

- The spectrum is the hero mark of the Analytics root: a bundle of 24 threads that divides at a glass prism into the four largest categories and Other, with the labels beside the fan ([section 5](spec/05-cash-flow-and-chart-language.md)).
- The threads are soft: a body under each group, a strength that grows from the prism to the head, and two strong edge threads. Threads at full strength on the bare page read as a grating.
- The loop of the spectrum is one front of light for each group, not one light for each thread.
- A label of the spectrum shows a whole percent, and the percents add up to 100. This is an exception of the percent rules of [section 4](spec/04-modular-dashboard.md) for a full view.
- A category with an amount has one thread or more, so the picture of a small category is larger than its share. Its label has the exact values.
- A tap on a group opens the records of its category. The mark keeps no selection, and the hero figure stays the total of the period.
- With hidden amounts the spectrum is a neutral fan of equal groups. It shows the count of the groups and no share.
- The highlight band of the spectrum is the band of each hero bundle, at 25 %. The separate band on the glow layer, which the owner selected first, is replaced by the answer of the integration record above.

The hem is built as the mark of the net worth history (2026-11-29), from the owner decisions of 2026-11-28 and of the entry above. This entry records what the build changes in the rules.

- The net worth history shows the hem in place of a plain trend line, on the Capital root and on the net worth page of Overview ([section 5](spec/05-cash-flow-and-chart-language.md)). The mark has no amount axis; the readout of a selection gives the date and the three amounts.
- The balance bar leaves the Capital lead. The net worth page of Overview keeps it.
- The light behind the Capital root takes its mood from the sign of the net worth. Hidden amounts give the neutral mood, so the light does not show the sign.
- The band of a tilt and the ring of a press need the light optics responses. The Capital root has no light optics, so the two do not show there.

The owner selected the goal mark and answered the open points of the [goal record](lumen-elements-goal.md#76-owner-selection-2026-11-29) from Simulator images. Four answers change a rule.

- The goal mark is Focus: a bundle of threads that a glass lens gathers to one target point. It replaces the progress ring of a goal on the Overview tile and on the goal page. Below the target the light stops before the target point; only a reached goal fills the point ([section 5](spec/05-cash-flow-and-chart-language.md), [section 4](spec/04-modular-dashboard.md)).
- The goal tile of the Overview has the compact form Strip: the mark of the goal page at a smaller size across the tile, with the caption and the percent in one row below it. The compact mark has no loop.
- The film of the moment "goal reached" has the three colors of the light of the page, not the spectral color. The strong form stays: one pass of 1.5 s at full strength on the mark and on the edge of the goal card ([section 10](spec/10-motion-and-feedback.md)). This corrects decisions 11 and 22 of the [Lumen elements plan](lumen-elements-plan.md).
- A goal has the neutral mood: the mark has the palette tint on the goal page and in the tile, and the mood does not change when the goal is reached.

The owner looked at the Simulator sheets of four variants of the day line, the hero mark of the Transactions root, and answered the three questions of the [day line record](lumen-elements-dayline.md#owner-selection-2026-11-29). Two answers change a rule.

- The day line is the form Fringe: one thread for the period, a strand below it for the expense of each day that ends in the color of its largest category, and a stem above it for the income. It replaces the first form of the [Lumen elements plan](lumen-elements-plan.md#22-transactions-the-day-line), which was ink only at 44 pt. [Section 6](spec/06-entry-editing-and-review.md) has the rule.
- A tap on a day of the day line filters the list to that day, and the line stays on the screen. It replaces the scroll of the list to that day.
- The day line has no loop. This keeps the decision of 2026-11-28.

The owner selected the form of the reserve, the hero mark of the Planning root, from the Lumen lab on the Simulator and on the iPhone 17 Pro Max, and answered the questions of the [reserve record](lumen-elements-reserve.md#owner-answers-2026-11-29). The reserve is in the app now; these decisions change the rules of [section 5](spec/05-cash-flow-and-chart-language.md) and [section 10](spec/10-motion-and-feedback.md).

- The reserve replaces the compact pace chart and the 14 pt spent bar in the main budget block. The budget detail keeps its pace chart, and each budget row keeps its bar. The ink bleed moves from the bar to the threads of the reserve below the baseline.
- After today the reserve shows a track only while the even pace keeps it, so the bundle narrows to the last day (the Wedge). The owner selected it against a form with light after today. This replaces "after today the bundle is tracks" of the [Lumen elements plan](lumen-elements-plan.md).
- Each thread stops at its own place: the spending of a day goes across the slot of that day on a smooth curve through the day totals, and one thin curve at the exact level goes through the thread ends. The owner said that the step edge had too many vertical lines. A spent thread ends in a trace that lifts and fades; the lift stays.
- Over the limit a light runs on the threads below the baseline. This replaces "over the limit no light runs" of the plan. The scale below the baseline is the scale of the bundle.
- The lit threads take the tint when the spending is ahead of the even pace and within the limit. They stay neutral in that state.
- The pitch of the threads is 4 pt at the default text size, and the reserve has room below the baseline only when something shows there.
- Not in the app: the category color of a spent thread and the dashed line of a planned payment. `NativeBudgetPace` has no spending of a day by category and no list of planned items. The even pace line gives the planned payments to the tracks.

## 2026-11-30

The owner decided that the ink bleed of the reserve starts when the person can see it. The run started at the moment of the save, below the entry sheet, and it was complete before the sheet closed; the bar that the reserve replaced had the same timing. While a sheet covers the root or the block is off screen, the growth waits, and it starts after the block is visible again ([section 10](spec/10-motion-and-feedback.md)).

## 2026-12-01

The owner decided that the loop of the page light stops in a serious or critical thermal state, as a hero loop does. The light stays visible and still, and the tilt response and the touch response stop with it. On 2026-11-30 the device went to a critical state while the light continued to draw ([Lumen foundation](overview-visual-foundation.md#motion)).

The owner decided the open parts of the tilt and touch responses of the light optics ([Lumen foundation](overview-visual-foundation.md#light-optics)). Settings has one switch, "Tilt and touch effects" ("Эффекты наклона и касания"), in the Appearance group below Haptics, on by default. While it is off, the tilt response, the ring of a touch, and the read of the motion sensor stop, and the light continues to move. This replaces the decision of 2026-11-28 in the [elements plan](lumen-elements-plan.md) for a "Tilt effects" switch that stopped only the tilt. The tilt uses the axes of the interface in each orientation. The highlight band of a tilt on the hero threads of the Overview root stays a production part: the code drew it since 2026-11-29, and the records said that it was not built.

The owner decided four points of the record detail for a record that an agent added. In the rows "Added by" and "Added by agent" the label has the label color and only the name has the secondary ink, as in the other rows of the detail. The mark of such a record gets a symbol; a SwiftUI prototype compares the forms before the owner selects one, and until then the row with its text is the mark. In a shared book the member and the agent stay in two rows. In hidden mode the two rows stay visible, because a name is not an amount ([section 6](spec/06-entry-editing-and-review.md)).

The owner selected the symbol of a record that an agent added: the SF Symbol `terminal` as the icon of the label "Added by agent", in the secondary ink. It is the symbol of the "Agent access" button of the Mac app, so the Mac and the phone mark an agent in one way. At an accessibility text size the row has no symbol, because the icon takes the first line and breaks the label; the text is the mark there. The comparison had three forms: `sparkles` on the label, `terminal` on the label, and `sparkles` next to the name ([section 6](spec/06-entry-editing-and-review.md)).

The owner decided on 2026-11-27 that the day count of the life-time estimate carries "≈" (change `add-life-time-estimate`, in Git history). [Section 7](spec/07-reports-facts-and-ai-dialogue.md) has the rule: the estimate is a group median with a 10th to 90th percentile range in whole years, the day count carries "≈" and its accessible value says "about", the range with its calculation date is next to the count, and no screen shows a date of death or a timer in hours, minutes, or seconds.

The owner selected the form of the day-count block on Overview from three SwiftUI variants in the design lab, on the iPhone 17 and the iPad Air 11-inch Simulators in light and dark: the Span variant ([section 4](spec/04-modular-dashboard.md#block-content)). The block puts the range in years first, shows a band from the 10th to the 90th percentile with a mark at the median, and shows the day count with "≈" as the secondary value. The Tile and the Line variants were not selected. In the life-time unit, the Overview lead shows the expense time in a plain neutral capsule, the period chip, with no glyph and no action.

## 2026-12-02

The life-time outputs of change `add-life-time-outputs` (stage 4 of the life-time work that the owner split by stage on 2026-11-27) add a Life time widget and a weekly life-time reminder. Each is off until the person turns it on in Personal facts, Life-time estimate, and the switch explains that the system can show the values on the Lock Screen and on a paired device. The rule of [section 16](spec/16-widgets.md) gets the Life time row and its privacy rule; the rule of [section 12](spec/12-setup-spaces-and-privacy.md) that financial notifications are generic gets this reminder as its one exception. Hidden mode, the app lock, the opt-out, and a deleted profile remove the published values.

## 2026-12-03

The owner answered the open design questions of the stage 5 review (changes `add-life-time-scenarios` and `refine-life-time-scenarios`, in Git history). The financial independence line of the purchase check shows the delay with the withdrawal rate and the real return only; the amounts of the scenario are on the Financial independence page. The target shows no fraction digits, because the engine rounds it up to a whole unit. The hidden Financial independence page offers Show amounts, which shows amounts across the app. In the purchase check the shares of remaining life time and of remaining healthy years are rows of their own under Time. The owner kept the `calendar` symbol of the Life time widget and the wording "of your life" of the widget and the reminder (`add-life-time-outputs`).

## 2026-12-04

The owner chose the form of the imported-history mark of analytics (change `add-agent-history-import`, task 4.1) from three native variants: hollow columns with one bracketed "Imported" label (section 5). A status word and a symbol on each value were rejected.

The owner chose how Analytics show imported history where a value has no column (task 4.2): the line "Includes imported history" under the period of the Analytics lead and of the Cash flow, Categories, and Week-over-week pages, when the period holds imported records. Only the day chart of the Cash flow page has hollow columns and the bracket "Imported". The spectrum and the share strip do not change. [Section 5](spec/05-cash-flow-and-chart-language.md) holds the rule.

The owner made the subject of the app icon artwork free (change `open-app-icon-artwork`, in Git history): the icon can be an abstract mark, an object, a character, or a combination of elements, and the Norn 04 portrait is no longer required. Norn 04 stays installed until the owner selects a new artwork ([section 3](spec/03-information-architecture.md#system-surfaces)).

## 2026-12-05

The owner selected a new app icon (change `install-glass-coin-app-icon`, in Git history): a translucent glass coin with a raised dollar sign on a field of thin threads. It replaces the Norn 04 portrait in the iPhone, iPad, and Mac apps. The coin is the main element and the sign is quieter than the coin ([section 3](spec/03-information-architecture.md#system-surfaces)).

The owner added a second app icon that the person selects (change `add-app-icon-choice`, in Git history): the same glass coin with no sign. The coin with the dollar sign stays the primary icon. The person selects the icon in the App icon group of Appearance settings on iPhone and iPad; the Mac app keeps the primary icon. This reverses the decision of 2026-10-05 that the first release has one app icon ([section 3](spec/03-information-architecture.md#system-surfaces)).

## 2026-12-06

The owner picked the sketch no. 6 "Веретено" (spindle) in its colour treatment (violet and azure threads, teal lit ends): "Мне нравится этот концепт и реализация. Заведи sub-session для её доведения до продовой реализации." The decision to offer it as a third icon that the person selects, with nothing replaced, is the default of the coordinating session and not a statement of the owner (change `add-spindle-app-icon`, in Git history): a short bundle of about ten fine threads that spreads in the middle and gathers again, with violet outer threads, azure inner threads, and three lit threads that end in a small teal head, with no glass body. The coin with the dollar sign stays the primary icon. The person selects the icon in the App icon group of Appearance settings on iPhone and iPad; the Mac app keeps the primary icon ([section 3](spec/03-information-architecture.md#system-surfaces)).

## 2026-12-14

The owner decided that the Mac app has its own interface: "Паттерны взаимодействия на MacOS и iOS сильно отличаются, как и поведение, ожидаемое от приложения на этих двух платформах." The owner also asked that the two apps have one look and feel. The new [section 17](spec/17-mac.md) holds both rules (change `add-native-mac-interface`, in Git history). The window layout, the place of the entry form, the table surface, the text styles, the shortcuts that iPad does not have, and the Undo of an add in that section are design defaults of the session and not statements of the owner; a SwiftUI prototype is the next step for them. The change covers the window and Transactions; each other destination gets a later change.

## 2026-12-15

The owner selected the book window variant "table on the veil" from the prototype of [section 17](spec/17-mac.md): "Интегрируй всё на `main`", then "Да, запиши" to the question whether to record the selection of this direction. The variant puts the entry form in the inspector, draws the table as one veil section, and shows only the destinations in the sidebar. In the rounds on the prototype the owner also asked for no date column while the table is in groups by day ("Убери пустой столбец Date"), and for a pinned day order button that starts from the newest day ("закрепи кнопку и верни порядок от новых дней"). The text styles of a row and the merge of the category into the record column are values of the prototype that the owner saw, not separate statements of the owner. The shortcuts that iPad does not have and the Undo of an add stay design defaults. The prototype is in `Mac/Prototype`, for Debug builds only.

## 2026-12-16

The owner made nine decisions after a UX audit of the iPhone, iPad, and Mac apps. The sections mark them **Owner decision (2026-12-16)**. The code has the old behavior until the work of the [backlog](../backlog.md#build-the-owner-decisions-of-2026-12-16) is done.

1. Add opens the amount at once, and each other way of entry is in the same form ([section 6](spec/06-entry-editing-and-review.md)). This replaces the input-method chooser, the medium chooser sheet of 2026-10-22, and the three default entry modes.
2. The default account is the only account, or the account that the person used last. It is visible before Save (section 6). An entry with no account set no longer starts with an empty account.
3. There is no "Saved" screen. The new record shows in its place in the list, with Undo (sections 6 and [10](spec/10-motion-and-feedback.md)). This replaces the Saved state with Done and Add another of 2026-10-04.
4. With no budget, the place of "Left" offers to set a budget. The app does not guess the amount from a balance ([section 4](spec/04-modular-dashboard.md#no-budget)).
5. Planning shows an overspent budget first, then the next payment ([section 3](spec/03-information-architecture.md)). This replaces the rule that upcoming payments come first.
6. Life tools are not in the first version: lists, weekends, jobs, habits, and owned items ([product decisions](../product-decisions.md#explicit-owner-decisions)). This changes the scope of 2026-11-11. Item 10 replaces this decision.
7. The Mac book stays open when another app is active. It closes by a command, at a screen lock, and after 15 minutes of idle time ([section 17](spec/17-mac.md#settings)). This replaces the cover at each change to another app.
8. The system search of iPhone and iPad can find the names of accounts and goals. The switch is off by default, and no amount goes into the index ([section 3](spec/03-information-architecture.md#system-surfaces)).
9. A day in life time is a work day of 8 hours ([product decisions](../product-decisions.md#explicit-owner-decisions)). This replaces the 24 hours of 2026-11-27.
10. Life tools are in the first version, and their screens are completed: lists, weekends, jobs, habits, and owned items ([product decisions](../product-decisions.md#explicit-owner-decisions)). This replaces item 6.
11. A debt is the only record of money that the person owes. A noncash position is an asset only.
12. A trip and an event are one object with dates, a budget, linked records, and a shared balance. A relocation, a repair, and other plans are spending plans only.

The owner also confirmed four rules that follow from these decisions: the Entry mode setting ends with the chooser; the Default account setting stays and comes before the only account and the last one used; with no jobs, the work-time comparison uses the pay that the person enters; and the switch for names in system search is on iPhone and iPad.

The audit named six written rules that cause problems for a person. Four of them change here: the chooser (1), the Saved state (3), the order of Planning (5), and the cover of the Mac book (7). The owner decided the other two later on the same date, in answer to two open questions: "По двум вопросам Mac тоже по рекомендациям."

- The inspector of the Mac app closes when nothing is selected, and the window keeps its width. This replaces the open, empty inspector ([section 17](spec/17-mac.md#window)).
- The three planning menus of the Mac app (Spending plans, Purchase decisions, Life tools) become sections of one Planning page (section 17). Life tools leaves the first version by decision 6.

The owner also set the limit of the reflection question on the same date: the detail of a cost shows it when the cost is more than one work day of 8 hours ([section 7](spec/07-reports-facts-and-ai-dialogue.md)). This replaces the limit of 24 hours.

[Section 15](spec/15-remaining-implementation-decisions.md) lists the questions that stay open.

The [word list](word-list.md) starts on the same date. The need for one word for each money idea comes from the audit. The owner confirmed all the words on the same date, so they are an owner decision.

## 2026-12-17

The owner selected the timetable reference for Planning → Upcoming with the payments and dates of the book. The follow-up keeps the collapse and its motion and restores the app's design system. [Section 5](spec/05-cash-flow-and-chart-language.md) describes the detail page.

The owner extended the approach of Planning → Upcoming to the five iOS
roots and their shared elements. [Section 10](spec/10-motion-and-feedback.md#continuous-motion)
defines the interaction and the frame review on iPhone and iPad for each iteration.

## 2026-12-18

The owner compared three SwiftUI variants of what shows a new record after Save
on a page that does not list it: a row above the tabs, a jump to the record, and
a short notice. The owner selected the row above the tabs
([section 6](spec/06-entry-editing-and-review.md)). The owner also decided that
the first account of a book brings starter categories for expenses and for
income ([section 12](spec/12-setup-spaces-and-privacy.md)).

## 2026-12-19

The owner decided two rules for a new record ([section 6](spec/06-entry-editing-and-review.md)).
The line above Save names the cause only when the field with the problem is out of
view. On Transactions, where the saved record is already in the list, the undo
banner shows Undo with no record row.

## 2026-12-21

The owner compared three grounds on the real screens in the Simulator, in light and dark appearance: the current light on each screen, the light in the hero zone of the Overview root only, and no light. The comparison is the DEBUG launch argument `-lumen-ground-study`. The owner selected the light in the hero zone of the Overview root only: each other root, each pushed page, and each list has a neutral page, and a card has the opaque card color with no wash. The selection is built on iPhone and iPad. It replaces the decision of 2026-11-22 that each screen shows the light and the translucent veil; DESIGN.md section 1, [section 9](spec/09-visual-system.md#surfaces-glass-and-light), and the [Lumen foundation](overview-visual-foundation.md) hold the rule. The optical veil of 2026-11-28 goes with the light below the cards: the curtain and its responses to a tilt and to a touch stay in the hero zone. The Planning and Capital roots show their state in the figure and in the chart only, and their page has no mood. On the same day the owner accepted three more changes that remove color with no meaning: the net worth history has a neutral fill with no color of a mood and no glow, and only its current period and end dot have the tint; the header of an Overview card, tile, and section has no round symbol badge; the chip of a summary sentence has a neutral capsule with no trail of light, so the bead is its one colored part (this replaces the trail of 2026-11-29). The Mac app keeps its light and veil. The debug comparison is not in the app.

The owner asked to give the other thread charts the same treatment as the net worth history: one ink color, with color only where it has a meaning. The budget chart of Planning has ink threads, and only the part over the limit has the overspend color, with the word "Over" as the cue with no color. The category flow of Analytics has ink threads and bodies, and each category keeps its color on its branch head and its face line. The glow, the blur, the mood gradient, and the moving light are gone from both marks. The goal mark keeps its tint and loses its glow. The hero current of the Overview root is the one signature mark and stays as it is.

After the hero-only light was merged, the owner asked for four more changes the same day. The net worth history has no loop: with its neutral fill the running light read as an artifact, so the hem is still at rest ([section 10](spec/10-motion-and-feedback.md)). The capsule of the chip in a summary sentence has a stronger neutral fill, so the space before the colon reads as the edge of the capsule. The example notice and its exit move from the bottom accessory of the tab bar, where they covered the content of each root, to the first item of the Overview root and the first row of Settings ([section 3](spec/03-information-architecture.md)). The currency totals of Transactions are rows on the open page with a divider, not cards. The owner also asked to close what the hero-only light left open. The Mac app has the neutral page and the opaque card with no light, as iPhone and iPad have outside the hero zone ([section 17](spec/17-mac.md)); the owner asked for a decision, and this is the built answer, which the owner can change. The code of the optical veil, which only the Debug gallery reached, is removed.

The owner asked for the Allo typeface everywhere in the app. Allo replaces Geist (hero figures and summary sentences) and the system font for content; native navigation bars, system controls, and SF Symbols keep system typography. Text keeps the Footnote, Subheadline, and Body set in Regular or Medium (section 2); Caption, Headline, and title styles in content move to that set. Allo is free under the SIL OFL 1.1 and has Cyrillic, so Russian renders in Allo. Sections 1 and 2 mark this **Owner decision (2026-12-21)**.

The owner asked for a calmer Overview root with less repetition (owner request of 2026-12-21: a shorter default Overview and blocks that differ by form). Three SwiftUI variants were built on the real Overview and captured in light and dark appearance: a shorter list that keeps the tile cards, one card of rows for the four fact blocks with the Week chart card kept, and the same rows on the open page with no Week. The comparison used a temporary DEBUG launch argument, removed before the pull request; the screenshots are in the pull request. The recommended variant, the card of rows, is implemented; the owner's choice is open, and another choice replaces it. The initial arrangement is now Cash flow, Week, one card of rows (Net worth, Liabilities, Assets, goal), Accounts, and Upcoming payments. Top spending, Categories, Context, and Insights are available under Add blocks. Week shows its range with no year ([section 4](spec/04-modular-dashboard.md)).

## 2026-12-22

The owner decided that Life tools have one entry: the Life tools row on Planning.
Capital has no Life tools row. The shopping lists, weekends, jobs, habits, and owned
items are planning tools, so one place is enough
([product decisions](../product-decisions.md)).

The owner decided that the shopping list and weekend budget Live Activities keep generic content, like the trip
activity: a title and a count or dates, with no names or amounts. Hidden mode has nothing to hide on them
([widgets](spec/16-widgets.md)).

The owner asked for one Ask action on the Analytics root. The [study of the generated look](generated-look-research.md) found that the root could show "Ask about this" three times below the AI item of the toolbar. The three cards lose the action, and the AI item stays. The pages behind the cards (Compare periods, Work equivalent, Subscription costs) get the action one time each when they open from Analytics, because the data scope in Ask AI cannot select their periods by hand. The insight card of the Overview keeps its action. [Section 7](spec/07-reports-facts-and-ai-dialogue.md) holds the rule.

Owner decision (2026-12-22): the app offers the life-time profile at the first use of Time. The form no longer covers the first launch. It opens one time when the person first turns on the Time display unit, where the profile adds the share of the remaining life time ([requirement](../specs/life-time-estimate.md)).

The owner asked for a calmer first screen of Overview and one visual language for its charts and amounts. The budget is above the month comparison, a comparison with nothing to compare is not shown, and the hero caption holds the day of the period. The columns of the daily, Week, Net worth, and Upcoming charts are thin and plain, with no gradient ([section 5](spec/05-cash-flow-and-chart-language.md)); the owner confirmed this chart rule on 2026-12-22. A row amount has one size ([Lumen foundation](overview-visual-foundation.md)).

After a review of the running entry form, the owner asked for a form that opens at once and reads as one form: the form is the first content of the Add sheet, all rows start at one leading edge, Payee has the style of Account in place of the caption style of 2026-10-05, a category chip has its icon and a pressed state, and the amount is the main element ([section 6](spec/06-entry-editing-and-review.md)). Below the amount of an expense, the form shows what is left in the budget after this record.

The owner selected the reading of the page "Compared with last month". Two SwiftUI variants used the same synthetic data: each category bar from one zero line, and each bar from the end of the previous bar. The owner selected the bars from one zero line, because the size and the direction of each change are clear at once. The page, its route, and its three entries stay. A comparison with a usual month, as an average of some months, is not part of this decision ([section 5](spec/05-cash-flow-and-chart-language.md)).

## 2026-12-23

The owner selected a new primary app icon: "Сделай 3Г основной". Drawing 3Г is a round coin with no sign behind three clear glass bars. It replaces the glass coin with the dollar sign in the iPhone, iPad, and Mac apps. The owner made the choice after the report that no blind reader took the mark for a finance app and that the coin with the dollar sign shows money most clearly. On the same day the owner removed the coin with the dollar sign and the coin with no sign from the app: "Удали иконки Dollar Sign и No Sign". The spindle is the only other icon that the person selects ([section 3](spec/03-information-architecture.md#system-surfaces)).

Owner decision (2026-12-23): the planned payments of Planning are one card with the dates at the leading edge, in place of one card per day. It replaces the rows of the timetable view that the owner selected on 2026-12-17; the week, the lead, and the collapse stay ([section 5](spec/05-cash-flow-and-chart-language.md)).

Owner decision (2026-12-23): at each text size, a sheet title that does not fit between the bar buttons takes its own row below them. Before, only the accessibility sizes had this row ([section 11](spec/11-iphone-ipad-accessibility-and-localization.md)).

The owner selected the glass thread for the category icons: one line of glass in the label color, 20 pt in a list row, with no tile and no category color. This replaces the tinted category tile of the rows. The owner also selected five flat Veyrandi symbols for the root destinations in place of SF Symbols ([section 2](spec/02-native-foundation-and-identity.md#icon-roles)). [Iconography](../iconography.md) owns the drawings and their pipeline.

The owner selected local color for the country scenes, after a comparison with the colors of the palette in a
prototype. The country card shows the scene in the profile offer and in Settings. No country is selected before the
person selects one ([section 9](spec/09-visual-system.md#hierarchy-shape-and-artwork), [requirement](../specs/life-time-estimate.md)).

Owner decision (2026-12-22): the app offers the life-time profile at the first launch. This replaces the decision of
the same day to offer it at the first use of Time ([requirement](../specs/life-time-estimate.md)).

Owner decision (2026-12-23): the country scene stays in the card as a still picture after its animation, also when a
saved profile opens. This replaces the rule that the scene leaves, which left an empty area in the card
([section 10](spec/10-motion-and-feedback.md), [requirement](../specs/life-time-estimate.md)).

The owner asked to finish the three thread ideas of life time: "Проработай до конца все 3 идеи и доведи их до
совершенства". Analytics has the work days of a period, Planning has the promised time, and an owned item has its
work time a day ([record](life-time-threads.md), [requirement](../specs/life-time-threads.md)). The owner did not
select the forms and the places; the record names them.

Owner decision (2026-12-23): each supported country has its own scene, in the style of the first four. A supported
country is a country with a life table ([section 9](spec/09-visual-system.md#hierarchy-shape-and-artwork),
[requirement](../specs/life-time-estimate.md)).

Owner decision (2026-12-23): after a visual audit of the iPhone screens, the owner asked for a new root of Settings.
The space is the head of the page and has its own mark, the rows have drawn icons and current values, and the groups
are shorter and clearer. The names This space, Only you, All spaces, App, and Help are design defaults
([section 12](spec/12-setup-spaces-and-privacy.md), [section 10](spec/10-motion-and-feedback.md),
[requirement](../specs/app-shell.md)).

Owner decision (2026-12-23): one rule for the drawings of all screens. A thread mark shows money, time, a state, or a
process, and a flat scene shows a real place or thing. The two kinds have one line, one set of colors, and one motion
curve, and only an event starts the motion. The owner made the choice after an analysis of the country card, while
several screens got new drawings at the same time ([section 9](spec/09-visual-system.md#threads-and-scenes),
[section 10](spec/10-motion-and-feedback.md)).

## 2026-12-24

Owner decision (2026-12-24): the AI analysis row in the root of Settings has a drawn icon in place of the Thinking Orb.
The orb stays the AI mark in each other place ([section 7](spec/07-reports-facts-and-ai-dialogue.md)).

Owner decision (2026-12-24): the Categories report gets a new visualization in place of the share strip of 2026-11-11.
The strip stays in the Categories block of Overview. The report now answers three questions: where the money went, on
which days, and what changed from the earlier period. The owner asked for a richer screen in the thread language and did
not select the form, so the form is a design default until the owner accepts it ([section 5](spec/05-cash-flow-and-chart-language.md),
[section 10](spec/10-motion-and-feedback.md), [requirement](../specs/app-shell.md)). Three forms ran in SwiftUI with the
example book:

- The cloth, selected: one mark shows the total, the categories, the days, and the earlier period, and one touch selects a
  category or moves the end of the period.
- One cumulative line in each row: it shows the earlier period of each category, but each line has its own scale and no
  mark shows the total.
- A grid of days and categories: it shows the days only and repeats the rows.

The threads stay in the ink color, as in the spectrum (2026-12-21). A form with threads in the category colors also ran.

Owner decision (2026-12-24): "Welcome with choice. One screen: own data or example; the life-time form moves to the
end of setup". The first launch opens a welcome, not the example. The owner compared three SwiftUI variants on the
Simulator, in light, in dark, and at the largest text size: a drawn thread, a card with example amounts, and two cards
that describe the choices. The owner selected the thread ([section 12](spec/12-setup-spaces-and-privacy.md),
[requirement](../specs/service-models.md)).

Owner decision (2026-12-24): the example notice and its exit are the first row below the title of each root, and a row
of Settings. This replaces the decision of 2026-12-21, which kept the notice on the Overview root only. The reason of
that decision stays true: the notice is in the content and scrolls with it, so it does not cover a root as the bottom
accessory of the tab bar did ([section 3](spec/03-information-architecture.md)).

Owner decision (2026-12-24): "Move them". The example notice on Planning and Capital on an iPad, and the notice and the
period row of Overview in a wide window, move from the edge of the content to the edge of the title. The other places
had this edge before ([section 3](spec/03-information-architecture.md)).

Owner decision (2026-12-24): the example takes its day from the time when it is made: the latest 24th of a month that
is over. It keeps that day. Before, its day was always 24 September 2026, so the example became older each day. The
owner compared this rule with the exact day on which the example is made, which shows almost no spending at the start
of a month, and with no change ([requirement](../specs/service-models.md)).

The owner selected 15 more category icons, 24 in total: entertainment, clothes, education, children, pets, sport,
gifts, phone, car, coffee, beauty, utilities, repairs, work, and insurance. Six are Lucide icons. Nine are Veyrandi
drawings, because the details of the Lucide icon merge at 20 pt or its object is not clear. The starter income
category has the briefcase in place of the receipt ([section 2](spec/02-native-foundation-and-identity.md#icon-roles),
[iconography](../iconography.md)).

The owner asked for icons for all common expense categories and approved 67 more, 91 in total: home, food, transport,
health, family, leisure, shopping, money, and work. The page of the category editor shows them in these groups. A
comparison of all the icons at 20 pt replaced two drawings before the approval: a warning sign looked like the
question mark of Uncategorized, and a newspaper was too dark. It also proposed two balloons, because one balloon is
near the light bulb; the owner kept one balloon. An audit after that made the two teeth of the key equal, gave the
cloud and the globe the drawings of the Settings rows, and replaced the system picker page, which always opened at the
top, with a page that opens at the selected icon ([section 2](spec/02-native-foundation-and-identity.md#icon-roles),
[iconography](../iconography.md)).

Owner decision (2026-12-23): the renewal calendar explains itself, in place of twelve gray tiles and a legend of five lines. The form is a design default: each month is a ring with a disc for each charge, and the area of a disc follows the amount. The calendar follows the selection, the mode, and the what-if of the radial plan. This replaces the dots of two sizes and the bold month of 2026-10-11 ([chart recipes](chart-recipes.md#subscription-review-and-cost-views-owner-decision-2026-10-11)).

Owner decision (2026-12-24): the first setup is one flow of 11 pages that ends with the life-time questions. The owner
rejected three variants of the old form (a stepped form, one summary card, a chat) with "First setup can have up to 12
screens. But make them stunning and interesting", and accepted the flow of the threads after a native prototype:
"Approve the flow". When the app closes after the account is saved, the remaining questions do not come back
([section 12](spec/12-setup-spaces-and-privacy.md#first-setup), [requirement](../specs/first-setup.md)). This replaces
the full-screen life-time form of 2026-12-22.

Owner decision (2026-12-24): the owner asked for a richer Categories area that matches the rest of the app and does
not look like a default screen. One category has its own page in place of a list of records. The page answers how much,
when, how this compares with the usual level, and what made up the total. Its lead is the gather mark, which a person
can touch ([section 5](spec/05-cash-flow-and-chart-language.md),
[requirement](../specs/native-charts.md), [calculation](../specs/calculation-foundation.md)). The owner did not select
the form. A comparison of two native sketches on the example book selected it. The owner approved the look on
2026-12-25.

## 2026-12-25

Owner decision (2026-12-25): the currency page of the first setup takes three parts of a second currency step that was
made at the same time. Each currency has a rosette of its own, from the three letters of its code; before, USD and CAD
had the same rosette and the same sign. The All currencies row also shows the name of the selection. At an accessibility
text size the name is below the code in the list. The page still selects no currency in advance (rule of 2026-10-04),
and the second account keeps its form ([section 12](spec/12-setup-spaces-and-privacy.md#first-setup)).

Design default (2026-12-25): a row of the setup answers has its value below the title and keeps that line free. With the
value at the end of the title line, the name of a common currency took a second line in 15 of 25 languages on an iPhone
that is 375 points wide, and the answers moved. At an accessibility text size the All currencies row shows only the code,
because the name takes one to three lines there and a selection moved the primary action.

The owner approved one icon family for the rest of the app, after a comparison of the rows before and after in light
and dark. Setup guides have glass threads. The widgets and Review on the Mac have flat symbols. The rows of the
Upcoming widget show the category glyph. The basket and the bus have fewer lines and the height of the other category
icons; the bus stays a side view. One object has one drawing, and one action has one SF Symbol. The commands of the
Add sheet and of the menus keep SF Symbols ([section 2](spec/02-native-foundation-and-identity.md#icon-roles),
[section 16](spec/16-widgets.md), [iconography](../iconography.md)).

The same approval covers the rows of Planning, Connections, Personal facts, batch edit, and What's new: each row has a
glass thread in the label color, in place of a gray system symbol. A new object has a drawing in `row-symbols/`; an
object that is also a category uses the category drawing, so the setup guides are the book and purchases and access is the
shopping bag. The map of Connections and the life line of Personal facts show the drawings of the rows below them. The page
Shortcuts and Siri keeps SF Symbols, because its rows are App Intents.

Owner decision (2026-12-25): the mark of a subscription is the Veyrandi drawing of the current official logo of its
service, and about 300 services get a drawing. The owner saw the app screens with four forms of the mark and answered:
"use our interpretation (in our design) of the current official logos of the services". A service with no drawing keeps
its letter ([section 2](spec/02-native-foundation-and-identity.md#icon-roles), [iconography](../iconography.md#service-marks),
[ADR 0052](../adr/0052-subscriptions.md)).

Owner decision (2026-12-25): the ink and clay palette. The owner found the accent color too generic, not clean, and too
far from the style of iOS 27, and refused a first set of brighter colors as too acid. The owner selected the pigment
direction, asked for a check of the corrections in the app, and then said "Вносить сейчас". The decision has these parts:

- Slate, the default palette, has the label ink for controls. One ink blue, the mark, shows the lit part of a chart or
  a thread mark. The solid is the fill below the white that the system draws. Sage, Stone, and Graphite keep their
  tints ([section 9](spec/09-visual-system.md)).
- The category colors are two families of pigments: warm clay, ochre, and rose, and cold ink blue and teal. This
  replaces the rule of 25° between two category hues; the distance and color-blindness gates stay
  ([requirement](../specs/color-system.md)).
- The page and the card have the system values of iOS, and the light has calmer colors
  ([foundation](overview-visual-foundation.md)).
- Each standalone text action now has the capsule that the owner selected on 2026-10-14. A choice chip has the same
  capsule.

The names of the four palettes stay.

Owner decision (2026-12-25): the marks of the cloth fill its plot. The owner found too much empty space in it. The
plot had space for the days that did not come, for months before the first record, and for the earlier period after the
compared days, and a selected category kept the scale of the total. The plot now covers the counted days, a selected
category has its own scale, and a plain fill shows the difference below the earlier line. A version that kept the other
categories dim behind the selected one was noisy and is not used ([section 5](spec/05-cash-flow-and-chart-language.md)).

Owner decision (2026-12-25): the Mac Settings window has seven native tabs: General, Space, Currencies, Notifications,
iCloud sync, Backup, and Connections. The Settings window uses "space", as iPhone does
([section 17](spec/17-mac.md#settings)).

Owner decision (2026-12-25): in the first account form of the Mac, an empty opening balance counts as 0. The field
shows 0 as its example ([section 17](spec/17-mac.md)).

## 2026-12-26

Owner decision (2026-12-26): separate versions of the app icon for the Debug, beta, and release candidate builds, in the
blueprint style of the examples that the owner sent. The colors, the badge texts, and the outline width are design
defaults. The bright paper is for these builds only; the palette rules of the primary and the alternate icons stay
([section 3](spec/03-information-architecture.md), [requirement](../specs/application-icon.md)).

## 2026-12-29

Owner decision (2026-12-29): a row of the Upcoming widget shows the service mark of its subscription, as the app does.
With masked names the row shows no service ([section 16](spec/16-widgets.md)).

## 2026-12-30

Owner decision (2026-12-30): on Transactions and Analytics, Hide amounts stays the first item of the More menu
and gets no toolbar item. The toolbar item of these roots stays Search and Ask AI, so Add keeps its word on iPhone
(UX audit of 2026-12-16, S15; [section 11](spec/11-iphone-ipad-accessibility-and-localization.md)).

Owner decision (2026-12-30): a new record and Edit use one form. Edit opens the form of Add with the values of the
record, and the Full form method leaves the page of entry methods. The landing of a saved record follows as variant A:
the row settles in its day, only the changed digits of the figures move, and Undo stays in the banner (UX audit of
2026-12-16, IP-22 and section 8.1; [section 6](spec/06-entry-editing-and-review.md)).

Owner decision (2026-12-30): a saved record settles in its place (variant A of three). The row takes its day in the
list with a thin mark for 6 seconds, only the changed digits of the sums move, the Overview column of the day grows,
and an earlier day scrolls into view; Undo stays in the banner. A flying card and an Undo in the row were not chosen
([requirement](../specs/motion-system.md)).
