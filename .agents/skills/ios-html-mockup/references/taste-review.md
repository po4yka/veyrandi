# Taste review for app screens

Use this review to find generic, default-looking composition in a Veyrandi mockup before
handoff. It adds checks that [DESIGN.md](../../../../DESIGN.md) does not state. It does not
replace a DESIGN.md rule. When a check here conflicts with DESIGN.md or the skill, follow
DESIGN.md and report the conflict.

The checks adapt ideas from Taste Skill: Leonxlnx/taste-skill, revision
`d237dd399d57524945c0c81327da5da19f7a468d`, MIT license, Copyright (c) 2026 Leonxlnx.
The sources are `taste-skill`, `redesign-skill`, `imagegen-frontend-mobile`, and `soft-skill`.
Upstream targets web landing pages. Its `taste-skill` section 13 excludes dense product UI and
native mobile. Thus most of its visual rules do not apply. Section D lists them.

## Before you build

1. **Design read.** Write one line in the handoff or the review notes:
   `Design read: <screen or flow> for <the person's task>; mode <New | Preserve | Overhaul |
   Audit>; main question <the question the screen answers>.`
2. **Mode.** New makes a screen that has no mockup. Preserve changes only the requested
   element and keeps all other structure. Overhaul needs an owner request and a list of the
   owner decisions that stay fixed. Audit is a review with no change; it runs sections A to C
   on every state in scope.
3. **Audit first.** Before you change an existing artifact, run sections A to C on the
   affected screens and record the findings. Fix in this order: broken meaning, composition,
   consistency, copy, polish.
4. **Do not change these without an owner request.** Tab names and order, owner decisions in
   DESIGN.md, address keys, `data-action` names, the labels that tests read, fixture values
   that tests or other artifacts read, and route structure. Record each change in the handoff.

## A. Composition

"Hero weight" means the Hero amount style of the [visual system](visual-system.md) at any size. The
summary sentence card is below the hero and is not a second focal point (DESIGN.md section 2).
The Over time readout of DESIGN.md section 5 (owner decision 2026-10-11) is a known exception
to A2 and A3; do not report it again. A "capsule" is a small rounded shape with text or a
symbol that is not a button.

| Check | Finding when |
| --- | --- |
| A1 Product reason | A block, tile, chip, badge, or chart does not answer a question from the DESIGN.md section that owns the surface: the section 4 block table for blocks, a dated section 5 to 8 decision for pushed pages, or the screen's owner document. |
| A2 One focal point | The first viewport has more than one element with hero weight. |
| A3 Repeated figure | One state of a screen shows the same figure in two content blocks. A header chevron does not exempt a block. Only a navigation row whose sole job is a route is exempt. |
| A4 Card wall | Three or more equal cards or tiles show values with the same fields, and DESIGN.md does not name them as tiles. A row list shows the same fields with less space. |
| A5 Ornament | A capsule, badge, tag, status dot, or decorative symbol does not change the meaning, or a row has more than one capsule. Color without a text or symbol equivalent is also a finding. |
| A6 Dead control | A visible toggle, segmented control, chevron, or button has no result and no stated unavailable state. |
| A7 Ornamental chart | A chart or sparkline has no fixture data source or no question, or it uses a chart form that DESIGN.md sections 4 and 5 do not name. |
| A8 Invented precision | A figure has no fixture source, or a percent does not follow the precision decision in DESIGN.md section 4. Report a percent that no rule covers as an owner question. |
| A9 Empty fill | A card or zone is taller than its content plus its padding, or a block has a fixed height. Content sets block height (DESIGN.md section 4). |
| A10 Small target | A custom control in the artifact has a hit region smaller than 44 × 44 pt without a stated reason, or adjacent hit regions overlap. A smaller glyph keeps the 44 pt region. The rule and Apple's 28 × 28 pt minimum are in [ios-accessibility](../../ios-accessibility/SKILL.md). |

## B. Consistency across the set

The mockups in `docs/design/mockups/` show one product. Compare the changed screen with the
other artifacts that show the same component.

