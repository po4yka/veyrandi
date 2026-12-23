# Design documentation

This directory holds the design documentation of Veyrandi. [DESIGN.md](../../DESIGN.md)
owns the decisions. The product contracts own the financial meaning. SwiftUI code
is the only design source (owner decision 2026-11-15): the repository keeps no
HTML, CSS, or JavaScript screen mockups.

| Entry | Use it for |
| --- | --- |
| [Section files](spec/) | Sections 2 to 17 of DESIGN.md, one file per section. The section map in [DESIGN.md](../../DESIGN.md#section-map) lists the file and the trigger of each. |
| [Decision log](decision-log.md) | The dated history of the owner decisions that DESIGN.md records. |
| [Word list](word-list.md) | One English and one Russian word for each money idea, the words that it replaces, and the plain words for storage terms. |
| [Chart recipes](chart-recipes.md) | Detailed chart recipes moved out of DESIGN.md section 5, with their dates. |
| [Color tokens](color-tokens.json) | The one source of every color token value. `tools/color_tokens.py --write --target colorsets` writes the native color sets; `--check --gate` checks drift and the contrast floors. |
| [Lumen foundation](overview-visual-foundation.md) | The visual foundation of each screen that shows the light (owner decisions 2026-11-16 and 2026-11-22): the light, the veil, the surface components, shaders, motion, and the Lumen values that are exceptions to sections 2, 9, and 10. Section 9 owns the stage boundary. |
| [Shader motion research](shader-motion-research.md) | Research for the shader effects of section 10. |
| [Sentence chip record](lumen-elements-chip.md) | The audit of the chip of a summary sentence, the six lab rounds, and the form that the app had until 2026-12-21: the round bead, the trail of light, the cast, and the open points. |
| [Goal mark record](lumen-elements-goal.md) | The audit of the goal ring, the lab rounds, and the form that the app has: the goal mark Focus on the Overview tile and on the goal page, the moment "goal reached", and the open points. |
| [Spectrum record](lumen-elements-spectrum.md) | The spectrum, the hero mark of the Analytics root: the audit of its prototype, the geometry and the values of the built form, the owner review, the production files, the known behavior, and the open points. |
| [Day line record](lumen-elements-dayline.md) | The audit of the day line, the hero mark of the Transactions root, the lab variants, the owner selection of 2026-11-29, the form that the app has, and the rules of the built mark that the owner did not confirm. It is a dated record, not a rule. |
| [Hem record](lumen-elements-hem.md) | The audit of the first hem of the Capital root, the three lab variants, the owner decisions of 2026-11-29, and the form that the app has: the mark of the net worth history, its build steps, and the open points. |
| [Reserve record](lumen-elements-reserve.md) | The audit of the first reserve of the Planning root, the lab variants, the owner answers of 2026-11-29, and the form that the app has: the mark of the main budget block, its differences from the lab form, the ink bleed after a sheet closes, and the open points. It is a dated record, not a rule. |
| [Life-time threads record](life-time-threads.md) | Three prototypes of 2026-12-23: the work days of a month, the promised time, and the thread of a thing, with the calculation, the edge cases, and the open owner decisions. It is a dated record, not a rule. |
| [Generated look research](generated-look-research.md) | Research of 2026-12-22 on what makes an iOS app feel AI-generated: the evidence, a count of patterns in public SwiftUI code, and Veyrandi against the signs. It is a dated record, not a rule. |
| [Light optics research](light-optics-research.md) | Research of 2026-11-28 for the light optics direction of the Lumen foundation: the device audit of the light and the veil, the review of three reports, and the verdict for each technique. |
| [App icon documentation](app-icon/README.md) | The app icons: the owner rules, the production pipeline, the Icon Composer and renderer facts, the drawing technique, the working method, the history of each icon, the catalogue of readings and rejected ideas, and the open points. |
| [Font resources](../typography.md), [Iconography](../iconography.md) | The Allo license and integrity, the icon roles, and the Lucide resource boundary. |
| [Agent guide](AGENTS.md) | The rules for edits in this directory. |

## Design a screen

1. Read the DESIGN.md sections that the section map names for the screen.
2. To compare options, build SwiftUI variants with the
   [ios-ui-prototype](../../.agents/skills/ios-ui-prototype/SKILL.md) skill.
3. Show the states in `#Preview` with synthetic data. Use snapshot tests and the
   Simulator ([axe](../../.agents/skills/axe/SKILL.md)) for review evidence.
4. Record an accepted owner decision in DESIGN.md, the section file, and the
   [decision log](decision-log.md).

The HTML mockups and their handoffs before 2026-11-15 stay readable in Git
history (`git show 7506a713:docs/design/mockups/<file>`). The requirements of
the open native gaps are in
open-gap-requirements.md (change `implement-open-native-gaps`, Git history).
