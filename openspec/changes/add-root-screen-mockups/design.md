# Root-screen mockup approach

## Context

See proposal.md. DESIGN.md owns the owner decisions and design defaults; `docs/iconography.md`
and `docs/typography.md` own the icon and type rules. The feature, journey, domain, insight,
and AI documents own semantics and states. The mockup applies them; it does not decide them.

## Decisions

- Draw the devices from published geometry (iPhone 18 Pro Max 440 x 956 pt with the Dynamic
  Island; iPad Pro 13-inch 1032 x 1376 pt). Scale the whole device with a transform.
- Approximate Liquid Glass with blur, fill, rim, and shadow on bars, toolbar items, sidebar,
  sheets, and menus only. Content stays on solid surfaces (DESIGN.md §2).
- Use measured iOS 27.0 system colors and component metrics where available and label other
  values as estimates in the skill reference. Palette tints are proposals pending rendered
  contrast validation.
- Embed Geist v1.7.2 WOFF2 from the official release (OFL 1.1). Use the system font stack for
  system chrome; embed no Apple font.
- Export SF Symbols outlines from the SF Symbols 27 app font after the owner installed the app
  and accepted its license; inspect every match. Mark the artwork as Apple's, used for a mock-up
  of an app for Apple platforms, not covered by the repository license.
- Use Lucide from the pinned revision with its ISC and MIT notices. Account, service, plan, and
  goal chips extend the category-and-context role; the owner confirms that extension.
- Keep review aids (annotations, stage tags) in a review-only color outside the app palette.
- Keep the vendored HTML skills unchanged; add the project skill `ios-html-mockup` whose rules
  override their visual defaults for Veyrandi screens.
- Use Mobbin MCP for screens and flows and 60fps MCP for motion and interaction references.
  Both are user-scope remote servers with personal accounts, so the repository documents the
  endpoints and the procedure and adds no shared MCP configuration. A pattern needs at least two
  independent products. Proposals name their decision level; owner decisions stay fixed.
- Keep reference-product names, links, and images in `.local-output/design-research/`, as
  DESIGN.md requires. Treat 60fps SwiftUI samples as references that need a license review
  before production use.

## Owner decisions from the reference research

On 2026-10-04 the owner accepted the recommended option of all nine research questions and
asked to record them in DESIGN.md. DESIGN.md marks them "Owner decision (2026-10-04)" in the
owning sections. The mockup applies them where a tier 1 item needs them.

1. Gradients: later the same day the owner removed gradients from the product, which replaces
   this answer. Veyrandi has no gradient element, zone, block, cover, or fill (DESIGN.md §1 and §9).
2. "Soft and spring-like" means a spring with no overshoot for figures, chart marks, layout, and
   sheets; a small bounce only for selection indicators and the goal-reached moment.
3. Hidden mode also hides direction words and the sign of a difference. Typed digits stay visible
   only in the active amount field.
4. Settings scopes: space, person on all spaces, and person in one space (dashboard layout and
   default account).
5. The first launch currency step shows a fixed group of EUR, GEL, RUB, and USD with nothing
   preselected.
6. The work-time fact uses an hours bar labeled as a money comparison.
7. A confirmed save shows the Saved state in the sheet with Done and Add another.
8. Ask AI is a push page with the change preview in a large sheet; Customize on iPhone is the
   ordered list.
9. The Over time selection shows in a fixed readout slot above the plot.

## No gradients

On 2026-10-04 the owner removed gradients as a separate element and as gradient blocks. DESIGN.md
changes the Gradients owner decision, the palette table (solid colors), the cover rule, and the
motion rules. The skills and the feature catalog follow. The mockup removes its gradient zones,
the animated palette layers, and every gradient fill; covers and empty-state artwork use a solid
palette color with a context icon. Hard-edged planned-value stripes, the Liquid Glass chrome
approximation, and the device frame finish are not gradient content and stay.

