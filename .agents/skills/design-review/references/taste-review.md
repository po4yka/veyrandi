# Taste review for app screens

Use this review to find generic, default-looking composition in a Veyrandi screen before
it ships. It adds checks that [DESIGN.md](../../../../DESIGN.md) does not state. It does not
replace a DESIGN.md rule. When a check here conflicts with DESIGN.md or the skill, follow
DESIGN.md and report the conflict.

The checks adapt ideas from Taste Skill: Leonxlnx/taste-skill, revision
`d237dd399d57524945c0c81327da5da19f7a468d`, MIT license, Copyright (c) 2026 Leonxlnx.
The sources are `taste-skill`, `redesign-skill`, `imagegen-frontend-mobile`, and `soft-skill`.
Upstream targets web landing pages. Its `taste-skill` section 13 excludes dense product UI and
native mobile. Thus most of its visual rules do not apply. Section D lists them.

Checks A11 to A15 and C5 to C8, the quick tests, and the keep list adapt ideas from App Designer
Pro, a commercial app design skill. No text is copied. Its rules that conflict with DESIGN.md are
in section D.

The screen swap in C8, the no-findings rule of the Audit and Preserve modes, the measured tells,
and the copy rules of `tools/screen_text_lint.py` adapt ideas from unslop: heydamir/unslop by
Damir Sokolovsky, revision `a6f121eee5f29c2f74976b75456feae8b66afb3a`, CC BY 4.0, changed. The
tell classes and the admission rule adapt `expo-design-system/references/native-slop.md` from
expo/skills, revision `a9e5bd3fa00b4e61f632e43f85da73aee1942582`, MIT license, Copyright (c)
650 Industries, Inc. The mechanical count before a render adapts Appllama/appllama-skills,
revision `dd5caaec3d5d50ad7fc0324da238119c6b7c3707`, MIT license, Copyright (c) 2026 Antmind
Ventures Private Limited. No text is copied.

## Before you build

1. **Design read.** Write one line in the review notes or the `evidence.md` of the change:
   `Design read: <screen or flow> for <the person's task>; mode <New | Preserve | Overhaul |
   Audit>; main question <the question the screen answers>; refuses <the category parts from
   the Category test>.`
