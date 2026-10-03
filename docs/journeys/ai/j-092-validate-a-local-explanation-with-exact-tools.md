# J-092 — Validate a local explanation with exact tools

Status: Planned.

## Goal and linked features

Get a structured explanation whose amounts come from deterministic financial services. Use F-182, F-162, F-165, and the relevant report features.

## Preconditions

A local session is ready. The synthetic report has confirmed expenses of 40 and 60 in one currency, without transfers, refunds, or conversions. Read-only report tools are authorized.

## Main path

1. The user asks for the total and a short explanation of these expenses.
2. The application gives the model the permitted output shape and the read-only total tool for the selected snapshot.
3. The tool validates scope and computes 100 through the financial core. It returns source identifiers, currency, period, and coverage.
4. The model returns a guided explanation with references to that tool result.
5. The application checks shape, source existence, permissions, units, and the stated amount. It displays the answer only after those checks pass.
6. The user opens the report to inspect source records.

## Result

The explanation cites a verified total of 100. A generated amount cannot replace the deterministic total or update a financial record.

## Recovery and alternatives

If the model returns 110, invents a source, requests another space, or uses incompatible units, withhold that claim and retain the report. A tool failure produces an unavailable result; it does not invite the model to estimate the missing number. A refusal can be shown without exposing diagnostic payloads.

## Decisions

Structured generation guarantees a response shape only. Use F-165 for semantic rejection and retries.
