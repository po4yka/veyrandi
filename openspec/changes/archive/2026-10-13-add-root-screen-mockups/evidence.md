> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Evidence

Dates: 2026-10-04 to 2026-10-06. Branch: `main`. The owner committed the earlier rounds in
`b7bbde9`; the reference-study round of 2026-10-05 and 2026-10-06 is on top of `ba3c3c2`. Other
contributors committed Swift, CI, and skill work in the same checkout during this change; this
change does not touch Swift sources, the package manifest, `project.yml`, or the Xcode project.

## TDD applicability

Production TDD does not apply. The change adds a design artifact, agent guidance, and design
documentation. It adds no Swift source, test target, Xcode graph change, dependency, schema, or
runtime behavior. The checks below verify the artifact and the guidance.

## Mockup checks (second round of 2026-10-06, task group 8)

`docs/design/mockups/root-screens.html`, 2,596,455 bytes, SHA-256
`5a849b8aa85083486174400b3f99b1824201efeb7b857aec1fddecd064b4ec57`.

| Check | Command or method | Result |
| --- | --- | --- |
| Build | `build.py` | `syntax ok` |
| Render smoke test | `node smoke.js` at the default size, `DT=AX5`, and `DT=xxxL` | `renders: 77232, problems: 0` at each size |
| Token check | `token-matrix.py` on the built file | Exit 0, no contrast failure; 21 advisory warnings, as in the first round |
| Sweep | Chrome DevTools script: Overview A and B, Transactions A to C, Planning A to C, Capital A and B, Analytics A to C, story, trip page, insight detail; iPhone L, AX3, and AX5, iPad portrait and landscape L and AX5; EN and RU; amounts shown and hidden; dark on iPhone L | 512 renders, 288 summary sentences: no page overflow, no card, sentence, header button, or Info note outside the app (content of horizontal scrollers excluded), no split capsule, no chip in a hidden sentence, at most one summary sentence per screen outside the story page, no `undefined` or `NaN` text |
| Text audits | Reference-product names, research links, the earlier product name, new gradient syntax, app text exclamation marks, a share action on the story page | None; gradient syntax unchanged (6) |
| Screens | Before and after shots of each root screen (light, dark, hidden, RU AX3), Info notes open, Overview with Cash flow hidden, the story page (light, dark, RU AX3, hidden, partial, empty, error) | Inspected |
| Review | Independent critic: DESIGN.md text and the mockup | No blocking finding. Fixed: a §4 example that repeated a hero value, a palette cover on a non-context story (now neutral), the Overview scope owner (the first visible block carries it), two identical chevrons in the Cash flow header (the title is now the route), the removed "Dated after today" row chip (restored), converted amounts on the secondary line on every screen, a misplaced Info sentence in Planning, "Net worth is not spending money." visible again, story RU copy, year review out of the story scope, and three §4 and §7 clarifications |

## Mockup checks (round of 2026-10-06, tasks 7.3 and 7.4)

`docs/design/mockups/root-screens.html`, 2,522,604 bytes, SHA-256
`9e6f41ef1a69668d4c0c2aae208876f5898a4e31c27d94007e36e828fe3dec1f`.

The parts of the earlier build came from a local working folder. A rebuild from them, after the
product rename, was identical to the tracked file before any change. The parts now stay in ignored
local output (`.local-output/root-screens-src/`).

| Check | Command or method | Result |
| --- | --- | --- |
| Build | `build.py` | `syntax ok` |
| Render smoke test | `node smoke.js` at the default size, `DT=AX5`, and `DT=xxxL` | `renders: 76224, problems: 0` at each size |
| Token check | `token-matrix.py` on the built file | Exit 0, no contrast failure; 21 advisory warnings (dark tints on elevated dark surfaces and in selected chips, warning-color pairs, category hue distances) |
| Summary sentence sweep | Chrome DevTools script: Overview A and B, Planning A and B, Capital A and B, trip page, insight detail, Analytics; iPhone L, AX3, and AX5, iPad portrait and landscape L and AX5; EN and RU; amounts shown and hidden | 252 renders, 168 sentences (34 capsule chips, 8 glyph-form chips): no sentence or chip outside its card, no split capsule, no page overflow, at most one sentence per screen, no chip in a hidden sentence |
| Text audits | Search for reference-product names, Mobbin or 60fps links, the earlier product name, new gradient syntax, and app text exclamation marks | None; gradient syntax unchanged (6, all from the earlier round) |
| Screens | EN light, dark, and hidden; RU AX3; RU AX5 for the trip page | Inspected: Overview (both review variants), Planning, Capital, trip page, insight detail, Analytics |
| Review | Independent critic: owner decisions, copy, notes and markers, screenshots, skill text | Accept with reservations. Fixed: four amounts in the Sentence only variant, the hero default that anticipated the open question, stale notes, a missing marker, a note example, copy in EN and RU, a heading for the insight detail, and two overstated reference lines. Not changed: hidden subjects that are names use the label color (DESIGN.md §4 allows it); last-resort hyphenation of a long RU word at AX5; no smoke variant forces the Overview deficit sentence or a Capital fall outside the history example |

