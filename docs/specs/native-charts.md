---
paths:
  - Sources/VeyrandiUI/Charts
  - Sources/VeyrandiUI/SubscriptionCharts
  - Sources/VeyrandiApplication/Subscriptions/NativeChargeCourse.swift
  - Sources/VeyrandiUI/PlanningFields/NativeChargeCourseView.swift
  - Sources/VeyrandiUI/PlanningFields/NativeChargePins.swift
  - Sources/VeyrandiUI/PlanningFields/NativePlanRow.swift
  - Sources/VeyrandiUI/Marks/NativeTimeRing.swift
  - Sources/VeyrandiUI/Subscriptions/Review
  - Sources/VeyrandiUI/NetWorth
  - Sources/VeyrandiUI/Capital/NativeCapitalSnapshots.swift
  - Sources/VeyrandiUI/Destinations/NativeCapitalSnapshotsPage.swift
  - Sources/VeyrandiUI/Planning/NativeBudgetPaceChart.swift
  - Sources/VeyrandiUI/Planning/NativeBudgetPaceDaysPage.swift
  - Sources/VeyrandiUI/Planning/NativeBudgetPacePlot.swift
  - Sources/VeyrandiUI/Planning/NativeBudgetPaceSection.swift
  - Sources/VeyrandiUI/Planning/NativeBudgetPaceText.swift
  - Sources/VeyrandiUI/OverviewTiles/NativeBalanceBarGeometry.swift
  - Sources/VeyrandiUI/OverviewTiles/NativeCapitalBalanceBar.swift
  - Sources/VeyrandiUI/Finance/NativeBalanceHistorySection.swift
  - Sources/VeyrandiUI/Finance/NativeBalanceHistoryText.swift
  - Sources/VeyrandiUI/Purchases/NativeAnswerThread.swift
  - Sources/VeyrandiUI/Purchases/NativePatternThreads.swift
  - Sources/VeyrandiUI/Purchases/NativePurchasePatternsPage.swift
  - Sources/VeyrandiApplication/Purchases/NativePatternBoard.swift
  - Sources/VeyrandiUI/Finance/NativeBalanceLevel.swift
  - Sources/VeyrandiUI/Finance/NativeBalanceLevelView.swift
  - Sources/VeyrandiUI/DesignSystem/NativeChartStyle.swift
  - Sources/VeyrandiPresentation/Charts/NativeChartStyle.swift
  - Sources/VeyrandiUI/DesignSystem/NativeChartValue.swift
  - Sources/VeyrandiUI/DesignSystem/LumenGatherMark.swift
  - Sources/VeyrandiUI/DesignSystem/LumenGatherMath.swift
  - Sources/VeyrandiUI/CategoryReport/NativeCategoryPage.swift
  - Sources/VeyrandiUI/CategoryReport/NativeCategoryLead.swift
  - Sources/VeyrandiUI/CategoryReport/NativeCategorySections.swift
  - Sources/VeyrandiUI/CategoryReport/NativeCategoryText.swift
---
# native-charts Specification

## Purpose
Native charts define the presentation of the chart forms of the app outside the Overview cash flow block: color roles, hidden amounts, trend lines, budget, net worth, balance, and subscription charts, small bars, accessibility, and motion.

## Requirements

### Requirement: Chart color roles and hidden amounts

Every native chart SHALL draw its marks with the asset colors of the token
source: the chart ink and the neutral color of the selected palette, the
positive and negative status colors, and the category identity colors. The
palette mark SHALL show only the one lit part of a chart, such as the current
period of a trend line or of a period comparison. A neutral track SHALL be the chart ink at low
alpha. A chart SHALL NOT read a color from a system fill.

#### Scenario: Palette change recolors the marks

- **WHEN** the person selects another palette in Settings
- **THEN** the ink, neutral, and lit marks of every open chart take the colors of that palette without a relaunch

### Requirement: Hidden amounts on native charts

When amounts are hidden, every track, gridline, and axis date SHALL stay, and
every mark, rule, guide, annotation, readout value, percent, direction word, and
spoken value SHALL hide.

#### Scenario: Hidden amounts keep the tracks

- **WHEN** amounts are hidden on a screen with a budget bar, a share track, a trend line, and a pace chart
- **THEN** each bar and track shows its empty track, the line charts show their gridlines and dates only, and no amount, percent, or direction word is shown or spoken

### Requirement: Trend line of one measure

A trend line of one measure, such as net worth or a balance, SHALL draw the
periods before the current period in the neutral color with a 2 pt stroke and
the current period in the palette mark with a 2.5 pt stroke and an end dot. The
two lines SHALL meet at the last point before the current period. A missing
value SHALL break the line, and no change SHALL be drawn or inferred across the
break.

#### Scenario: Current month meets the earlier months

- **WHEN** a trend line has month-end points for April to August and a point for today in September
- **THEN** April to August draw as one neutral line, August to today draws as one heavier tinted line that starts at the August point, and today has the end dot

#### Scenario: Missing snapshot

- **WHEN** the June point has no value
- **THEN** the line has two runs, April to May and July to today, with no segment across June

### Requirement: Trend line selection and spoken values

