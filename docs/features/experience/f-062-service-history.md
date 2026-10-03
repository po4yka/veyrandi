# F-062 — Service cancellation, archives, and price history

Status: Planned.

## Purpose

Keep the history of a service after its future tracking changes.

## Scope

- Record price changes with effective dates and the original currency.
- Separate cancellation intent, confirmed end of access, archive, and permanent deletion.
- Offer immediate or end-of-cycle tracking changes when applicable.
- Keep past payments and old plan amounts available for review.
- Explain that changing a tracking state does not cancel the provider service.

## Acceptance

- A future price change updates later estimates while earlier payments keep their recorded amounts.
- An unsuccessful state change leaves the original plan visible; archiving does not silently delete its payment history.

## Dependencies and decisions

Depends on F-060, F-061, and ledger history. Decide reactivation behavior, change provenance, archive visibility, and active-plan quota counting. Provider links may guide the user; [F-112](../experience-additions/f-112-external-cancellation-assistance.md) plans external assistance with a separate approved contract.
