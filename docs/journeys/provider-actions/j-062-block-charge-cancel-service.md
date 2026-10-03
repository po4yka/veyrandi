# J-062 — Block a recurring charge and separately cancel a service

Status: Planned.

## Goal and linked features

Stop an eligible provider charge route and track service cancellation independently. Features: F-060–F-062, F-089, F-112, F-132.

## Preconditions

A subscription and a source charge exist. The selected provider supports a card or merchant control; cancellation assistance can be unavailable.

## Main path

1. Open the charge and review merchant identity, affected card, amount scope, and service dates.
2. Choose a supported block and confirm at the provider. Show the confirmed control state without changing the contract.
3. Open the service cancellation route. Review what will be sent and authorize the request, or complete the provider instructions manually.
4. Record cancellation evidence and effective access end separately. Keep prior payments and reminders that still apply.

## Result

The charge control and service lifecycle each retain their own state. Neither action alone proves that every future charge has stopped.

## Recovery and alternatives

When a provider block fails or is unknown, direct the user to verify it at the provider. A changed merchant identity can require a new review. If cancellation is pending or rejected, show that state and retain the next obligation; do not archive the service as completed.

## Decisions

Card controls and service cancellation retain separate authority and confirmed states. No local reminder or UI status grants provider control under [integration contracts](../../architecture/integrations.md). Supported control coverage, destinations and confirmation receipts remain provider gates.