A selected point SHALL show a thin neutral guide and a larger mark and SHALL
update its readout at once. Every point SHALL have an accessible label with its
date and its exact amount text, and the chart SHALL supply an audio graph whose
spoken values are the exact amount texts.

#### Scenario: Select a point

- **WHEN** a person selects a point of a trend line
- **THEN** a thin neutral guide and a larger mark show and the readout updates at once
- **AND** the accessible label and the audio graph value of each point are its date and its exact amount text

### Requirement: Net worth history

The Net worth detail SHALL show the history of month-end net worth snapshots and
today. With three or more complete snapshots it SHALL show the trend line with a
range control that offers only covered ranges and All, and with fewer it SHALL
show the dated figures as a two-point comparison. The chart SHALL label its
first and current dates and the amount gridlines in the reporting currency.
At rest the readout SHALL show the dates of the shown range and its change. When
the range has no comparable change, the readout SHALL show only the dates: no
value, no "Unavailable", no change caption, and nothing for assistive technology
to read about a change.

#### Scenario: Seven points with a range control

- **WHEN** the history has six complete month-end snapshots and today
- **THEN** the trend line shows all seven points, the range control offers the recent months and All, and selecting a month-end mark shows that month's value and its change since the previous month end

#### Scenario: Two snapshots

- **WHEN** the history has only two complete snapshots
- **THEN** no line draws, both dated values show as figures, and the caption says that the chart starts at the third snapshot

#### Scenario: No comparable change

- **WHEN** the first point of the shown range is a saved month end, so the range has no change
- **THEN** the readout shows the dates of the range above the line, with no value and no change caption
- **AND** a range with a change shows the change and its caption as before

#### Scenario: Range control hides uncovered ranges

- **WHEN** fewer than three snapshots fall in the recent range
- **THEN** the range control is absent and the chart shows All

### Requirement: Net worth snapshot selection and list

Selecting a snapshot mark SHALL show its date, its value, and its change since
the previous snapshot, and SHALL offer its detail. A Snapshots list SHALL be the
list equivalent and SHALL open the same detail. The list SHALL show the newest
snapshot first. An incomplete snapshot SHALL break the line and SHALL show as
unavailable in the list. "Show as list" SHALL go to the full list and SHALL not
change the tab; a page with no list SHALL not offer it. On the Net worth page the
list is on the same page. On Capital the Snapshots section SHALL show the three
newest snapshots, and with more than three a "Show all" row. "Show all" and "Show
as list" SHALL open the page with the full list, so a VoiceOver user reaches each
snapshot from the chart and from the section.

#### Scenario: Select a snapshot

- **WHEN** a person selects a snapshot mark or its row in the Snapshots list
- **THEN** its date, its value and its change since the previous snapshot show, and the same detail opens
- **AND** an incomplete snapshot breaks the line and shows as unavailable in the list

#### Scenario: Show as list on Capital

- **WHEN** a person taps "Show as list" under the Capital chart
- **THEN** Capital stays the selected tab and opens the Snapshots page with the full list
- **AND** the Net worth page and Capital list their snapshots newest first

#### Scenario: Short list on Capital

- **WHEN** Capital has more than three snapshots
- **THEN** its Snapshots section shows the three newest and the "Show all" row
- **AND** "Show all" opens the full list of snapshots, and Back returns to Capital
- **AND** with three snapshots or fewer the section shows them with no "Show all" row

### Requirement: Capital balance bar

The Net worth detail SHALL show the assets of today as one bar: the net worth as
an ink segment and the liabilities as an outlined segment at the end, with a key
that names Net worth and Liabilities. The segments SHALL share the bar in
proportion to the exact totals. A negative net worth SHALL show the liabilities
only.

#### Scenario: Assets with a liability

- **WHEN** assets are EUR 12979.00 and liabilities EUR 1920.00
- **THEN** the ink segment covers the net worth share of the bar and the outlined segment covers the remaining liability share

### Requirement: Capital balance bar without values

A missing asset or liability total and hidden amounts SHALL show the empty track
and no key. The bar SHALL be decorative; the figures of Assets, Liabilities, and
Net worth SHALL carry the values.

#### Scenario: Incomplete valuation

- **WHEN** the asset total is unavailable
- **THEN** the bar shows its empty track only

### Requirement: Account balance history

The account page SHALL open with one block in each window width: the caption
Balance with the date, the balance as a hero figure of the Capital tab, and the
balance level. The balance level is a step line from the opening date to today in
the currency of the unit. It has one slot of equal width for each day. The line
SHALL change only on a day with a record or a reconciliation difference, in the
middle of the slot of that day, and SHALL stay level between those days. In the
life-time unit the line shows the stored time at the rate of each day, so a new
rate also changes the line. An account without records SHALL show one level line:
at half height, or below the zero line when the balance is negative. The scale of the
line SHALL be at least 10 percent of the largest balance, so that a small record
makes a small bend. The line has no amount axis, because the figure, the rows
below it, and the scrub show the exact amounts.

#### Scenario: An account without records

