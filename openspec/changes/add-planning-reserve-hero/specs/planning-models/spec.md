## ADDED Requirements

### Requirement: The main budget block shows the reserve
The main budget block of Planning SHALL show one mark for the budget period, the reserve: a bundle of 24 threads that is the limit, across the days of the period. The block SHALL NOT show the 14 pt spent bar or the compact pace chart. The budget detail SHALL keep its pace chart and each budget row SHALL keep its bar.

#### Scenario: The two marks are replaced
- **WHEN** Planning shows a main budget with today in its period
- **THEN** the block shows the reserve below its figure and its sentence
- **AND** the block shows no spent bar and no pace chart
- **AND** the budget detail still shows its pace chart

### Requirement: The lit threads of the reserve state the remaining amount
The count of lit threads at today SHALL be the remaining part of the limit in 24 parts, with one thread at least while an amount remains. Each thread SHALL have its light from the first day to the place where the cumulative spending passed its part. That place SHALL be on a curve that goes through the exact total at the end of each day and never goes back.

#### Scenario: A budget within its limit
- **WHEN** the budget has a limit of 400 EUR and 50 EUR spent
- **THEN** the reserve shows 21 lit threads that end at today
- **AND** no thread shows below the baseline

#### Scenario: A day with no spending
- **WHEN** a day of the period has no spending
- **THEN** no thread stops inside that day

### Requirement: The tracks of the reserve state the even pace
After its light a thread SHALL be a dim track to the day on which the even pace takes its part, and after that day the thread SHALL NOT be drawn. The even pace SHALL include each planned payment on its day. With no even pace, the tracks SHALL end on a straight line from the first day to the last day.

#### Scenario: A planned payment
- **WHEN** a planned payment of the budget is due on a day after today
- **THEN** the tracks that the payment takes end inside that day

#### Scenario: Spending slower than the even pace
- **WHEN** the spending is slower than the even pace
- **THEN** the lit threads at today stand above the tracks that go on after today

### Requirement: The reserve shows spending over the limit below the baseline
Spending over the limit SHALL show as threads below the baseline in the overspend color, on the same scale as the bundle, with one thread at least. Each of these threads SHALL start at the place where the cumulative spending passed its part and SHALL end at today. The reserve SHALL have room below the baseline only while such a thread shows.

#### Scenario: A budget over its limit
- **WHEN** the spending of the period is over the limit
- **THEN** no thread above the baseline has light at today
- **AND** one thread or more shows below the baseline in the overspend color

### Requirement: The reserve hides its amounts
With hidden amounts the reserve SHALL show only the tracks of the even pace, with no light, no exact curve, no overspend, and no day selection. Its spoken value SHALL state that amounts are hidden.

#### Scenario: Hidden amounts
- **WHEN** amounts are hidden
- **THEN** the reserve shows tracks only
- **AND** a tap on the reserve selects no day

### Requirement: The light of the Planning root follows the reserve
The Planning root SHALL give the state of its main budget to the light behind the page: deficit when the spending is over the limit, neutral when the spending is ahead of the even pace and within the limit, and surplus in each other state with a main budget. With no main budget the light SHALL be neutral.

#### Scenario: Ahead of the even pace
- **WHEN** the spending is within the limit and ahead of the even pace
- **THEN** the light of the Planning root is neutral and the lit threads have the tint

#### Scenario: Over the limit
- **WHEN** the spending is over the limit
- **THEN** the light of the Planning root is the deficit light

### Requirement: A person selects one day of the reserve
The reserve SHALL let a person select one day from the first day to today: with a tap on the day, with a press and a drag, and with the adjustable action of assistive technology. For a selected day the main figure SHALL show the amount that remained, or the amount over the limit, after that day, with its date. One line SHALL show the spending of that day, and the part of the mark after the day SHALL be dim.

#### Scenario: A tap selects a day
- **WHEN** a person taps a day before today on the reserve
- **THEN** the main figure shows the amount that remained after that day with its date
- **AND** a second tap on the same day shows the values of today again

#### Scenario: The adjustable action
- **WHEN** assistive technology decrements the reserve
- **THEN** the selection moves to the day before

### Requirement: The reserve has a spoken value
The reserve SHALL be one accessibility element with a label and a spoken value. With no selection the value SHALL state the spending, the limit, and the date of today. With a selection the value SHALL state the date of the day, the cumulative spending, and the amount that remained or the amount over the limit.

#### Scenario: The value of a selected day
- **WHEN** a day is selected
- **THEN** the spoken value of the reserve starts with the date of that day

### Requirement: The reserve has one loop
The reserve SHALL have one loop: a light runs along each lit thread and along each thread below the baseline, with a speed from the spending against the even pace. Only the lights SHALL draw in the loop. The loop SHALL stop with Reduce Motion, off screen, with an inactive scene, in Low Power Mode, and in a serious thermal state. No other mark of the Planning root SHALL move in a loop.

#### Scenario: Reduce Motion
- **WHEN** Reduce Motion is on
- **THEN** no light runs on the reserve

### Requirement: The reserve moves on a change of its data
A change of the spending or of the limit SHALL move the reserve to its new state with the settle motion, and at once with Reduce Motion. When a save changes the budget from within the limit to over the limit, the part below the baseline SHALL grow one time with the ink bleed. While a sheet covers the root or the block is off screen, the growth SHALL wait, and it SHALL start after the block is visible again. Each other cause SHALL show the final state.

#### Scenario: A save puts the budget over its limit
- **WHEN** a person saves an expense in the entry sheet that puts the main budget over its limit
- **THEN** the part below the baseline shows no thread while the sheet covers Planning
- **AND** the part grows one time after the sheet closes

#### Scenario: A first view of a budget over its limit
- **WHEN** Planning opens with a main budget that is over its limit
- **THEN** the reserve shows the final state with no growth

### Requirement: The reserve follows the tilt and the scroll as a hero
A tilt SHALL change a lit thread of the reserve by 25 % at most, with the band of the hero kit, and SHALL NOT change a track. The main budget block SHALL use the hero hand-off when it leaves the top of the screen.

#### Scenario: Increase Contrast
- **WHEN** Increase Contrast is on
- **THEN** the reserve shows no band and no glow
