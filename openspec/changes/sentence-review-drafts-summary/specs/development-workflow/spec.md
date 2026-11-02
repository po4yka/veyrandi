## ADDED Requirements

### Requirement: Mockup review summary is a summary sentence

The Review drafts sheet of the root HTML mockup SHALL open with one summary
sentence in the summary sentence style: data spans in the label color,
connective words in the secondary color, at most three amounts or counts, and
one category chip when every live item shares the category. The sentence MUST
name up to three items with their amounts and MUST say "income" instead of
"expense" when every item is income.

#### Scenario: Two expenses in one category

- **WHEN** the Text card reads "coffee 4.50, lunch 12" and the review opens
- **THEN** the summary reads "Two expenses: coffee €4.50 and lunch €12.00, both Eating out." with one Eating out chip
- **AND** the legend line and "Selected 2 of 2" stay

#### Scenario: Mixed categories, income, and many items

- **WHEN** the items have different categories
- **THEN** the sentence names no chip
- **WHEN** the only item is income
- **THEN** the sentence reads "One income: salary €2,400.00."
- **WHEN** more than three items are live
- **THEN** the sentence reads "5 items: coffee, taxi, and 3 more." with no amounts

#### Scenario: Russian

- **WHEN** the app language is Russian
- **THEN** the sentence uses Russian nouns, the number words, the category name, and "оба в" or "все в" before the chip

### Requirement: Mockup review summary counts and card styles

For more than three items it MUST give the count, two names, and the number that
remain, with no amounts. A card that needs a decision MUST be counted without an
amount, and hidden mode MUST show no amounts. The legend line and the Selected
row MUST stay, and the cards MUST have no stagger and no reveal. The From quote
highlight on each card MUST use a light fill of the tint with the label color
for the text.

#### Scenario: A card that needs a decision, and hidden mode

- **WHEN** a card is unchecked or has no amount
- **THEN** the sentence counts and names it without its amount
- **WHEN** amounts are hidden
- **THEN** the sentence shows no figure and keeps the names and the chip

#### Scenario: The From quote

- **WHEN** a text card shows its quote
- **THEN** the quote keeps its place under the card and its highlight uses `color-mix(in srgb, var(--tint) 14%, transparent)` with the label color for the text