- **WHEN** a savings account opened on 1 April 2026 with EUR 8700.00, it has no records, and today is 24 September 2026
- **THEN** the figure shows EUR 8700.00, the line is level from the first day to the last day, and the Opening balance row shows EUR 8700.00 and 1 April 2026

#### Scenario: The first record

- **WHEN** the person then records an expense of EUR 1200.00 on 20 September 2026
- **THEN** the line steps down in the slot of 20 September, the figure shows EUR 7500.00, and the Opening balance row shows EUR 8700.00

#### Scenario: Opened today

- **WHEN** the account opened today with a record on the same day
- **THEN** the line has one day slot and steps in its middle

### Requirement: Account balance history rows and states

The Opening balance row SHALL be the opening amount on the opening date, before a
movement of that day. The Lowest balance row SHALL show only when the lowest
balance is less than the opening balance and less than the balance today. The
comparison uses money, also when the page shows time. The earlier months SHALL be neutral and the current month SHALL be the tinted current
period with the end dot. A balance below zero SHALL show the zero line. A balance
that the app cannot calculate SHALL show the word Unavailable and no line. The
reason SHALL show only before the opening date. The line below the figure SHALL
name the Deficit and the state of the account today. It SHALL keep its place and
hide its text while the figure shows another day.
Hidden amounts SHALL keep a flat track and the opening date, and hide the line,
the amounts, the Deficit state, the Lowest balance row, and Cover with a transfer.

#### Scenario: One month of balances

- **WHEN** an account opened on 1 September with EUR 2000.00, an expense of EUR 150.00 is on 10 September, an income of EUR 100.00 is on 20 September, and today is 24 September
- **THEN** the line has 24 day slots, the Opening balance row shows EUR 2000.00 on 1 September, the Lowest balance row shows EUR 1850.00 on 10 September, and the figure shows EUR 1950.00

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden
- **THEN** the figure shows the hidden mark, the line is a flat track, and VoiceOver says that amounts are hidden

### Requirement: Account balance history motion and selection

After a saved record, correction, or reconciliation changes the balance and no
sheet covers the page, the line SHALL bend once from the old line to the new line
over the long duration. The bend starts at the first changed day and moves to both
ends, and the changed digits of the figure roll at the same time. A reconciliation
with no difference SHALL draw one ring from the end dot. The first display of the
page, a new day, a new rate, another unit, and another language SHALL have no motion. With Reduce Motion the old line SHALL fade to the new
line in the reduced duration, and the new figure SHALL show at once, with no ring.

A tap on the line SHALL show the balance and the date of that day, and a second
tap SHALL return the figure and the date to today. A touch hold SHALL show the day
below the finger from its start and as it moves, SHALL NOT start the back swipe of
the page, and a release SHALL return to today. A vertical
swipe that starts on the line SHALL scroll the page. The date SHALL always be the
day of the balance that the figure shows.

#### Scenario: Save a record from the account page

- **WHEN** the person saves an expense in the sheet of the account page
- **THEN** the sheet closes, and then the line bends from the day of the record while the digits roll

#### Scenario: VoiceOver steps through the changes

- **WHEN** VoiceOver has focus on the balance history and the person swipes down
- **THEN** VoiceOver speaks the date and the balance of the previous day with a change

### Requirement: Budget pace chart

The budget detail of an expense-limit budget SHALL show, for the period that
contains today, the cumulative recorded spending of the period as a daily step
line from the period start to today, the limit as a dashed rule, and a today
marker. A readout above the plot SHALL show the spending so far, the dates of
the period, and the remaining amount, or the amount over the limit with the
negative symbol and the word Over.

#### Scenario: Under the limit

- **WHEN** a monthly budget of EUR 400.00 has recorded spending of EUR 48.30 on 2 September and EUR 18.50 on 3 September, and today is 24 September
- **THEN** the step line rises to EUR 48.30 on 2 September and to EUR 66.80 on 3 September, holds EUR 66.80 through today, the limit rule sits at EUR 400.00, and the readout shows Spent EUR 66.80 and EUR 333.20 left

### Requirement: Budget pace chart states

The part of the line above the limit SHALL draw in the negative color. Days
after today SHALL stay empty. The chart SHALL NOT draw an even-pace line or an
even-pace tick until the domain model defines the even-pace basis. A period
whose source inputs are incomplete SHALL show its state text and no chart.
Hidden amounts SHALL keep the baseline, the limit rule, and the today line and
SHALL hide the series and the readout values.

#### Scenario: Over the limit

- **WHEN** recorded spending reaches EUR 507.72 against a limit of EUR 400.00
- **THEN** the line above EUR 400.00 draws in the negative color and the readout shows Over EUR 107.72 with the negative symbol

#### Scenario: Past period

- **WHEN** the person opens a period that ended before today
- **THEN** the step line covers the whole period and the today marker is absent

### Requirement: Budget bar

Every budget row SHALL show a bar of the current period's spending over its
capacity on a neutral track. The fill SHALL be the chart ink, or the identity
color of the category when the budget selects exactly one category. The bar
SHALL be decorative; the row text SHALL carry the amounts.

#### Scenario: Within the limit

- **WHEN** spending is EUR 243.10 of a EUR 250.00 limit
- **THEN** the fill covers 97 percent of the track and the row says EUR 6.90 left