- **B1 Same meaning, same component.** A row, sheet shell, menu, chip, chart form, status
  banner, or empty state looks and works the same in each artifact. A difference is a finding
  unless the handoff records it as a proposal. A proposal that differs from DESIGN.md stays
  behind a review key or shows a review-layer marker next to the element; in the default state
  it is a finding.
- **B2 Same symbol, same copy.** One command uses one SF Symbol and one label in all artifacts.
- **B3 Flow logic.** Each pushed page or sheet has an entry point, a back or close path, and a
  next step. A dead end is a finding.
- **B4 Varied by task.** Two screens with different tasks use different layouts. For example,
  a detail page that shows the same rows and order as its list is a finding. The component
  family stays the same.

## C. Content and copy

- **C1 Realistic data.** Synthetic names are varied and plausible. Do not use Lorem ipsum,
  Acme, John Doe, Test, or Foo. Amounts come from the fixture as exact decimal strings. Not all
  amounts are round values.
- **C2 Plain words.** Do not use marketing words: elevate, seamless, unleash, next-gen,
  game-changer, smarter, effortless, supercharge, delve. Do not use "Oops". A command word such
  as "Unlock with Face ID" is correct.
- **C3 Useful messages.** An error states what happened and the next action.
- **C4 Read the strings.** In an Audit, read every string. Otherwise, read each changed visible
  string in EN, and in RU when copy or locale behavior matters. Look for broken grammar, joined
  translations, and review text in the app layer.

## D. Upstream rules that do not apply

| Upstream rule | Veyrandi owner | Reason |
| --- | --- | --- |
| Gradients, grain, noise, ambient blobs, mesh, tinted shadows | DESIGN.md sections 1 and 9 | The owner decided: no gradient, and neutral color first. |
| Lucide is discouraged or banned; use Phosphor, Tabler, or Radix | DESIGN.md section 2, icon roles | SF Symbols are for commands. Lucide is for categories and contexts. |
| Display or serif headings; one brand font everywhere | DESIGN.md section 2, typography | Geist is for hero figures and summary sentences only. All other text uses the system font. |
| Do not compare values with filled tracks | DESIGN.md section 5 | Neutral tracks and the even-pace marker on budget bars are decided. |
| One accent color for all content | DESIGN.md section 9 | The tint marks controls. Category, income, error, and warning colors mark content. |
| Hover lift, press scale, magnetic buttons, nested double-bezel cards, scroll reveals | DESIGN.md section 10 and native controls | App screens use native control feedback and the motion rules. |
| Placeholder photos, CDN scripts, GSAP, Tailwind, React | `docs/design/AGENTS.md` | Each artifact is self-contained and works from a `file:` URL. |
| Web Liquid Glass snippet | [Visual system](visual-system.md) | Use the measured chrome values. |
| Dials, hero rules, bento, logo walls, marquees, footers, 404, cookie banner | Upstream scope | These are landing-page rules. |
| No em dash | DESIGN.md section 4, summary sentence localization | Russian sentences use a dash. DESIGN.md has no EN rule. Ask the owner before you add one. |
| Title Case or sentence case rules for EN | DESIGN.md section 2, copy | DESIGN.md sets sentence case for RU only. Ask the owner before you add an EN rule. |
| Generated reference images | [Design research](design-research.md) | References come from the Mobbin and 60fps research. |

## Report

Give each finding a severity, the screen and state, the element, the check ID, the evidence,
and a proposed fix. Use these severities:

- **Blocker:** the finding breaks an owner decision or a financial meaning.
- **Major:** a person can misread a figure or a command, or a section A or B finding changes
  the composition of a root screen or a primary flow.
- **Minor:** all other findings, for example a single ornament or a label drift.

A2, A9, A10, and other layout checks need a render. [Render check](render-check.md) gives the
procedure and an audit script. When no render can run, report them as "pending render" with
the source evidence, and do not assign a severity.

Keep three evidence types apart: source findings (from the code), template findings (generated
text from `tools/tests/mockup_runtime.cjs`, without layout), and render findings (from an
observed render).
Write "No findings" for a section that you ran and that found nothing. Name a section that you
did not run.
