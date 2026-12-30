---
paths:
  - Sources/VeyrandiUI/Motion
  - Sources/VeyrandiUI/DesignSystem/LumenHeroMotion.swift
  - Sources/VeyrandiUI/DesignSystem/LumenWait.swift
  - Sources/VeyrandiUI/Calendar/NativeCalendarPage.swift
  - Sources/VeyrandiUI/Planning/NativeBudgetPaceSection.swift
  - Sources/VeyrandiUI/DesignSystem/LumenSurface.swift
  - Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift
  - Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift
  - Sources/VeyrandiPresentation/Charts/LumenSpectrumMath.swift
  - Sources/VeyrandiPresentation/Charts/LumenSpectrumPaint.swift
  - Sources/VeyrandiUI/CashFlow/NativeOverviewCashFlow.swift
  - Sources/VeyrandiUI/Planning/NativeBudgetReserve.swift
  - Sources/VeyrandiUI/Planning/NativeBudgetLeadCard.swift
  - Sources/VeyrandiUI/Analytics/NativeAnalyticsLead.swift
  - Sources/VeyrandiUI/Analytics/NativeAnalyticsCategoryZoom.swift
  - Sources/VeyrandiUI/ReportSummary/NativeAnalyticsSession.swift
  - Sources/VeyrandiUI/Finance/NativeTransactionDayLine.swift
  - Sources/VeyrandiUI/Finance/NativeTransactionDetail.swift
  - Sources/VeyrandiUI/Finance/NativeTrashList.swift
  - Sources/VeyrandiUI/Finance/NativeTrashThread.swift
  - Sources/VeyrandiUI/Destinations/TransactionsRoot.swift
  - Sources/VeyrandiUI/Navigation/TransactionsPresentation.swift
  - Sources/VeyrandiUI/Destinations/TransactionsPanesView.swift
  - Sources/VeyrandiUI/Destinations/TransactionsRoot+DayLine.swift
  - Sources/VeyrandiUI/Destinations/TransactionsRoot+Results.swift
  - Sources/VeyrandiUI/Destinations/NativeEmptyMonth.swift
  - Sources/VeyrandiUI/Destinations/NativeMonthThreads.swift
  - Sources/VeyrandiUI/Destinations/NativeFirstMarkMotion.swift
  - Sources/VeyrandiUI/RecordUndo/NativeSavedRowMark.swift
  - Sources/VeyrandiUI/RecordUndo/NativeSavedRecordScroll.swift
  - Sources/VeyrandiUI/Records/NativeTransactionDayHeader.swift
  - Sources/VeyrandiUI/CashFlowCharts/NativeOverviewDailyChart.swift
  - Sources/VeyrandiUI/Shaders
  - Sources/VeyrandiUI/DesignSystem/LumenEffects.metal
  - Sources/VeyrandiPresentation/Optics/LumenLight.metal
  - Sources/VeyrandiUI/DesignSystem/LumenLight.swift
  - App/NativeLightOpticsMotion.swift
---
# motion-system Specification

## Purpose
Define the shared native motion tokens of Veyrandi, so that every custom animation reads its duration and curve from one place that follows DESIGN.md.

## Requirements

### Requirement: Native motion reads one token namespace

VeyrandiUI SHALL hold the DESIGN.md section 10 motion tokens in one namespace, and every custom animation in VeyrandiUI SHALL read its duration and curve from it. The tokens MUST equal the section 10 review values until a device check changes them in that one place.

#### Scenario: Token values

- **WHEN** a test reads the namespace
- **THEN** fast is 120 ms, short 200 ms, medium 350 ms, long 450 ms, reduced 100 ms, and stagger 18 ms
- **AND** the settle curve has the control points 0.22, 0.61, 0.36, 1 and the select bounce is 0.1

#### Scenario: A view animates

- **WHEN** the Overview daily chart reveals its columns, the Cash flow block changes mode, or the Difference card shows amounts after hidden mode
- **THEN** the animation reads a duration and a curve from the namespace and no view holds its own literal duration

### Requirement: Continuous input and local updates

A custom scroll effect SHALL use the current position in its own viewport. A change to one plot SHALL keep its controls in place. The interface SHALL keep financial state independent of the animation.

#### Scenario: Reverse a scroll

