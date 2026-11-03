# Proposal

## Why

AI-assisted entry has a cloud route seam, and Ask AI runs only on the device.
The person wants to use their own OpenAI, Anthropic, or OpenRouter account
(bring your own key), choose the model, and change the provider at any time.
`docs/ai/byok-providers.md` and F-190 to F-195 describe the contracts.

## What Changes

- Settings > AI analysis: the route (Off, On this iPhone, OpenAI, Anthropic,
  OpenRouter), a page for each provider with its key, model, privacy facts, and
  Use, and the switch "Review the data to send".
- Keys stay in the Keychain of the device, are checked with a free read before
  they are stored, and can be replaced or removed. OpenRouter also supports
  sign-in with OAuth PKCE (S256, state check, ephemeral browser session).
- Model lists come from each provider and keep only models with structured
  output; the choice is stored per provider.
- AI-assisted entry uses the chosen provider for its cloud route; the exact
  parser still owns amounts and dates.
- Ask AI runs on the chosen provider with the person's own account as payer and
  every recipient named; only fact identifiers and kinds are sent.
- Native URLSession clients for the OpenAI Responses API, the Anthropic Messages
  API, and the OpenRouter Chat Completions API. No new dependency.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: adds the BYOK cloud routes of Ask AI and AI-assisted entry.

## Impact

New code in `Sources/VeyrandiApplication/AI`, `Sources/VeyrandiIntegrations/AI`,
`Sources/VeyrandiIntegrations/Network` (the FX transport, renamed and shared),
`Sources/VeyrandiPersistence/AI`, `Sources/VeyrandiUI/AI`, and
`App/NativeAIComposition.swift`. The stored analysis history now keeps the route,
recipients, payer, and key reference. The privacy manifest declares the user
content and financial information that a person can send to their own provider.
