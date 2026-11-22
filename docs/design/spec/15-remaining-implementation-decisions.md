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
| Even-pace basis of a budget | 5 | The domain model defines it before implementation |
| Undo of an approval | 5 | Waits for a domain-model definition |
| Category order for the form chips | 6 | The data model defines none; define it before implementation |
| Default account for a person in one space | 12 | Product decisions and the data model do not define it |
| Ink lead surface | 9 | Closed on 2026-11-22: the three layers replaced the lead sheet, so no screen uses Paper or Ink |
| Sign of a difference at the currency size | 16 | Proposal; section 2 keeps the sign with the digits |

Open since the review of the design documents on 2026-11-22. Each row names two
statements that do not agree, or a topic with no rule. Each needs an owner
decision; do not build from a guess.

| Decision | Section | State |
| --- | --- | --- |
| Glass rim of the day-tile disc | 5, 9 | Section 5 (month grid) gives the disc "a glass rim". Section 9 says glass is not a content surface, and a sheet has one glass action only |
| Tint on Lumen marks | 9, Lumen | Section 9 has a closed list of tint uses. The Lumen foundation also puts the tint on the account monogram (Widgets 4) and on the selected day of Over time (Widgets 2) |
| Selection in charts | 5, Lumen | Section 5: a selected Over time column splits into category colors, and in other charts the marks "do not change color, size, or opacity". The Lumen foundation: the selected day is in the tint, and a selected strip segment grows and glows |
| Press and tile motion of Lumen | 10, Lumen | The Lumen press scale and the lit slab have no row in the frequency gate of section 10. Decide if the 2026-11-22 Lumen decision covers them |
| Amounts in widgets | 16 | Section 16: the Shows column and Privacy say that widgets show generic content and that names and amounts stay in the app. Figure, Caption, and Content of the same section specify hero amounts, account rows, and category colors |
| Contrast gate for the Lumen surfaces | 9, Lumen | The gate surfaces of section 9 do not include the Lumen page, the card, or the veil. Graphics (`--ink`, `--neutral`, `--c-*`, the track, the category tile mix) on the veil have no floor check |
| Increase Contrast on the open page | 9, Lumen | The aurora limits keep 4.5:1 for the secondary ink. Section 9 needs 7:1 with Increase Contrast, and no rule or test states it for text on the open page over the aurora at 40 % |
| Charts on the veil | 5, 9 | No rule for the "surface gaps" of a split column, the category tile mix "into the actual surface", and the track when the surface is translucent |
| Content surface in a sheet and a cover (stage 2) | 9 | Section 9 keeps the system sheet background and permits one glass action. No rule says if content in a sheet, a form, or the Settings cover uses the veil, a grouped form, or the open sheet, or if a cover shows the light |
| Pushed pages (stage 2) | 9 | The layer table puts the neutral light behind each pushed page. No rule gives the order of the screen groups or says if a pushed form uses the veil of a list section |
| Edge bars and the space-name Menu (stage 2) | 9 | They move to glass with stage 2. No rule gives their form; an edge bar in a sheet must agree with the one glass action of a sheet |
| iPad surfaces | 3, 9, 11 | No rule for the light behind the sidebar and a detail pane, the veil in a dashboard with columns, or the surface of a popover. Decide also if a veil row in the sidebar column sits on glass |
| Intent of dark appearance | 9, Lumen | "Light" in the 2026-11-22 decision can mean the aurora or the light appearance. The Lumen foundation has dark values and calls the page "deep"; no statement gives the intended look in dark appearance |
| Motion of the layers | 10, Lumen | No rule for the light on a push, a pop, a tab change, or a sheet, for the change from the mood of the month to the neutral mood, or for the aurora loop on a pushed page |
| Empty and error states on the layers | 13 | Section 13 gives the content of each state. No rule says if a state sits on a veil or on the open page |
| Form of a custom glass element | 9 | No radius, padding, or grouping value for a custom glass element; only the tint rule exists |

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
