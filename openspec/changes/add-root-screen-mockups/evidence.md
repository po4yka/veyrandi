# Evidence

Dates: 2026-10-04 and 2026-10-05. Branch: `main`; final checks on top of `96e768c`. Other
contributors committed Swift work in the same checkout during this change; this change does not
touch Swift sources, the package manifest, `project.yml`, or the Xcode project.

## TDD applicability

Production TDD does not apply. The change adds a design artifact, agent guidance, and design
documentation. It adds no Swift source, test target, Xcode graph change, dependency, schema, or
runtime behavior. The checks below verify the artifact and the guidance.

## Mockup checks (final file)

`docs/design/mockups/root-screens.html`, 2,216,180 bytes, SHA-256
`ab8c6463eeeacaecbe0963cc67fada67808f71f4c9c9ec18a53c6bed39579574`.

| Check | Command or method | Result |
| --- | --- | --- |
| Build | `build.py` assembles the parts, embeds Geist and the icon outlines, and syntax-checks the script with Node | `syntax ok` |
| Render smoke test | `node smoke.js`: every screen, direction, state, layout, language, hidden mode, and interface variant; fails on errors, `undefined`, `NaN`, unbalanced markup, and dead routes | `renders: 71184, problems: 0` at the default size, at `DT=AX5`, and at `DT=xxxL` |
| Element overflow, all directions | Chrome DevTools script: 19 screens in 31 directions, iPhone, iPad portrait, and iPad landscape, Dynamic Type L, xxxL, AX3, and AX5, EN and RU; 6 states of each root screen at L and AX5; every screen in hidden mode at RU AX5 | 1,007 combinations, 0 elements outside the app frame, 0 `undefined` or `NaN` text |
| Element overflow, all text sizes | The same script on iPhone at L, xL, xxL, xxxL, AX1, AX3, and AX5, and on iPad at L, xxxL, and AX5, EN and RU, with a check of segmented controls, chip rows, button rows, and toolbars | 936 combinations, 0 elements outside the frame, 0 items outside their control (after the fix below) |
| Word breaks | Independent DOM checks at RU and EN AX5 on every screen, direction, and variant | No break inside a word that fits its line; hyphenation only where one word is wider than its whole line |
| No gradients | Search of the built file for gradient syntax | Only hard-edged planned-value stripes and the scroll edge masks of the Liquid Glass chrome approximation, each with a comment; no gradient zone, block, cover, or fill |
| Wireframe leftovers | Search for wireframe, low-fidelity, and grayscale wording and for the legacy token aliases | None |
| Internal references | Search for scratch file names and research item numbers | None in visible text or comments; notes cite DESIGN.md and repository docs |
| Reference names | Search for reference-product names and Mobbin or 60fps links | None |
| Network | Search of the built file for external `src`, `href`, `url()`, `@import`, and fetch calls | None; the only URL is in the Geist license notice |

The final overflow pass found segmented controls with four or five segments that ran past the
control at xxL and xxxL (Planning direction B, Analytics direction B). The large-text wrap rule
now starts at xxL; the rerun shows no overflow.

## Review rounds

| Round | Scope | Result |
| --- | --- | --- |
| Visual QA | Screenshot review per screen group, then a fixer per module | 18 medium findings fixed; no high findings |
| Tier 1 | 33 accepted research items: a shared layer, then six modules, each with an independent reviewer | All items done; reviewers fixed the remaining gaps; no item left missing |
| No gradients and DESIGN.md sync | Gradient removal, wireframe leftovers, DESIGN.md review refinements, shared requests | Gradients removed; Monday weeks reconcile with the ledger; hidden-mode sign words neutral |
| Defect fixes | Add sheet dismissal, saved-record keys, August data reconciliation, cross-tab route, owner items on the work-time fact, Settings scopes, and the currency group | All items done and reviewed |
| Last fixes | Large-text word breaks, AX5 overflow, one shared hours bar, August record edit, Settings scope order | All items done; an independent reviewer fixed 11 more large-text defects |

## Guidance checks

| Check | Command | Result |
| --- | --- | --- |
| Skill integrity and lock | `python3 tools/verify-skills.py` | `Verified 23 skills, licenses, resources, and discovery link.` |
| Change validation | `./tools/openspec.sh validate add-root-screen-mockups --strict` | `Change 'add-root-screen-mockups' is valid` |
| Repository gate | `./tools/check.sh` | Exit 0: specs (25 and 11 items), tool tests (25), project, skills, privacy manifest, lint, and `swift test` (475 tests in 129 suites, and the other test runs) pass |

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

## Limits

- The mockup is HTML and CSS. It does not prove SwiftUI layout, real Liquid Glass rendering,
  VoiceOver output, Dynamic Type behavior in UIKit, haptics, motion, or performance.
- Some component metrics are estimates; the skill reference marks measured and estimated values.
- Palette tints need contrast validation in rendered native screens.
- Copy other than DESIGN.md labels is proposed.
