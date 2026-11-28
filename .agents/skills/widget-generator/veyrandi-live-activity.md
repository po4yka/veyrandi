# Live Activity and system surface proposal

This text keeps the Live Activity and system surface proposal of 2026-10-07 to 2026-10-12. Board and catalog names belong to retired HTML mockups; their checks are history and not evidence for native code. The Live Activity stays a proposal; `DESIGN.md` sections 12 and 16 and `openspec/specs/` win over this file.

## System surfaces (2026-10-07)

Three boards carry the system surfaces of the card use cases catalog
catalog with the widget fixture: a trip Live Activity, notifications, and the
Siri and App Intents snippet. The Live Activity shows the mid-trip state (day 3
of 7) of the same trip; its spent figure is the one literal that is not in the
fixture and is named in the script. The compact island content (day count or
spent figure) and the Live Activity itself stay proposals.

| Surface | Native candidate | First check |
| --- | --- | --- |
| Live Activity (trip) | ActivityKit ActivityConfiguration: Lock Screen view and the Dynamic Island regions (minimal; compact leading and trailing; expanded leading, center, trailing, bottom); the cover tile in the palette deep color; the figure masked without the Lock Screen permission and in hidden mode | The banner and the expanded island stay within 160 pt at the default size and drop the track at larger sizes; without the permission the figure is masked and "Day 3 of 7" stays; VoiceOver reads the name, the day count, then the figure or "amounts hidden" |
| Notification | UNNotificationContent with localized title and body; the generic body by default; the amount and the account only with the Settings permission; hidden mode replaces the amount before delivery and drops status words | With the permission off no amount and no name reach the system; in hidden mode the body is "From Everyday. Amounts are hidden."; no app-name line and no custom glyph |
| Siri and App Intents snippet | AppIntents result with a snippet view: one sentence with one decorative chip, or a hero at 34 with a caption; the whole snippet opens the app | Hidden mode shows the masked figure with the one caption "Amounts are hidden"; the count snippet keeps the count; the chip has no route and VoiceOver reads its text |

## Generic Live Activity privacy (2026-10-12)

DESIGN.md sections 12 and 16 own the output boundary. The Lock Screen banner and
every Dynamic Island region now use the same permission projection for the trip
name in visible text and accessible labels. Without names-and-amounts permission,
or while amounts are hidden, the title is Trip. Day 3 of 7 stays; amounts and the
spending mark remain concealed. Revoking permission immediately projects generic
content in this session. This does not accept the Live Activity proposal.

Native ActivityKit cache replacement, app lock, VoiceOver speech and device
output remain unrun. The first native slice should test this projection before
Activity content is submitted, including cached content after permission
revocation.