- **WHEN** a person scrolls a lead out of view and returns to the same offset
- **THEN** the lead has the same position, scale, opacity and blur as before at that offset
- **AND** a card stops its entrance as soon as the scroll stops
- **AND** Reduce Motion removes displacement, scale and blur from both effects

#### Scenario: Change the Overview mode

- **WHEN** the person changes between Over time and Flow
- **THEN** the chart crossfades and the frame settles without a new entrance of the picker or the summary

#### Scenario: Filter the record list or save an edit

- **WHEN** a filter, a local save, a move to Trash or an Undo changes the records in the same book
- **THEN** compatible rows keep their identity while the new result loads and placeholders accept no actions
- **AND** when only the book changed and the query is the same, the list, its summary and its day chart stay on the screen with no blank frame until the new result replaces them
- **AND** a day filter keeps its old position and dated rows of the same revision until the filter and rows change together, with the summary masked and actions disabled while waiting
- **AND** no message about an empty result appears until the current query returns, except the message of a month in which the book has no record
- **AND** when the result arrives, rows from another query cannot reappear as the placeholders disappear
- **AND** an automatic detail in the iPad pane hides its values and accepts no actions until its query matches the list
- **AND** returning to the previous query restores the matching detail and an explicit record choice stays open
- **AND** only the current result is available for export
- **AND** a change to another book or to hidden amounts discards the previous layout

#### Scenario: Save the first record of an empty month

- **WHEN** Transactions is on the screen, a save by the person adds one new record on a day up to today to a month that had none, and the entry sheet closes
- **THEN** the row of the record, the summary, the height of the day line row and its spoken value are final before the motion starts
- **AND** the day line has the full width of the empty month, with the threads of the passed days at the new mark
- **AND** the threads let go of the mark one time, from its day to the two ends of the line, and the line takes its full strength behind them
- **AND** the line then draws back to its place in the row, and the date of the row shows in the free space
- **AND** the motion has the long duration, or the Lumen duration for the first record of the book
- **AND** the empty month and the new result replace each other in one update, with no fade between the two
- **AND** an import, a sync, an undo, a first view or a change of the month shows the final state
- **AND** a filter, another month or another tab stops the motion and shows the final state
- **AND** with Reduce Motion, at an accessibility text size or in a compact height, the final state shows at once

#### Scenario: Change between two months without records

- **WHEN** the person changes from one month without records to another
- **THEN** the threads move to the days of the new month in the fast duration, and a later change continues from the visible position
- **AND** with Reduce Motion the threads of the old month fade to the threads of the new month in the reduced duration

#### Scenario: Return from a record moved to Trash

- **WHEN** the person confirms the move and the save succeeds
- **THEN** the departing page keeps the same record during dismissal with all actions disabled
- **AND** the list reflects the save and a subsequent undo
- **AND** opening an unavailable record still shows the unavailable state

#### Scenario: Move across the reserve

- **WHEN** a person holds the budget mark and drags across days
- **THEN** the cut, dot and readout follow each day directly
- **AND** release or cancellation clears the temporary selection without opening detail
- **AND** the budget name still opens the budget
- **AND** the threads of the Left row on Overview follow the finger in the same way

#### Scenario: Show the previous month as a shadow

- **WHEN** a person taps the month comparison on Overview
- **THEN** the shadow columns come in with the settle motion, and a second tap during the motion reverses it from its current state
- **AND** Overview scrolls the chart into view with the same motion
- **AND** with Reduce Motion the shadow comes and goes at once, and the scroll jumps

#### Scenario: Change the Overview month

- **WHEN** the person chooses another month on Overview
- **THEN** in each frame the caption of the Difference card and its large amount belong to the same month
- **AND** the new amount replaces the earlier one in the frame where the new caption shows, with no cross-fade of the two amounts; the blur of the figure is the motion

#### Scenario: Change the Analytics period twice

- **WHEN** a new period needs a calculation with the same book, day, currency, rates and history choice
- **THEN** the lead keeps a disabled placeholder with neutral threads of equal weight and the previous report is unavailable for actions
- **AND** the ranked list shows neutral bars of equal length while it waits
- **AND** the latest valid result updates the spectrum and a late result cannot replace it
- **AND** the fan and its tap targets use the same geometry in each frame and each thread ends inside its label row
- **AND** a change in the number of groups moves the fan and the content below it continuously unless Reduce Motion is on
- **AND** a new edge row reveals its threads, name and amount together before it accepts taps or gains accessibility focus
- **AND** in each fan label the amount and percentage fit on the same line without truncation
- **AND** the ranked list replaces labels and amounts together without sliding rows over one another
- **AND** on failure the error replaces the placeholder

