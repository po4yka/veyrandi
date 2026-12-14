# 6. Entry, editing, and review

This file holds section 6 of the [Veyrandi design](../../../DESIGN.md) router.

The default Add flow opens an input-method chooser. Amount first, Full form, voice, receipt/image,
and supported file routes lead to a clear entry or review surface. Availability
and permissions determine which routes can run. A declined permission leaves
other input routes available.

Settings expose three default entry modes:

| Mode | Opening surface |
| --- | --- |
| Choose method | Input-method chooser |
| Amount first | Focused amount entry with common fields |
| Full form | Complete transaction form |

A visible Choose method action remains available after selecting a different
default. Show current space and account before saving. Use localized exact amount
entry with currency. Category, date, context, and optional details remain editable.
Income, expense, transfer, and planning records retain distinct semantics.

**Design defaults for entry:**

- Add opens a native medium chooser on iPhone and iPad, with native expansion
  and the grabber (owner decision, 2026-10-22). Entry forms use the large detent
  within the same flow; accessibility text sizes open large. This supersedes the
  full-screen candidate from 2026-10-19. Back and dismiss never discard typed
  input without a Keep editing or Discard question. Settings uses the full-screen
  host defined in section 3. Accepted-record Edit keeps its own native sheet
  presentation.
- A sheet with a form has Cancel at the leading edge and its confirm action at the
  trailing edge or in its footer. It has no close button. A read-only sheet has the
  close button. A step of a flow has Back and the close button.
- The command that imports a file from a bank is "Import a bank file" (RU
  "Импортировать файл банка") in every place: the More menu, Settings, the Add
  chooser, and the sheet title.
- The chooser names the save destination above two manual cards. Quick entry
  starts with the amount. Full form starts with the type and account. Autofill groups receipt or
  photo, voice, text and file by source. Each method opens in one tap. Method
  labels need no icons. A short sample shows the amount field or the two first
  rows of the form. It contains no data from the book. Omit samples at large
  text sizes and in compact height. Pairs stack at large text sizes and the list scrolls
  vertically. An unavailable source shows its state and opens its explanation.
- Repeat recent follows Drafts and shows up to three distinct recent operations
  of the space in Saves to. A tap opens an unsaved draft
  with today's date. Nothing saves before Save, and Repeat recent creates no recurrence.
  Hidden mode offers Show amounts in place of the repeats. A filled, hidden amount
  has a mask and a spoken label. The confirmation title hides the direction.
- Expense and Income forms in Amount first and the full form use one optional
  category chip field. It shows six categories of the space and the record
  type when they fit, then All, which opens the native picker with search. **Owner decision
  (2026-11-22):** the order is by frequency: the categories that the person chose
  most often recently come first. The app computes the order from the records, so
  the data needs no new field. **Owner
  decision (2026-11-23):** "recently" is the last 90 days, and categories with an
  equal count are in order of their names. With no record in the period, the order
  is by name. Chips
  wrap to at most two lines. A second tap on the selected chip clears the category.
  A matching payee rule shows its result as selected, with "From rule:" and the
  payee. At AX3 and larger, the form keeps the category row. The period that
  "recently" covers is open (section 15).
- The amount uses a native field with the numbers-and-punctuation keyboard.
  Parsing and locale validation retain the exact entered amount. Group separators
  apply when editing ends. The figure stays on one line and steps down to the body
  size; it never truncates or wraps. Validation shows in the helper line, without a shake.

**Owner decision (2026-10-05):** in Amount first, the Payee field sits directly under
the amount, in caption style. The space and the account stay visible. The full form
keeps its order.

**Design default:** Quick entry names the save destination. The amount has a
persistent label and starts with the cursor in the field. The currency button
moves above long values. An outline marks the selected category without
covering its name. At standard phone widths the quick form has a direct
expense and income switch with the other types in More. Use the full type menu
when space is limited or values are hidden. Keep typed digits still and show the
formatted amount after focus leaves the field.

**Design default:** for income, the field reads Payer. The field wraps and never
truncates, and it opens the payee or payer choice.

**Owner decision (2026-10-04):** a confirmed save shows the Saved state in the sheet
with Done and Add another. After Done, the new row enters the list at its place.

For a correction, Save changes updates the open record. The confirmation offers
Done to return to that record. Cancel closes a clean form. A change, attachment,
repeat or resumed draft needs a decision before dismissal. A category that does
not apply to the new type stays visible until the person clears or replaces it,
or switches back. Group the explanation, compatible shortcuts, Replace and Remove at the
field. Hide category names and choices when amounts are hidden. The form cannot
save the record or a template with an incompatible category.

