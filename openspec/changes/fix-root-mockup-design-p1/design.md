# Design

## Context

The request covers design audit items 7 and 8. HTML P1 and P2 repairs are already
committed. The separate budget day fixture has no inclusion rule and disagrees
with the September ledger. The accepted chart contract requires income and
expense over time, exact selected values above the plot, and a list equivalent.

## Goals / Non-Goals

Goals: make scope and source expenses traceable, show income magnitude, and
retain exact values and hidden presentation in all affected routes.

Non-goals: other design P2 findings, native integration, new financial records,
owner-rule changes, gesture simulation, and layout redesign of unrelated screens.

## Decisions and scenarios

The existing three envelopes define an expense-limit budget. Include every
September actual expense in those categories through 24 September, once, across
all accounts. Exclude other categories, income, drafts, and planned occurrences.
Use integer minor units from the common ledger; limits stay EUR 250, 120, and 30.
The scope is visible in Planning and a scope detail names source records and
excluded spending. Remaining stays signed after overspend, per DESIGN.md.

Independent expectations: Groceries 243.10, Eating out 168.40, Transport 96.22;
budget expense 507.72 of 400.00, Remaining -107.72, other category expense 870.50.
The pace plot keeps its daily step geometry but expands its domain to include
overspend. An over envelope has no even-pace tick.

Cash flow uses paired Income and Expense columns on one zero-based scale derived
from both series. Income uses the positive color and Expense uses the chart ink.
The current week includes recorded data through 24 September; the first and last
intervals match the September cutoff. Future unrecorded periods are unavailable,
not an observed zero. Selecting a covered week reveals dates, Income, Expense,
and Difference in a reserved readout above the plot and opens its source records.
Show as list exposes the same exact weekly values and selection. Clear selection
returns the caption. Hidden mode removes values, financial marks, and derived cues.

Independent income examples: 3200.00 for 1–6 September and 210.00 for 14–20
September. Those marks must have different magnitudes on the shared scale. Expense
on the current covered week remains 137.97; September totals remain unchanged.

Use Node VM template and dispatched-event checks, with independent Python Decimal
expectations. Production TDD is not applicable to this artifact. Observe red and
green for changed artifact behavior. Existing tests that name the old budget
fixture must use the new independently checked scope, without weakening assertions.

## Risks / Trade-offs

Large income makes some expense columns short; exact readout and list prevent loss
of meaning. Coordinates may be approximate, while amounts remain exact cents.
The browser tool previously denied local-file access; do not bypass it. Report
browser layout, contrast, real touch/scrub behavior, and native checks as unrun.
Mobbin and 60fps tools are unavailable in this session. The changes apply the
existing accepted chart contract rather than assert a new researched pattern.
