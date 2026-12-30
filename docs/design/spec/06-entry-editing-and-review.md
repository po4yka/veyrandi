# 6. Entry, editing, and review

This file holds section 6 of the [Veyrandi design](../../../DESIGN.md) router.

**Owner decision (2026-12-16):** Add opens the entry form at the amount at once. The
cursor is in the amount field. Each other way of entry is in the same form. This
replaces the input-method chooser. The three default entry modes and the Entry mode
setting end with the chooser. **Owner decision (2026-12-22):** the form is the first
content of the sheet. Its title is there from the first frame, and no other page
shows before it or moves under it.

**Design default:** the other ways of entry are a receipt or a photo, voice, text, a
file, a template, a draft, a recent record, the import of a bank file, and a purchase
check.

Availability and permissions determine which ways of entry can run. A declined
permission leaves the other ways and the typed input available. Use localized exact
amount entry with currency. Category, date, context, and optional details remain
editable. Income, expense, transfer, and planning records retain distinct semantics.

**Owner decision (2026-12-16):** the form has a default account. It is the only
account of the space, or the account that the person used last. The form shows the
account before Save. The Default account setting stays: an account that the person set
in [Settings](12-setup-spaces-and-privacy.md) comes before these two.

**Design defaults for the account:**

- The form also shows the space, and both stay visible at each text size.
- The order is: the account that the screen gives (a contextual Add), then the
  account that the person set in Settings, then the
  only account, then the account of the last record that the person saved in this
  space.
- The form selects the account together with its currency. The person can change it in
  one tap. When the account set in Settings is not active, or when no rule gives an
  account, the field asks for a choice.

**Design defaults for entry:**

- The entry form is a native sheet with the large detent and the grabber on iPhone and
  iPad. It replaces the medium chooser of 2026-10-22. Cancel and dismiss never
  discard typed input without a Keep editing or Discard question. Settings uses the
  full-screen host defined in section 3. Accepted-record Edit keeps its own native
  sheet presentation.
- A sheet with a form has Cancel at the leading edge and its confirm action at the
  trailing edge or in its footer. It has no close button. A read-only sheet has the
  close button. A step of a flow has Back and the close button.
- The command that imports a file from a bank is "Import a bank file" (RU
  "Импортировать файл банка") in every place: the More menu, Settings, the entry
  form, and the sheet title.
- The form names the save destination. It shows the common fields first; the other
  fields of the record type open in the same form. The other ways of entry are one
  group of the form, and each one opens in one tap. Their labels need no icons. An
  unavailable source shows its state and opens its explanation. A way of entry that
  returns values fills this form for review; it does not open a second form.
- Repeat recent follows Drafts in this group and shows up to three distinct recent
  operations of the space in Saves to. A tap opens an unsaved draft
  with today's date. Nothing saves before Save, and Repeat recent creates no recurrence.
  Hidden mode offers Show amounts in place of the repeats. A filled, hidden amount
  has a mask and a spoken label. The confirmation title hides the direction.
- Expense and Income forms use one optional category chip field. It shows six categories of the space and the record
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
  "recently" covers is open (section 15). **Owner decision (2026-12-22):** a chip shows
  the icon of the category in the category color before the name. The name keeps the
  label color, and a pressed chip uses the press feedback of a row (section 10).
- In a compact width, each amount uses a native field with the decimal keypad, in
  the entry form and Edit. The numbers-and-punctuation keyboard replaces it when the
  person selects the calculator keypad or permits sums in the amount. In a regular
  width, each amount uses the numbers-and-punctuation keyboard: the decimal keypad of
  iPad is a popover, and the first tap on Save only closes it.
  Parsing and locale validation retain the exact entered amount. Group separators
  apply when editing ends. The figure stays on one line and steps down to the body
  size; it never truncates or wraps. Validation shows in the helper line, without a shake.
- A transfer shows From account and To account, then the sent amount, the received amount
  of a second currency, the rate that the two amounts give, and the fee. The rate is text,
  not a field; a rounded rate has the ≈ sign. It has no payee row. The same account on both
  sides shows "Choose two different accounts."

