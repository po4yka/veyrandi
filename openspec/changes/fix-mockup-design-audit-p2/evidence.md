# Evidence

Per-fix red/green records are in `evidence/<id>.md` (T1–T2, R1–R16, C1–C6, W1–W6,
K1–K4, RV1–RV4). All checks use the synthetic offline artifacts. No Swift, Xcode
graph, or package manifest changed. Native TDD, Simulator rendering, VoiceOver, and
device checks are outside this change.

## Commits on main

| Fix | Commit | Subject |
| --- | --- | --- |
| T1 | `a9b11ef6` | share one secondary label and caption token |
| T2 | `84cd4ec2` | move the Fees category to olive |
| R1 | `d2d81c1b` | stop the dashboard tile rule reaching icon tiles |
| R2 | `d3f1d3ea` | keep sheet rows and segments out of the action style |
| R3 | `74bbed76` | restore 32 pt segmented tracks with a 44 pt hit area |
| R4 | `542dac52` | give list sections the iOS list metrics |
| R5 | `139f0808` | draw every category with its flat identity tile |
| K1 | `125f0962` | state the 2026-10-08 decision in the card catalogs |
| K2 | `5a4812e0` | make catalog system surfaces generic by default |
| K3 | `1434c23d` | drop the story page claim from card-use-cases |
| K4 | `703eb16f` | use the root review keys in the card catalogs |
| K1 | `17835559` | keep the Ink lead a proposal in the card catalogs |
| R6 | `00256959` | stop the Plans sentence repeating Still to pay |
| C1 | `8acd1263` | read dark tint text tokens in the calendar |
| C2 | `2d2a106d` | draw the root planned ring in calendar rows |
| C3 | `ea776f12` | draw recorded calendar rows on the identity tile |
| C4 | `f9534e2d` | align the calendar month grid with the root tile rule |
| C5 | `cfc4fcc5` | give calendar controls 44 pt targets and motion tokens |
| C6 | `a6d4281e` | show the calendar in English and Russian |
| R7 | `b770456b` | give the over-limit chart readout a status symbol |
| W1 | `a99c97a9` | add the dark tint text token to widgets |
| W2 | `5c3bad83` | fit the documented widget rows at size L |
| W3 | `514b2042` | keep the stale small Budget bar |
| W4 | `dd51708d` | name each Lock Screen accessory for VoiceOver |
| W5 | `cfc59512` | draw the Trip widget figure in the hero style |
| W6 | `b9ef0586` | show the widgets in English and Russian |
| R8 | `a0457bac` | keep tab bar labels at 10 pt for larger text |
| R9 | `c8a664ac` | keep dates, dots, and words whole in tile lines |
| R10a | `b01658d4` | push block detail pages instead of sheets |
| R10b | `bf29a07b` | say which planned payment a record settles |
| R10c | `597fb1ea` | open the trip page from the Trips report row |
| R10c | `f5181f55` | find the Trips report row by its trip detail key |
| R11 | `507324da` | calm the entry form before input |
| R12 | `1f54d62e` | clear the Ask AI page of review controls |
| R13 | `5d5c9290` | fit Capital, covers, and lead lists to iPad widths |
| R14 | `5d5d6a44` | keep net worth chart labels apart at larger text |
| R15 | `8066ce4e` | keep the app lock control neutral while off |
| R16 | `33ccd843` | stop uppercasing weekday and section labels |
| RV1 | `c68f1aa5` | keep component buttons styled inside sheets |
| RV2 | `2870c965` | keep list page Back and focus correct |
| RV3 | `0f3b4f6e` | use the date capsule in every entry form |
| RV4 | `c3a9f692` | keep Ask AI focus on the page after Cancel |

The K1 row appears twice: `17835559` corrected the Ink lead from "not accepted" to
Proposal (DESIGN.md: "the Ink variant remains a proposal"). R10c has a test follow-up
(`f5181f55`): the Trips report row moved to its trip detail key, and
`test_root_mockup_places` still looked for the old key.

Calendar (C), widget (W), and catalog (K) fixes were made in separate worktrees with
explicit file ownership and cherry-picked with explicit paths. R15 and R16 were made on
a worktree branch while another session rebased its taste-audit commits onto main, and
then cherry-picked; the only conflicts were the appended handoff sections, resolved by
keeping both.

## Independent review

A read-only review of the 38 fix commits found three high, three medium, and four low
findings. Each was confirmed in headless Chrome. Fixed with a regression observed red
first:

- RV1: the R2 `:not()` list raised the sheet action-button specificity, so Add tiles and
  text links took the action pill. `:where()` keeps the old specificity.
- RV2: the list-page Back target went stale after a reset, a review scenario, or a tab
  change; focus fell to the body after Back; section pages on a regular iPad took three
  columns. Every page change now sets or forgets the parent, focus returns to the opener,
  and a list page is one 720 pt column.
- RV3: the planned-payment form kept the browser date field, a failed date check focused
  the hidden input, and a cleared date kept the old label.
- RV4: Cancel of the Ask AI processing example focused a control that R12 moved to the
  review panel; dead CSS for it; wrapped segment rows could overlap hit areas.

Not changed, with reasons:

- W6 board titles are review-layer text, so English is allowed there.
- R14: the chart gutter stays fixed in hidden mode and grows in shown mode at RU xxL. This
  keeps the label widths private.

## Browser review

Headless Chrome on `file:` URLs, 2026-10-12, through the `chrome_cases` and
`chrome_page` test helpers. Each per-fix file records the measured computed styles and
geometry (red and green). Representative results:

| Area | Observed result |
| --- | --- |
| Text tokens | `--label2` `rgba(60, 60, 67, 0.6)` light; captions on `--cap`. |
| Fees | Olive `#6A7B27` light, `#BCD155` dark in all artifacts and the index. |
| Segments | 32 pt track, 44 pt hit area, one selected style. |
| List sections | Radius 26, 52 pt rows; visible on white pages through `--grp-bg`. |
| Detail pages | Envelopes, Upcoming, Subscriptions push pages; Back returns to the list with focus on the opener. |
| iPad | Capital two columns; list pages one column; chart 200/230 pt high. |
| RU xxL chart | Value labels and dates do not overlap. |
| App lock | Off glyph `rgba(60, 60, 67, 0.6)`, On glyph tint, neutral cover icon. |
| Week grid | No CSS uppercase; selected day with a tint ring. |
| Calendar, widgets | EN and RU through `lang`; no English left in the RU app layer except typed names. |

Unrun: dark-appearance screenshots for every fix, VoiceOver output, and native SwiftUI
rendering.

## Integrated checks

- `./tools/openspec.sh validate fix-mockup-design-audit-p2 --strict`: valid.
- `build-gate -- mise exec -- ./tools/check.sh` in a clean detached worktree at
  `c3a9f692` (after `npm ci`): exit 0. Python suite: 1,903 tests in 119 workers,
  0 failed. Swift package tests passed (1,702 tests in 280 suites, and the smaller
  suites). Production line coverage 93.13%, floor 93.08%.
- The same gate at `33ccd843`, before the review follow-ups: exit 0, 1,898 Python tests.
- During work, Chrome probe tests sometimes timed out under machine load (average load
  200–300). Each one passed when run alone.
