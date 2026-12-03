# Evidence for add-life-time-outputs

Branch `claude/cranky-banach-ba1b1e`. Simulator "iPhone 17 iOS 27.0 life-time-outputs" (8E5ACCF2-B99B-4C8C-8969-DBDCC00111ED), iOS 27.0. Logs are in `.local-output/` of the worktree.

## Scenario map

| Scenario | Test or check |
| --- | --- |
| Enable only the widget | `NativeLongevityOutputsTests.theWidgetShowsTheCounterAndThePeriodTotalForItsDate` (counter for each timeline date, period total with period and as-of date); `eachSwitchIsIndependent` (widget on gives no reminder schedule) |
| Hide the day count in Personal facts | `NativeLongevityOutputsTests.hidingTheDayCountInPersonalFactsKeepsEachOutputAcrossARelaunch` (new model from the same store, widget values present, no reminder) |
| Widget before opt-in | `NativeLongevityOutputsTests.theWidgetSnapshotCarriesNoProfileInputWithTheOutputOffOrOn` (switch off: snapshot has no `lifeTime`); `LifeTimeWidgetView` shows "Turned off" when the snapshot has no values |
| Reminder turned on | `NativeLifeTimeReminderTests.aWeeklyScheduleHasFourDeliveriesOneWeekApart` (Dec 7 and Dec 14 at 09:30, single non-repeating triggers); `eachReminderUsesTheCounterForItsDeliveryDateAndNamesThePeriod` (counter for each delivery date; period and as-of date in English and Russian); `aChangedValueRefreshesTheFutureReminders` (same identifiers, new body). Each publish from `SystemSurfacePublisher` replaces the owned requests, so a change to the profile, the costs, or the earning basis refreshes them |
| Hide amounts or lock the app | `NativeLongevityOutputsTests.hiddenAmountsAndTheAppLockPublishNoValue` (snapshot, unavailable snapshot, and reminder values are nil); `SystemSurfacePublisher.invalidate()` revokes pending and delivered reminders and reloads the timelines; `LifeTimeWidgetView` shows no value for a locked or hidden snapshot |
| Turn off the reminder | UI `NativeLongevityOutputsTests.testEachOutputHasItsOwnOptInThatStartsOff` (reminder off, widget stays on); a publish with no schedule calls `revoke()`, which removes the pending and delivered requests with the owned prefix |
| Profile deleted | `NativeLongevityOutputsTests.deletingTheProfileTurnsBothOutputsOff` (both off, a new profile leaves both off, also after a relaunch); UI `testEachOutputHasItsOwnOptInThatStartsOff` (delete, then a new profile shows both switches off). The next publish has no values: the writer replaces the snapshot and reloads the timelines, and `revoke()` removes the reminders |

The app has no notification inbox, so a revoked reminder leaves no value in the app.

## Privacy boundary (task 1.1)

`theWidgetSnapshotCarriesNoProfileInputWithTheOutputOffOrOn` encodes the snapshot with the output off and on and checks the absence of each profile marker (`birthYear`, `country`, `choice`, `1990`, `"AA"`, the table version, and others). `NativeLifeTimeReminderTests.theReminderCarriesNoProfileInputWithAProfilePresent` builds the reminders from a profile with the bundled tables ("DE", 1985, female) and checks title, body, identifier, and user info in English and Russian. `NativeLongevityBoundaryTests` keeps the widget, system-surface, and integration folders free of the profile types. The `veyrandi-automation:privacy-reviewer` pass reported no blocking finding; its two should-fix items (a background task for the revoke, the hidden-amounts check in the widget view) are applied.

Accepted tradeoff: an enabled reminder shows the day count and the work-time total on the Lock Screen. This is the required behavior of the spec, behind an opt-in that is off by default and that names the Lock Screen and a paired device. `docs/design/spec/12-setup-spaces-and-privacy.md` records this exception to generic financial notifications.

## Accessibility (task 2.4)

Checked with `.agents/skills/ios-accessibility/SKILL.md`:

- The section "Outside the app" uses system toggles and pickers; each toggle has a visible label that matches its spoken name. Finding: the section header in the secondary color failed the element-detection audit ("Potentially inaccessible text") of `NativeLongevityTests.testTheLifeTimeScreensPassTheAudit`. A run with the section removed passed, which isolated the cause. Fix: the header uses `Color.primary`, as the detail page headers do; the audit passed after the fix (`.local-output/tests-ui-20261202T143428Z-57741.log`).
- Finding: the longer page moved the median row off screen in `testCreateHideRestoreAndDeleteTheProfile`. Fix: the test scrolls back to the row before it asserts.
- Larger text: `testTheOfferAndTheRussianProfilePassTheAuditAtTheLargestTextSize` audits the Russian profile page, which includes the new section, at the largest text size.
- VoiceOver: the widget is one accessibility element. Its label says "Days left: about N" (the visible text has "≈", owner decision 2026-11-27), then the work time of the month as life spent with its period and as-of date. The widget shows no range, so no range is read. Hidden amounts read "Life time, amounts hidden"; the lock reads "Life time, locked". `privacySensitive` covers the values.
- Not checked: a rendered widget with VoiceOver, Bold Text, or the largest text size; no test renders a widget.