## Mockup checks (first final file)

`docs/design/mockups/root-screens.html`, 2,491,536 bytes, SHA-256
`366e6435406d845e0b5c149a13edd85a7029bd6c28d391b95576ad662b20fbea`.

| Check | Command or method | Result |
| --- | --- | --- |
| Build | `build.py` assembles the parts, embeds Geist and the icon outlines, and syntax-checks the script with Node | `syntax ok` |
| Render smoke test | `node smoke.js`: every screen, direction, state, layout, language, hidden mode, and interface variant; fails on errors, `undefined`, `NaN`, unbalanced markup, and dead routes | `renders: 75792, problems: 0` at the default size, at `DT=AX5`, and at `DT=xxxL` |
| Token check | `python3 .agents/skills/ios-html-mockup/scripts/token-matrix.py` on the built file | Exit 0, no contrast failure; 5 advisory warnings (hue distance of groceries, housing, and travel to some palette tints; unused tokens) |
| Element overflow | Chrome DevTools script: 14 screens, iPhone, iPad portrait, and iPad landscape, Dynamic Type L, xxxL, AX3, and AX5, EN and RU, amounts shown and hidden | 672 renders, 0 elements outside the app frame (content of horizontal chip scrollers excluded), 0 `undefined` or `NaN` text |
| Items past their control | Final QA sweep at L, xxxL, AX3, and AX5, EN and RU | No overlap. Cosmetic: a calendar day net 4 pt into the cell gap, Upcoming amounts 2 to 9 pt into the gap before the actions button at RU xxxL, and review-only markers on one gated row |
| Word breaks | DOM check of every status chip and tag on the root screens at L to AX5, EN and RU | 0 breaks inside a word that fits its chip, after the large-text chip rule; 8 last-resort breaks of words wider than the whole chip |
| No gradients | Search of the built file for gradient syntax | 6 matches: the planned-value stripes and the scroll edge masks of the Liquid Glass chrome approximation, each with a comment |
| Text audits | Search for reference-product names, Mobbin or 60fps links, scratch file names, item codes, and wireframe wording; app text exclamation marks | None |
| Network | Search of the built file for external `src`, `href`, `url()`, `@import`, and fetch calls | None; the only URL is in the Geist license notice |

## Review rounds

| Round | Scope | Result |
| --- | --- | --- |
| Visual QA | Screenshot review per screen group, then a fixer per module | 18 medium findings fixed; no high findings |
| Tier 1 | 33 accepted research items: a shared layer, then six modules, each with an independent reviewer | All items done; reviewers fixed the remaining gaps; no item left missing |
| No gradients and DESIGN.md sync | Gradient removal, wireframe leftovers, DESIGN.md review refinements, shared requests | Gradients removed; Monday weeks reconcile with the ledger; hidden-mode sign words neutral |
| Defect fixes | Add sheet dismissal, saved-record keys, August data reconciliation, cross-tab route, owner items on the work-time fact, Settings scopes, and the currency group | All items done and reviewed |
| Last fixes | Large-text word breaks, AX5 overflow, one shared hours bar, August record edit, Settings scope order | All items done; an independent reviewer fixed 11 more large-text defects |
| Reference study | Shared layer, then six modules with an independent reviewer each, then a final QA agent | All items done or not applicable; reviewers fixed the remaining gaps; QA applied 12 shared requests and 4 fixes |
| Parent check | Chips at large text, the AI send glyph at AX5, the earlier-period line contrast, a stale comment | Fixed and rechecked |

