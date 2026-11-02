## ADDED Requirements

### Requirement: Native assisted entry methods

The native Add chooser SHALL offer Text card, Voice, Receipt or photo, and File import. Each method SHALL state the data path before analysis, read speech, images, and files on the device, and end in the draft review. No method SHALL save a record before Save selected.

#### Scenario: Text card to the review

- **WHEN** the person types "Coffee 4.50, lunch 12.00" and taps Analyze on the device route
- **THEN** the draft review shows two checked cards and nothing is saved

#### Scenario: Voice transcript

- **WHEN** the person stops a recording
- **THEN** a Transcript header with Record again, the editable transcript, and "Analyze · N heard" appear

### Requirement: Exact capture values

Capture amounts and dates SHALL come from the exact parser, never from a model or `Double`. An ambiguous number SHALL give no amount. A model proposal SHALL change only a name in the text, the income kind, or a listed category.

#### Scenario: Localized amounts

- **WHEN** the text is "кофе 4,50, обед 12 вчера"
- **THEN** the amounts are 4.50 and 12 and the second date is yesterday

#### Scenario: Proposal outside the text

- **WHEN** a model names a shop that is not in the text
- **THEN** the card keeps the parser name

### Requirement: Draft review decisions and save

A card with no amount, several amounts, another currency, no date, or an invoice SHALL start unchecked and say why. Save selected SHALL commit each checked ready card through the entry path and keep a failed card's draft.

#### Scenario: Another currency

- **WHEN** the card reads "taxi $12" and the account is in EUR
- **THEN** the card is unchecked and cannot be saved from the review

#### Scenario: Save selected

- **WHEN** two cards are checked and the person taps Save selected
- **THEN** two expenses are saved and the Saved state says "Saved 2 records"

### Requirement: Review summary sentence

The review SHALL open with one sentence: up to three names with the amounts of checked ready cards, the count and two names for more, one shared category chip except for income, and "N not understood." as a second sentence. Hidden mode SHALL show no amounts.

#### Scenario: Two expenses in one category

- **WHEN** coffee 4.50 and lunch 12.00 share Eating out
- **THEN** the sentence reads "Two expenses: coffee €4.50 and lunch €12.00, both Eating out."

#### Scenario: Many items in Russian

- **WHEN** five expenses are live and the language is Russian
- **THEN** the sentence reads "5 расходов: coffee, taxi и ещё 3."

### Requirement: Review of the data to send

On a cloud route that asks for a review, Analyze SHALL first show the recipient, what is sent, what stays on the device, the share of data kinds, and the exact text. Nothing SHALL be sent before Send. Cancel and Analyze on this iPhone SHALL send nothing.

#### Scenario: Data review before Send

- **WHEN** the person analyzes the Text card on the test recipient route
- **THEN** the sheet reads "Your text, 24 characters, goes to Test recipient. Everything else stays on this iPhone."
- **AND** the review of drafts appears only after Send
