# Proposal

## Why

The owner asked for subscription tracking that helps a person act, not only see a total: what needs a decision soon, whether planned charges were paid as planned, which subscriptions are no longer used, which ones overlap, and what pays for them. The root screen mockup now shows these views with proposed defaults. The product contracts must own the rules before native work, because the matching window, the usage interval, the decision horizon, the renewal threshold, a stored subscription type, and an account expiry are financial or domain choices, not layout choices.

## What Changes

- Add five planning-model requirements: subscription decision points, a charge check against records, a usage review, a stored subscription type with overlaps, and payment exposure by account and currency.
- Record the defaults in `docs/product-decisions.md`: a 60-day horizon, four or fewer charges a year for a large renewal, a 3-day match window, a 90-day usage interval, and a fixed type list.
- Add the subscription type, the usage answer, and an optional account expiry to the domain and data models.
- Extend features F-060, F-062, and F-064 with the new scope and acceptance.
- Record the owner acceptance of the subscription review page and the subscription cost views in `DESIGN.md`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: five added requirements for subscription tracking.

## Impact

Contract and documentation change. The root screen mockup already implements the views as a reference. No Swift model, schema, notification, or provider is implemented here; the native implementation is a later change that starts from these requirements with TDD. Production TDD is not applicable to this contract change.
