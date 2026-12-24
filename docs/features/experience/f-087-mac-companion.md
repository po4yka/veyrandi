# F-087 — Native Mac ledger

Status: In the app.

The native Mac development app uses the same book session and financial
calculations as the iPhone app. The full feature list is still in development.

**Owner decision (2026-12-14):** the Mac app gets its own interface with the five
destinations of the iPhone app and the conventions of macOS.
[DESIGN.md section 17](../../design/spec/17-mac.md) owns its design, and the spec
`docs/specs/mac-interface.md` holds its requirements. The text below
describes the part that is built.

Four parts of this text change by owner decisions of 2026-12-16: Life tools leave the
first version, the book stays open when another app is active, the inspector closes when
nothing is selected, and the planning tools become sections of one Planning page. The
[backlog](../../backlog.md#build-the-owner-decisions-of-2026-12-16) holds the work.

## Screen comparison

The table maps each iPhone destination to its desktop controls. The [Mac interface spec](../../specs/mac-interface.md) gives the expected results for each workflow.

| iPhone screen | Mac window | How to check the same book |
| --- | --- | --- |
| Overview | The window arranges the visible blocks in up to three columns. Use Customize Overview to change them. | Compare the summary, daily columns, flow and category shares. Select a day or a category to open its records. |
| Transactions | Select one or more rows in the table. Add and Edit use the inspector. The File menu offers capture, import and export. | Compare the day line, group totals and filtered records. Undo a change in the window that made it. |
| Planning | Select a budget, goal, payment, schedule or subscription in its table. The Tools menu opens spending plans, purchase decisions and life tools. | Compare the month calendar, reserves, payments and remaining amounts. A forecast or estimate must leave cash unchanged. |
| Capital | The shared net worth chart and its history table sit above the accounts, debts, investments and other positions. Select a row to inspect it. Review changes in the same window. | Compare assets, liabilities, net worth and the effect of a repayment on cash. Check the reporting currency and missing rates. |
| Analytics | Select a period and filters. Switch between cash flow, categories, accounts, weekly comparisons and places. Use a table or list to inspect figures. | Compare the same dates, rates, filters and import setting. Check the source records of a point or category. |
| Settings | Use ⌘, for the Settings window. The menu bar summary, widgets, Spotlight and Shortcuts have separate controls. | Check the selected space, default account, language, week start, theme and privacy in a second window. |
| Review and import | Use ⌘6 to open the proposal queue and history import. | Check the account, currency, amount and decision before and after approval. |

The Mac uses file drop, the file panel and text input for capture. It has no iPhone camera scanner, haptics, device tilt settings or alternate iPhone app icons. Ask AI on the Mac uses the local model. A live cloud provider, signed app group and iCloud delivery each need a separate check.

## Back up and restore spaces

Open **Sync and backup** in Settings, then choose **Backup, export and restore**. Select the spaces and create an encrypted backup. Keep the recovery code separate from the file. JSON and CSV are readable exports. Use an encrypted backup to keep attachment files. A restore shows the captured facts for each space and creates private copies. Open a copy after confirmation.

## Use the ledger

- Create an account with its currency and opening balance, or join an existing personal book with its recovery kit.
- Use **⌘1** for Overview. Choose a month. Use Customize Overview to show, hide, and move blocks for the current book. Inspect cash flow, accounts, upcoming payments, categories, and capital. Point at a day for its figures or select it to keep the figures in view. Open the source records from a day or category.
- In Overview, open Calendar to check a day or read the month story. Select a week or a category to open its records. In Planning, Calendar shows payments by day and the subscription forecast. Select a charge to open the inspector.
- In Trips, set a budget and dates, plan costs by category, link records and select the payer. Check balances by currency. Mark a settlement only after the participants have paid. This action makes no account movement.
- In Insight, compare a price or planned purchase with net pay and paid hours. You can also use jobs with pay terms or shifts. Saving a comparison makes no ledger entry.
- In the personal space, open Life-time estimate in Settings to select a country, birth year and table. The profile stays on this Mac. Overview shows the population range and the median. Choose whether to show the count of days. The estimate also gives a time base for the work comparison. Delete the profile in Settings.
- Use **⌘2** for Transactions. Search with **⌘F**. Select a record to see its detail. Use **⌘E** to edit it. Select several records to review a change, move them to Trash, or save a CSV or PDF file. With no selection, export uses the visible results. In Capital, select a currency of an account and use Save PDF for its statement through today. Select a saved record to attach a photo or PDF, view it in the app, or remove it. A stored attachment can be up to 10 MB.
- In the inspector, split an expense into categories and transfers. Check the remainder before confirmation. Use Record a refund to link a return to one or more purchases and check the credit in the account currency.
- Use **⇧⌘I** or drop a bank file on the window. Check the mapping, duplicates, and balance changes. Confirm the ready records or close the review. The result offers Undo import.
- Use **⌘N** to start or resume a record. The inspector supports an expense, an income, a transfer, or a refund. Open another window with **⌥⌘N**. A record draft stays with its book.
- Open Templates and categories in File or Settings to manage templates, categories, tags, payees and rules. From File, use a template or repeat a recent operation to start a new draft.
- Use **⌘3** for Planning. Set a spending limit or reserve cash. Divide a limit into envelopes, move part of a limit, and check the balance for each period. Review a funding proposal, link a reserve to an expense, or move it to another period. Set a goal deadline or a monthly contribution. Reserve money, record an optional transfer to the linked account, or release a contribution in the inspector. Choose the first date of a price change, check upcoming charges, or pause and resume a subscription. Restore an archived subscription from the same table. Local changes do not cancel a service with the provider. Use Schedules to change future payments, pause, resume, or end a series. Record part of a payment or link an existing expense. Unlinking keeps the expense. A planned payment has no effect on a balance until the person records it.
- In Planning, open Spending plans to compare purchases and expenses, search, include archived plans or show cancelled ones. Select a plan to edit its estimate, costs and payment stages. Reserve or release cash after review. A wishlist purchase needs a confirmed record to move to Bought. Estimates do not change balances.
- Open Life tools in Planning. Select a shopping list, weekend, job, habit or owned item. Search by name and include archived items if necessary.
- Add quantities, prices, discounts and tax to a basket. Review the actual expense before you record it. If a save stops, use Retry to check the original operation. A reversal needs a reason and moves the linked expense to Trash.
- Set pay terms and record shifts. Compare estimated pay with linked income. Review spending for a weekend, record a habit outcome or pause, and link a purchase and warranty to an item.
- Choose Pay next stage in a spending plan. Check the account and amount. If a payment was saved before the link finished, open the draft to finish the link or keep the record alone.
- Use Link a record to assign a share of a payment to a plan. Open a refundable deposit in Transactions to return or retain all or part of it. Link the result to the refundable stage.
- Open Purchase decisions in Planning to check a price, compare repeated costs and use a job or a manual hourly rate. Add a purchase to the waiting list. Review earlier purchases and keep the return date.
- In Purchase decisions, use Pay in parts to check the full cost and save the payment stages. Set waiting periods and a savings scenario in Purchase settings. Use Commitments for category limits and waiting rules. Review progress in Challenges and compare earlier decisions in Purchase patterns.
- Choose Currency converter in Tools. Reverse the pair or enter a temporary rate. The converter does not save a rate or change a balance.
- Use **⌘4** for Capital. Check net worth and its monthly history, open an account, add a currency, restore an archived account, or reconcile a balance with a statement. Review the opening balance, expiry and funding option in Edit account. Open History for the past statement differences in that currency.
- Use Growth scenario in Capital to compare nominal values and values in today's money after fees and tax. A scenario does not move money. For a debt you owe, compare repayment strategies and review the schedule before you save a plan.
- Select Debts to enter the terms, review the payment schedule, or record a payment. Confirm any overpayment before you save. Use More to add a fee, change a dated rate or waive an amount. Reverse a settlement from the payment history. Review the effect on cash before you save.
- Select Investments to enter a holding, add a price, buy or sell units, or reverse a trade. Check the quantity and the cash balances before you save.
- Select Other positions to add an asset or a liability. You can add or correct a valuation or archive the position.
- Type a place or pick a saved place in the entry form. Search Apple Maps sends the name to Maps. Select a result to save its coordinates. In Analytics, open Places and choose Show map to see the pins. Each pin and each list row can open the related transactions.
- Use **⌘5** for Analytics. Choose a week, month or year. Filter by account or category and choose whether to include imported records. Inspect cash flow, compare weeks and check spending by category, account or place. Select a result to see its records.
- Use **Ask AI** in Analytics to ask about selected accounts on this Mac. Choose a period and a language. Use **⌘Return** to send. History keeps the original answers and their sources. Restore a deleted question from Recently deleted.
- Drop a receipt image, PDF or text file on the window. In the File menu or in Add, choose **Add from receipt, document or text** to select a file or paste text. Review the source, correct fields and resolve duplicates. A bill can become a payment plan. Only **Save selected** changes the book. The photo stays with the record only on request.
- Use **⌘6** for Review and history import. Open Settings with **⌘,** to create or rename a space, select a default account, set a reporting currency or a manual rate, or manage agent access.
- In Appearance and language, choose a theme, color palette, language, region and first day of the week. The choices apply to all spaces on the Mac.
- In Settings, open Notifications to check permission and the daily logging schedule. Turn on payments, renewals, monthly review or budget warnings separately. Reminders use the open book. Notification text omits names and amounts.
- In builds with the app group, enable desktop widgets in Settings. Cash flow, Budget, Accounts, Upcoming, Net worth and Trip use the current book. A link to a different book does not switch spaces. Locking the book or turning the switch off removes the local snapshot.
- In Settings, allow Shortcuts to use the open book. Check a budget, subscription count, category spending or a payment due. Search for items or prepare an expense, income or transfer. Review the draft in the active window before you save. Hide amounts or close the last book window to stop access.
- Turn on Spotlight separately to find Overview, Transactions, Planning, Capital and Analytics. The index contains no book data.
- Turn on the menu bar summary in Settings to check income, spending, and the difference for the current month.
- Use **⇧⌘A** to hide amounts. **⇧⌘L** covers the book in all windows.
- Enable **iCloud sync** to exchange encrypted records with the iPhone app. Offline expenses stay in the local journal until sync succeeds.

## Acceptance

The desktop UI tests exercise expense validation, two-window updates, the privacy cover
and relaunch. Separate SwiftData stores and the production encryption engine reproduced
bidirectional delivery without duplicates in a local integration test. A live CloudKit
round trip on a provisioned Mac and iPhone remains open.

[Run on Mac](../../../README.md#run-on-mac) · [Mac ledger tests](../../testing.md#mac-ledger) · [Security and recovery](../../architecture/security-and-recovery.md)
