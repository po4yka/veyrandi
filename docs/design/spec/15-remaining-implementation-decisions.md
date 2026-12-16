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
| Default account for a person in one space | 6, 12 | Closed on 2026-12-16: the only account, or the account that the person used last, visible before Save (section 6). One scoped account unit that the person sets stays a setting (section 12) |
| Ink lead surface | 9 | Closed on 2026-11-22: the three layers replaced the lead sheet, so no screen uses Paper or Ink |
| Sign of a difference at the currency size | 16 | Closed on 2026-11-22: the sign stays with the digits, in widgets too (section 2) |

The owner answered the open rows of the design document review on 2026-11-22
and the last four rows on 2026-11-23. The [decision log](../decision-log.md) lists
the answers, and each section holds its rule. No row of that review is open.

| Decision | Section | State |
| --- | --- | --- |
| Aurora loop on a pushed page | 10, Lumen | Closed on 2026-11-23: the loop runs on a pushed page, as on a root |
| Effect of a sheet on the light | 9, 10 | Closed on 2026-11-23: the light of the page below stays visible and its loop stops while a sheet is open |
| Reduce Motion form of the light in a transition | 10 | Closed on 2026-11-23: a cross-fade with no movement, in the reduced duration |
| Period of "recently" for the category chips | 6 | Closed on 2026-11-23: the last 90 days; a tie is in order of the names |

The owner decisions of 2026-12-16 ([decision log](../decision-log.md#2026-12-16)) leave
these rows open. The rules in force stay until the owner answers.

| Decision | Section | State |
| --- | --- | --- |
| What shows the new record after Save on a page that does not list it, or when a filter hides it | 6 | Open: a SwiftUI prototype decides; the undo banner shows on each page |
| Idle time before the Mac app closes the book | 17 | Open: no length is selected |
| Life time from which the reflection question shows | 7 | Open: the built rule is more than one day of life, which was 24 hours and is now a work day of 8 hours |
| The empty inspector of the Mac app: close it when nothing is selected | 17 | Open: a proposal of the UX audit; the rule of section 17 stays |
| The three planning menus of the Mac app (Spending plans, Purchase decisions, Life tools): sections of one Planning page in place of separate windows | 17 | Open: a proposal of the UX audit. Life tools leaves the first version by the decision of 2026-12-16; the other two stay as they are |
| Words that the owner did not confirm | 2 | Open: the [word list](../word-list.md#words-to-confirm) names them |

The light optics direction of 2026-11-28
([Lumen foundation](../overview-visual-foundation.md#light-optics)) has these
open rows. Each row closes with evidence from the owner's device.

| Decision | Section | State |
| --- | --- | --- |
| Light of light appearance | 9, Lumen | Closed on 2026-11-28: a color brighter than white above a page that is a little darker than white (Lumen foundation) |
| Form of the light | 9, Lumen | Closed on 2026-11-29: one form with a soft lower edge and clear rays (research record) |
| Page and veil token values for the paper | 9, Lumen | Open since 2026-11-28: the prototype has start values; the token source does not have them |
| Energy use of the bright light | Lumen | Open since 2026-11-28: not measured |
| Mood color values from the aurora lines | 9, Lumen | Open since 2026-11-28: the values and their contrast limits are not selected |
| Separate Metal layer for the light | Lumen | Open since 2026-11-28: decided by a frame time measurement on the device |
| Device motion read for the tilt response | 10 | Closed on 2026-11-29: the privacy review passed; the read needs no permission and no manifest entry, and no value is stored, logged, or sent |
| Module that owns Core Motion | 10 | Closed on 2026-11-29: the App target owns one reader and gives it to the screen layer through the environment |
| Light optics on the Overview root | 9, Lumen | Closed on 2026-11-29: the Overview root in a compact width has the page light and the optical veil; the speed of a scroll does not move the light |
| Responses to a tilt and to a touch | 10 | Built on 2026-11-29 on the Overview root in a compact width: the ring starts after a short hold. The owner checked the tilt, the hold, and a scroll from a card on the device on 2026-11-30. Closed on 2026-12-01: the Tilt and touch effects switch of Settings, the tilt in the axes of the interface, and the band of a tilt on the hero threads. The owner checked the tilt of the hero, the still device, and the switch on the device on 2026-12-01. Open: the landscape orientation on a device with a compact width there ([research record](../light-optics-research.md)) |
| Frame time and heat of the light optics | Lumen | Open since 2026-11-28: a scroll has 55 to 60 frames in a second, and 8 to 37 hitches in 12 seconds over six traces of the gallery (today's look has 0 to 1); the Overview root itself has no trace |

The retired HTML mockups showed these surfaces, but the owner has not accepted
them. Each is a proposal, and a native build needs an owner decision first.
open-gap-requirements.md (change `implement-open-native-gaps`, Git history)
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
