# F-182 — Apple guided output and read-only tools

Status: In the app.

## Purpose

Use structured Apple responses with application checks for meaning, arithmetic, and access.

## Scope

- Define guided response types with bounded claim, evidence-reference, qualification, and unavailable-result fields.
- Validate the generated structure and its meaning before display. A valid Swift shape does not prove that a claim is correct.
- Give the model only the local read-only tools needed for the selected task. Validate arguments, scope, and permissions at every call.
- Obtain totals, exchange conversions, forecasts, and statistical comparisons from deterministic services. Return identifiers, units, dates, and coverage.
- Bound tool calls and output size. Reject invented source references, unauthorized queries, unsafe requests, and unsupported numeric claims.

## Acceptance

- An explanation for synthetic expenses of 40 and 60 in one currency cites the service total of 100; a different generated total is rejected.
- A well-formed response with missing evidence or incompatible units is withheld or marked unavailable under F-165.
- A tool request outside the selected space cannot retrieve its records or change any financial state.

## Dependencies and decisions

Reuse F-162 tool authorization and F-165 output quality. F-140 through F-153 own statistical calculations and provenance. Keep default safety boundaries; do not bypass refusals. Guided generation is a formatting control, not financial authority.