## Design review (task 2.5)

`veyrandi-automation:design-reviewer` (screenshots of the outputs test and source): one blocking finding, three should-fix findings, all fixed.

- Blocking: the widget used the `hourglass` symbol, which section 7 forbids for the estimate. Fix: `calendar`.
- With hidden amounts the widget said "Turned off"; with no snapshot it did not use the shared notice. Fix: a `hidden` notice kind ("Amounts are hidden", no figure) and the shared `noSnapshot` notice.
- A reminder with denied notification permission named no state. Fix: the section shows "Notifications are denied in system settings." and a link to the system settings. The switch also loads the notification status before it asks for permission; before, the request did nothing when the status was not loaded.
- The rectangular widget has no as-of date. Fix: the section 16 row says that the small widget shows it.
- Wording: the reviewer asked whether the outputs follow the section 1 rule "of your life". They now do: the widget label says "of your life" and the reminder says "N h of your life, as of DATE".

## Checks (task 3.1)

| Check | Command | Revision | Exit | Log |
| --- | --- | --- | --- | --- |
| Repository check: lint, specs, Python tool tests, project, screen text, privacy manifests, and the package tests | `mise exec -- ./tools/check.sh` | `b2eb11ed9` | 0 | `.local-output/lto-check.log` |
| Card package tests again, after a full disk made their render fail in an earlier `check.sh` run | `mise exec -- swift test --filter VeyrandiCardTests` (102 tests) | `b2eb11ed9` | 0 | `.local-output/lto-card.log` |
| Life-time UI classes: `NativeLongevityOutputsTests`, `NativeLongevityTests`, `NativePersonalFactsTests` (19 tests, including both accessibility audits) | `./tools/test-ios.sh ui VeyrandiUITests/NativeLongevityOutputsTests VeyrandiUITests/NativeLongevityTests VeyrandiUITests/NativePersonalFactsTests` | working tree of `b2eb11ed9` | 0 | `.local-output/tests-ui-20261202T144957Z-32540.log` |
| Audit and Move block tests after the header fix | `./tools/test-ios.sh ui VeyrandiUITests/NativeLongevityTests/testTheLifeTimeScreensPassTheAudit VeyrandiUITests/NativeLongevityTests/testTheDayCountBlockIsAddedOnceAndCanBeHiddenAndMoved` | `04b34f10c` | 0 | `.local-output/tests-ui-20261202T143428Z-57741.log` |
| Strict validation | `./tools/openspec.sh validate add-life-time-outputs --strict --no-interactive` | `b2eb11ed9` | 0 | terminal output |
| Repository check after the merge of `main` (healthy years, life-time scenarios) | `mise exec -- ./tools/check.sh` | `6ad6a390a` | 0 | `.local-output/lto-check-merged.log` |
| Life-time UI classes after the merge: 16 passed, 1 failed (Move block menu) | `./tools/test-ios.sh ui VeyrandiUITests/NativeLongevityOutputsTests VeyrandiUITests/NativeLongevityTests` | `6ad6a390a` | 1 | `.local-output/tests-ui-20261202T161630Z-28904.log` |
| The failed Move block test alone, no code change | `./tools/test-ios.sh ui VeyrandiUITests/NativeLongevityTests/testTheDayCountBlockIsAddedOnceAndCanBeHiddenAndMoved` | `6ad6a390a` | 0 | `.local-output/tests-ui-20261202T164954Z-83266.log` |

`testTheDayCountBlockIsAddedOnceAndCanBeHiddenAndMoved` failed in three runs on the Move block menu (the menu was scrolled under the navigation bar) and passed alone each time with no change to it; stage 2 recorded the same flaky failure. The UI lanes ran on one iPhone 17 Simulator only. Not run: the complete `ui` lane, iPad, large-text and snapshot lanes, a physical device, the Mac scheme (no Mac code changed), and a rendered widget.

## Spec verification (task 3.2)

`veyrandi-automation:spec-verifier` (static, at `b2eb11ed9`): no missing scenario. It rates three scenarios fully covered and four partly covered. The gaps are code-only paths that no test runs: `SystemSurfacePublisher.publish` and `invalidate()` (App target, which has no unit tests, as for the other notification centers), the WidgetKit reload, the widget view, and the removal of pending and delivered requests from the real notification center. These paths are accepted as code-only checks and are listed under Known limits.

## Known limits

- The total in a reminder is fixed when the app schedules it. Each publish replaces the four requests, so the oldest value is at most four weeks old; the body names its period and as-of date.
- A system render of the widget can stay until WidgetKit reloads the timeline.
- The budget share of the warning notifications went from 7 to 3 to give the reminder 4 (the sum stays 64).
- No test calls the real `UNUserNotificationCenter` to remove pending and delivered requests; the revoke code uses the same prefix that the tests check.
