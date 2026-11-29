# Design

## Context

See proposal.md for the motivation. The current state:

- `RootChrome` puts `SpaceMenu` in a scroll header and reads its visibility through geometry preferences (about 60 lines) to swap the avatar and the collapsed subtitle.
- `NativeRootPeriodStepper` is a generic three-part control. Overview, Transactions (`NativeTransactionsMonthStepper`), and Analytics (`NativeAnalyticsLead`) each build one and own their period state.
- `NativeTransactionSummary` shows a count and one line for each currency.
- The prototype of the selected design is `Sources/VeyrandiUI/Chrome/RootTopMonthRowPrototype+Previews.swift`, with renders in `.local-output/root-top-prototype/` (`row-*.png`). It is a preview with fixed fixtures.

Constraints: the deployment target is iOS 26.0; only `Sources/VeyrandiUI/DesignSystem` draws the light and the veil; the haptics table of DESIGN.md section 10 permits only native feedback for navigation; another session edits `docs/design/*` and the String Catalog in the same checkout.

## Goals / Non-Goals

**Goals:**

- One shared period row view for the three roots, with no knowledge of months or weeks.
- Less shell code: remove the space-menu header row.
- Keep the period state where each root owns it now.

**Non-Goals:**

- No space list or space switching. That waits until spaces persist.
- No change to the example-data banner, the More menu, Search, or the Add button.
- No change to the Overview hero or the Analytics lead content below the period control.
- No period row on Capital or Planning.

## Decisions

1. **One generic `RootPeriodRow` view in `Chrome` replaces `NativeRootPeriodStepper`.** Its input is an ordered list of period items (identifier, name, caption, selected flag), a selection callback, and a menu builder. Each root maps its own period state to the items. Alternative: a row for each root. Rejected: three copies of the scroll and accessibility code.

2. **Native horizontal scrolling with view-aligned snapping, not a custom drag gesture.** The row is a horizontal `ScrollView` with `scrollTargetLayout`, `scrollTargetBehavior(.viewAligned)`, and `scrollPosition(id:anchor:)` at the leading edge; a leading content margin puts the snapped word on the title edge. The system supplies the physics, so no new motion token is needed. Alternative: `DragGesture` with a velocity spring. Rejected: section 10 keeps that for a custom gesture and it needs an owner decision.

3. **The scroll position and the period state stay two values that follow each other.** The root owns the period. The row sets its scroll position when the period changes from the menu, a tap, or VoiceOver, and reports a new period when the scroll comes to rest on another word. The latest input wins.

4. **The selected word is a `Menu`; the other words are buttons.** The selected word is the one element with the label, the value, and the adjustable action. Each other word stays a button whose label is its name and its caption, so VoiceOver can read the result of an earlier period and a UI test can find the word by its identifier. The prototype hid the other words; production does not, because a hidden word has no route to its result.

5. **Period results come from one read for each root, off the main actor.** The read returns the net result in the reporting currency for each period inside the data bounds, or no value when a conversion is not available. It uses the existing calculation and rate services; it adds no new financial rule. The row shows names at once and adds captions when the read returns. A new book version or a new Analytics range starts a new read and cancels the old one. Alternative: compute in the view. Rejected: business rules stay apart from views.

6. **Visibility of the row drives the collapsed state, through the existing geometry preference.** `RootChrome` already measures the header against the viewport, and an archived change (`fix-native-root-header-composition`) made that measurement reliable inside a native List host. The period row publishes its frame and its selected name through the same preference in place of the space Menu. Capital and Planning publish the frame of a one-point marker. Alternative: `onScrollVisibilityChange`. Rejected: it is not proven inside a List header here, and the proven mechanism costs no new code.

7. **`SpaceMenu` moves from the scroll header to the avatar.** The code already lists the local books and opens another one, so the list must stay reachable. With more than one book, `SpaceAvatarButton` shows `SpaceMenu` with the monogram as its label; with one book it stays the Settings button. The identifiers `shell.space.list` and `shell.space.settings` stay inside the menu; `shell.space.menu` is removed. The sidebar header parts do not change.

8. **Summary tiles use `lumenCard` with the existing income and overspend hues.** The figure uses the Lumen figure font with smaller minor units, through the existing amount display path of `ios-amount-display`. The tiles replace the body of `NativeTransactionSummary`; `NativeTransactionDayHeader` in the same file does not change.

9. **No added haptic and no decorative motion.** The prototype has a selection haptic; production does not, because the haptics table of section 10 gives navigation only native feedback. The period name changes with the scroll. A menu selection scrolls on `Motion.settle()`, and with Reduce Motion it moves at once.

10. **Documents first, in one small edit.** `docs/design/spec/03-information-architecture.md` gets the new header rule, and `docs/design/decision-log.md` gets the entry of 2026-11-23 (space by avatar only; period row; reporting-currency captions; per-currency tiles; no light in controls). Check the Git status of these files before the edit, because another session works in `docs/design`.

## Risks / Trade-offs

- [Later periods are out of view when an earlier period is selected] → The current-period command is the first item of the period menu, and a drag toward the trailing edge goes back. Inspect on the Simulator; if people miss it, a later change can add a visible return control.
- [The newest-first order is the reverse of the usual time direction] → Accepted by the owner in the prototype review. The year captions mark the year boundary.
- [View-aligned snapping with words of different widths was not operated in the prototype] → Task 3.4 operates the drag and the tap on the Simulator before the roots change. If snapping is not reliable, stop and report; do not add a custom gesture without a decision.
- [The result read can be slow for a long history] → Names show first; captions arrive later; the read is cancelled when its input changes.
- [The collapsed title can be tight in Russian at large text sizes without the avatar swap] → The avatar still leaves the bar when the title collapses, and the existing collapsed-title scenario stays as a UI test.
- [Many UI tests find the header through shared support code] → Change `ShellRootHeaderTestSupport` first, then the tests that use it.
- [`extend-surface-layers` names the space-name capsule] → Record the conflict in that change when its owner next edits it; this change does not edit it.

## Open Questions

- The exact week name on Analytics (for example "21–27 Sep") follows the current stepper text. If it is too long for the row on iPhone, shorten it during the Simulator inspection.
