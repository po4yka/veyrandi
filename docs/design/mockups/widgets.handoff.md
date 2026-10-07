# Widget handoff

## Artifact and sources

[widgets.html](widgets.html) is an offline design mockup with synthetic data.
This handoff covers the P1 privacy repairs in
[fix-widget-privacy-p1](../../../openspec/changes/fix-widget-privacy-p1/proposal.md).
[DESIGN.md](../../../DESIGN.md) sections 12 and 16,
[F-077](../../features/experience/f-077-private-display-lock.md), and
[F-084](../../features/experience/f-084-home-lock-widgets.md) own the display rules.
The development-workflow specification owns exact examples and honest evidence.

## Components and state

The proposed native components are WidgetKit widget families, system controls,
and SwiftUI views with semantic accessibility values. CSS material and the drawn
device are estimates. The app minimum remains iOS 26; iOS 27 is the design reference.

The review controls select hidden mode and permission to show financial data on
Lock Screen surfaces. Hidden mode overrides that permission. The intended generic
output contains only safe dates, day counts, and occurrence counts. Home Screen
output has its own ordinary visible mode. Changes affect only the mockup in memory.
There is no device authentication, snapshot export, durable save, or provider call.

The original-currency example is GEL 2350.00, with EUR 822.50 at the fixture rate
of EUR 0.35 per GEL. The account type remains visible when its values are hidden.
The fixture date is 24 September 2026, with six days left in September. Safe time
progress is distinct from financial spending progress.

## Decisions and evidence

The existing colors, fonts, icon licenses, and proposed treatments stay as recorded
in the HTML credits and DESIGN.md. No new asset or dependency is added.
[Evidence](../../../openspec/changes/fix-widget-privacy-p1/evidence.md) records each
observed red and green test, integration check, and remaining limitation.

The repaired templates mask account subtitles, omit spending status from generic
Lock Screen content, and apply the same permission decision to day and night
StandBy. The three regressions in
`tools/tests/test_widget_mockup_privacy.py` cover these generated-content boundaries.

The tests execute the artifact's JavaScript and inspect generated content and
accessible labels. This does not measure layout or establish screen-reader output.
Browser file navigation was denied in this chat; no alternate route was used.
Browser rendering, normal and larger text, light and dark appearance, actual
VoiceOver output, and native Lock Screen or StandBy behavior remain unrun.

## Proposed native validation

| Scenario | Native check | Status |
| --- | --- | --- |
| Hide an original and reporting-currency balance | Swift Testing at the widget snapshot boundary; inspect spoken labels | Proposed, unrun |
| Hide financial pace but retain safe dates and counts | Snapshot output test and VoiceOver inspection | Proposed, unrun |
| Deny or revoke Lock Screen permission in day and night StandBy | Snapshot output test and device privacy check | Proposed, unrun |
| Permit amounts, then enable hidden mode | Verify hidden mode wins before an output snapshot leaves the app | Proposed, unrun |
| System privacy settings differ from app permission | Check WidgetKit redaction on supported OS versions and verify the consent text | Proposed, unrun |

The first proposed native TDD slice is the widget snapshot boundary: given the
synthetic original and converted balance with hidden mode enabled, output contains
neither amount nor a financial cue. Test an authorized implementation specification
before adding native behavior. Production TDD is not applicable to this HTML repair;
its generated-content boundary has separate observed regression tests.

## P2 context repair

Small widgets retain Personal and the period or as-of date in normal and larger
text configurations. Stale output adds Updated 08:12 without replacing the period.
The generated-content regression covers visible and hidden states and the shared
medium caption. Generic Lock Screen and StandBy still omit private names.
See [P2 evidence](../../../openspec/changes/fix-mockup-audit-p2/evidence.md).
Normal and larger-text rendering, wrapping, and VoiceOver remain unrun. The next
native check must inspect both space and period with the stale caption visible.

## P2 accessible freshness repair

Each financial widget's accessible label includes Updated 08:12 when its visible
caption shows that timestamp. Hidden labels retain the space and an explicit safe
period, with amounts and financial status omitted. Authorized day and night
StandBy use the same labels; generic StandBy keeps its private output.
The focused regression failed on the missing Cash flow timestamp, then passed
for all 14 widget layouts, fresh and stale states, hidden mode, and StandBy
permission combinations. The context and privacy suites passed all five tests.
These checks inspect generated labels. VoiceOver speech remains unrun.

## P2 list count repair

Upcoming medium starts with 3 of 6 items and keeps the total for all six. Account
and other list captions also state shown and total counts. Category counts refer
to the displayed groups, including Other. Height fitting updates the visible count
and the accessible label. A new fit restores rows before checking their bounds,
so more space restores the count without duplicate or stale announcements.
Hidden labels retain safe counts without amounts or financial status.

Both focused regressions failed before the repair. The context and privacy suites
then passed all seven tests. The fit test supplies controlled CSSOM bounds to
exercise shrinking, zero visible rows, restoration, and repeat fitting. These are
policy checks, not rendered geometry or VoiceOver evidence. The native and browser
checks listed above remain unrun.

## System surfaces (2026-10-07)

Three boards carry the system surfaces of the [card use cases](card-use-cases.html)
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