2. **Mode.** New makes a screen that does not exist yet. Preserve changes only the requested
   element and keeps all other structure. Overhaul needs an owner request and a list of the
   owner decisions that stay fixed. Audit is a review with no change; it runs sections A to C
   on every state in scope. When an Audit or a Preserve review finds no section A to C finding,
   say so. Offer at most two or three refinements, each with its exact value. Do not change a
   good screen only to make it different.
   - **Keep list for an Overhaul.** Before the change, list each feature, figure, state, route,
     and useful string of the current screen. Mark each one keep, drop, or owner question. The
     keep list is a contract: the new screen keeps each "keep" item, and each "drop" item needs
     an owner answer. Put the current and the new screen side by side in the evidence.
     Start the Overhaul with the three-problem diagnosis of
     [design reference research](design-research.md#procedure).
3. **Audit first.** Before you change an existing screen, run sections A to C on the
   affected screens and record the findings. Fix in this order: broken meaning, composition,
   consistency, copy, polish.
4. **Do not change these without an owner request.** Tab names and order, owner decisions in
   DESIGN.md, accessibility identifiers, the labels that tests read, fixture values that tests
   read, and route structure. Record each change in the evidence.

## A. Composition

"Hero weight" means the Hero amount style of DESIGN.md section 2 at any size. The
summary sentence card is below the hero and is not a second focal point (DESIGN.md section 2).
The Over time readout of DESIGN.md section 5 (owner decision 2026-10-11) is a known exception
to A2 and A3; do not report it again. A "capsule" is a small rounded shape with text or a
symbol that is not a button.

| Check | Finding when | Tell |
| --- | --- | --- |
| A1 Product reason | A block, tile, chip, badge, or chart does not answer a question from the DESIGN.md section that owns the surface: the section 4 block table for blocks, a dated section 5 to 8 decision for pushed pages, or the screen's owner document. | |
| A2 One focal point | The first viewport has more than one element with hero weight. | `multiple-hero` |
| A3 Repeated figure | One state of a screen shows the same figure in two content blocks. A header chevron does not exempt a block. Only a navigation row whose sole job is a route is exempt. | |
| A4 Card wall | Three or more equal cards or tiles show values with the same fields, and DESIGN.md does not name them as tiles. A row list shows the same fields with less space. | `card-wall` |
| A5 Ornament | A capsule, badge, tag, status dot, or decorative symbol does not change the meaning, or a row has more than one capsule. Color without a text or symbol equivalent is also a finding. | |
| A6 Dead control | A visible toggle, segmented control, chevron, or button has no result and no stated unavailable state. | |
| A7 Ornamental chart | A chart or sparkline has no fixture data source or no question, or it uses a chart form that DESIGN.md sections 4 and 5 do not name. | |
| A8 Invented precision | A figure has no fixture source, or a percent does not follow the precision decision in DESIGN.md section 4. Report a percent that no rule covers as an owner question. | |
| A9 Empty fill | A card or zone is taller than its content plus its padding, or a block has a fixed height. Content sets block height (DESIGN.md section 4). | |
| A10 Small target | A custom control on the screen has a hit region smaller than 44 × 44 pt without a stated reason, or adjacent hit regions overlap. A smaller glyph keeps the 44 pt region. The rule and Apple's 28 × 28 pt minimum are in [ios-accessibility](../../ios-accessibility/SKILL.md). | |
| A11 Greeting | A header greets the person ("Good morning", a first name) instead of naming the screen, the period, the space, or the fact. | |
| A12 Dashboard reflex | A screen that DESIGN.md section 4 does not define as the modular dashboard uses the dashboard pattern: a hero figure card, a grid of stat tiles, then a Recent list. Or a row of three equal value-over-label columns sits under a hero only to fill space. The person's main task on that screen does not get the first viewport. | |
| A13 Chip on every row | Each row in a list has a tinted icon chip that adds no meaning: the same chip on every row, or a glyph that repeats the row label. Category and context icons that DESIGN.md section 2 assigns are not findings. | `repeated-row-chip` |
| A14 Even rhythm | All gaps inside and between groups are equal, so nothing groups; or the space above a heading is not larger than the space below it. Use the DESIGN.md section 9 spacing steps: small inside a group, larger between groups. | `off-scale-gap`, `group-gap-inversion`, T7 |
| A15 Stranger test | A person who did not read the design notes cannot say what an element is for: a mark, letter, symbol, or shape with no label, no data, and no standard meaning. Remove it or give it data. | |

## Measured tells

A tell is a symptom that a script measures. The rule stays with its owner in the table; the tell
only points at it. A clean result is not a pass for a tell that the script did not reach. Add a
tell only after the same failure appears in two Veyrandi screens or review rounds, and keep the list near 20 entries.

- **gate:** the native design rules of `.swiftlint.yml` measure these in the Swift sources of
  `App`, `Sources/VeyrandiUI`, and `Widgets`. Run `./tools/lint.sh`; it exits 1 on a problem
  (`tools/check.sh` runs it too). A use that DESIGN.md accepts has a
  `swiftlint:disable:next <rule>` comment and a reason next to it
  ([docs/code-quality.md](../../../../docs/code-quality.md#native-design-rules)).
- **advisory:** no script measures these. Check each one on a preview, a snapshot, or a Simulator
  screenshot, then report it under its check.

| Tell | Symptom | Owner | Class |
| --- | --- | --- | --- |
| T1 gradient | A SwiftUI gradient (`native_gradient`) outside `Sources/VeyrandiUI/DesignSystem`. An alpha mask directly in `.mask` is accepted. The light and the fills of the [Lumen foundation](../../../../docs/design/overview-visual-foundation.md) are not findings. | DESIGN.md section 9 | gate |
| T2 glow | Any shadow (`native_shadow`) outside the design system. Only the sticker tile has one; system glass, the lit edge of a veil, and the Lumen card depth are not findings. | DESIGN.md section 9; section D | gate |
| T3 surface-material | `.glassEffect(` or a system material fill in a screen (`native_surface_material`). Content uses the veil and a floating element uses the glass of the design system. | [DESIGN.md section 9](../../../../docs/design/spec/09-visual-system.md#surfaces-glass-and-light); check S16 | gate |
| T5 infinite-animation | An animation that repeats forever (`native_repeat_forever`). A loop that a workflow state starts and stops is accepted. The aurora of the Lumen foundation is the one decorative loop. | DESIGN.md section 10 | gate |
| T7 off-scale-spacing | A `.padding(` value that is not a spacing step (`native_spacing_scale`). | DESIGN.md section 9 | gate |
| T18 zero-reduced-motion | Reduce Motion removes every transition, but the Reduced token is a 0.1 s crossfade. | DESIGN.md section 10 | advisory, until the owner decides |
| `off-scale-gap` | A measured gap between siblings that is not a spacing step. | A14; DESIGN.md section 9 | advisory |
| `group-gap-inversion` | The space above a heading is not larger than the space below it. | A14 | advisory |
| `non-concentric` | A nested corner is not the outer radius minus the inset. | DESIGN.md section 9 | advisory |
| `card-in-card` | A surface holds a surface at least half as wide. | Section D, nested cards | advisory |
| `multiple-hero` | Two hero figures in the frame. | A2 | advisory |
| `repeated-row-chip` | The same chip on four or more rows. | A13 | advisory |
| `card-wall` | Three or more equal surfaces with the same fields. | A4 | advisory |
| `tint-spread` | More than two elements in the tint outside controls. | DESIGN.md section 9, tint | advisory |

## B. Consistency across the set

The screens of the app show one product. Compare the changed screen with the other screens
that show the same component.

- **B1 Same meaning, same component.** A row, sheet shell, menu, chip, chart form, status
  banner, or empty state looks and works the same on each screen. A difference is a finding
  unless DESIGN.md or the OpenSpec change records it as a proposal. A proposal that differs
  from DESIGN.md stays out of the shipped screen; on the shipped screen it is a finding.
- **B2 Same symbol, same copy.** One command uses one SF Symbol and one label on all screens.
- **B3 Flow logic.** Each pushed page or sheet has an entry point, a back or close path, and a
  next step. A dead end is a finding. So is a break of the
  [navigation contract](../../../../docs/design/spec/03-information-architecture.md#navigation-contract):
  a wrong presentation, a Back that returns past a one-way step, or a Back that is blocked
  in a third case.
- **B4 Varied by task.** Two screens with different tasks use different layouts. For example,
  a detail page that shows the same rows and order as its list is a finding. The component
  family stays the same.

## C. Content and copy

- **C1 Realistic data.** Synthetic names are varied and plausible. Do not use Lorem ipsum,
  Acme, John Doe, Test, or Foo. Amounts come from the fixture as exact decimal strings. Not all
  amounts are round values. When a list shows item states, its default state mixes them:
  some done, one new, and one late when that state exists. Each failure state has its own
  preview or fixture.
- **C2 Plain words.** Do not use marketing words: elevate, seamless, unleash, next-gen,
  game-changer, smarter, effortless, supercharge, delve. Do not use "Oops". A command word such
  as "Unlock with Face ID" is correct.
- **C3 Useful messages.** An error states what happened and the next action.
- **C4 Read the strings.** In an Audit, read every string. Otherwise, read each changed visible
  string in EN, and in RU when copy or locale behavior matters. Look for broken grammar, joined
  translations, and review or debug text on the screen.
- **C5 Generated sentence shapes.** Find these shapes in EN and RU: "Not just X, it's Y" or "more
  than X"; a slogan of three short parts ("Plan. Track. Save."); a rhetorical question in a
  heading or an empty state; praise such as "Great job" or "You've got this"; a welcome line
  in place of the first action; a category noun ("Wellness", "Experience") where a specific
  fact fits ("You spent most on Fridays"). A name that DESIGN.md assigns, such as the Insights
  block, is not a finding.
- **C6 System text.** App text has no exclamation marks and no emoji. English text uses
  sentence case and no em dash; Russian text keeps its dash (DESIGN.md section 2). A name
  that a person typed is user content and keeps its form.
- **C7 Word budget.** Short surfaces state one thing. Except for the status banner, these
  limits are proposed by this review, not DESIGN.md rules: report a breach as Minor, and
  DESIGN.md wins when it decides otherwise.
  - An empty state has one sentence and its action in place, about 15 words.
  - A setup step has a title of up to 7 words, one support line of up to 15 words, and a button
    of 1 to 4 words.
  - A status banner has a title of two or three words and one action (DESIGN.md section 2).
  - A button names the result with a verb: "Save record", not "Continue", when it changes data.
  - One commit intent keeps one label across a flow: not "Get started" on one step and "Start
    now" on the next.
  - On a setup step, an empty state, a banner, or a control surface, a paragraph of more than
    three lines at the default text size means the UI is unclear. AI dialogue, stories, and
    explanation pages are not limited.
  RU text can be about 30 % longer; the budget counts the meaning, not the characters.
- **C8 Three sentence tests.** For each new or changed sentence: (1) Friend: would a person
  say it aloud to a friend? (2) Swap: put the name of another finance app in place of
  Veyrandi. If the sentence stays true, it says nothing about this screen. (3) Proof: point at
  the element that makes the sentence true. A sentence that fails a test is a finding. Run the
  Swap on the whole screen too: put another finance app's name and data in place of Veyrandi's.
  If the screen still fits, strengthen its copy or an existing signature move; never add
  decoration.

## Quick tests

Run these on each changed screen after sections A to C. Record each result in one line.

- **Squint.** Blur the screenshot. One element draws the eye first, and it is the element
  that answers the main question of the design read.
- **Category.** Cover the app name. Name the default look of finance apps: a near-black ground
  with one neon accent, a greeting, a balance hero, one highlighted bar, equal category tiles,
  and a Recent list. Write which parts the screen refuses. Structure that DESIGN.md decides,
  such as the account hero figure (section 2) and the Overview tiles (section 4), is not a
  finding. Report other category-average parts as section A findings with the severity rules
  in the report.
- **Specificity.** Point at a color, size, gap, or word. Name the DESIGN.md rule or the
  content reason for it. A value with no reason is a default: check it.
- **Subtraction.** Remove one element in your head. If the screen is not worse, propose to
  remove it.
- **Stranger.** Check A15 on the full screen.

## D. Upstream rules that do not apply

| Upstream rule | Veyrandi owner | Reason |
| --- | --- | --- |
| Gradients, grain, noise, ambient blobs, mesh, tinted shadows | DESIGN.md sections 1 and 9 | A screen draws no gradient, and color is neutral first. The one light is the aurora of the Lumen foundation, which only the design system draws. |
| Lucide is discouraged or banned; use Phosphor, Tabler, or Radix | DESIGN.md section 2, icon roles | SF Symbols are for commands. Lucide is for categories and contexts. |
| Display or serif headings; one brand font everywhere | DESIGN.md section 2, typography | Geist is for hero figures and summary sentences only. All other text uses the system font. |
| Do not compare values with filled tracks | DESIGN.md section 5 | Neutral tracks and the even-pace marker on budget bars are decided. |
| One accent color for all content | DESIGN.md section 9 | The tint marks controls. Category, income, error, and warning colors mark content. |
| Hover lift, press scale, magnetic buttons, nested double-bezel cards, scroll reveals | DESIGN.md section 10 and native controls | App screens use native control feedback and the motion rules. |
| Placeholder photos, CDN scripts, GSAP, Tailwind, React | DESIGN.md section 1 | SwiftUI is the only design source. |
| Web Liquid Glass snippet | DESIGN.md section 9 | Use the system Liquid Glass of SwiftUI. |
| Dials, hero rules, bento, logo walls, marquees, footers, 404, cookie banner | Upstream scope | These are landing-page rules. |
| Generated reference images | [Design research](design-research.md) | References come from the design reference research. |
| Lit gradients, "aura" cards, soft pillow shadows on cards, glossy badges | DESIGN.md sections 1 and 9 | A screen adds no gradient, glow, or shadow. The veil with its lit edge is the one card surface, and the restrained sticker tile is the only shadow. |
| A glass tile in a glass card; a pool of colored light in a selected tab or control; a floating tab bar built by hand | DESIGN.md sections 3 and 9 | Glass is not a content surface, and a veil holds no second veil. A control and a text row draw no glow; the light stays behind the page. The tab bar is the system one. |
| A smooth curve or a row of bars with no axis, no value, and no readout | DESIGN.md section 5 | A chart states its values. A selection shows the day and the amount as text. |
| Faint secondary text on a bright part of a translucent card | DESIGN.md section 9, contrast | Text keeps 4.5:1 above the strongest aurora mix, and 7:1 with Increase Contrast. A dark reference image does not prove the floor. |
| A photo, character, or illustration on each core screen | DESIGN.md section 9 | Veyrandi is neutral first. Color marks categories, statuses, controls, and covers. |
| Three directions that differ in ground, type family, and accent hue | DESIGN.md sections 2 and 9 | The visual system is decided. Directions differ in structure only, where DESIGN.md leaves it open. |
| Android, Material, and cross-platform pairs | `AGENTS.md` | The first release is iPhone and iPad. |
| A history of looks used by earlier apps | Scope | Veyrandi is one product with one visual system. |
| Recorded reels of web prototypes and launch stages | [Motion design](../../ios-motion-design/SKILL.md) | Record native motion in the Simulator. |

## Report

Give each finding a severity, the screen and state, the element, the check ID, the evidence,
and a proposed fix. Use these severities:

- **Blocker:** the finding breaks an owner decision or a financial meaning.
- **Major:** a person can misread a figure or a command, or a section A or B finding changes
  the composition of a root screen or a primary flow.
- **Minor:** all other findings, for example a single ornament or a label drift.

A2, A9, A10, and other layout checks need a render: a preview, a snapshot, or a Simulator
screenshot ([axe](../../axe/SKILL.md)). When no render can run, report them as "pending render" with
the source evidence, and do not assign a severity.

Keep three evidence types apart: source findings (from the code), preview findings (from a
SwiftUI preview or a snapshot), and render findings (from the app on the Simulator).
Write "No findings" for a section that you ran and that found nothing. Name a section that you
did not run.

For a new screen or flow, an Overhaul, or a change to a root screen, the author does not grade the result alone.
Use the independent critic in [critique](critique.md).
