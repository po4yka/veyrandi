## MODIFIED Requirements

### Requirement: AI cost and usage

Before a cloud request, the review SHALL show a dated estimate when the model list or the price table has prices, labeled as an estimate. This applies to the data review of AI-assisted entry and to the Ask AI review. The data review SHALL count the input tokens with the provider only when the person asks, because the count sends the same data. After a request, the app SHALL show the usage and charge that the provider reported; without a reported charge, it SHALL show the charge of the reported tokens at the dated prices, labeled as calculated. Ask AI SHALL keep the usage with the result. The app SHALL add each completed answer to the total of its provider and month on this device.

#### Scenario: Estimate from the price list

- **WHEN** prices are 0.000001 and 0.000005 US dollars per token, the text has 300 bytes, and the output limit is 1,000 tokens
- **THEN** the estimate is at most 0.0063 US dollars, with 1,000 tokens for the instructions and the schema

#### Scenario: Estimate after a count

- **WHEN** OpenAI counts 321 input tokens for gpt-6.1-terra and the output limit is 8,192 tokens
- **THEN** the estimate is at most 0.0413 US dollars

#### Scenario: Calculated charge

- **WHEN** OpenAI reports 321 input and 40 output tokens for gpt-6.1-terra and no charge
- **THEN** the result shows a calculated charge of about 0.000521 US dollars with the date of the prices

#### Scenario: Count only on request

- **WHEN** the data review opens for OpenAI
- **THEN** nothing is sent until the person chooses Count the tokens or Send

#### Scenario: Refused answer

- **WHEN** the provider refuses or truncates an answer
- **THEN** the answer is not added to the monthly total, because the provider reported no usage for it

### Requirement: Draft review decisions and save

A card with no amount, several amounts, another currency, no date, or an invoice SHALL start unchecked and say why. Save selected SHALL commit the checked ready cards in order through the entry path. At the first card that fails, it SHALL stop, keep that card's draft and the cards after it in the review, and try them again on the next Save selected.

#### Scenario: Another currency

- **WHEN** the card reads "taxi $12" and the account is in EUR
- **THEN** the card is unchecked and cannot be saved from the review

#### Scenario: Save selected

- **WHEN** two cards are checked and the person taps Save selected
- **THEN** two expenses are saved and the Saved state says "Saved 2 records"

#### Scenario: Failed save

- **WHEN** the first of two checked cards cannot be saved
- **THEN** nothing is saved, both cards stay in the review, the first card keeps its draft, and the next Save selected saves both

### Requirement: Model boundary of the spending explanation

The model SHALL receive only fact identifiers, change kinds, and change ranks, for at most the 20 largest changes, and SHALL only select drivers and offsets, at most five in each. The app SHALL validate the selection before it shows an explanation.

#### Scenario: Wrong selection

- **WHEN** the model puts a category whose spending went down into drivers
- **THEN** the run fails as invalid output and no explanation is shown

#### Scenario: Accounts in several currencies

- **WHEN** the selected accounts have EUR and USD units and Settings has no reporting currency
- **THEN** the question gives "Choose accounts in one currency" and nothing is sent

#### Scenario: Nothing leaves the device but identifiers

- **WHEN** the question runs on a cloud route
- **THEN** the request has fact identifiers, kinds, and ranks, and no category name or amount
