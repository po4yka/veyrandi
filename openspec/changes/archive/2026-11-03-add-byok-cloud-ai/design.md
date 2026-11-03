# Design

## Context

See proposal.md. Official API documentation was read on 2026-11-03: OpenAI
Responses (`text.format` json_schema, `store: false`), Anthropic Messages
(`output_config.format`, `anthropic-version: 2023-06-01`), OpenRouter Chat
Completions (`response_format` json_schema and the `provider` routing object),
their model lists, key checks, errors, and OpenRouter OAuth PKCE.

## Decisions

- **Direct native BYOK is accepted with its risk.** OpenAI advises against keys in
  client apps, and Anthropic recommends App Attest for distributed apps. The
  product has no operator proxy. The key is the person's own, stays in the
  Keychain of the device (`WhenUnlockedThisDeviceOnly`, not synchronized, data
  protection keychain), and goes only to its own provider in a header.
- **One transport.** The FX transport becomes `SecureHTTP` with a method and a
  body: https only, ephemeral session, no redirects, size and time limits, and a
  description that shows only the method and the host. FX maps its errors.
- **Pure adapters.** Each provider adapter builds requests and reads responses.
  Truncation, refusal, and a success status with an error never become a
  complete answer. The client retries once only for a rate limit or overload with
  a hint of 10 s or less; never for key, credit, spend, or policy failures.
- **Fixed OpenRouter privacy routing.** `data_collection: deny`, `zdr: true`,
  `require_parameters: true`, `allow_fallbacks: false`. No endpoint gives a
  failure, never another recipient.
- **Model lists.** Anthropic and OpenRouter report structured output; OpenAI does
  not, so known text model families are kept and special-purpose models dropped.
  Anthropic Covered Models (Fable, Mythos) are marked as keeping data 30 days.
- **Routes never switch by themselves.** A request reviewed for one provider and
  model runs only there; a change gives `routeChanged`. Removing the active key
  turns the route Off.
- **Ask AI validation.** A cloud run needs the person's own account as payer,
  recipients equal to the provider's recipients (OpenRouter adds
  `upstream:<author>`), and a key or sign-in reference of the same owner.
- **No archive.** AI preferences, catalogs, and keys are not in the data archive,
  so a restored device asks for keys again.

## Risks / Trade-offs

- [The OpenRouter custom-scheme callback is not confirmed by its docs] → sign-in
  falls back to "Paste a key instead"; a real account must try it once.
- [The OpenAI allow list can drift] → refresh the list; a 404 at run time gives
  "model not available".
- [Anthropic retention pages conflict] → the copy promises no zero retention.
