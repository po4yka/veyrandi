---
paths:
  - Sources/VeyrandiApplication/Life/NativeLifeAvailability.swift
  - Sources/VeyrandiApplication/Life/NativeOwnedItems.swift
  - Sources/VeyrandiApplication/Life/NativeOwnedItemTime.swift
  - Sources/VeyrandiApplication/Planning/NativePromisedTime.swift
  - Sources/VeyrandiUI/Analytics/NativeAnalyticsRootRows.swift
  - Sources/VeyrandiUI/Analytics/NativeWorkDaysPage.swift
  - Sources/VeyrandiUI/Destinations/PlanningRoot.swift
  - Sources/VeyrandiUI/LifeTools/NativeLifeToolsPage.swift
  - Sources/VeyrandiUI/LifeTools/NativeOwnedItemPage.swift
  - Sources/VeyrandiUI/LifeTools/ToolMarks/NativeLifeToolRows.swift
  - Sources/VeyrandiUI/LifeTools/NativeWarrantyForm.swift
  - Sources/VeyrandiUI/Threads
  - Sources/VeyrandiUI/Preferences/NativeLifeTimeRatePage.swift
  - Mac/MacLifeEditor.swift
---
# life-time-threads Specification

## Purpose

Show three answers in work time on iPhone and iPad: how much work a period cost, how much of the next year is already promised, and how much work one day with a thing takes. A thread is a line with a stated unit, so the person can read a quantity from it.

## Requirements

### Requirement: Work days of a period

On iPhone and iPad, Analytics SHALL have a Work days page for the selected period. The page SHALL state the period, and that it is in progress when it is. It SHALL state the spent work time, the earned work time, and the work time of each category group of the Categories strip. When the income is more than the cost, the page SHALL state the work day in which the earnings cover the cost: the work days of the cost, rounded up. This day SHALL NOT depend on the order of the categories. When the cost is more than the income, the page SHALL state the deficit in words and with a symbol, and the mark SHALL show the place where the earnings stop.

The mark SHALL be one line with one pass for each work day of the larger value of the two. When that value is more than 62 work days, one pass SHALL be the smallest number of whole work weeks of 5 work days that keeps 62 passes or fewer. The page SHALL state this unit below the mark. The height that the line travels SHALL be proportional to the time, also in the turns between two passes. The costs SHALL have the strong line and the time that was not spent SHALL have the weak line. A hold and drag on the mark, a tap on the mark, or a tap on a row SHALL select one category, or the time that was earned and not spent. A hold and drag SHALL NOT start the back swipe of the page. The selection SHALL show its time and its amount, and it SHALL stay after the finger lifts. A selected category SHALL offer its records, and Other SHALL offer the categories report. A second tap, or the "Clear selection" control next to the value, SHALL clear the selection. When the report changes, or the page shows another state and comes back, the selection SHALL stay with its category. A category that has a record without an exchange rate SHALL show its time and SHALL NOT show the known part of its amount.

When the income has no time, the page SHALL say that the earned time is unavailable and SHALL keep the cost. When the cost has no time, or refunds are more than the costs, the page SHALL say that it is unavailable. When the refunds of one category are more than its costs, the rows SHALL stay and the mark SHALL show the costs as one part. A difference of less than one minute SHALL have no thread and no row. When the difference has one sign in money and the other sign in time, the page SHALL state the difference in time only.

The row that opens the page SHALL state the spent time in the life-time unit only, as each other row of that list.

#### Scenario: Income is more than the cost

- **WHEN** the income of the period is 21 work days and the costs are 12.4 work days
- **THEN** the page shows 12.4 work days as spent and 21 work days as earned
- **AND** the page says that the costs are covered on work day 13

#### Scenario: The cost is more than the income

- **WHEN** the income of the period is 10 work days and the costs are 12.4 work days
- **THEN** the page shows a deficit of 2.4 work days and no day that covers the costs

#### Scenario: No income

- **WHEN** the period has costs and no income
- **THEN** the page shows the cost and says that no income is recorded for this period

#### Scenario: A year

- **WHEN** the income of the period is 250 work days
- **THEN** one pass of the mark is 5 work days and the page says so

#### Scenario: Open the records of a category

- **WHEN** the person selects a category and opens its records
- **THEN** the app shows the records of that category in the same period

### Requirement: Promised time

On iPhone and iPad, Planning SHALL have a Promised time page when the space has an active repeating payment that the person pays or an active subscription. The page SHALL show the work time of the planned costs in the 12 calendar months after the current month, the same months as "Next 12 months" of the subscription costs. It SHALL use the items of the planned calendar and count each item once, so a skipped payment has no time and a changed or postponed payment has its new amount and month. Income, debt minimums, payoff plans, and installment plans SHALL NOT be in the total, and a cost of zero SHALL NOT have a row. When a subscription has no price for one of its charges, its time and the total SHALL be unavailable until the person excludes it.

Each promise SHALL have one row with its time in these months, sorted from the most time to the least. A promise with one payment SHALL state its date and no other end. A repeating payment with a last day in these months, or a cancelled subscription that ends in them, SHALL state "Until" with that day, or with the day of its last payment when that is later, and SHALL have a knot at the end of its threads, in its last month with a payment. A subscription that is not cancelled, but whose plan stops in these months, SHALL state "Planned until" with that day and SHALL have no knot; its threads stop after its last month with a payment. The threads of a promise with no end SHALL go to the last month of the mark. One thread SHALL be one work day in a month; when a month of one promise is more than 24 work days, one thread SHALL be a whole number of work weeks. The unit SHALL be the same for each row, and the page SHALL state it as a quantity in a month. A part of the unit SHALL be a thread that is shorter in the same proportion. The page SHALL name the largest month only when one month is the largest and no promise is excluded. The spoken row SHALL state the months of a promise that does not have a payment in each month, and that a promise has no end date.

