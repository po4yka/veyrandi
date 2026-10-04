# Proposal

## Why

Exact decimal division cannot represent recurring fractions required by financial
ratios. Existing calculation records retain supplied results but do not execute
one checked, reproducible calculation over a consistent input basis.

## What Changes

- Add exact rational arithmetic, explicit quantization, units, ratios and intervals.
- Add finite analytic values, uncertainty metadata and a bounded bracketed solver.
- Add a resolved immutable read basis, typed arithmetic programs, validation,
  execution traces, coverage and dependency-aware freshness checks in Core.
- **BREAKING**: create calculation snapshots from validated execution, rather than
  accepting an independently supplied result. Update current-format fixtures.
- Add pure money conversion/quotient bridges and independent integration vectors.
- Document numerical domains, trust boundaries and the actual implemented APIs.

## Capabilities

### New Capabilities

- `calculation-foundation`: consistent resolved inputs, typed arithmetic execution,
  explainable results and reproducible snapshots.

### Modified Capabilities

- `financial-values`: exact rational, rounding, units, intervals and analytic contracts.
- `capital-life-models`: evaluated immutable calculation snapshots.

## Impact

Sources and public-boundary tests in CostOfLifeCore, existing snapshot consumers,
generated Xcode test source inventory and implementation documentation. No new
target, production dependency, persistence, migration, UI, service, provider,
cryptographic protocol or full downstream financial feature is added. The user
authorizes implementation, one scoped commit on main and push to the configured
remote. Unrelated local work remains outside the change.
