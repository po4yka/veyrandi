## MODIFIED Requirements

### Requirement: Hero figure

A hero figure SHALL show one value on one line. In life-time mode the Difference SHALL use the signed difference of the income and expense time totals. Its localized time unit SHALL replace the currency marker. The currency formatting rules below apply in money mode. Both modes use the same sign, digit style, fit, hidden figure and state words. If a time equivalent is missing on either side, the life-time hero shows an unavailable value. A complete monetary Difference remains available in money mode. The digits and their separators SHALL use Geist Bold with tabular figures. The sign SHALL use the digit size and weight and the label color: "+" for a positive value, U+2212 for a negative value, and no sign for zero. The currency symbol or code SHALL use Geist Medium at 0.58 of the digit size in the caption color and SHALL sit on the digit baseline. The locale SHALL set the order of the sign, the symbol, and the digits, as the system currency format writes it; a no-break space SHALL join a trailing symbol to the digits. The digits SHALL keep the label color at every sign. When the figure is wider than the available width, the whole figure SHALL become smaller by one factor; it SHALL NOT wrap or truncate. When amounts are hidden, the figure SHALL show the currency symbol and four dots (U+2022) in the locale order, with no sign and no digits. In place of a value, a state word (No records, Incomplete, Unavailable) SHALL use the system font and can wrap.

#### Scenario: Positive value in English

- **WHEN** money is selected, the Difference is +2031.78 EUR and the locale is English (United Kingdom)
- **THEN** the hero shows "+€2,031.78"
- **AND** "+" and the digits use the hero size, and "€" uses 0.58 of that size in the caption color

#### Scenario: Negative value in Russian

- **WHEN** money is selected, the Difference is -412.33 EUR and the locale is Russian
- **THEN** the hero shows "−412,33" followed by U+00A0 and "€", with U+2212 as the sign

#### Scenario: Zero

- **WHEN** money is selected, the Difference is 0.00 EUR in English
- **THEN** the hero shows "€0.00" with no sign

#### Scenario: Hidden figure

- **WHEN** amounts are hidden and the currency is EUR
- **THEN** the hero shows "€••••" in English and "••••" followed by U+00A0 and "€" in Russian
- **AND** it shows no sign and no digit

#### Scenario: Tabular digits

- **WHEN** two heroes show 1111.11 EUR and 8888.88 EUR at the same size
- **THEN** both figures have the same width

#### Scenario: Figure wider than the content

- **WHEN** the Difference is 9876543.21 EUR on a 375 pt wide screen at the AX3 text size
- **THEN** the figure stays on one line with all digits, the sign, and the symbol visible
- **AND** all parts of the figure become smaller by the same factor

#### Scenario: Difference in life-time mode

- **WHEN** visible income represents 10 hours and expenses represent 5 hours
- **THEN** the hero shows a positive Difference of 5 hours with a localized unit
- **AND** a return to money shows the original signed money Difference at its pinned precision

#### Scenario: Zero in both display units

- **WHEN** visible income and expense are each EUR 100 at EUR 20 per hour in English
- **THEN** the life-time hero shows zero hours without a sign and VoiceOver reads zero hours
- **AND** switching to money shows "€0.00"

### Requirement: Summary sentence forms

The summary text SHALL be one or two sentences. Each sentence SHALL be one localized string with typed placeholders; code SHALL NOT join translated parts inside a sentence. Amounts, names, counts, the period, and the month SHALL use the label color; the other words SHALL use the secondary label color. Reporting amounts in money mode SHALL be exact, SHALL use tabular digits, and SHALL NOT break across lines. The text SHALL NOT repeat the Difference. A count phrase SHALL be its own localized plural string, so that no other word of the sentence depends on the count. A Russian chip SHALL follow a dash or a colon, so that the entered name keeps its typed form. In the Russian strings, a U+00A0 SHALL precede each dash, so that a dash does not start a line. Because a Russian period can end with an abbreviation dot ("сент."), no Russian sentence SHALL end with the period, and no text or label SHALL contain a doubled dot.

In life-time mode each available reporting value uses its work-time equivalent. Income text SHALL describe an equivalent at the selected basis. Expense text SHALL state the time spent. The top category and ties SHALL use totals in the selected unit before display rounding. Incomplete sides and estimate status keep their existing rules. The period total SHALL appear once in the expense slot. The following money-mode examples specify the localized forms.

In the Values and Estimate states, the first sentence states income and expense, and "an estimated" marks each side that contains a converted record at an accepted older rate:

| Income | Expense | English | Russian |
| --- | --- | --- | --- |
| exact | exact | You earned {I} and spent {E}. | Вы получили {I} и потратили {E}. |
| exact | estimated | You earned {I} and spent an estimated {E}. | Вы получили {I} и потратили примерно {E}. |
| estimated | exact | You earned an estimated {I} and spent {E}. | Вы получили примерно {I} и потратили {E}. |
| estimated | estimated | You earned an estimated {I} and spent an estimated {E}. | Вы получили примерно {I} и потратили примерно {E}. |
| exact | none | You earned {I} and recorded no expense. | Вы получили {I}; расходов не учтено. |
| estimated | none | You earned an estimated {I} and recorded no expense. | Вы получили примерно {I}; расходов не учтено. |
| none | exact | You recorded no income and spent {E}. | Доходов не учтено; вы потратили {E}. |
| none | estimated | You recorded no income and spent an estimated {E}. | Доходов не учтено; вы потратили примерно {E}. |

When the period has expense, the second sentence names the largest expense category:

| Largest | English | Russian |
| --- | --- | --- |
| One category | The largest share went to {chip} {A}. | Больше всего — {chip}: {A}. |
| Two tied categories | {N1} and {N2} share the largest amount, {A} each. | {N1} и {N2} делят наибольшую сумму: по {A}. |
| Three or more tied | {count categories} share the largest amount, {A} each. | Наибольшая сумма у {count categories}: по {A}. |

In the Incomplete state, the first sentence states each side that has records and is complete ("You earned {I}." / "Вы получили {I}.", "You spent {E}." / "Вы потратили {E}.", each with the "an estimated" / "примерно" variant), and the second sentence names the incomplete side: "The expense is incomplete: no current rate for {records}." / "Расход неполный: нет текущего курса для {records}.", "The income is incomplete: …" / "Доход неполный: …", or "Income and expense are incomplete: …" / "Доход и расход неполные: …". {records} is "{n} records in {currency}" when one currency lacks a rate and "{n} records in {m} currencies" otherwise. The second sentence of the Values state is not shown.

The other states have one form each:

| State | English | Russian |
| --- | --- | --- |
| Empty | No records for {P}. Add a transaction or import a statement. | За {P} операций нет. Добавьте операцию или импортируйте выписку. |
| Future | {Month} has no records yet. Planned payments are on Planning. | {Месяц}: операций пока нет. Плановые платежи находятся в разделе «Планирование». |
| Error | Records for {P} could not be loaded. Your saved records are unchanged. | За {P} не удалось загрузить операции. Сохранённые операции не изменились. |
| Hidden | Cash flow for {P}. Amounts are hidden. | Движение денег за {P}: суммы скрыты. |

#### Scenario: Income and expense

- **WHEN** the period has income 3410.00 EUR, expense 1378.22 EUR, and the largest category Housing with 752.50 EUR, in English
- **THEN** the text reads "You earned €3,410.00 and spent €1,378.22. The largest share went to Housing €752.50."
- **AND** Housing shows as a chip

#### Scenario: Russian order

- **WHEN** the same values show in Russian
- **THEN** the text reads "Вы получили 3 410,00 € и потратили 1 378,22 €. Больше всего — Жильё: 752,50 €." with the separators that the system format writes

#### Scenario: Income only

- **WHEN** the period has income 3410.00 EUR and no expense
- **THEN** the text reads "You earned €3,410.00 and recorded no expense." and shows no chip

#### Scenario: Expense only with a tie

- **WHEN** the period has no income, expense 800.00 EUR, and Housing and Groceries both have 400.00 EUR
- **THEN** the text reads "You recorded no income and spent €800.00. Housing and Groceries share the largest amount, €400.00 each."
- **AND** both names use the label color and the text shows no chip

#### Scenario: Three tied categories

- **WHEN** three categories have the largest expense, 200.00 EUR each
- **THEN** the English second sentence reads "3 categories share the largest amount, €200.00 each." and the Russian one reads "Наибольшая сумма у 3 категорий: по 200,00 €."

#### Scenario: Estimated expense

- **WHEN** the expense includes a record converted at an accepted older rate and the income is exact
- **THEN** the text says "You earned €3,410.00 and spent an estimated €1,378.22."

#### Scenario: Incomplete with plural forms

- **WHEN** the income 3410.00 EUR is complete and 1, 3, and then 5 expense records in GEL have no rate
- **THEN** the English text reads "You earned €3,410.00. The expense is incomplete: no current rate for 1 record in GEL." and uses "3 records in GEL" and "5 records in GEL"
- **AND** the Russian text uses "для 1 операции в GEL", "для 3 операций в GEL", and "для 5 операций в GEL"

#### Scenario: Several currencies without a rate

- **WHEN** 4 expense records in GEL and TRY have no rate
- **THEN** the second sentence reads "The expense is incomplete: no current rate for 4 records in 2 currencies."