**Owner decision (2026-10-05):** the Payee field sits directly under the amount. The
space and the account stay visible. Since 2026-12-16 this applies to the one entry
form. **Owner decision (2026-12-22):** Payee has the text style of Account (Body), not
the caption style: rows of one level have one style.

**Owner decision (2026-12-22):** the form reads as one form. All its rows and the
category chips start at one leading edge. The amount is the largest element: a bold
Allo figure of 44 pt, or of 34 pt at the accessibility text sizes. The save
destination is a footnote under the account, and the edge line of the form card is
lighter than on a page ([surface layers](../../specs/surface-layers.md)).

**Owner decision (2026-12-30):** a new record and Edit use one form (UX audit IP-22).
Edit, Repeat recent, Duplicate, a template and a resumed draft open the form of Add, with
the values of the record. Edit differs only in its title, Save changes, no Entry method,
no Save as template, no "Saves to" line, the previous value under a changed field, no keyboard at the start, and
More details open when the record has details. The page of entry methods has one way to type
a record, By hand, a plain row with no sample amount ([requirement](../../specs/app-navigation.md)).

**Owner decision (2026-12-22):** below the amount of an expense, one footnote shows
what is left in the budget after this record, "€57.50 left until Sep 30", or the
overspend in words. It follows the typed amount with no digit animation, and it does
not show when there is no applicable or complete value, or when amounts are hidden
([requirement](../../specs/native-budgets.md)).

**Design default:** the amount has a persistent label. The currency button
moves above long values. An outline marks the selected category without
covering its name. At standard phone widths the form has a direct
expense and income switch with the other types in More. Use the full type menu
when space is limited or values are hidden. Keep typed digits still and show the
formatted amount after focus leaves the field.

**Design default:** for income, the field reads Payer. The field wraps and never
truncates, and it opens the payee or payer choice.

**Owner decision (2026-12-16):** there is no "Saved" screen. After a confirmed save the
form closes, and the new record shows in its place in the list, with Undo. This
replaces the Saved state with Done and Add another of 2026-10-04.

**Design defaults after Save:**

- The glass undo banner of section 5 gives Undo. Undo of a new record moves it to Trash.
- For a correction, Save changes updates the open record and closes the form. The
  person is back on that record, with its new values and the same banner.
- A save of more than one record closes its review in the same way. One Undo applies
  to all the records of that save.
- A failed save keeps the form open with the typed input and the reason.
- **Owner decision (2026-12-18):** the banner shows the saved record as a row:
  its category, its day, its amount, and Undo. A tap on the row opens Transactions
  at the day of the record. The row hides the name and the amount when the book
  hides them. This covers a page that does not list the record and a filter that
  hides it.
- **Owner decision (2026-12-19):** on Transactions, where the saved record is
  already in the list, the banner shows its short text and Undo, with no record row.
  On each other screen the banner keeps the saved-record row.
- **Owner decision (2026-12-19):** when Save is not available, a short line above
  Save names the cause only when the field with the problem is out of view. When
  that field is in view, it shows no second text.

Cancel closes a clean form. A change, attachment, repeat or resumed draft needs a
decision before dismissal. A category that does
not apply to the new type stays visible until the person clears or replaces it,
or switches back. Group the explanation, compatible shortcuts, Replace and Remove at the
field. Hide category names and choices when amounts are hidden. The form cannot
save the record or a template with an incompatible category.

**Design default:** the form groups tags with report inclusion and the note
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

The form can open the default account setting. Keep field names visible after input. Show a validation
message next to an invalid amount. A visible receipt can name its account and
single category.

**Design defaults for records:** the Transactions list shows one summary row with
Income, Spent, and Difference under the result line. It follows period, filters,
and search, and it uses the labels and inclusion rules of the Cash flow block.
Keep one Search action at rest. For a single day with one currency and a single
nonzero side, show the record count and signed day total together. Keep the
full breakdown in speech. Retain the rows for multiple currencies, transfers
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