## Guidance checks

| Check | Command | Result |
| --- | --- | --- |
| Skill integrity and lock | `python3 tools/verify-skills.py` | `Verified 23 skills, licenses, resources, and discovery link.` |
| Change validation | `./tools/openspec.sh validate add-root-screen-mockups --strict` | `Change 'add-root-screen-mockups' is valid` |
| Repository gate | `./tools/check.sh` | Exit 0 on 2026-10-06: tool tests (28, including the token check tests), project, skills, privacy manifest, lint, and `swift test` (475 tests in 129 suites, and the other test runs) pass |

On 2026-10-04 the gate stopped at `tools/verify-project.py` with a stale Xcode project. A pristine
worktree of `1942b54` showed the same stop without this change. The later Swift commits of the
other contributor resolved it; this change did not touch the project.

## Documentation checks

- DESIGN.md: an independent review of the owner decisions and design defaults found no critical
  problem; all major and minor findings were fixed or marked as open contract work (default
  account per person, category order, even-pace basis, structured AI amounts). A second review
  confirmed the fixes.
- No-gradients decision: DESIGN.md §1, §9, and §10; the `ios-html-mockup`, `ios-motion-design`,
  and `ios-motion-review` skills; F-080 and the feature coverage map. The skill lock is updated.
- Reference-study decisions: an independent critic reviewed DESIGN.md, six feature documents,
  the skill, and this change twice. The first review found 8 major findings (tier 3 detail in
  §3, a selection rule that contradicted the 2026-10-04 Over time rule, a low-contrast currency
  color, neutral-first wording, income-category color, future periods, the month-start range,
  stale skill values). All were fixed; the second review accepted the result with minor
  reservations, which were then fixed.

## Removed artifacts of the first grayscale wireframe

The rejected grayscale wireframe and its working files (old part versions, backups, screenshots,
crops, early QA builds, Chrome profiles, the low-fidelity brief, its critique, and its contract)
were deleted from the session's scratch area. The repository never tracked them, and no artifact
of it was published. The module rules that still apply moved into the mockup contract.

## Assets and licenses

- Geist v1.7.2 WOFF2, SIL Open Font License 1.1; the notice is in the page source and the
  credits panel.
- Lucide icons from revision `500620a2e8123f8d1db191538886dc0c223f69a9`, ISC and MIT notices.
- SF Symbols outlines exported from the SF Symbols app font after the owner installed the app
  and accepted Apple's license. The page marks them as Apple artwork for a mock-up of an app for
  Apple platforms, not covered by the repository license.
- Device frames are drawn from published geometry; no Apple bezel image is used.

## Design reference research

| Lane | Scope | Volume | Verification |
| --- | --- | --- | --- |
| Mobbin MCP | Six areas: Overview, Transactions, Planning, Capital, Analytics, chrome and surfaces | 85 screen and flow queries, 58 proposals | One adversarial verifier per area: 2 kept, 44 revised, 12 rejected |
| 60fps MCP | Five motion themes: dashboard, charts and AI, entry, Capital and Planning, chrome | 51 searches, 40 shots, 25 motion breakdowns, no code samples | One adversarial verifier per theme: 1 kept, 30 revised, 6 rejected |
| Synthesis | Merge, rank, and owner questions | 57 ranked items from 77 surviving proposals; 9 owner questions | An independent checker confirmed full coverage and no rejected item, and corrected 6 merged items |
| Open-source reference app (2026-10-05) | Source study in five lanes: palette, components, log and entry, insights and budgets, platform | 125 ideas, 61 merged items, 12 owner questions | Two adversarial verifiers (source fidelity, Veyrandi fit): 35 kept, 26 revised, 11 sub-proposals dropped; 15 tier 1 items |
| Calm tracker apps (2026-10-06) | Store screenshots of three apps (iPhone and iPad), three owner images of summary sentence cards, the rendered mockup in light and dark | 15 Mobbin screen queries; 8 60fps searches and 6 motion breakdowns, no code samples | 10 ranked proposals, 6 owner questions; the owner accepted 4 decisions, and 2 questions stay open (DESIGN.md §15) |

