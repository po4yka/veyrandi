# Proposal

## Why

F-195 asks for token counts and cost evaluations of paid AI routes. The OpenAI
and Anthropic model lists have no prices, so these routes showed no estimate and
no charge. The estimate before a send counted every UTF-8 byte as a token, and
nothing showed the total use of a provider.

## What Changes

- Token count: the data review of AI-assisted entry has "Count the tokens with
  <provider>" for OpenAI (`POST /v1/responses/input_tokens`) and Anthropic
  (`POST /v1/messages/count_tokens`). The count sends the same request without a
  model run, so it runs only when the person asks. OpenRouter has no count
  endpoint. A failed count does not block Send.
- Prices: a dated price table of OpenAI and Anthropic text models (standard
  tier, read from the provider price pages on 2026-11-03), with long-context
  prices. Model-list prices (OpenRouter) come first.
- Cost evaluation: the estimate uses the counted input when there is one. When
  the provider reports no charge, the charge of the reported tokens is calculated
  at the dated prices and labeled as calculated.
- Monthly totals: each answer is added to the total of its provider and month
  on this device. The provider page shows requests, tokens, and the charge.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: AI cost and usage gains the token count, the price table,
  calculated charges, and monthly totals.

## Impact

New rows in the AI preferences store (not in a data archive). No new
dependency. The count request sends data to the provider that the person chose.
