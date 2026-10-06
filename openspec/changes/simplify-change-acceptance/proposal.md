# Proposal

## Why

Small changes currently need the same local validation and accessibility review as
large changes. The owner requests fewer mandatory steps and checks that match the risk.

## What Changes

- Allow focused local acceptance for bounded changes; keep the full normal CI gate.
- Use OpenSpec for behavior and workflow contract changes, not simple text corrections.
- Keep a short validation report; require detailed red/green evidence only for behavior work.
- Select accessibility checks for the changed layout, semantics, colors, input, or motion.
- Make exhaustive appearance combinations and token metrics optional review tools.
- Remove mandatory contrast ratios from design acceptance; token diagnostics return warnings.
- Keep financial correctness, private spoken values, reviewed baselines, and honest results.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: proportional planning, evidence, and local validation.
- `test-validation`: focused acceptance and scoped accessibility review.

## Impact

Repository guides, design acceptance, local UI skills, canonical workflow specs,
and the HTML token reporter with regression tests. No app behavior, dependency,
existing test assertion, CI job, or stored format changes.
