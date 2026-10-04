# Proposal

## Why

Audit the financial domain introduced by commits 3f53c26, 5798d3c, f2a2124 and 3f69424. Confirmed boundary failures can change dated balances, obligations, funding and calculation results.

## What Changes

- Review all session financial models and engines against their contracts and project standards.
- Correct confirmed date eligibility, accepted conversion, exact accrual and scoped lifecycle failures with public regression tests.
- Retain global actual claim limits when future activity is excluded from an as-of result.
- Record findings, rejected hypotheses, coverage and observed validation separately from runtime acceptance.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: current budget and obligation results exclude future actual effects and future market observations.
- `capital-life-models`: payoff accrual retains exact interest; bill settlements use accepted conversion; life reads enforce record scope.
- `service-models`: archive manifests cover all implemented records.
- `financial-values`: portfolio returns retain exchange policy.
- `ledger-models`: rule resolution checks the complete read scope and ignores removed rules; account edits preserve historical type and unit ownership.

## Impact

Shared Core rules, regression tests, generated test graph, financial contracts and audit evidence. No new dependency, UI feature, provider activation, persistent store or compatibility layer. Preserve unrelated design work. Commit the audited fixes on main and push the configured remote as requested.
