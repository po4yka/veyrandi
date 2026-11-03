## MODIFIED Requirements

### Requirement: AI cost and usage

Before a cloud request, the review SHALL show a dated estimate when the model list or the price table has prices, labeled as an estimate. The data review SHALL count the input tokens with the provider only when the person asks, because the count sends the same data. After a request, the app SHALL show the usage and charge that the provider reported; without a reported charge, it SHALL show the charge of the reported tokens at the dated prices, labeled as calculated. Ask AI SHALL keep the usage with the result. The app SHALL add each answer to the total of its provider and month on this device.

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
