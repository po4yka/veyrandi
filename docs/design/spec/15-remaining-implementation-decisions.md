# 15. Remaining implementation decisions

This file holds section 15 of the [Veyrandi design](../../../DESIGN.md) router.

Owner design decisions above and the [product baseline](../../product-decisions.md)
are settled. Use the [domain](../../domain-model.md), [data](../../data-model.md) and
[security](../../architecture/security-and-recovery.md) contracts for implementation.
Source-specific statistical rights/coverage, provider routes, encrypted sync and
remote role enforcement remain evidence gates. Rendering and external surfaces
need bounded specifications and observed accessible interaction before release.

Screen, flow, and unique-element design starts with reference research on the Mobbin,
60fps, and Appllama MCP servers. Mobbin serves screens and flows, 60fps serves motion and
interaction, and Appllama serves visual solutions and UI elements. The [skill guide](../../skills.md#design-reference-research) gives the
procedure. A reference can propose a change; it does not replace an owner decision.
Proposals from the 2026-10-04 research and the 2026-10-05 and 2026-10-06 reference
studies that this document does not record remain proposals until the owner
accepts them. The owner answered both open questions of 2026-10-06. The Overview
difference stays a hero figure (section 2), and story pages enter the product scope
(section 7).

Open decisions that sections above mention in passing:

| Decision | Section | State |
| --- | --- | --- |
| Even-pace basis of a budget | 5 | Closed: the planned-aware line of [product decisions](../../product-decisions.md) (Budget even pace, 2026-11-09) |
| Undo of an approval | 5 | Closed on 2026-11-22: the glass undo banner; Undo deletes the created record and returns the occurrence to pending (section 5) |
| Category order for the form chips | 6 | Closed on 2026-11-22: by frequency, computed from the records (section 6) |
| Default account for a person in one space | 12 | Closed: one scoped account unit for the person in each space (section 12; [product decisions](../../product-decisions.md), Experience defaults) |
| Ink lead surface | 9 | Closed on 2026-11-22: the three layers replaced the lead sheet, so no screen uses Paper or Ink |
| Sign of a difference at the currency size | 16 | Closed on 2026-11-22: the sign stays with the digits, in widgets too (section 2) |

The owner answered the open rows of the design document review on 2026-11-22. The
[decision log](../decision-log.md) lists the answers, and each section holds its
rule. These points stay open. Each needs an owner decision; do not build from a
guess.

| Decision | Section | State |
| --- | --- | --- |
| Aurora loop on a pushed page | 10, Lumen | The owner decided that each page has its own light. No rule says if the aurora loop runs on a pushed page |
| Effect of a sheet on the light | 9, 10 | A sheet shows no light. No rule says what the light of the page below does while a sheet is open |
| Reduce Motion form of the light in a transition | 10 | The row "Light in a transition" of section 10 has no Reduce Motion equivalent |
| Period of "recently" for the category chips | 6 | The order is by frequency of recent choices. No rule gives the period or the order of a tie |

The retired HTML mockups showed these surfaces, but the owner has not accepted
them. Each is a proposal, and a native build needs an owner decision first.
[open-gap-requirements.md](../../../openspec/changes/implement-open-native-gaps/open-gap-requirements.md)
keeps their details.

| Proposal | Details |
| --- | --- |
| Trip Live Activity, notifications, and the Siri snippet | Open gaps SY-17 to SY-21 and SY-33 |
| Purchase decisions (F-260 to F-269) | Open gaps AN-10 to AN-30; `docs/purchase-decisions/` |
| Connections: shortcuts and Siri bindings, delivery, recovery (F-220 to F-237) | Open gaps SE-7, SE-10 to SE-23 |
| The size of the state word | The shipped styles use the system font, semibold, in the Title style on a lead sheet and Title 2 on a card |

Research reports and source media remain in ignored local output. This design
contains no reference-product names, links, or copied marketing material. No
production financial feature is added by documenting the experience.