### Requirement: Budget bar overflow and missing values

An over budget SHALL fill to the limit, keep a surface gap, draw the overflow in
the negative color, and state Over with the negative symbol and the amount; an
overflow shorter than its cap SHALL stay hidden. A missing capacity or
incomplete spending SHALL draw a dashed empty track and the state text. Hidden
amounts SHALL draw the empty track and no status words.

#### Scenario: Over the limit

- **WHEN** spending is EUR 168.40 of a EUR 120.00 limit
- **THEN** the fill reaches the limit, the overflow draws in the negative color after a gap, and the row says Over EUR 48.40 with the negative symbol

### Requirement: Subscription 12-month plan

A Subscription costs page SHALL show the planned charges of every active
subscription for the 12 calendar months after the month of today, from each
subscription's schedule and effective terms, in the person's reporting currency.
The caption SHALL name the range and say that the amounts are planned. When a
schedule or its terms end inside the window, the months after that end SHALL
hold no charges. The row and the caption SHALL say that a subscription ends
only when the person cancelled it. When only its price or schedule terms end,
they SHALL say until when its charges are planned.

#### Scenario: Price period ends inside the window

- **WHEN** a subscription that is not cancelled has terms through 24 September 2027 and the window ends on 30 September 2027
- **THEN** its row says Planned until 24 September 2027 and does not say that it ends

#### Scenario: Cancelled subscription

- **WHEN** the person cancelled a subscription through 31 December 2026
- **THEN** its row says Ends on 31 December 2026

#### Scenario: Three monthly subscriptions

- **WHEN** three subscriptions charge EUR 9.99, EUR 2.99, and EUR 23.91 every month
- **THEN** By month shows twelve equal spokes, the readout says Average a month EUR 36.89 and that every month is the same, and By subscription orders Domain renewal, Music streaming, Cloud storage with shares 65, 27, and 8 percent

### Requirement: Subscription plan chart shape

By month SHALL draw 12 spokes clockwise from the first month at 12 o'clock with
a smooth closed curve. By subscription SHALL draw one spoke per subscription,
largest first, with straight edges, and SHALL need at least three subscriptions;
with fewer it SHALL show the rows only and say why. The scale SHALL start at
zero with three hairline rings at round amounts. The area SHALL use the planned
stripes in the ink over a faint ink base with an ink outline and ink points.

#### Scenario: Two subscriptions

- **WHEN** only two subscriptions are active
- **THEN** By subscription shows the rows and a note that a radial plot needs at least three subscriptions

### Requirement: Subscription plan readout and selection

Each spoke label SHALL be a button. The readout at rest SHALL show the average
month, the 12-month range, and the largest month, or that every month is the
same, or the largest subscription. A selection SHALL draw a thin ink guide on
its spoke, enlarge its point, dim the other points, and show the amount, the
charge count, and the largest charge; a second tap SHALL clear it.

#### Scenario: Yearly renewal

- **WHEN** one subscription charges EUR 23.91 once a year in October and the others monthly
- **THEN** October is the largest month, the readout names it with its amount, and selecting October shows its charge count and the largest charge

### Requirement: Subscription plan rows and other currencies

The rows below SHALL be the list equivalent with whole-percent shares that add
up to 100 by the largest remainder. A subscription whose terms are in another
currency SHALL stay out of the plot and SHALL be named with its original amount.
Hidden amounts SHALL hide the plot and the amounts and keep the names.

#### Scenario: Subscription in another currency

- **WHEN** the terms of a subscription are in another currency
- **THEN** it stays out of the plot and is named with its original amount
- **AND** the rows below show whole-percent shares that add up to 100 by the largest remainder

### Requirement: Subscription price history

The subscription detail SHALL show the price of the subscription over time as a step line when it has two or more terms in one currency: each step SHALL be labeled with its amount and its start day, a today rule SHALL separate recorded prices from planned prices, and the line after today SHALL be dashed. With one term or terms in different currencies the detail SHALL show no chart. Hidden amounts SHALL show no chart.

#### Scenario: Announced price rise

- **WHEN** a subscription charges EUR 12.99 until 21 November and EUR 15.99 from 22 November, and today is 24 September
- **THEN** the line steps up on 22 November after the today rule, the second step is dashed, and both steps are labeled with their amounts

### Requirement: Charge course

The subscription page and the sheet of a repeating payment SHALL show the price
as the lead, then the charge course: at most 5 charges before today and at most
6 after today, each as a pin at its true date. The height of a pin SHALL follow
the amount, with a lowest height of 8 points, and a price of
zero SHALL have no pin. A paid charge SHALL be solid. A
charge before today with no recorded payment SHALL be an outline, a skipped charge
SHALL be a low mark, and a planned charge SHALL have the stripes of planned data. The
tint SHALL mark today only. The two months below the course SHALL be the ends of its
axis, and today is always on the axis. A tap on a pin SHALL show its date, its state in
words, and its amount below the course, with the estimate mark and the sign of an
income. A charge with an unknown price SHALL have a dashed
outline and the text Price not set. With hidden amounts, or with more than one
currency, the pins of all charges that are not skipped SHALL have the same height.

