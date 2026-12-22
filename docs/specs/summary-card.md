---
paths:
  - Sources/VeyrandiUI/SummaryCard
  - Sources/VeyrandiUI/DesignSystem/SummaryChip.swift
  - Sources/VeyrandiUI/DesignSystem/SummarySentence.swift
  - Sources/VeyrandiUI/DesignSystem/LumenChipPaint.swift
  - Sources/VeyrandiUI/DesignSystem/LumenChipPlan.swift
  - Sources/VeyrandiUI/DesignSystem/LumenChipRenderer.swift
---
# summary-card Specification

## Purpose
Show a period result as a hero figure and a summary sentence with an inline chip, so that Overview and the other summary surfaces state exact values in one readable, accessible, and localized card.

## Requirements

### Requirement: Hero figure

A hero figure SHALL show one value on one line. In life-time mode the Difference SHALL use the signed difference of the income and expense time totals. Its localized time unit SHALL replace the currency marker. The currency formatting rules below apply in money mode. Both modes use the same sign, digit style, fit, hidden figure and state words. If a time equivalent is missing on either side, the life-time hero shows an unavailable value. A complete monetary Difference remains available in money mode. The digits and their separators SHALL use Allo Bold with tabular figures. The sign SHALL use the digit size and weight and the label color: "+" for a positive value, U+2212 for a negative value, and no sign for zero. The currency symbol or code SHALL use Allo Medium at 0.58 of the digit size in the caption color and SHALL sit on the digit baseline. The locale SHALL set the order of the sign, the symbol, and the digits, as the system currency format writes it; a no-break space SHALL join a trailing symbol to the digits. The digits SHALL keep the label color at every sign. When the figure is wider than the available width, the whole figure SHALL become smaller by one factor; it SHALL NOT wrap or truncate. When amounts are hidden, the figure SHALL show the currency symbol and four dots (U+2022) in the locale order, with no sign and no digits. In place of a value, a state word (No records, Incomplete, Unavailable) SHALL use the system font and can wrap.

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

### Requirement: Difference card states

The Overview Difference card SHALL show one hero, one caption, one summary text, at most one resolving action, and an ordered list of menu actions for its state. When more than one state applies, the first in this order SHALL win: Loading, Error, Incomplete, Future, Empty, Estimate, Values. Hidden mode SHALL apply on top of these states as the hidden-mode requirement states.

The caption SHALL be one localized string for each shape. It SHALL use the system font in the secondary label color and state "Difference", the period, and, in the Values, Estimate, and Incomplete states, a status. The status SHALL be the word Estimate in the label color when a shown side contains a record converted at an accepted older rate, otherwise "in progress" when the owner marks the period as in progress, otherwise nothing. In the lead of Overview, where the period row names the month, the caption SHALL replace the period and "in progress" with the day of the period, for example "Difference · Day 24 of 30", when the period contains today, and SHALL omit the period otherwise; the word Estimate stays, and the accessibility label keeps the full period. A U+00A0 SHALL precede each separator dot, so that a dot does not start a line. The period SHALL be the system interval format with the day and the abbreviated month for a closed range of calendar dates, and the month and year for a future month. The period SHALL NOT break across lines: U+00A0 replaces each U+0020, U+202F replaces each U+2009, and U+2060 surrounds its dash.

| State | When | Hero | Caption status | Resolving action | Menu and accessibility actions |
| --- | --- | --- | --- | --- | --- |
| Values | Income or expense records exist and every record has a rate | Signed Difference | in progress or none | None | Open Cash flow, Open {chip entity} when a chip shows, Show as list, Hide amounts |
| Estimate | Values, and a record uses an accepted older rate | Signed Difference | Estimate | None | Open Cash flow, Open {chip entity} when a chip shows, Conversion basis, Show as list, Hide amounts |
| Incomplete | A record has no current or accepted rate | Incomplete | Estimate, in progress, or none | Add rate | Open Cash flow, Conversion basis when the status is Estimate, Show as list, Hide amounts |
| Empty | The period has no records | No records | None | Add transaction | Open Cash flow, Show as list, Hide amounts |
| Future | The period starts after today and has no records | No records | None | None | Open Cash flow, Show as list, Hide amounts |
| Error | The records could not be loaded | Unavailable | None | Retry | Open Cash flow, Show as list, Hide amounts |
| Loading | The records are loading | Static placeholders | Placeholder, no status | None | Open Cash flow, Show as list, Hide amounts |

#### Scenario: Load failure