## Tier 1 improvements

The 33 tier 1 items of the ranked plan (high value, small or medium effort, no owner-decision
change) go into the mockup. DESIGN.md records them as design defaults at its own level of detail;
mockup-only details, such as a review variant, stay in the mockup notes. So that the mockup
does not contradict DESIGN.md, it also shows the accepted owner-decision items on the
work-time fact, the Settings scopes, and the first launch currency group. The mockup shows motion only where it has the interaction, respects
Reduce Motion, and states each motion specification in a review note. Items of the other tiers
stay in the local plan.

## Reference study of 2026-10-05

The owner asked for a study of one open-source iOS expense tracker. Its code is GPL-3.0, so
Veyrandi takes ideas and principles only, never code, assets, or token tables. The report with the
product name and links stays in ignored local output. Five readers studied its source, a
synthesis compared each idea with DESIGN.md and the mockup, and two independent verifiers
checked source fidelity and Veyrandi fit.

The owner accepted the tier 1 items, the recommended answers to twelve questions, and four
principles: neutral-first color, concentric nested corners, a chart language (ink columns on
neutral tracks, a category share strip, an even-pace marker, a trend line with neutral earlier
periods and a tinted current period), and system surfaces. DESIGN.md marks these decisions
"Owner decision (2026-10-05)" and the tier 1 rules "Design default". The system surfaces are
documentation only. The mockup applies the principles, the tier 1 items, and the answers that
change a root screen (planned occurrences, the Payee field, search by amount). The feature
documents for categories, import mapping, search, budget cycles, appearance, and
accessibility record the answers that touch their scope. Tier 2 and tier 3 items stay in the local plan.

A new script in the `ios-html-mockup` skill checks the token set: WCAG contrast for text and
graphics and OKLCH hue distances between identity, status, and palette colors in each
appearance, palette, and contrast setting.

## Reference study of 2026-10-06

The owner asked for a calmer, more native look and for cards that mix text and data. The study
compared the rendered mockup with store screenshots of three calm tracker apps and three owner
images, and used Mobbin and 60fps for patterns and motion. The report with product names stays
in ignored local output. The owner accepted four decisions: the summary sentence card, Over
time as the first Cash flow mode on Overview, one tint hue in both appearances, and Geist only
for hero figures and summary sentences. DESIGN.md marks them "Owner decision (2026-10-06)" and
records the open questions in section 15. `docs/typography.md` and the `ios-build-test` UI
quality reference follow the new type roles. Tasks 7.3 and 7.4 apply the decisions to the
`ios-html-mockup` skill and the mockup through shared helpers (`sumSent`, `sumChip`, a chip fit pass) and
one summary sentence on each affected screen. `VeyrandiTypography` needs its own bounded change.

## Owner answers of 2026-10-06 (second round)

The owner kept the Overview difference as a hero figure, accepted the Block content rule (one
question per block, scope once per screen, explanations in detail), and added story pages to the
product scope. The mockup removes the hero review variant, adds two shared helpers (`blkGo` for a
header route and `infoTip` for an explanation shown in place), applies the rule to the five root
screens, and adds a September story page (screen `story`, part `35-story.js`) with a neutral cover,
five short paragraphs in the summary sentence style, and exact source rows. An independent critic
reviewed the DESIGN.md text and the mockup; the fixes are in the evidence.

## Validation

Render every screen in every direction, state, layout, language, hidden mode, and interactive
variant with a scripted smoke test. Check overflow in a browser at iPhone and iPad sizes with
default and accessibility text sizes. Capture light and dark screenshots and review them
independently. Run the token check and the skill integrity checks, validate this change, and run
the repository gate.

## Limits

The mockup is not native code. It does not prove SwiftUI layout, real Liquid Glass rendering,
VoiceOver output, Dynamic Type behavior in UIKit, or performance. Copy other than DESIGN.md
labels is proposed. Measured values come from one SDK and device generation.
