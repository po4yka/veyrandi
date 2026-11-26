## ADDED Requirements

### Requirement: Use a ChatGPT plan for text analysis

Ask AI SHALL use the selected account and model only after verified OAuth and granted plan permission. It SHALL send reviewed context directly to OpenAI, wait for completed structured output and keep plan usage separate from API charges.

#### Scenario: Complete a plan request

- **WHEN** the user authorizes plan usage, selects a supported account model and sends reviewed text
- **THEN** Ask AI validates the completed response and identifies the ChatGPT plan as its funding source

#### Scenario: Authorization or inference fails

- **WHEN** authorization is declined, the session changes, usage is exhausted or the stream stops early
- **THEN** the app leaves the question available and does not retry it with an API key

#### Scenario: Disconnect

- **WHEN** the user disconnects the account
- **THEN** local plan access stops and the app reports an unconfirmed remote revocation