Each row SHALL have a control that excludes the promise from the total and the monthly average and includes it again. The person SHALL be able to exclude more than one promise, and the page SHALL name each excluded promise. The threads of an excluded promise SHALL be dim. The exclusion SHALL NOT change a record, and SHALL end when the page closes. A tap on a row SHALL open its record. When one promise is an estimate, has a price range, or has an amount in another currency than the earning basis, its time and the total SHALL show "≈".

#### Scenario: A loan that ends

- **WHEN** a loan of 2 work days a month has its last payment in the third month of the 12 months
- **THEN** its row shows 6 work days and its last day
- **AND** its threads end with a knot in the third month

#### Scenario: A subscription with a short plan

- **WHEN** a subscription is not cancelled and its plan stops in the last of the 12 months
- **THEN** its row says "Planned until" with that day and has no knot

#### Scenario: Exclude a promise

- **WHEN** the total is 129 work days and the person excludes a promise of 6 work days
- **THEN** the total is 123 work days and the page names the promise as not counted
- **AND** the repeating payment does not change

#### Scenario: A subscription with no price

- **WHEN** one charge of a subscription in the 12 months has no price
- **THEN** its row and the total are unavailable
- **AND** the total is available when the person excludes the subscription

#### Scenario: No planned cost

- **WHEN** no planned cost is in the 12 months
- **THEN** the page says so and shows no total

### Requirement: Work time of an owned item

On iPhone and iPad, an owned item with a linked purchase SHALL show the work time of the purchase for each day of ownership. The work time SHALL come from the purchase amount after the refunds up to the current day and from the earning basis of the purchase date. When the amount has another currency than that basis, the value SHALL show "≈". A refund SHALL count when the item is linked to the first expense part of the purchase. The days SHALL start on the Acquired date, or on the purchase date when no Acquired date is set, and the first day SHALL be day 1. The days SHALL stop on the earlier of the last day of the item and the current day.

When the person edits an item, they SHALL be able to state that they no longer have it and set its last day. The last day SHALL NOT be after the current day in the form, and SHALL NOT be before the Acquired date, or before the purchase date when no Acquired date is set. When a purchase that is linked later makes this order wrong, the item SHALL say so in place of the mark and SHALL offer the edit, also when amounts are hidden. A warranty reminder SHALL NOT be sent after the last day, and an item with a last day SHALL offer no reminder. An archived item with no last day SHALL continue to count its days, because Archive hides a record and does not state what happened to the item.

A tap or a hold and drag on the mark SHALL show the value of another day, and the selection SHALL stay after the finger lifts. A hold and drag SHALL NOT start the back swipe of the page. A tap on the current day, or the "Clear selection" control, SHALL show the current value, and so SHALL a change of the purchase or of the days. Assistive technology SHALL reach the same days with the adjustable action of the value. The part of the mark after the current day SHALL be dashed, and the axis SHALL name the day at its end. The page SHALL say that the mark is not to scale. The row of an item on the [Life tools page](life-tools-page.md) SHALL show the current value in words, after the time of ownership. A value under one minute SHALL show as less than one minute. An item with no linked purchase, with a purchase after the current day, or with a full refund SHALL have no value and no mark. When the purchase has no equivalent on its date, the item SHALL say that the value is unavailable.

#### Scenario: A coat after two years

- **WHEN** a purchase cost 24 hours of work and the person has the item for 732 days
- **THEN** the item shows 2 minutes a day
- **AND** day 30 shows 48 minutes

#### Scenario: An item that the person sold

- **WHEN** the item has a last day 110 days after the Acquired date
- **THEN** the item counts 111 days on each later date
- **AND** the details show the last day

#### Scenario: A refund

- **WHEN** half of the purchase amount is refunded
- **THEN** the work time of the item is half of the work time of the purchase from the date of the refund

### Requirement: States of the threads

The Work days page, the Promised time page, and the work time of an owned item SHALL show time in each display unit. A page that has a total from 48 hours SHALL show each value of that page in work days, so that the rows and the total have one unit. A cost with no price SHALL NOT change this unit. A value that is less than 0.05 work days and is not zero SHALL keep its minutes or hours. When no earning basis is set, they SHALL offer the hourly rate page in place of the mark and state why. When one value of a total has no earning basis on its date, the total SHALL be unavailable. When amounts are hidden, they SHALL show no figure, no mark, and no selection.

Each mark SHALL be hidden from VoiceOver. The rows, the text, and the adjustable value of the same page SHALL state its values. A state SHALL NOT depend on color only.

#### Scenario: Hide amounts

- **WHEN** amounts are hidden and the person opens the Work days page
- **THEN** the page says that amounts are hidden and shows no mark

#### Scenario: Hide the work time of a thing

- **WHEN** amounts are hidden and the person opens an owned item that has a purchase
- **THEN** the list row shows no work time, and the item page shows no work time and no mark

#### Scenario: No hourly rate

- **WHEN** no earning basis is set and the person opens the Promised time page
- **THEN** the page offers the hourly rate page and shows no total
