# Word list for money

This list gives one English word and one Russian word for each money idea. It is the one home of these words for the iPhone, iPad, and Mac apps, the widgets, and the notifications. [Section 2](spec/02-native-foundation-and-identity.md) owns the copy tone, sentence case, and the fixed names.

**Design default (2026-12-16):** the words are selected from a UX audit and from the String Catalogs. The owner did not confirm each word; [Words to confirm](#words-to-confirm) names the open ones.

## How to use the list

- One idea has one word in all places: a title, a field, a button, a status, a spoken value, and a notification.
- The words of the "Replaces" columns do not name that idea on a screen. They can be correct for another idea.
- The list is for visible text. Code, data models, and contracts keep their terms, such as `commitment`, `counterparty`, and `settlement`.
- When two ideas share an English word, they have separate String Catalog keys. The current key "Left" is the left edge of a receipt image (RU "Слева"), so the amount Left needs its own key.
- A change of a screen applies the list to the strings of that screen. The list does not say that the app already uses these words.
- A dash in a "Replaces" column means that the catalogs of 2026-12-16 have no other word for the idea.

## Income and spending

| Idea | English | Russian | Replaces (EN) | Replaces (RU) |
| --- | --- | --- | --- | --- |
| One record that takes money out, and its type | Expense | Расход | Spending | Трата, Списание |
| The amount of the expenses of a period | Spent | Потрачено | Expense, Expenses, Spending, Total spending | Расход, Расходы, Все расходы |
| One record that brings money in, its type, and its amount in a period | Income | Доход | — | — |
| Income minus spent | Difference | Разница | Cash flow, Net (as the name of this amount) | Движение денег, Итого (as the name of this amount) |
| The name of the block and of the report that show income, spent, and difference | Cash flow | Движение денег | — | Денежный поток |
| A record with no category | No category | Без категории | Uncategorized, Expense (as the title of such a record) | Расход (as the title of such a record) |

- "Cash flow" is never the label of an amount. The net worth change has two parts: "Difference" and "Valuation change" (RU "Изменение оценки").
- "Spending" stays in running text and in names, such as Top spending and Spending plans. It is not the label of an amount.

## Budgets, goals, and money set aside

| Idea | English | Russian | Replaces (EN) | Replaces (RU) |
| --- | --- | --- | --- | --- |
| The part of a limit or of a target that is not used yet | Left | Осталось | Remaining, To go, Budget left, Outstanding | Остаток, Остаток бюджета, Не использовано |
| The amount above a limit | Over | Перерасход | Over limit, Over budget | Превышено, Превышение лимита, Сверх лимита |
| Give money to a budget, a goal, or a plan. No money moves between accounts | Set aside | Отложить; Отложено for the amount | Assign, Fund, Reserve, Contribution, Held | Назначить, Выделить, Пополнить, Зарезервировать, Внести деньги, Взнос, Удержано |
| Take that money back for another use | Free up | Освободить | Release | Снять, Высвободить |
| Money that is not set aside | Not set aside | Не отложено | Unassigned pool | Нераспределённые средства |
| Money that the person can spend or set aside now | Available | Доступно | — | — |
| The amount that stays in an account | Keep at least | Оставлять не меньше | Minimum reserve | Минимальный резерв |
| The same amount set aside again and again | Set aside each month | Откладывать каждый месяц | Monthly contribution, Recurring contribution | Ежемесячный взнос, Регулярный взнос |
| Move a payment or a decision to a later date | Postpone; Postponed | Перенести; Перенесено | — | Отложить, Отложено |
| Offer a budget when there is none | Set a budget | Задать бюджет | — | — |

- "Left" needs a limit or a target. With no budget, the app shows no amount ([section 4](spec/04-modular-dashboard.md#no-budget)).
- "Deficit" (RU "Дефицит") is a different idea from "Over": it is a period in which the money spent is more than the income. "Over" is an amount above a limit.
- "Reserve" is the design name of a mark on the Planning root. It is not a visible word.
- "Отложить" is only for money. A payment moves with "Перенести", so one Russian word does not have two meanings.
- A transfer to a savings account is a Transfer (RU "Перевод"), not "Set aside": it moves money.

## Debts and shared costs

| Idea | English | Russian | Replaces (EN) | Replaces (RU) |
| --- | --- | --- | --- | --- |
| The total of all debts in Capital | Liabilities | Обязательства | Debts (as the total) | Долги (as the total) |
| One item that the person owes | Debt | Долг | Liability, New liability, Personal debts, Other liabilities | Обязательство |
| Money that other people owe to the person | Owed to me | Мне должны | Money owed to me | — |
| The amount borrowed at the start | Debt amount | Сумма долга | Principal, Debt principal | Основной долг, Основная сумма долга |
| The part of a debt that is not repaid yet | Left to repay | Осталось погасить | Outstanding, Remaining principal | Остаток основного долга |
| A payment that makes a debt smaller; its status | Repayment; Repaid | Погашение; Погашено | Settlement, Settled (for a debt) | — |
| Even out shared costs between people; its status | Settle up; Settled | Рассчитаться; Рассчитались | Settlement | Погашено, Погашение |
| The return of a deposit that the person paid | Deposit return | Возврат залога | Settlement (for a deposit) | Расчёт по залогу |
| A limit that the person sets for their own spending | Spending rules; Spending rule | Правила трат; Правило трат | Commitments, Commitment | Обязательства, Обязательство |

- Liabilities is the fixed name of the block and of its tile ([section 2](spec/02-native-foundation-and-identity.md)).
- "Обязательства" names debts only. It does not name the spending rules.
- The word "Rule" alone is for a payee or category rule.

## Life time

| Idea | English | Russian | Replaces (EN) | Replaces (RU) |
| --- | --- | --- | --- | --- |
| 8 hours of work time | Work day | Рабочий день | Day | День |

The sentence keeps the words of the owner: "6 hours of your life" (RU "6 часов вашей жизни"). With days it reads "30 work days of your life" (RU "30 рабочих дней вашей жизни"). The [life-time estimate](spec/07-reports-facts-and-ai-dialogue.md) counts calendar days and keeps the word "days".

## Plain words for storage terms

These words came to the screen from the data model. Use the plain word.

| Storage term | English | Russian | Note |
| --- | --- | --- | --- |
| Anchor date | Start date | Дата начала | The same word when the item repeats and when it does not |
| Horizon end | Repeat until | Повторять до | End date (RU "Дата окончания") when the item does not repeat |
| Cycle unit, Interval | Repeat every | Повторять каждые | One control: a number and a unit. The string has plural variants, such as "каждый месяц" and "каждые 2 недели" |
| Pool sources | How this is counted | Как посчитано | The accounts and the money already set aside |
| Accrual policy | Interest | Проценты | Choices: No interest (RU "Без процентов"), With interest (RU "С процентами") |
| Outstanding | Left | Осталось | For a debt: Left to repay (RU "Осталось погасить") |
| Outgoing carry | Carried to the next period | Перейдёт в следующий период | |
| Account unit | Account currency | Валюта счёта | |
| Counterparty | Payee; Payer for income | Получатель; Плательщик | |
| Horizon · months | Months ahead | Месяцев вперёд | A field label with the number in its own control. A sentence with the number has plural variants |
| Remaining after horizon | Left after these months | Останется после этих месяцев | |

## Words to confirm

The owner can change each of these words. Until then, use the list.

| Choice | Why it is open |
| --- | --- |
| Spending rules / Правила трат, for Commitments | The name is near Payees and rules |
| Set aside / Отложить, and Postpone / Перенести | It changes a Russian word that the app uses now for a payment |
| Left / Осталось, for Remaining | It is in running speech, and Remaining is the older design term |
| Liabilities / Обязательства for the total, Debt / Долг for one item | One idea has a formal word and a plain word |
| Difference / Разница as a part of the net worth change | The part is named Cash flow now |
| No category / Без категории | It also replaces "Expense" as the title of a record with no category |
| Settle up / Рассчитаться, Settled / Рассчитались | The current Russian word is "Погашено", as for a debt |
| Work days of your life / рабочих дней вашей жизни | The phrase joins the 8-hour day with the words of 2026-11-27 |
