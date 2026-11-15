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
| Ink lead surface | 9 | Proposal; Paper stays the default |
| Sign of a difference at the currency size | 16 | Proposal; section 2 keeps the sign with the digits |

The retired HTML mockups showed these surfaces, but the owner has not accepted
them. Each is a proposal, and a native build needs an owner decision first.
[open-gap-requirements.md](../../../openspec/changes/complete-native-ui-inventory/open-gap-requirements.md)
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
