---
paths:
  - Sources/VeyrandiApplication/Life/NativeOwnedItemTime.swift
  - Sources/VeyrandiApplication/Planning/NativePromisedTime.swift
  - Sources/VeyrandiUI/Analytics/NativeWorkDaysPage.swift
  - Sources/VeyrandiUI/Threads
---
# life-time-threads Specification

## Purpose

Show three answers in work time: how much work a period cost, how much of the next year is already promised, and how much work one day with a thing takes. Each mark draws threads, and a thread is always a real quantity.

## Requirements

### Requirement: Work days of a period

Analytics SHALL have a Work days page for the selected period. The page SHALL state the spent work time, the earned work time, and the work time of each category group of the Categories strip. When the income is more than the cost and the cost is one work day or more, the page SHALL state the day in which the cost ends and the person starts to work for themselves: the whole work days of the cost plus one. This day SHALL NOT depend on the order of the categories.

The mark SHALL have one pass for each work day of the larger value of the two. When that value is more than 62 work days, one pass SHALL be the smallest number of whole work weeks of 5 work days that keeps 62 passes or fewer. A hold and drag on the mark, a tap on the mark, or a tap on a row SHALL select one category, or the days that no cost needs, and show its time, its amount, and its days. A second tap SHALL clear the selection. When the report changes, the selection SHALL stay with its category.

When the income has no time, the page SHALL say that the earned time is unavailable and SHALL keep the cost. When the cost has no time, or refunds are more than the costs, the page SHALL say that it is unavailable. A difference of less than one minute SHALL have no thread and no row.

The page states earned time as a plain length of work, for example "Earned: 21 work days". This is an exception to the wording "equivalent of" for income in the life-time unit, because the two lengths are parts of one mark.

#### Scenario: Income is more than the cost

- **WHEN** the income of the period is 21 work days and the costs are 12.4 work days
- **THEN** the page shows 12.4 work days as spent and 21 work days as earned
- **AND** the page says that from day 13 the person works for themselves

#### Scenario: The cost is more than the income

- **WHEN** the income of the period is 10 work days and the costs are 12.4 work days
- **THEN** the page shows a deficit of 2.4 work days and no first free day

#### Scenario: No income

- **WHEN** the period has costs and no income
- **THEN** the page shows the cost days and says that no income is recorded for this period

#### Scenario: A year

- **WHEN** the income of the period is 250 work days
- **THEN** one pass of the mark is 5 work days

### Requirement: Promised time

Planning SHALL have a Promised time page when the space has a repeating payment or a subscription. The page SHALL show the work time of the planned costs in the 12 calendar months after the current month, the same months as "Next 12 months" of the subscription costs. It SHALL use the items of the planned calendar and count each item once. Income, debt minimums, payoff plans, and installment plans SHALL NOT be in the total, and a cost of zero SHALL NOT have a row.

Each promise SHALL have one row with its time in these months, sorted from the most time to the least. A promise with one payment SHALL state its date. A repeating payment with a last day in these months, or a cancelled subscription that ends in them, SHALL state "Until" with that day and SHALL have a knot at the end of its threads. A subscription that is not cancelled, but whose plan stops in these months, SHALL state "Planned until" with that day and SHALL have no knot. A promise that repeats each month and has no knot SHALL have a dashed end at its last month with a cost. One thread SHALL be one work day in a month; when a month of one promise is more than 24 work days, one thread SHALL be a whole number of work weeks, and the unit SHALL be the same for each row. A part of the unit SHALL be a lighter thread. The page SHALL name the largest month only when one month is the largest.

A tap on a row SHALL exclude the promise from the total, the monthly average, and the mark, and SHALL offer its record. The exclusion SHALL NOT change a record. A second tap SHALL include the promise again. When one promise is an estimate, the total SHALL show "≈".

#### Scenario: A loan that ends

- **WHEN** a loan of 2 work days a month has its last payment in the third month of the 12 months
- **THEN** its row shows 6 work days and its last day
- **AND** its threads end with a knot in the third month

#### Scenario: A subscription with a short plan

- **WHEN** a subscription is not cancelled and its plan stops in the last of the 12 months
- **THEN** its row says "Planned until" with that day and has no knot
- **AND** its threads have a dashed end, also when the last month has no cost

#### Scenario: Exclude a promise

- **WHEN** the total is 129 work days and the person taps a promise of 6 work days
- **THEN** the total is 123 work days and the row says that the promise is not counted
- **AND** the repeating payment does not change

#### Scenario: No planned cost

- **WHEN** no planned cost is in the 12 months
- **THEN** the page says so and shows no total

### Requirement: Work time of an owned item

An owned item with a linked purchase SHALL show the work time of the purchase for each day of ownership. The work time SHALL come from the purchase amount after refunds and from the earning basis of the purchase date. The days SHALL start on the Acquired date, or on the purchase date when no Acquired date is set, and the first day SHALL be day 1. The days SHALL stop on the last day of the item, or on the current day when the item has no last day.

The person SHALL be able to state that they no longer have an item and set its last day. The last day SHALL NOT be before the Acquired date, or before the purchase date when no Acquired date is set. When a purchase that is linked later makes this order wrong, the item SHALL say so in place of the mark. A warranty reminder SHALL NOT be sent after the last day. An archived item with no last day SHALL continue to count its days, because Archive hides a record and does not state what happened to the item.

A tap or a hold and drag on the mark SHALL show the value of another day. A tap on the current day SHALL show the current value. The list of owned items SHALL show the current value and a strand for each item, with one scale for all strands. A value under one minute SHALL show as less than one minute. An item with no linked purchase, with a purchase after the current day, or with a full refund SHALL have no mark.

#### Scenario: A coat after two years

- **WHEN** a purchase cost 24 hours of work and the person has the item for 732 days
- **THEN** the item shows 2 minutes a day
- **AND** day 30 shows 48 minutes

#### Scenario: An item that the person sold

- **WHEN** the item has a last day 110 days after the Acquired date
- **THEN** the item counts 111 days on each later date

#### Scenario: A refund

- **WHEN** half of the purchase amount is refunded
- **THEN** the work time of the item is half of the work time of the purchase

### Requirement: States of the threads

The Work days page, the Promised time page, and the work time of an owned item SHALL show time in each display unit. When no earning basis is set, they SHALL offer the hourly rate page in place of the mark. When one value of a total has no earning basis on its date, the total SHALL be unavailable. When amounts are hidden, they SHALL show no figure, no mark, and no selection.

Each mark SHALL be hidden from VoiceOver. The rows and the text of the same page SHALL state its values.

#### Scenario: Hide amounts

- **WHEN** amounts are hidden and the person opens the Work days page
- **THEN** the page says that amounts are hidden and shows no mark

#### Scenario: Hide the work time of a thing

- **WHEN** amounts are hidden and the person opens an owned item that has a purchase
- **THEN** the list row and the item page show no work time and no mark

#### Scenario: No hourly rate

- **WHEN** no earning basis is set and the person opens the Promised time page
- **THEN** the page offers the hourly rate page and shows no total
