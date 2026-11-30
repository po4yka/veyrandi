## ADDED Requirements

### Requirement: Chip mark and light

A category chip SHALL show its glyph in the on-identity color on a round bead, a solid disc of the category color with a thin rim of light and no tilt, and a trail of light of the category that starts at the bead and is clear at the trailing end of the name. A chip of the Uncategorized category, an account, or a trip SHALL show a neutral bead in a closed capsule with the neutral fill. In a right-to-left layout the bead SHALL be at the right end and the light SHALL go to the left.

#### Scenario: Category chip

- **WHEN** a summary sentence names the category Housing in light or dark appearance
- **THEN** the chip shows the house glyph on a round bead of the Housing color
- **AND** the light of the Housing color starts at the bead and is clear after the name

#### Scenario: Punctuation after a category chip

- **WHEN** a colon or a full stop follows a category chip
- **THEN** the mark is flush to the last letter of the name, and the light ends after it

#### Scenario: Right-to-left sentence

- **WHEN** an Arabic sentence names a category
- **THEN** the bead is at the right end of the chip and the light goes to the left, below the name

### Requirement: Chip forms for accessibility settings

With Increase Contrast or Reduce Transparency, a category chip SHALL show no trail of light and no rim on the bead. The bead SHALL be a flat disc of the category color of that mode, and the capsule SHALL be a closed opaque fill. With Increase Contrast the capsule SHALL also have a line of 1 pt in the category color. The name SHALL keep the label color. The chip SHALL keep its form with Differentiate Without Color, because the name is next to the mark.

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on and a sentence names Housing
- **THEN** the chip shows a flat disc in a closed opaque capsule with a line of 1 pt in the Housing color

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on and a sentence names Housing
- **THEN** the chip shows a flat disc in a closed opaque capsule with no line and no trail of light

## MODIFIED Requirements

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
| One category | The largest share went to {chip}: {A}. | Больше всего — {chip}: {A}. |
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
- **THEN** the text reads "You earned €3,410.00 and spent €1,378.22. The largest share went to Housing: €752.50."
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

### Requirement: Inline chip fit rule

A summary text SHALL contain at most one chip. A chip SHALL name a category, an account, or a trip. The chip SHALL show a mark with a glyph, and the name in the label color at the size and weight of the sentence. The Chip mark and light requirement states the form of the mark and of the capsule. In the form without a capsule, a category glyph SHALL use the category color, and the glyph of the Uncategorized category, an account, or a trip SHALL use the label color. A category whose glyph is not bundled SHALL use the generic category glyph. The glyph SHALL scale with the text. The chip SHALL show its capsule only when the whole chip and the punctuation after it fit on one line; then the chip SHALL NOT break. When they do not fit, the chip SHALL show its glyph and words without the capsule, the glyph SHALL stay with the first word, and the line can break between the words of the name. The capsule SHALL NOT be taller than the text line. The chip SHALL NOT be a separate control.

#### Scenario: Uncategorized as the largest share

- **WHEN** Uncategorized has the largest expense, 752.50 EUR
- **THEN** the chip shows the Uncategorized glyph on a neutral bead in the closed neutral capsule
- **AND** the menu contains Open Uncategorized

#### Scenario: Account chip

- **WHEN** a summary sentence names the account Main card
- **THEN** the chip shows the account glyph on a neutral bead in the closed neutral capsule

#### Scenario: Short name

- **WHEN** the chip names Housing in the lead sheet on a 375 pt wide screen (335 pt content width) at the default text size
- **THEN** the chip shows its capsule on one line

#### Scenario: Punctuation stays with the capsule

- **WHEN** the Russian text "Больше всего — Жильё: 752,50 €." wraps so that the chip is at the end of a line
- **THEN** the colon stays on the same line as the capsule

#### Scenario: Long name on a narrow screen

- **WHEN** the chip names "Household, utilities and home insurance" with a 335 pt content width
- **THEN** the chip shows the glyph and the name without a capsule, and the name can wrap
- **AND** the amount after the name does not break