### Requirement: A saved record settles in its place

After Save, the new record SHALL settle in its day of the list with a thin mark at its leading edge. The mark SHALL stay for 6 seconds, or until Undo, or until the undo banner closes, whichever is first. Only the changed digits of the day sums and of the total SHALL move, and on Overview the column of the day SHALL grow. When the record is in an earlier day out of view, the list SHALL scroll it into view, but not when the row is already visible, when the person scrolled the list after Save, or when a filter or search hides the record; then only the banner shows it. Reduce Motion SHALL show the final state at once and scroll with no animation. Hidden amounts SHALL show and speak no digits. VoiceOver SHALL hear one "Saved" announcement, and the scroll SHALL NOT move its focus. Owner decision 2026-12-30, variant A.

#### Scenario: Save a record to an earlier day
- **WHEN** the person saves a record on the first day of the month while today's records fill the list
- **THEN** the list scrolls the new record into view in its day and the undo banner shows
- Test: `NativeRecordLandingTests.testARecordSavedToAnEarlierDayScrollsIntoView`

#### Scenario: Save a record today
- **WHEN** the person saves a record while today's records are in view
- **THEN** the form closes with no Saved page and keeps its layout until it is gone
- **AND** the new row shows in its day with the mark and the list does not move
- Test: `NativeRecordLandingTests.testARecordSavedTodaySettlesWithoutMovingTheList`

### Requirement: Waits keep the layout