After a saved change, a pause, or a resume, the pins SHALL move one time from the
old course to the new course when the form is closed. With Reduce Motion, the new
course SHALL show at once.

#### Scenario: A price that rises

- **WHEN** a monthly subscription of 10 EUR costs 12 EUR from 1 December
- **THEN** the pins before December are lower than the pins from December
- **AND** a tap on the December pin shows its date and 12 EUR

#### Scenario: Pause a repeating payment

- **WHEN** the person pauses a monthly payment for November and December and closes the form
- **THEN** the first planned pin moves to 1 January
- **AND** the pins do not move while the form is open

#### Scenario: Read the course with VoiceOver

- **WHEN** VoiceOver is on the course and the person swipes up
- **THEN** VoiceOver reads the date, the state, and the amount of the next charge

### Requirement: Rows of subscriptions and repeating payments

A row of a subscription or of a repeating payment SHALL show the category icon,
the name, the date of the next charge, the amount, and the repeat. A ring around
the icon SHALL show the part of the current cycle that has passed from the last
charge to the next charge; a skipped charge does not count. Before the first charge,
the cycle SHALL be as long as the time between the next two charges. A charge of today
with no recorded payment SHALL be the next charge. The ring SHALL be a
thread mark: a solid line for the passed part, a dashed line for the rest, and a
head in the tint at today. A paused, ended, or archived plan, and a plan with no more
charges, SHALL have a dashed ring with no head. An ending plan SHALL keep its ring and
its date while a charge remains. Each of these states SHALL also be in words. An active plan SHALL NOT show the word
Active in its row. At an accessibility text size the row SHALL have no icon and no
ring. It SHALL show the name, then the next charge and the price as one text, with
no year for a date of this year. The row of a repeating payment SHALL also show the
repeat. The page of a subscription shows its repeat.

#### Scenario: Read the subscription list

- **WHEN** a monthly subscription has its last charge on 24 October and today is 4 November
- **THEN** its row shows the amount, 24 November, and a ring that is 11 of 31 days full

#### Scenario: Paused subscription

- **WHEN** a subscription is paused
- **THEN** its row shows Paused, a dashed ring, and no next date

### Requirement: Subscription cost views

The Subscription costs page SHALL show, under the plan and in this order, a
renewal calendar, a what-if, a charge stream, share tracks, and a month or 12
months switch for the rows. Hidden amounts SHALL hide every view and the switch and SHALL keep the
view names.

#### Scenario: Hidden amounts on the costs page

- **WHEN** amounts are hidden on the Subscription costs page
- **THEN** the calendar, the stream, the share rows, the switch, and the what-if hide, their section names stay, and the rows keep the subscription names without amounts

### Requirement: Subscription renewal calendar

The renewal calendar SHALL show the 12 months of the plan. Each month SHALL have
its name, its whole amount, and a hairline ring with one disc for each charge.
The area of a disc SHALL follow the amount of the charge on one scale for the
year, and a small or free charge SHALL keep a visible bead. The discs of a month
SHALL not overlap and SHALL stay inside the ring. The discs SHALL use the planned
stripes and the ink outline of the plan. The amount of a month more than 15
percent above the average month SHALL be stronger. The calendar SHALL have no
legend.

#### Scenario: Renewal calendar

- **WHEN** October has a charge of EUR 23.91 and two charges of EUR 9.99 and EUR 2.99 in a plan whose other months hold EUR 12.98
- **THEN** the October ring holds three discs, the disc of EUR 23.91 is the largest of the year, and the amount EUR 37 is stronger than the other amounts

#### Scenario: One large yearly charge

- **WHEN** a plan has a yearly charge of EUR 1,200 and a monthly charge of EUR 2.99
- **THEN** the month of the yearly charge shows one large disc, and the monthly charge shows as a bead in each month

#### Scenario: VoiceOver reads a month

- **WHEN** VoiceOver focuses October
- **THEN** it reads the month, the planned amount, the count of charges, the largest charge with its name and amount, and that the month is above the average month
- **AND** in By subscription it reads the name of the subscription first and does not repeat it as the largest charge

### Requirement: Subscription plan and calendar connection

The renewal calendar SHALL follow the plan and SHALL be directly under it. A month
that the person selects in the plan or in the calendar SHALL be selected in the
two: its highlight moves to the month, its discs fill with ink, a disc
with sufficient space shows the mark of the service or the first letter of the
subscription, and the other
discs dim. By subscription SHALL show the charges and the amounts of the
subscription in the readout and SHALL reduce each other disc to a bead; the discs
of that subscription SHALL fill with ink only when the person selects it. The
calendar title SHALL name that subscription. A tap
on a month SHALL return the plan to By month. The charges of the selection and
Clear selection, which is the first row, SHALL be under the calendar, so a
selection does not move it. The charges of a selected month SHALL keep the row of
a switched-off subscription, with its amount struck through, and the link
to a selected subscription SHALL stay, so a what-if switch stays in its place.

#### Scenario: Month selected in the calendar

- **WHEN** By subscription is shown and the person taps October in the calendar
- **THEN** the plan shows By month with October selected, each disc returns to its size, and the charges of October show under the calendar

