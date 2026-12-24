# Calculation execution foundation

This document describes the implemented public calculation boundary in
`VeyrandiCore`. The foundation executes bounded formulas. The
[financial engines](financial-engines.md) and the
[calculation runtime](remaining-financial-calculations.md) own forecasts, recurrence,
debt schedules and investment returns. See [numeric contracts](numerical-contracts.md)
and [business models](business-models.md) for their input records.

## One immutable read

`CalculationReadBasis` identifies the space, local principal, store UUID, store
generation, and access revision. A trusted adapter must capture these values
from one consistent read. Core validates the assertion. A public constructor is
not proof of database isolation or authorization. No store or access service is
implemented here.

`ResolvedCalculationInput` retains the source pointer, revision, metadata, named
fields, all date roles, dependencies, provenance, and disclosure domains. It
rejects duplicate field names, revision conflicts, foreign references, and
trashed records. Archived records retain their financial effect. Asset units in
quantities and ratios must use the same space.

`CalculationBasis` accepts only selected records and their transitive dependency
closure. It rejects unrelated captured records and mixed read generations.
Missing selected records, declared missing fields, missing dependencies, missing
requested dates, and dates outside the query remain explicit `CalculationGap`
values. A spelling error for an undeclared field throws `missingReference` during
execution. It does not create an unavailable snapshot.

All retained input fields and dependencies remain in a saved basis, including
fields that the expression does not read. Any disclosure or export adapter must
check this full retained basis. Checking only the final value or used fields is
insufficient. `ResolvedContextInput` also requires every reference to lie in the snapshot space, and with a disclosed period it requires the selected-basis date and the financial date of every dated retained input to lie inside that period.

## Dates and selection

The default `.asOf` policy excludes a record when its financial date or requested
report date is after `cutoff`. A future financial actual cannot become eligible
through an earlier bank booking date. A missing bank date remains missing.
Balance queries require the financial date basis; they cannot reinterpret the
opening anchor through bank or event dates.

`.forecastHorizon` is available only to forecast and scenario queries. It requires
an explicit inclusive `period` whose end is on or after `cutoff`. Both the
financial date and requested report date must be in this period. `cutoff` is the
read-as-of date; `period.end` is the explicit future horizon. Thus a cutoff of
10 October can include 20 October only when an explicit period includes that
date. This policy selects supplied records. It does not generate forecasts.
Dated dependency inputs use the same date checks. Undated dependency records
retain their metadata and do not acquire an invented financial date.

## Typed execution

`CalculationProgram` contains named instructions and one output operand. An
operand is a typed input field, a prior step, or a literal datum. The operations
support same-unit addition and subtraction, scaling and division by a scalar,
dimensional ratios, ratio application, explicit money conversion, explicit
quantization, and sums. Rates remain complete `ExchangeRateBasis` values with
source, currency pair, and vintage in the trace.

The engine uses exact rational quantities. A repeating quotient remains exact.
It does not implicitly round to the currency quantum or convert money to
`Double`. `quantize` names its decimal scale and rounding rule and retains the
pre-round rational basis, result, policy, and rounding flag. A money quantity
output must match the query reporting currency. `CalculationValue.exactQuantity`
and `.exactRatio` retain units and exact values; a presentation adapter can use
an explicit quantization step or the money bridge.

The program has a hard ceiling of 1,024 steps and 16,384 operand occurrences.
Callers can set lower limits. They cannot disable the ceiling. The executor
rejects missing steps, cycles, unreachable steps, invalid operand types,
incompatible units, invalid currency conversions, and division by zero. It
orders ready steps by stable step identifier. Query selection, captured inputs,
instructions, and gap descriptions have stable order. Numeric contracts impose
separate representation limits and return errors when arithmetic exceeds them.

The order of captured inputs and the text of gap descriptions use the key "type
tag, colon, identifier". The type tag is the `stableTag` that each `DomainEntity`
type declares. It equals the type name as a literal, so a module move does not
change the order, and a rename changes it only when the tag is edited. A scan
test checks that each tag equals its type name and that no tag repeats. The key
is an in-memory order, not a persistence format.

The executor checks the kind of every present operand before it handles a missing
operand. A label in an addition, a scalar as the money amount of a conversion, or
a non-rate rate operand fails whether or not another operand is missing. A sum
adds its present operands to the declared unit before a strict sum returns the
missing result, so a unit mismatch fails with complete or incomplete data.

## Coverage and trace

Strict operations propagate missing input. A `.partial` sum is the sole explicit
omission operation. It returns a known total with the omitted gaps when at least
one value is available. If all supplied values are missing, the result is
unavailable. An empty sum with no gaps returns exact zero in its declared unit.
Missing sibling fields do not erase a known field in an explicit partial sum.

The text of an unavailable reason or a partial coverage list shows at most ten
sorted gap descriptions, then one entry "and N more gaps". This is a display
bound. The basis, the trace omission sets, and a saved basis keep every gap.

A literal or a formula over only known fields cannot hide query gaps. A literal
missing datum may only repeat gaps that the basis records; any other gap fails
with an invalid value after the scope check. Any basis
gap that no partial sum explicitly accounts for makes the final result
unavailable. Each instruction retains its operand values, output, omissions,
and optional quantization. Every instruction must contribute to the output DAG;
unreachable work is rejected. The saved trace and program identify the formula
assumptions instead of retaining an independently supplied result.

## Executed snapshots and freshness

`CalculationEvaluator.execute` requires a current read basis and returns an
immutable `CalculationEvaluation`. Only
`CalculationEvaluation.makeSnapshot(metadata:id:currentReadBasis:)` can create a
public `CalculationSnapshot`. There is no public initializer that accepts an
independent result. Saving checks freshness again and requires the same space.

Any change to store UUID, store generation, principal, or access revision makes
the read stale. The trusted adapter must advance the store generation for every
relevant mutation, including query insertions, deletion, revisions, rates, and
policy changes. It must advance access revision when authority changes. This
conservative rule can invalidate unaffected results; selective caching is not
implemented. A saved snapshot remains historical evidence. It does not claim to
be a current report and does not mutate ledger balances.

## Evidence and limits

Public tests cover mixed reads, duplicate fields, date coverage, missing
selection and dependencies, query membership, bounded horizons, dimensional
arithmetic, currency conversion, rounding traces, strict and partial coverage,
cycles, foreign asset and gap references, resource ceilings, and stale saving.
Implementation evidence is retained in Git history. Parent validation
covers the combined package and snapshot consumers. Storage capture, persistence,
security authority and durable application execution remain separate work.
The [financial engines](financial-engines.md) implement accounting, calendars,
forecasts and funding on this exact numeric and common-read foundation.

## Record calculation kernels

The [financial calculation runtime](remaining-financial-calculations.md) uses
`FinancialCalculationContext` for the same full read equality, financial cutoff,
scoped revision capture and exact arithmetic. Record kernels retain their typed
request in the result. Their formula revision identifies the kernel contract.
They do not automatically compile each internal operation into the generic
`CalculationProgram` instruction DAG.

A complete exact kernel output can be projected with
`FinancialCalculationResult.inputValue(name:currentReadBasis:)`, which fails with a conflict when the result's read is not the current read. A trusted adapter can put that
field in a resolved input, execute a program and create a snapshot through
`CalculationEvaluation.makeSnapshot`. That snapshot traces the projection program;
it does not claim an instruction trace of the record kernel. Retain the original
kernel result with its read and formula evidence when that history is required.
A partial kernel output becomes a missing field at this boundary.