Each wait on iPhone and iPad SHALL use one of the four cases in [section 13](../design/spec/13-state-and-recovery-design.md#waits) of the design, except the launch, the first load of the Overview, the app lock, and the Share extension. A wait SHALL show nothing before the 300 ms hold ends. A wait SHALL NOT add a row or a section for an action, and SHALL NOT replace content that is already on the screen with an indicator. VoiceOver SHALL read a state for each wait that is longer than the hold, except a local save, which keeps the fields of its form readable.

#### Scenario: Calendar month changes

- **WHEN** the person opens another month in the calendar
- **THEN** the title, the mode control, the total, and the grid stay on the page until the new month is ready, and they change together
- **AND** the old month accepts no action and VoiceOver does not read it
- **AND** after the hold, placeholders replace the text of the old month

#### Scenario: Budget period changes

- **WHEN** the person selects another period of the cumulative spending chart
- **THEN** the last chart stays in its frame and accepts no action until the new chart is ready

#### Scenario: Planning form opens

- **WHEN** the person opens a goal, budget, or cash budget form
- **THEN** the form shows its fields at once
- **AND** the fields accept no input while the draft is saved

#### Scenario: Action runs in a button

- **WHEN** an action of a settings, backup, sync, or AI service button takes longer than the hold
- **THEN** the button shows a spinner in its reserved space and keeps its size
- **AND** no other row of the page moves
- **AND** with Reduce Motion the spinner is a static symbol

#### Scenario: Restore preparation is canceled

- **WHEN** the person cancels the preparation of a restore
- **THEN** the page returns to its fields with no failure text and no accepted restore

### Requirement: Trash thread
The Trash page SHALL show one thread with a loop for each removed group, the newest removal first in the reading direction. The lit part of a loop SHALL show the share of the 30 days that is left. The thread SHALL show at most twelve loops; a waiting group SHALL get a loop when the page opens again or when no visible loop is left. When Trash is empty, the thread SHALL show one dashed loop with no lit part: the free place for a record. The thread SHALL use the shared thread paint and its dash. It SHALL move only after a restore, one time, and SHALL have no loop of motion. VoiceOver SHALL skip the thread, because the rows and the text of the page state the same facts.

#### Scenario: First view
- **WHEN** the Trash page opens
- **THEN** the thread shows its still picture with no entrance

#### Scenario: Restore a record
- **WHEN** a restore succeeds while the page is visible
- **THEN** the loop of the record goes back into the thread one time, in the Lumen duration
- **AND** the other loops keep their places
- **AND** the row leaves the list at once and does not wait for the thread

#### Scenario: Restore the last record
- **WHEN** the last record leaves Trash through a restore
- **THEN** the thread becomes straight
- **AND** it keeps its place on the page
- **AND** when the row is gone, the text of the empty state fades in below the thread, where the records were
- **AND** when the thread is straight, the dashed loop of the free place fades in on it one time

#### Scenario: Restore from a covering page
- **WHEN** the restore occurs on the detail or in the review sheet
- **THEN** the loop of the record starts to move the long duration after the Trash page is visible again

#### Scenario: Final removal
- **WHEN** the deadline of a record passes or the book changes without a restore
- **THEN** the thread shows the new still picture with no movement

#### Scenario: Reduce Motion or Low Power Mode in Trash
- **WHEN** Reduce Motion or Low Power Mode is on
- **THEN** the returned loop fades out in the reduced duration, with no movement, and the other loops stay visible
- **AND** after the last restore the empty state with the dashed loop replaces the list at once

### Requirement: Category branch to its page

A category branch of the Analytics lead SHALL open the page of its category with the native zoom from the label of that branch, and Back SHALL return to that label. With Reduce Motion the pages SHALL cross-fade. The branch "Other" and each other link on Analytics SHALL keep the standard push.

#### Scenario: Open a category and return

- **WHEN** the person taps a category branch and then taps Back before the zoom ends
- **THEN** the page returns to the branch, and Analytics accepts the next tap

#### Scenario: Cancel the return gesture

- **WHEN** the person starts the return gesture on the category page and releases it before the threshold
- **THEN** the category page stays open and complete

#### Scenario: Category page with Reduce Motion

- **WHEN** Reduce Motion is on and the person taps a category branch
- **THEN** the category page fades in with no zoom

### Requirement: Native shader effects
The native app SHALL use a frost reveal when amounts are shown or the app unlocks, an ink bleed when a budget goes over, a scrub lens under the finger on charts, and a scan sweep while a document is read. With Reduce Motion, frost, ink, and lens SHALL NOT play and the sweep SHALL be still. An effect SHALL NOT change layout.

#### Scenario: Reduce Motion
- **WHEN** Reduce Motion is on and the person shows hidden amounts
- **THEN** the amounts show at once without the frost

### Requirement: Light in a page transition

Each page SHALL have its own light. In a push or a pop, the light of a page SHALL move with that page and SHALL NOT stay fixed to the screen. The change from the mood of a root to the neutral light of a pushed page SHALL occur with the page and not as a separate animation.

#### Scenario: Push from a root

- **WHEN** the person opens a detail page from a root that shows the mood of the month
- **THEN** the mood light leaves with the root, and the neutral light enters with the detail page

#### Scenario: Interactive pop

- **WHEN** the person drags a pushed page back and then releases it before the threshold
- **THEN** each light stays attached to its page during the drag and returns with it

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the person opens or closes a pushed page
- **THEN** the light of the old page cross-fades to the light of the new page with no movement, in the reduced duration

### Requirement: Aurora loop on a pushed page and under a sheet or a cover

The aurora loop SHALL run on a pushed page under the same conditions as on a root: the page is on screen, the scene is active, Reduce Motion is off, and Low Power Mode is off. While a sheet is open above a page, the light of that page SHALL stay visible and its loop SHALL stop. While a full-screen cover, such as Settings, hides a page, the loop of its light and each hero loop of the page SHALL stop. The loop SHALL continue from the same frame when the sheet or the cover closes.

#### Scenario: Pushed page

- **WHEN** a detail page is on screen with Reduce Motion off and Low Power Mode off
- **THEN** its neutral aurora moves in the loop

#### Scenario: Sheet above a page

- **WHEN** the person opens a sheet above a page that shows the light
- **THEN** the aurora of the page stays visible and does not move while the sheet is open

#### Scenario: Full-screen cover

- **WHEN** Settings covers the Overview root
- **THEN** the light and the hero of Overview draw no new frame

#### Scenario: Sheet or cover closes

- **WHEN** the sheet or the cover closes
- **THEN** the loop continues from the frame at which it stopped, with no jump

#### Scenario: Reduce Motion or Low Power Mode

- **WHEN** Reduce Motion or Low Power Mode is on and a pushed page is shown
- **THEN** the aurora is still, and no new frame is drawn for it