**Design default:** Full form groups tags with report inclusion and the note
with location. Show a summary when the group is closed. An edit shows previous
values at the fields and offers Undo where the value can be restored on its own.
In hidden mode, omit private summaries and comparisons. In capture review a
unique text match can show the source words around it.

**Design default:** Show the next three dates of a valid schedule and the
amounts when available. Use rows if the dates or amounts do not fit. Preview the
effect of budget and goal changes from the draft without writing it. Show debt
principal and opening fees separately. A transfer connects the two accounts in
order. Reconciliation marks indicate whether balances agree. Their distance
does not measure the amount. All these marks have a text equivalent.

**Owner decision (2026-11-29):** the Transactions list shows the day line below the
period row while Search is off: one thread for the period, a strand below it for the
expense of each day, and a stem above it for the income, in the reporting currency
and for the records of the filters. A tap on a day sets the day filter and the line
stays on the screen; a second tap removes the filter. The line does not move at
rest. The [day line record](../lumen-elements-dayline.md) has the form and its
states.

**Design default:** the built day line has rules that the owner did not confirm:
calendar weeks for a period of more than 62 days, a tap on a week, no scrub by a
drag, the unit of its lengths, and the states that show no line. The
[day line record](../lumen-elements-dayline.md#63-rules-of-the-built-mark-that-the-owner-did-not-confirm)
owns them.

The manual chooser also opens Amount first for one entry. It can open the
default account setting. Keep field names visible after input. Show a validation
message next to an invalid amount. A visible receipt can name its account and
single category.

**Design defaults for records:** the Transactions list shows one summary row with
Income, Expense, and Difference under the result line. It follows period, filters,
and search, and it uses the labels and inclusion rules of the Cash flow block.
Keep one Search action at rest. For a single day with one currency and a single
nonzero side, show the record count and signed day total together. Keep the
full breakdown in speech. Retain the tiles for multiple currencies, transfers
with no cash flow, mixed flows and time comparisons.
When the person selects a different month, remove the day and date range. Keep
the other filters. Label an unrestricted search "All time". Qualify income and
expense separately in the chart, list and spoken values. A
converted total shows "≈" (Number display, section 2). A total with a missing rate shows
Incomplete in place of a value. Select mode shows the selected total next to the
count with the same rules. The trailing swipe shows Trash outermost and Duplicate
next; a full swipe moves the record to Trash. Change category is in the row menu.
Operation detail edits Category, Trip or event, Note, Tags, Payee (Payer for income),
and Attachment in place; a failure keeps the old value. Amount, Currency, Account,
Type, and Dates stay behind Edit. A read-only space shows no inline controls. After a category change
on a record with a payee, offer a payee rule and a reviewed batch for earlier records.
History changes only after Apply in the batch preview.

**Design default:** a detail value that a person copies to another app is selectable
text: the amount and original amount, the payee, the note, the account and reference
numbers, an import file name, and the values of export evidence. A list row, a chart
readout, and a control label stay not selectable. In hidden mode, no hidden value is
selectable.

**Design default:** a ledger day header names Today or Yesterday before the date,
for example "Today · Thu 24 Sep". Other days show the date, and the year shows
outside the current year. The headers update at midnight and when the time zone
changes. The accessible label keeps the full date.

**Design default:** the record type sets the amount color. An expense uses the label
color with a minus sign. Income uses the positive color with a plus sign. A
transfer, refund, correction, or opening balance uses the label color with its sign.
A difference also uses the label color with its sign. In hidden mode, amounts show
no sign and no color.

**Owner decision (2026-10-05):** search also matches amounts. When the query is a
number in the current locale, the results include records with that amount at the
shown precision. The match covers the original and the reporting currency. A scope
token shows the
match, for example "Amount: 12.70". In hidden mode, amount matching is off, and a
caption says so.

From a report or insight, open related records, edit them, or add a record with
visible prefilled context. Recompute the derived result from saved inputs. A person
changes an amount in a derived chart through its source record or stated calculation
input. Dragging a mark never invents a ledger value.

**Owner decision (2026-10-17):** while Voice listens on the device route, the live
transcript marks candidate amounts and date words as heard. A mark makes no claim;
the review decides. A cloud route shows plain text until the review. The Voice disc
is a stage, and the one Start control is in the dock.

AI or capture output enters a review state. Show extracted fields, source,
uncertainty, missing values, and possible duplicates. The user can correct or
remove draft entries. Save feedback follows actual success. On failure, preserve
the draft and offer a clear retry or correction route.