#### Scenario: Time summary for income and expenses

- **WHEN** the unit is life time, amounts are visible, income is 200, expenses are 80 for Housing and 20 for Food, and the rate for all records is 20 per hour
- **THEN** the first sentence gives an income equivalent of 10 hours and spending of 5 hours
- **AND** the second names Housing with 4 hours and the action to open Housing

#### Scenario: Different rates change the largest category

- **WHEN** Housing cost 80 at 20 per hour and Food cost 40 at 5 per hour
- **THEN** money mode names Housing as the largest category
- **AND** life-time mode shows 12 hours of expenses, names Food with 8 hours, and offers the action to open Food

### Requirement: Difference card accessibility

The tappable region SHALL be one accessibility element. Its label SHALL be one localized string for each shape: "Difference", the signed value and localized unit shown on the card or the state word (Loading while the values load), the period, and the status when present, followed by the summary text with the same values and units as the visible text and no icon names. The resolving action and the block header SHALL be separate accessibility elements. The menu actions of the state SHALL be custom accessibility actions of the region. Text SHALL wrap at all Dynamic Type sizes, and names and amounts SHALL NOT truncate.

#### Scenario: VoiceOver label

- **WHEN** VoiceOver focuses the region in the Values state in English for 1–24 Sep in progress
- **THEN** it reads "Difference, +€2,031.78, 1 – 24 Sep, in progress. You earned €3,410.00 and spent €1,378.22. The largest share went to Housing €752.50.", with the period as the system format writes it
- **AND** it offers the actions Open Cash flow, Open Housing, Show as list, and Hide amounts

#### Scenario: Separate action stop

- **WHEN** VoiceOver moves through the card in the Incomplete state
- **THEN** Add rate is a separate stop after the region

#### Scenario: Loading label

- **WHEN** VoiceOver focuses the region while the values for 1–24 Sep load
- **THEN** it reads "Difference, Loading, 1 – 24 Sep." with the period as the system format writes it

#### Scenario: VoiceOver after switching units

- **WHEN** the visible region changes from money to life time
- **THEN** its label reads the signed time Difference and the time values of the visible summary in the current language
- **AND** the period, status, category name and actions still describe the same records

### Requirement: Difference card hidden mode

When amounts are hidden, the card SHALL show no amount, time value, sign, direction word, chip, or reflection question in either display mode in the visible text, the accessibility label, the menu, or the actions. In the Values and Estimate states, the hero SHALL show the hidden figure and the summary text SHALL use the Hidden form. In the Incomplete state, the hero SHALL keep the word Incomplete, the summary text SHALL use the Hidden form, and Add rate SHALL stay. The Empty, Future, Error, and Loading states SHALL keep their hero, text, and action, because they show no amount. In every state, the menu and the actions SHALL contain Open Cash flow and Show amounts only. The caption SHALL stay as in the state.

#### Scenario: Hidden values

- **WHEN** amounts are hidden in the Values state for 1–24 Sep in progress, in English
- **THEN** the hero shows "€••••", and the text reads "Cash flow for 1 – 24 Sep. Amounts are hidden."
- **AND** VoiceOver reads "Difference, 1 – 24 Sep, in progress. Cash flow for 1 – 24 Sep. Amounts are hidden." with no amount
- **AND** the menu shows Open Cash flow and Show amounts

#### Scenario: Hidden incomplete

- **WHEN** amounts are hidden in the Incomplete state
- **THEN** the hero shows "Incomplete", the text uses the Hidden form, and Add rate stays

#### Scenario: Hide the life-time summary

- **WHEN** the Values or Estimate card shows the time summary and the person enables Hide amounts
- **THEN** the hero uses the same four-dot currency mask as money mode, and the summary uses the Hidden form
- **AND** no time unit, period chip, entity chip, or reflection question remains in the card, its VoiceOver label, or its actions

### Requirement: Pinned precision for card amounts

In money mode the hero, summary amounts, and accessibility text SHALL use the reporting currency's pinned fractional precision. Operating-system currency defaults SHALL NOT remove valid fractional digits or turn a nonzero amount into zero. Hidden amounts SHALL keep the existing four-dot form.

#### Scenario: System and catalog precision differ

- **WHEN** the card shows MGA with the pinned precision of two fractional digits
- **THEN** 123.45 keeps both fractional digits in the hero, summary, and accessibility text
- **AND** a Difference of +0.01 or -0.01 keeps its sign and fractional value in English and Russian

#### Scenario: Other precisions and hidden amounts

- **WHEN** a card shows JPY, EUR, or KWD
- **THEN** values use zero, two, or three fractional digits respectively
- **AND** hiding any of these currencies shows four dots and no digits or sign
