# J-098 — Choose Apple Private Cloud Compute explicitly

Status: Planned.

## Goal and linked features

Use the optional Apple cloud path with an explicit recipient and bounded financial context. Use F-188, F-160, F-161, F-076, F-165, and F-166.

## Preconditions

The installation runs iOS 27 or later. Developer eligibility and entitlement are approved. Runtime device, region, language, network, and quota checks permit a request. No prior local request grants cloud consent.

## Main path

1. The user selects Apple Private Cloud Compute for an analysis, directly or after a local failure.
2. The application shows Apple as recipient, the selected financial scope, excluded fields, purpose, and applicable processing conditions.
3. The user grants the required external processing consent and starts the request.
4. The application rechecks availability and quota, minimizes the payload, and sends only the authorized context.
5. Read-only tools obtain exact financial values. The shared quality policy validates source references and numeric claims.
6. The result shows cloud processing, source period, coverage, and run state.

## Result

The user receives a verified explanation through the selected cloud backend. The request has no ledger or payment authority.

## Recovery and alternatives

A missing entitlement, earlier operating system, lost eligibility, network error, refusal, or exhausted quota produces an unavailable state. The user can choose local analysis or ordinary reports. Cancellation and consent withdrawal stop requests; a late answer cannot become an active result. No error automatically changes provider or buys additional capacity.

## Decisions

Cloud availability and quota are external conditions. Entitlement enrollment and provider replacement require separate implementation decisions.
