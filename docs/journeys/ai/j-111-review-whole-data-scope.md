# J-111 — Review a whole-data analysis scope

Status: Planned.

## Goal and linked features

Review a whole-data analysis scope. Features: F-043, F-047, F-069–F-076, F-140–F-153, F-161, F-164.

## Preconditions

The user has several financial domains, partial historical coverage, and at least one authorized book.

## Main path

1. Select all authorized data, then inspect included books, domains, periods, and excluded or incomplete inputs.
2. Review confirmed payments separately from schedules, valuations, debt balances, and hypothetical plans.
3. Choose whether eligible document text is needed. Correct missing fields or narrow the question without altering source records.
4. Confirm a permission-checked snapshot and inspect the context/payload scope before generation.

## Result

The analysis can describe its actual coverage. All-data selection does not claim every record was placed in the model context.

## Recovery and alternatives

If shared access is revoked, rebuild the snapshot and derived context. Missing domains or invalid rates remain visible and can block only the affected conclusion.

## Decisions

Use an immutable permission-checked CalculationSnapshot with cutoff, coverage and source revisions under [domain rules](../../domain-model.md). Private documents and fields are excluded until selected. The route must prove supported inputs and capacity; all-data scope does not waive access or consent.