#### Scenario: Switch to By subscription

- **WHEN** the person switches the plan to By subscription and Music streaming is the largest
- **THEN** the calendar title names Music streaming, its disc stays in each month that it charges, and each month shows the amount of Music streaming

#### Scenario: Month with no charge

- **WHEN** a plan has only a yearly charge in February and the person selects October
- **THEN** October is selected in the plan and in the calendar with a zero amount, and only Clear selection shows under the calendar

### Requirement: Subscription charge stream and shares

The charge stream SHALL have one row per subscription, largest first, a striped
span from its first to its last planned charge, a dot per charge, and a price
change drawn in the chart ink as an arrow symbol with the new price. The share
tracks SHALL show the share of the planned average month in the recorded expense
and income of the current month with whole percents. A share row SHALL be absent
when its base is zero or unavailable.

#### Scenario: Price change and an empty share base

- **WHEN** a subscription has a price change inside the plan and the current month has no recorded income
- **THEN** its stream row draws an arrow symbol in the chart ink with the new price
- **AND** the income share row is absent

### Requirement: Subscription what-if

The what-if SHALL have a switch per subscription, on by default, and SHALL
compare the current plan with the plan without the switched-off subscriptions
as two bars, the what-if bar outlined, with the saving in 12 months and a month.
The plan chart, its readout, and the renewal calendar SHALL show the plan without
the switched-off subscriptions on the scale of the full plan, and the readout and
the calendar title SHALL say What if. The 12-month total and the rows SHALL keep
the current plan. The saving SHALL show as the last line under the switches, so a
switch stays in its place when the person turns it. The what-if SHALL write nothing
and SHALL reset when the page closes.

#### Scenario: What-if

- **WHEN** the person switches off a subscription of EUR 119.88 a year in a plan of EUR 442.68
- **THEN** the what-if bar shows EUR 322.80 against the current plan bar, the line under the switches says Save EUR 119.88 in 12 months, about EUR 9.99 a month, and no record changes
- **AND** the plan chart and the calendar reshape together from the old to the new values, and the discs of that subscription shrink to nothing

#### Scenario: Every subscription is switched off

- **WHEN** the person switches off every subscription with By subscription shown and nothing selected
- **THEN** the readout shows a zero average month with What if, no subscription is called the largest, and each ring of the calendar is empty

### Requirement: Subscription review

The Review subscriptions page SHALL ask about one live subscription at a time.
One mark for each live subscription SHALL show which questions are open, which
subscription is in use, and which is not used, and a count SHALL give the
answered questions of all of them. A mark SHALL open its question, also when it
has an answer, and a second tap SHALL return to the first open question. The question SHALL show the yearly and the monthly cost, a thread
with one bead for each charge of an average year, from 1 to 52 beads, and the
statement that the answer does not cancel the subscription. The thread of a
question with the answer "No" SHALL be empty, because its beads are on the thread
of Could save.

Could save SHALL stay below the question. It SHALL hold the unused subscriptions
with their yearly cost, one total for each currency with no conversion, and the
actions to pause or to cancel. A total SHALL be zero only when no subscription is
unused. An unused subscription with no price SHALL stay out of the totals, and the
page SHALL say so. After the save of a "No", the beads SHALL move to
the thread of Could save and the total SHALL change to its new value. Only an answer
SHALL move the beads; a reload of the page SHALL show its result at once. The page
SHALL take the next answer only after the next question is in its place. The old
question SHALL leave before the next one enters, and "No" and "Yes" SHALL keep
their place from one question to the next. With all
questions answered, the page SHALL show the date of the next question when a
subscription is in use and say "Done" when none is, and Could save SHALL show only
when it has a subscription.

One time line SHALL show the next 60 days. Each subscription with a charge or a
decision in this period SHALL have one lane with its charges, its reminder days,
and its decision days, and SHALL give each of these dates as text. One line SHALL
name the charge mark and the reminder mark. A free charge of a trial SHALL stay
out of the lane. The
lanes with a decision SHALL come first, by date. The decisions SHALL
be below their lane with a decide-by date, and a lane SHALL open its subscription.
Hidden mode SHALL hide each amount and the beads, and SHALL keep the names with
masked digits, the threads, and the time line. With no live subscription and no
charge to check, the page SHALL say that there is nothing to decide and link to
all subscriptions.

#### Scenario: Answer that a subscription is not used

- **GIVEN** two open questions and no unused subscription
- **WHEN** the person answers "No" for a subscription of 9.99 EUR a month
- **THEN** Could save changes from 0.00 EUR to 119.88 EUR a year, the count changes to 1 of 2, and the next open question shows
- **AND** the subscription stays active

#### Scenario: The answer is not saved

- **WHEN** the save of an answer fails
- **THEN** the question stays with a message to try again, VoiceOver speaks the message, and no bead moves
- **AND** the question of another subscription does not show the message

#### Scenario: Double tap on an answer

- **WHEN** the person taps "No" two times fast
- **THEN** the page saves one answer, and the next question stays open

#### Scenario: All questions have an answer

- **WHEN** the person answers the last open question with "Yes"
- **THEN** the question closes and the page shows the date of the next question, 91 days after the earliest "Yes"

