# Life-time threads (2026-12-23)

Status: a dated design record, not a rule. [life-time-threads](../specs/life-time-threads.md) owns the behavior. The three marks started as DEBUG prototypes in the Lumen lab (commit `5914aa516`). The owner then asked to finish all three ideas. They are in the app on real data, and the prototypes are removed.

One rule joins the three marks: a thread is always a real quantity. In a month, one pass of the thread is one work day. In a promise, one thread is one work day each month, and it ends where the promise ends. In a thing, the bundle is as thick as the work time for each day.

All work time comes from [life-time-display](../specs/life-time-display.md): one work day is 8 hours, a record uses the earning basis of its date, and a planned amount uses the basis of the calculation date. The marks add no new conversion.

## Forms and places

The owner asked for the finished ideas and did not select a form or a place. The recommended forms are built, and each place is the nearest page that already answers a question about the same records. The owner can change each of them.

| Idea | Form | Place |
| --- | --- | --- |
| Work days of a period | `wound` | Analytics, a row below Categories; it follows the selected period |
| Promised time | `lanes` | Planning, a row in the group of the long-term tools |
| The thread of a thing | one form | The page of an owned item, and a strand in each row of the list |

## 1. Work days of a month

Question of the block: how many work days did this month cost?

| Form | What it makes clear | Cost |
| --- | --- | --- |
| `wound` | One month is one thread. The place where the costs stop is one point on it | A person counts the days less easily |
| `weeks` | Each day is a separate thread in weeks of five, so the days are easy to count | It looks like a bar chart |

Built: `wound`.

Calculation:

- Costs = the expense hours of the month ÷ 8, by category, with refunds subtracted. The groups are the four largest categories and Other, as in the Categories strip.
- Earned = the income hours of the month ÷ 8. The mark has as many passes as the larger of the two values.
- "From day N you work for yourself": N is the number of whole cost days plus 1. It depends on the total only, not on the order of the categories.
- Above 62 days, one pass is one or more whole work weeks, so the mark has 62 passes or fewer and stays readable.

| Case | Behavior |
| --- | --- |
| Costs are more than income | The days above the income have the overspend color, and the sentence states the difference |
| No income is recorded | Only the cost days show, with the reason. This is also the current month before the salary |
| Hidden amounts | No mark and no figure. The page says that amounts are hidden, so it gives no hint |
| No earning basis | No mark. The page opens the hourly rate |
| A missing quote | No mark. The page says that the value is unavailable |
| Income with no earning basis on its date | The cost stays, and the page says that the earned time is unavailable |

## 2. Promised time

Question of the block: how much of the next 12 months is already promised?

| Form | What it makes clear | Cost |
| --- | --- | --- |
| `lanes` | Each promise has its name, its days, and its end in one place | It has no total for one month |
| `bundle` | The load of each month, and when it falls. A drag gives the days of a month | A person must match a thread with its row |

Built: `lanes`.

Calculation:

- Each promise adds its payments of the 12 calendar months after the current month, ÷ 8 hours. A promise with no end runs to the edge and fades. A knot shows a real end only: a last day, or a cancelled subscription. A subscription whose plan only stops early says "Planned until", fades at its last month with a cost, and has no knot. A single payment shows in its month only.
- A lane has one thread for each work day of a month. A part of a day is a lighter thread. Above 24 work days in a month, one thread is one or more work weeks for all lanes.
- A tap on a row excludes it from the total and changes no record.
- An amount that is an estimate has "≈", and so has the total.

The source is the planned calendar, which has repeating payments and subscriptions. Installment plans and debt payments are not in the total: the app cannot tell if a repeating payment is the same payment, and it must not count one payment two times.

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
| Bought today | The full price, and the thread to the end of the first month |
| Less than 1 minute a day | One thread and "<1 min" |
| A refund | It lowers the price. A full refund has no mark |
| No linked purchase | No mark. An item with no Acquired date starts on the purchase date |
| A thing that the person no longer has | "I no longer have it" in the form sets a last day. The thread ends there and the value stays |

## Words

| English | Russian |
| --- | --- |
| From day 13 you work for yourself | С 13-го дня вы работаете на себя |
| Promised time | Обещанное время |
| Excluded: Car loan | Исключено: Автокредит |
| Work time a day | Рабочее время на день |
| I no longer have it | Вещи у меня больше нет |

A sentence with a name or an amount has a colon form in place of a case ending, so it is correct in each of the 12 languages.
