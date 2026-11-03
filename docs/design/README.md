# Design documentation

This directory holds the design documentation of Veyrandi. [DESIGN.md](../../DESIGN.md)
owns the decisions. The product contracts own the financial meaning. The files
here show, connect, and check the design; they do not accept a proposal or
establish native iOS acceptance.

| Entry | Use it for |
| --- | --- |
| [Design documentation index](index.html) | The one page that unifies the design: the DESIGN.md rules by section with live specimens from the shared tokens, every mockup under one shared review state, the decisions that are open for the owner, the evidence, and the file map. Open it in a browser from the repository checkout. |
| [Section files](spec/) | Sections 2 to 16 of DESIGN.md, one file per section. The section map in [DESIGN.md](../../DESIGN.md#section-map) lists the file and the trigger of each. |
| [Mockup catalog](mockups/README.md) | The responsibility, fixture limits, and handoff of each HTML mockup. |
| [Decision log](decision-log.md) | The dated history of the owner decisions that DESIGN.md records. |
| [Chart recipes](chart-recipes.md) | Detailed chart recipes moved out of DESIGN.md section 5, with their dates. |
| [Font resources](../typography.md), [Iconography](../iconography.md) | The Geist license and integrity, the icon roles, and the Lucide resource boundary. |
| [ios-html-mockup skill](../../.agents/skills/ios-html-mockup/SKILL.md) | How an HTML screen is designed, verified, handed off, and registered. |
| [Agent guide](AGENTS.md) | The web stack rules of this directory, safe edits of the large files, and the verification commands. |
| [ios-mockup-implementation skill](../../.agents/skills/ios-mockup-implementation/SKILL.md) | How native SwiftUI work uses a mockup and its handoff. |

## Shared review state

Every current mockup reads the same keys from its address and follows a changed
address, so one link opens the same view everywhere and the index applies one
state to all embeds:

| Key | Values | Read by |
| --- | --- | --- |
| `mode` | `light`, `dark` | all current mockups |
| `pal` | `slate` (default), `sage`, `stone`, `graphite` | all current mockups |
| `size` | `L`, `xxL`, `ax3`, `ax5` | root screens (`ax3` and `ax5` only here), calendar, widgets |
| `lang` | `en`, `ru` | root screens, calendar, card catalogs, widgets |
| `weekStart` | `monday`, `sunday` | root screens, calendar |
| `motion` | `full`, `reduced` | root screens, motion effects |
| `glass` | `regular`, `clear`, `tinted`, `reduced`, `contrast` | root screens, calendar, card catalogs |

An unknown `pal` value, including a removed palette id, selects `slate` and writes `pal=slate` to the address.

`glass` selects the iOS 27 Liquid Glass setting (`clear` and `tinted` are estimates) or one
accessibility setting: `reduced` is Reduce Transparency and `contrast` is Increase Contrast for
the glass only. A missing or unknown value is `regular`. The widgets draw no glass.

Every current mockup also reads `frame=1`, a frame mode for the index: the review
header, panels, and notes are hidden and the page shows the device or the boards
alone. The Screens wall of the index loads each mockup this way, scaled, and
mounts a frame only when it scrolls into view.

Each mockup adds its own keys, for example `screen`, `glassfx`, and `shaderfx` on the root screens, `effect` on the motion effects, `view`
and `hidden` on the calendar, `look` and `hidden` on the widgets, and `chips`,
`lead`, `card`, `width`, and `show` (`all` or `decided`) on the card catalogs. The catalogs use the root keys for the chip style
(`chips`) and the lead sheet (`lead=paper|ink`; Ink applies in the light
appearance only). The index keeps an embed's own keys when it can read them (the
same origin over `http`); from a `file:` URL it sets only the keys it owns.

## Evidence

`python3 tools/run-python-tests.py` runs the template tests, including
`test_design_index.py`, which checks that every mockup is registered in the
index and the catalog, links back to the index, accepts the shared keys, and
listens for address changes, and that the index loads no network resource.
`test_design_index_foundations.py` checks that each Foundations part is a rule
column beside a specimen stage, that no rule line is lost behind the Full rule
disclosure, and that the stage follows the shared review state.
`test_design_index_charts.py` checks the chart gallery of the Charts part and
compares its control order, day labels, daily column marks, and fixture values with
the root mockup.
`test_design_index_motion.py` checks the motion board of the Motion part: the
replayable specimens, their tokens compared with the root mockup, the Motion
review key, and the DESIGN.md section 10 table kept as text.
`test_design_index_screens.py` checks the Screens wall: five root frames and one
frame per other mockup, the links that carry the shared state, the frames mounted
only when visible, the frame key in every mockup, and the artifact cards kept to a
summary with the details in a disclosure.
`test_design_index_decisions.py` checks the Open decisions cards: one card for
each decision with its full text, the header counts derived from the list, the
grouping and order, the state and area filters, and the A/B frames whose option
keys each mockup reads.
The tests do not render a browser; the OpenSpec evidence files named in the
index record the observed browser checks. Research notes and captures stay in
the ignored `.local-output/design-research/` directory.

## Checklist for a new artifact

1. Build the mockup with the [ios-html-mockup skill](../../.agents/skills/ios-html-mockup/SKILL.md):
   one self-contained file in `mockups/`, review controls outside the app layer.
2. Give it the shared review keys that apply, a `readHash` and `writeHash` pair,
   and a `hashchange` listener, so the index and a link can set its state.
3. Add the header link `<a class="family" href="../index.html">Design documentation</a>`
   to its review header.
4. Register it in the `ARTIFACTS` list of [index.html](index.html): title, file,
   handoff, tests, the DESIGN.md sections it shows, what it owns, its limits, its
   own controls, and the mapping from the shared state to its address. Add its
   open items to `DECISIONS` and its file to the file map.
5. Add its row to [mockups/README.md](mockups/README.md) and its handoff file.
6. Add or extend a template test; `test_design_index.py` picks the file up
   automatically and will fail until steps 2 to 5 are complete.