- **WHEN** the records of the period could not be loaded
- **THEN** the hero shows "Unavailable", no figure is shown, and a Retry control shows below the sentence

#### Scenario: Estimate caption

- **WHEN** the card is in the Estimate state for an in-progress period
- **THEN** the caption ends with the word Estimate and does not show "in progress"
- **AND** the menu and the accessibility actions contain Conversion basis, and the card shows no Info button

#### Scenario: Future month

- **WHEN** the period is October 2026, today is in September 2026, and October has no records
- **THEN** the hero shows "No records", the caption shows the month and year without a status, and the card shows no resolving action
- **AND** in the lead of Overview the caption shows only "Difference", because the period row shows the month and year

#### Scenario: Future month with records

- **WHEN** the period is October 2026, today is in September 2026, and October has a future-dated record
- **THEN** the card shows the Values state with the signed Difference

#### Scenario: State precedence

- **WHEN** the records of a future month are still loading
- **THEN** the card shows the Loading state

#### Scenario: Period does not break

- **WHEN** the caption or a sentence that contains the period wraps at any width, in English or Russian
- **THEN** the period stays on one line, and no line starts with "·" or "—"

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

A summary text SHALL contain at most one entity chip. When the Overview lead offers the period chip in life-time mode, it SHALL style the existing expense time in place. This numeric chip SHALL have no entity glyph, menu action, or separate accessibility stop. An entity chip SHALL name a category, an account, or a trip. The chip SHALL show a mark with a glyph, and the name in the label color at the size and weight of the sentence. The Chip mark and light requirement states the form of the mark and of the capsule. In the form without a capsule, a category glyph SHALL use the category color, and the glyph of the Uncategorized category, an account, or a trip SHALL use the label color. A category whose glyph is not bundled SHALL use the generic category glyph. The glyph SHALL scale with the text. The chip SHALL show its capsule only when the whole chip and the punctuation after it fit on one line; then the chip SHALL NOT break. When they do not fit, the chip SHALL show its glyph and words without the capsule, the glyph SHALL stay with the first word, and the line can break between the words of the name. The capsule SHALL NOT be taller than the text line. The chip SHALL NOT be a separate control.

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

#### Scenario: Period chip beside a category

- **WHEN** the Overview lead displays the period chip with an expense total of 5 hours and Housing as the largest category
- **THEN** the expense slot contains one period chip for 5 hours and Housing keeps its entity chip
- **AND** the period chip adds no action and VoiceOver reads the period total once

### Requirement: Difference card structure and intents

The card SHALL show a tappable region with the hero, the caption, and the summary text, followed by the resolving action as a separate control. The card SHALL have two surfaces: the lead sheet, with a 48 pt hero and a 22 pt (Title 2) text, and a card in the page, with a block header "Cash flow" and a chevron above the region, a 34 pt hero, and a 20 pt (Title 3) text. The screen that shows the card SHALL own the screen title and the period control. Activating the region or the block header SHALL request the Cash flow detail. The card SHALL return each request (open the detail, open the chip entity, show the conversion basis, show as list, hide amounts, show amounts, add a transaction, add a rate, retry) to its owner once. The card SHALL NOT navigate, read data, or change data itself.

#### Scenario: Open the detail

- **WHEN** a person taps the hero, the caption, or the text
- **THEN** the card requests the Cash flow detail once

#### Scenario: Resolving action

- **WHEN** a person activates Retry in the Error state
- **THEN** the card requests a retry once and does not request the detail

#### Scenario: Context menu

- **WHEN** a person opens the context menu of the card in the Values state with the Housing chip
- **THEN** the menu shows Open Cash flow, Open Housing, Show as list, and Hide amounts, in this order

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

### Requirement: Difference card motion

The card SHALL add one animation of its own to a change: the chip cast of the Chip replacement motion requirement. The card SHALL NOT add another animation of its own to a value change: values that the owner supplies without an animation SHALL change at once, which covers the first view, a tab return, a space change, and the change from loading to values. A space change replaces the whole content of the root, so the card of the new space is a first view: its values and its chip SHALL show at once, and no cast SHALL play. When the owner animates a change of the Difference with the same sign and currency, only the changed digits SHALL roll, and the words SHALL NOT move. A change of the sign, the currency, or the state SHALL crossfade the whole figure and the whole text. A replaced chip SHALL change as the Chip replacement motion requirement states. Hiding amounts SHALL replace the values at once; showing them SHALL fade them in over about 0.2 s with no digit roll; a hide SHALL stop a running show. With Reduce Motion on, every change SHALL show the final value at once.

