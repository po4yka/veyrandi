# Design

## Periods

The current period is the first day of the cutoff month through the cutoff.
The previous period is the same day numbers of the previous month; a day that
the previous month does not have is clamped to its last day. Both use the
financial date basis and `FinancialReportEngine` with the accounts of the
selected units and their one currency, so no exchange rate is needed.

## Facts

One fact per category with spending in either period (uncategorized is one
fact). Each fact has its own random identifier, the category reference and
name, the current and previous net spending as `Money`, and the events of its
rows. The kind is up, down, or unchanged; the rank orders facts by the absolute
change, then by identifier. Incomplete flow totals mark the explanation as
incomplete.

## Model boundary

The model input has the question, and for each fact its identifier, kind, and
rank. The schema has two sections: `drivers` and `offsets`. Validation accepts
only known identifiers, each once; drivers must be up, offsets down; each
section at most once with one to five identifiers. An empty selection is valid
when no fact changed.

## Model limit

The model sees the 20 largest changes. All categories still lists every fact.

## Scope and evidence

The run scope for this question is `[accounts, activity]` with no period: the
Core requires each evidence item to lie inside a scoped period, and an account
balance has none. The compared periods come from the reviewed cutoff. The
context manifest keeps the account balance snapshots and one `cashFlow`
snapshot for the activity domain, whose query period covers both compared
periods and whose values are both totals and each category value. The balance
questions keep `[accounts]`.