Reports with product names and links stay in ignored local output, as DESIGN.md requires. A
scan of the tracked files of this change found no reference-product name and no Mobbin or 60fps
link. The owner accepted all nine recommendations and the 33 tier 1 items; the other tiers stay
in the local plan.

60fps setup note: a license key in an `Authorization` header hit the two-device limit, and the
server's dynamic client registration returned HTTP 500. OAuth with an already registered public
client worked; the procedure records the OAuth route.

## Open points

- Owner questions on hidden mode: the goal Reached status, a repayment correction message above
  the remaining debt, and a period with no income can each reveal a comparison of hidden values.
- Contract work named in DESIGN.md: the default account per person in a space, the category
  order, the even-pace basis, the definition of Postpone and of undoing an approval, and
  structured AI amounts.
- Mockup limits: the iPad Customize default is not decided; the context cover repeats the large
  title; reports do not include records saved in the mockup session; the swipe demo rows at AX5.
- Reference-study points for the owner: in dark Lagoon, the groceries color is 4.4 degrees of
  hue from the tint (owner answer 1 keeps the palettes, and the token check reports it); the
  token check retuned travel to `#743DD4` because it read as the tint in light Lagoon; an EN
  negative hero reads "−€1,250.00" and a credit card shows the word Owed, which is one reading of
  "the sign stays with the digits".

- DESIGN.md record of 2026-10-06: an independent critic found five major and six minor text
  issues (an open question decided by a default, the one-card limit on Overview, income color
  in a sentence, chip versus card tap target, stale Geist guidance). All were fixed in
  DESIGN.md, `docs/typography.md`, and the `ios-build-test` UI quality reference; the skill
  lock was updated. `git diff --check`, the strict change validation, the skill integrity
  check, and `./tools/check.sh` passed.
- Inline chip prototype of 2026-10-06 (task 7.5): a standalone SwiftUI app in ignored local
  output, on a dedicated iPhone 18 Pro Max Simulator with iOS 27.0 and Xcode 27.0, compared
  three renderings with one EN and RU string catalog: a `TextRenderer` capsule behind tagged
  runs of one `Text`, a flow layout of word tokens, and a glyph without a capsule. Captures at
  L, xxxL, AX3, and AX5, light and dark, long values, hidden mode, and an RU plural. The flow
  layout split a word and grew the chip into a multi-line pill at AX5. The capsule broke
  inside amounts until two rules were added: measure the chip against the line, and draw
  the capsule only when the whole chip fits. An XCUITest showed one button with the full
  sentence as its label in all variants, and a second test opened the detail by tap and the
  category from the context menu. Not verified: spoken VoiceOver output, the custom action in
  the rotor, motion, contrast settings, iPad, and Lucide glyph metrics. The owner selected
  the capsule with the glyph fallback and a hidden variant without a ranked category; DESIGN.md
  §4 records both.
- Decisions of 2026-10-06 in the mockup (tasks 7.3 and 7.4): Geist for hero figures and summary
  sentences only, the system font for other content; dark tints at OKLCH lightness 0.64 of each
  deep hue with white text (Lagoon `#637FFE`, Verdant `#639A80`, Twilight `#8779E9`, Copper
  `#C1765C`) and lightness 0.72 with a dark ink for Increase Contrast; the dark Travel color moved
  from `#7788FF` to `#B082F7` (Increase Contrast `#CAA1FE`), away from the new Lagoon tint; Over
  time first on Overview and in the Cash flow report; one summary sentence on Overview Cash flow,
  the Planning main budget, Capital net worth, the trip page, and the insight detail. The token
  check reports the dark tints as text on elevated dark surfaces at 3.9 to 4.3:1 and in selected
  chips at 3.3 to 3.8:1; DESIGN.md §11 makes these advisory. Overview keeps the Difference hero
  by default; a review variant shows "Sentence only" for the open question in DESIGN.md §15.
- `VeyrandiTypography.font` maps all content styles to Geist; it needs a bounded change before
  content screens are implemented.

## Limits

- The mockup is HTML and CSS. It does not prove SwiftUI layout, real Liquid Glass rendering,
  VoiceOver output, Dynamic Type behavior in UIKit, haptics, motion, or performance.
- Some component metrics are estimates; the skill reference marks measured and estimated values.
- Palette tints need contrast validation in rendered native screens.
- Copy other than DESIGN.md labels is proposed.