#### Scenario: First view

- **WHEN** the card first shows loaded values
- **THEN** no digit roll or transition plays

#### Scenario: Value update

- **WHEN** the owner animates a change of the Difference from +2031.78 to +2081.78 EUR
- **THEN** only the changed digits roll and the words of the text do not move

#### Scenario: Hide and show

- **WHEN** a person hides amounts and then shows them
- **THEN** the values disappear at once, and on show they fade in over about 0.2 s without a digit roll

#### Scenario: Space change

- **WHEN** a person changes the space and the card of the new space names another category
- **THEN** the new values and the new chip show at once, and no cast plays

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

### Requirement: Chip replacement motion

A change of the chip entity, kind, glyph, or color while the sentence stays on screen in the same state and form SHALL play the chip cast, even when the name stays the same and even when the owner supplies the change without an animation: in 0.45 s on the settle curve the bead turns to the new color, and the name and the text after it change behind one front. No cast SHALL play on first view or when the state or the form changes. A space change is a first view, because it replaces the whole content of the root. An amount-only update SHALL keep the text identity. With Reduce Motion, the new content SHALL appear at once.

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

#### Scenario: Middle of the cast

- **WHEN** the cast from Housing to Groceries is at half of its time
- **THEN** the bead is in its turn, the text behind the front is the new text, and the text before the front is the old text

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the chip changes
- **THEN** the new chip shows at once

### Requirement: Difference status emphasis
The Difference card SHALL render the meaning-changing Estimate caption run in semantic label color even when the surrounding caption uses the canonical secondary-label color. The Incomplete hero SHALL retain semantic label color. Localized status wording, exact financial values, and layout SHALL remain unchanged.

#### Scenario: Estimate inside a secondary caption
- **WHEN** the Difference card shows an Estimate status
- **THEN** the status word uses label color
- **AND** Difference, separators, and period retain the secondary-label color

#### Scenario: Incomplete with an estimated complete side
- **WHEN** the card is Incomplete and a complete side uses an accepted older rate
- **THEN** the Incomplete hero and Estimate caption status use label color
- **AND** the rest of the caption retains the secondary-label color

#### Scenario: Incomplete without an Estimate status
- **WHEN** the card is Incomplete without an estimated complete side
- **THEN** its existing label-colored hero remains unchanged
- **AND** the caption keeps its existing secondary role and status wording

### Requirement: Chip mark

A chip SHALL show its glyph in the on-identity color on a round bead with a thin rim of light and no tilt, in a closed capsule with the neutral fill. The bead SHALL be a solid disc of the category color for a category chip, and a neutral disc for a chip of the Uncategorized category, an account, or a trip. The bead SHALL be the only part of a chip with the category color: a chip SHALL have no trail of light. In a right-to-left layout the bead SHALL be at the right end.

#### Scenario: Category chip

- **WHEN** a summary sentence names the category Housing in light or dark appearance
- **THEN** the chip shows the house glyph on a round bead of the Housing color
- **AND** the capsule has the neutral fill and ends after the name

#### Scenario: Punctuation after a category chip

- **WHEN** a colon or a full stop follows a category chip
- **THEN** the mark follows the capsule, and the capsule ends after the name

#### Scenario: Right-to-left sentence

- **WHEN** an Arabic sentence names a category
- **THEN** the bead is at the right end of the chip, and the capsule goes to the left, below the name

### Requirement: Chip forms for accessibility settings

With Increase Contrast or Reduce Transparency, each chip SHALL show no rim on the bead. The bead SHALL be a flat disc of the chip color of that mode, and the capsule SHALL be a closed opaque fill. The chip color SHALL be the category color for a category chip and the color of the Uncategorized category for a chip of the Uncategorized category, an account, or a trip. With Increase Contrast the capsule SHALL also have a line of 1 pt in the chip color. The name SHALL keep the label color. The chip SHALL keep its form with Differentiate Without Color, because the name is next to the mark.

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on and a sentence names Housing
- **THEN** the chip shows a flat disc in a closed opaque capsule with a line of 1 pt in the Housing color

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on and a sentence names Housing
- **THEN** the chip shows a flat disc in a closed opaque capsule with no line

#### Scenario: Reduce Transparency with an account chip

- **WHEN** Reduce Transparency is on and a sentence names the account Main card
- **THEN** the chip shows a neutral disc in a closed opaque capsule, and the capsule has no translucent fill
