# J-011 — Trace a total and export evidence

Status: Planned.

## Goal and linked features

Explain a report total through its source records and create a matching portable document. Uses F-013, F-047, F-025, F-026, F-007, F-069, and F-077.

## Preconditions

The selected synthetic period has confirmed expenses of 10.00 and 15.00 plus one planned 30.00 item. The user has export access to the selected space.

## Main path

1. Open the expense report and choose the period, account, and category filters.
2. Inspect the 25.00 confirmed total and open its source-record list.
3. Open each record to inspect original values, accepted rates, and evidence.
4. Choose export with the same filters. Inspect machine-readable field coverage and optional PDF attachments or charts.
5. Preview the output and save it through the system destination flow.

## Result

The confirmed export total is 25.00 and its two source records match the report. Any included 30.00 plan is visibly separate. Original currencies and accepted rates remain available where the format supports them.

## Recovery and alternatives

An empty selection, locked view, generation error, unavailable destination, or cancelled share reports its outcome without ledger changes. Missing fields are disclosed before export.

## Decisions

Choose supported formats, attachment packaging, sensitive-field inclusion, and statement layout. An export is not automatically a complete backup.
