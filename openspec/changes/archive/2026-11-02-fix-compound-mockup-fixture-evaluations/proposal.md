## Why

Two mockup fixture steps exceeded the existing 3000 ms VM budget during the full source check. Each step combines several actions or an entire form sweep phase. Keep the same bounded runtime and split fixture execution at the existing action and field boundaries.

## What Changes

- Evaluate the cross-currency purchase and refunds one action or field edit at a time on the same page.
- Evaluate optional-form setup, draft plans, each field check, opening and closing as separate bounded steps.
- Preserve every form, amount, action order, assertion and outer subprocess deadline.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: Bound mockup fixture evaluation by existing actions and fields without reducing coverage.

## Impact

Only two Python test fixtures change. App and mockup production behavior, the DOM runtime, VM 3000 ms limit, dependencies and build settings remain unchanged.