#### Scenario: Unused subscriptions in two currencies

- **WHEN** the unused subscriptions cost 275.76 EUR and 360.00 GEL a year
- **THEN** Could save shows both totals and no converted sum

#### Scenario: Unused subscription with no price

- **WHEN** the only unused subscription has no price
- **THEN** Could save shows no total and says that 1 without a price is left out

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the person answers "No"
- **THEN** nothing moves: the marks and the total have their new state at once, and the beads on their new thread, the new row, and the next question enter with a fade

#### Scenario: Large text

- **WHEN** the text size is an accessibility size
- **THEN** the time line shows each charge date, each reminder date, and each decision of a lane as text with no marks

### Requirement: Overview tile chart corrections

The Liabilities tile SHALL draw its line with the trend-line rule: the earlier snapshots neutral, the current period tinted and heavier, and the end dot in the mark. The Net worth tile SHALL draw one zero line across its columns when a month is negative, with gains above it and losses below it; a valid zero month SHALL draw its track only, and a missing month SHALL draw a dashed empty track.

#### Scenario: Loss month

- **WHEN** one of the six months has a change of EUR -1334.22
- **THEN** that column hangs below the zero line and the other columns rise from it

#### Scenario: Missing month

- **WHEN** a month has no complete net worth
- **THEN** its track is dashed and empty, and the tile still shows the other months

### Requirement: Small bars

The work-time insight SHALL show the hours over the paid hours of the pay period as an ink fill on a neutral track with the end labels 0 and the paid hours, and the empty track when the net pay is missing. Each asset position row of the Assets detail SHALL show a 4 pt share-of-assets track under its name. These bars SHALL be decorative, and their rows SHALL carry the values.

#### Scenario: Share-of-assets track

- **WHEN** an asset position holds 67 percent of the asset total
- **THEN** its row shows a track filled to 67 percent under the name and the percent as text

#### Scenario: Hours bar without pay

- **WHEN** the insight has no net pay
- **THEN** the track is empty and the hours figure says that it is unavailable

### Requirement: Answer threads of the purchase patterns

The purchase patterns SHALL show each group as one thread with one loop for each
answered purchase. A thread SHALL have at least five places, and a place with no
answer SHALL be a dashed loop. The loops SHALL have equal steps over the full
width of the thread. The thread SHALL start at the leading edge, also in a
right-to-left layout. The loops of the answers "Not worth it" SHALL come first and
SHALL be filled, so from five answers the length of the filled part is the rate.
`LumenThreadPaint` SHALL supply the line, the dash, the ink, and the palette mark of
the filled loops. When a loop has too little width for this line, the line SHALL
become thinner with the step.
A group with fewer than five answers SHALL show its count of five and no percent.
With no answers, the page SHALL show one thread with five dashed loops. The first
answer SHALL draw its loop in this thread.
From the first rate above zero, the page SHALL name the group with the highest rate
of all groups above the threads. This line SHALL open the records of its group, and
it SHALL NOT change when the person selects other groups.

The person SHALL select the groups: category, payee, weekday, time of day, or days
after income. The page SHALL open on the groups that contain the highest rate, or
on categories when no group has a rate above zero. Categories and payees SHALL be
in the order of their rate, then of their answers; the other groups keep their
natural order. A new answer SHALL NOT change the order of categories or payees
until the person selects groups again or opens the page again. When a record with
an answer is deleted, its loop SHALL leave the thread on the same curve.

The purchases that wait for an answer SHALL be on the same page below the threads.
Below them, one row SHALL show the number of categories whose purchases get a
question, and it SHALL open a page with a switch for each category. A switch SHALL
NOT move the rows of its page. While the threads change after an answer, the page
SHALL NOT accept a touch on the purchases below them. With hidden amounts, the page
SHALL show "Amounts are hidden" in place of the threads, the purchases, and the categories.

#### Scenario: No answers

- **WHEN** the person opens the page and no purchase has an answer
- **THEN** it shows one thread with five dashed loops, "Answers: 0 of 5", the purchases to review, and the row of the categories

#### Scenario: First category to review

- **WHEN** no category is selected, and the person opens the categories and turns one on
- **THEN** each switch keeps its place, and the purchases of the category are below the threads when the person goes back

#### Scenario: First answer

- **WHEN** the page shows the thread with no answers and a purchase gets its answer
- **THEN** the first dashed loop of this thread becomes a drawn loop, and the thread takes the name of the category

#### Scenario: Four and five answers

- **WHEN** a group with four answers gets its fifth answer
- **THEN** the last dashed loop becomes a drawn loop, and the percent replaces the count

#### Scenario: A new answer keeps the order

- **WHEN** an answer gives the second category a higher rate than the first one
- **THEN** both categories keep their places, and the next selection of categories puts the higher rate first

#### Scenario: Other groups

- **WHEN** the person selects weekdays while categories show
- **THEN** each thread stays at its place and changes to the loops of its new group on the settle curve, and with Reduce Motion the old loops fade to the new loops with no movement

#### Scenario: Answer in the review sheet

