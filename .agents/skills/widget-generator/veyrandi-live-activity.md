# Live Activity and system surface proposal

This text moved from the retired widget handoff (`docs/design/mockups/widgets.handoff.md` at commit `7506a713`) on 2026-11-15, word for word. Board and catalog names belong to the retired HTML mockups. The handoff file, the mockup scripts, and the Python tests that this text names (`test_widget_mockup_context.py`, `test_widget_mockup_live_privacy_f07.py`) are not in the repository now; their results are history and not evidence for native code. The Live Activity stays a proposal; `DESIGN.md` sections 12 and 16 and `openspec/specs/` win over this file.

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

## Audit fixes (2026-10-11)

The weekly totals of the Cash flow widget were stale against the root ledger. The fixture now holds the sums of the recorded expense of the Monday weeks of September 2026 (the ledger runs through 24 Sep): 1 to 6 Sep 826.65 (was 802.10), 7 to 13 Sep 185.62 (was 231.40), 14 to 20 Sep 227.98 (was 214.62), and 21 to 27 Sep 137.97 so far (was 130.10). The four weeks add up to the 1,378.22 Expense of the caption. Income stays 3,200.00 in the first week and 210.00 in the third.

DESIGN.md section 16 asks for the same defined figure as the app block. The widget still summarizes by week, so its legend reads Weekly expense totals, its accessible label says weekly totals of recorded expense, and the catalog text says that these are not the Over time chart of the app, which draws one column per day. DESIGN.md section 16 still says that Medium adds Income and Expense with Over time. The owner decides whether the widget draws daily columns or the section names weekly totals. Until then this mockup keeps the weekly presentation and labels it.

Checks that ran: the root ledger of 23 records (1 to 24 Sep) was read through the root mockup script and each negative amount was summed per Monday week with decimal arithmetic in Python; the result equals the four values above and the hub GAL_FIXTURE.weeks, which already held them. Category totals (Housing 752.50, Groceries 243.10, Eating out 168.40, Transport 96.22, Health 48.03, Subscriptions 43.47, Fees 26.50), Income 3,410.00, and Expense 1,378.22 also equal the widget fixture. `test_widget_mockup_context.py` now repeats the weekly sums with decimal arithmetic and compares them with the widget fixture, and it checks the legend and the accessible label. Rendered capsule heights and VoiceOver speech remain unrun.

Not changed here: the Budget widget fixture (spent 372.00, Eating out 128.90, Transport 0.00) differs from the root ledger (Budget spent 507.72, Eating out 168.40, Transport 96.22). It needs its own change.

## Generic Live Activity privacy (2026-10-12)

DESIGN.md sections 12 and 16 own the output boundary. The Lock Screen banner and
every Dynamic Island region now use the same permission projection for the trip
name in visible text and accessible labels. Without names-and-amounts permission,
or while amounts are hidden, the title is Trip. Day 3 of 7 stays; amounts and the
spending mark remain concealed. Revoking permission immediately projects generic
content in this session. This does not accept the Live Activity proposal.

The new `test_widget_mockup_live_privacy_f07.py` first failed on the banner name
with permission off, then passed all permission/hidden combinations and a
permit/revoke/permit sequence for the banner and three island regions. Native
ActivityKit cache replacement, app lock, VoiceOver speech and device output remain
unrun. The first native slice should test this projection before Activity content
is submitted, including cached content after permission revocation.

