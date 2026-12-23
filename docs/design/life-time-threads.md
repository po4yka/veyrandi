# Life-time threads (2026-12-23)

Status: a dated design record, not a rule. Three DEBUG prototypes with synthetic data are in the Lumen lab. The owner did not select a form, and no production screen changed.

One rule joins the three marks: a thread is always a real quantity. In a month, one pass of the thread is one work day. In a promise, one thread is one work day each month, and it ends where the promise ends. In a thing, the bundle is as thick as the work time for each day.

All work time comes from [life-time-display](../specs/life-time-display.md): one work day is 8 hours, a record uses the earning basis of its date, and a planned amount uses the basis of the calculation date. The marks add no new conversion.

## Open the prototypes

Launch a Debug build with `-lumen-lab <page>`, `-lumen-lab-light` or `-lumen-lab-dark`, and `-lumen-lab-state <state>`.

| Page | State | Example |
| --- | --- | --- |
| `workDays` | form (`wound`, `weeks`), sample (`normal`, `over`, `noIncome`, `hidden`), selected row | `wound.normal.1` |
| `promised` | form (`lanes`, `bundle`), `r` and the row that is not counted, `m` and the month | `bundle.m4` |
| `thing` | the row of the thing, `s` and the step on the axis (0 to 59) | `0.s20` |

## 1. Work days of a month

Question of the block: how many work days did this month cost?

| Form | What it makes clear | Cost |
| --- | --- | --- |
| `wound` | One month is one thread. The place where the costs stop is one point on it | A person counts the days less easily |
| `weeks` | Each day is a separate thread in weeks of five, so the days are easy to count | It looks like a bar chart |

Recommendation: `wound`.

Calculation:

- Costs = the expense hours of the month ÷ 8, by category, with refunds subtracted. The groups are the four largest categories and Other, as in the Categories strip.
- Earned = the income hours of the month ÷ 8. The mark has as many passes as the larger of the two values.
- "From day N you work for yourself": N is the number of whole cost days plus 1. It depends on the total only, not on the order of the categories.
- Above 62 days, one pass is one work week, so the thread stays readable.

| Case | Behavior |
| --- | --- |
| Costs are more than income | The days above the income have the overspend color, and the sentence states the difference |
| No income is recorded | Only the cost days show, with the reason. This is also the current month before the salary |
| Hidden amounts | A plain thread of a fixed length, with no figure, split, or selection, so it gives no hint |
| No earning basis, or a missing quote | No mark. The block gives the reason and opens Hourly rate, as other life-time values do |

## 2. Promised time

Question of the block: how much of the next 12 months is already promised?

| Form | What it makes clear | Cost |
| --- | --- | --- |
| `lanes` | Each promise has its name, its days, and its end in one place | It has no total for one month |
| `bundle` | The load of each month, and when it falls. A drag gives the days of a month | A person must match a thread with its row |

Recommendation: `lanes`.

Calculation:

- Each promise adds its payments of the next 12 months, ÷ 8 hours. A promise with no end runs to the edge and fades. A single payment shows in its month only.
- A lane has one thread for each work day of a monthly payment. A part of a day is a lighter thread.
- A tap on a row removes it from the total and changes no record: "Without Car loan: 12 work days fewer".
- An amount that is an estimate has "≈", and so has the total.

Sources in the app: `RepeatingPayment` (with `lastDay` and `isEstimate`), `NativeSubscriptionPlan` (12 months, with `endsOn`), and the instalment and debt payment plans. No service reads them together now. The production work must build this read and must not count one payment two times when a subscription or a debt also has a repeating payment.

## 3. The thread of a thing

Question of the block: how much work is one day with this thing?

This page has one form. The price, the date, and the current value are fixed, so a second form would only repeat the figure.

Calculation:

- Minutes for each day = the work time of the purchase ÷ the days with the thing. The day of purchase is day 1.
- The bundle has a logarithmic thickness: full at the price on day 1, one thread at 1 minute a day or less. On a linear scale, all of the change is in the first week and the rest is a flat line.
- The time axis has a square-root scale, so the first month and the later years are both readable. The faint part goes to two times the current age, and to day 30 for a new thing.
- In the list, each thing has the same scale, so the thickness of two things can be compared.

| Case | Behavior |
| --- | --- |
| Bought today | The full price, "Today is the first day", and the thread to the end of the first month |
| Less than 1 minute a day | One thread and "<1 min" |
| A refund | It lowers the price. A full refund has no mark |
| No linked purchase or no Acquired date | No mark |
| An archived thing | Open: `NativeOwnedItem` has no end date, so the days continue to grow |

## Words

| English | Russian |
| --- | --- |
| 12.4 of 21 work days | 12,4 из 21 рабочего дня |
| From day 13 you work for yourself | С 13-го дня вы работаете на себя |
| You spent 2.4 work days more than you earned | Вы потратили на 2,4 рабочего дня больше, чем заработали |
| 92.3 work days are promised | Обещано 92,3 рабочего дня |
| Without Car loan: 12 work days fewer | Без автокредита: на 12 рабочих дней меньше |
| 2 min of work for each day | 2 мин работы за каждый день |

## Open owner decisions

1. The form of the month: `wound` or `weeks`.
2. The form of the promises: `lanes` or `bundle`.
3. The place of the month mark: a page behind the Overview hero, or the hero itself in the life-time unit, where the 24 threads become the real work days.
4. An end date for a thing that is sold or no longer used.

## Limits

The prototypes show English text and fixed synthetic data. They read no ledger. Only the iPhone 17 Simulator was used: light and dark appearance, Increase Contrast, the second largest accessibility text size, right-to-left layout, and the taps and drags of each page. No device, iPad, or VoiceOver session was run.