- **WHEN** the person saves an answer in the review sheet
- **THEN** the thread keeps its loops while the sheet is open and draws the new loop one time after the sheet closes

### Requirement: Chart accessibility and lists

Every native chart SHALL have a title, a text summary, and a list or table
equivalent that shows the exact amounts. Decorative tracks and bars SHALL be
hidden from assistive technology. A readout SHALL be read before its plot.

#### Scenario: VoiceOver reads a trend line

- **WHEN** VoiceOver focuses the net worth history
- **THEN** it reads the readout, then each mark with its date and exact amount, and offers the audio graph

### Requirement: Chart spoken values and large text

Spoken amounts SHALL come from the amount formatter of the exact value, and
spoken percents SHALL equal the shown percents: whole on compact surfaces, two
decimals in full category views. At accessibility text sizes a chart SHALL keep
its readout and list readable and SHALL hide its axis labels before it shrinks
the plot below legibility.

#### Scenario: Largest text size

- **WHEN** the text size is the largest accessibility size
- **THEN** the readouts and rows wrap, the axis labels hide, and no plot shrinks below 100 pt

### Requirement: Chart motion

A chart SHALL appear without motion on its first view, on a tab return, and after amounts are shown again. A period step, a range change, or a what-if change SHALL reshape the marks from the old to the new values on the settle curve without overshoot and without passing through zero. A selection SHALL update the readout at once. A mode change inside one chart frame SHALL crossfade without a grow from zero, and the chart SHALL keep its height in each frame, so the content above and below it stays in place. With Reduce Motion every change SHALL be immediate or a short fade. No chart SHALL loop.

#### Scenario: Range change

- **WHEN** the person switches the net worth history from All to the recent range
- **THEN** the line reshapes to the new domain on the settle curve and the readout shows the new range at once

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the person switches off a what-if subscription
- **THEN** both bars show their new widths immediately

### Requirement: Category page

The page of one category SHALL have the name of the category as its title and SHALL show, in this order: the period, the total, one sentence that compares the total with the usual level or with the same days of the previous period, the gather mark, the reasons for a total that is not complete, the envelope of the category, the parts of the total, the earlier periods with their dates, and the records by day. With no comparison, the page SHALL show the number of records in the place of the sentence. In the time unit the sentence SHALL compare the work time of the same days. A section with no data SHALL NOT show. A part of the total SHALL open a page with its records. The page SHALL keep the space of the mark before the first calculation, and a selection SHALL NOT move the mark. The page SHALL open from Analytics, from the Categories report, from the work days of a period, and from Overview. The group Other, and a category of an Overview period that has no report, SHALL open a list of records. A week that Overview ends with the month SHALL be a custom period.

A selected day SHALL show its own amount and number of records in the place of the total and the sentence, SHALL keep only its records on the page with no other section, and SHALL show the action Clear selection. When the calculation fails, the page SHALL show the total, the records, the reason, and the action Retry. In the time unit that total SHALL be unavailable. With hidden amounts the page SHALL show no category name, no amount, no comparison, and no section except the records.

#### Scenario: A month in progress with one earlier month

- **WHEN** Groceries has EUR 7.50 this month and EUR 20.00 in the same days of the previous month
- **THEN** the page says "Spent €12.50 less than in" with the dates of these days

#### Scenario: Select a day

- **WHEN** the person taps a day of the mark
- **THEN** the page shows the amount and the records of that day, and Clear selection brings back the period

#### Scenario: No rate for one record

- **WHEN** one record of the category has no exchange rate
- **THEN** the page shows the reason and the action Add rate, and the mark shows the days with no amounts

### Requirement: Gather mark of a category

The gather mark SHALL show the total of one category as it adds up across the days of the period. It SHALL be 24 threads in the chart ink. Each thread SHALL leave the bundle on the day on which the total passed its part and SHALL run to today, with one head in the category color on that day. The usual level or the previous period SHALL be a quiet track with one thin neutral edge behind the threads, on the same scale, for all days of the period. Its name, Usual or the name of the previous period, SHALL show on the track when there is space after today. The glass marker SHALL show for a selected day only. The days after today SHALL show the axis only, but a custom period that holds later records SHALL show the threads to the last of them. A total that a refund lowers SHALL end the threads above it.

A tap SHALL select the nearest day with records, and a second tap SHALL remove the selection. A touch and hold, then a drag, SHALL move the selection and SHALL NOT start the back swipe of the page. A period of 63 days or more SHALL have months in the place of the days for the selection and the ticks. The mark SHALL be one accessibility element with the adjustable action, and its value SHALL state the period or the selected day, the amount, and the number of records.

With hidden amounts, with the time unit, with a missing rate, and with a total that is not above zero, the mark SHALL be the axis with one tick of equal length for each day with records and one point at today. With Increase Contrast the threads and the heads SHALL use the full ink, a selection SHALL dim the other threads to 70 percent, and the edge SHALL be wider.

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden
- **THEN** the mark shows equal ticks on the days with records and no level, no track, and no category color

#### Scenario: VoiceOver steps through the days

- **WHEN** VoiceOver has focus on the mark and the person swipes up
- **THEN** VoiceOver speaks the date, the amount, and the number of records of the first day with records