#### Scenario: Long name on a wide screen

- **WHEN** the same chip shows with a 400 pt content width (440 pt screen)
- **THEN** the chip shows its capsule on one line

#### Scenario: Accessibility text size

- **WHEN** the chip names Housing at the AX3 text size with a 335 pt content width
- **THEN** the chip keeps its capsule and can move to its own line

### Requirement: Difference card accessibility

The tappable region SHALL be one accessibility element. Its label SHALL be one localized string for each shape: "Difference", the signed value and localized unit shown on the card or the state word (Loading while the values load), the period, and the status when present, followed by the summary text with the same values and units as the visible text and no icon names. The resolving action and the block header SHALL be separate accessibility elements. The menu actions of the state SHALL be custom accessibility actions of the region. Text SHALL wrap at all Dynamic Type sizes, and names and amounts SHALL NOT truncate.

#### Scenario: VoiceOver label

- **WHEN** VoiceOver focuses the region in the Values state in English for 1–24 Sep in progress
- **THEN** it reads "Difference, +€2,031.78, 1 – 24 Sep, in progress. You earned €3,410.00 and spent €1,378.22. The largest share went to Housing: €752.50.", with the period as the system format writes it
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

### Requirement: Difference card motion

The card SHALL NOT add an animation of its own to a value change: values that the owner supplies without an animation SHALL change at once, which covers the first view, a tab return, a space change, and the change from loading to values. When the owner animates a change of the Difference with the same sign and currency, only the changed digits SHALL roll, and the words SHALL NOT move. A change of the sign, the currency, or the state SHALL crossfade the whole figure and the whole text. A replaced chip SHALL change as the Chip replacement motion requirement states. Hiding amounts SHALL replace the values at once; showing them SHALL fade them in over about 0.2 s with no digit roll; a hide SHALL stop a running show. With Reduce Motion on, every change SHALL show the final value at once.

#### Scenario: First view

- **WHEN** the card first shows loaded values
- **THEN** no digit roll or transition plays

#### Scenario: Value update

- **WHEN** the owner animates a change of the Difference from +2031.78 to +2081.78 EUR
- **THEN** only the changed digits roll and the words of the text do not move

#### Scenario: Hide and show

- **WHEN** a person hides amounts and then shows them
- **THEN** the values disappear at once, and on show they fade in over about 0.2 s without a digit roll

### Requirement: Chip replacement motion

A change of the chip entity, kind, glyph, or color while the sentence stays on screen in the same state and form SHALL play the chip cast, even when the name stays the same: in 0.45 s on the settle curve the bead turns to the new color, and the name and the text after it change behind one front. No cast SHALL play on first view or when the state or the form changes. An amount-only update SHALL keep the text identity. With Reduce Motion, the new content SHALL appear at once.

#### Scenario: Another category

- **WHEN** the period changes and the largest category changes from Housing to Groceries while the sentence stays in the Values state
- **THEN** the bead turns from the Housing color to the Groceries color, and the name and the amount after it change behind one front in 0.45 s

#### Scenario: Same name with another category

- **WHEN** Uncategorized is replaced with a category named Uncategorized and another glyph
- **THEN** the cast plays and the bead shows the new glyph

#### Scenario: Same entity with a changed style

- **WHEN** the glyph or the color of the shown category changes
- **THEN** the cast plays

#### Scenario: Amount-only update

- **WHEN** the owner animates new amounts with the same chip, sentence forms, state, currency, and sign
- **THEN** the unchanged words keep their position and the text is not replaced as a whole

#### Scenario: First view and state change

- **WHEN** the sentence first shows, or its state changes from Values to Incomplete
- **THEN** no cast plays

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the chip changes
- **THEN** the new chip shows at once

## RENAMED Requirements

- FROM: `### Requirement: Same-name chip replacement motion`
- TO: `### Requirement: Chip replacement motion`
