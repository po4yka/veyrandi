# Proposal

## Why

Apple CI run 39466786639 passed its source and Release commands, then failed while collecting an older UI result with no Info.plist. The collector did not bind its input to the current run, attempt, or job.

## What Changes

- Bind diagnostic collection to the current workflow identity and declared job.
- Reuse the native child receipt to register its exact result path before execution.
- Export only registered current results into a run/attempt/job-specific compact artifact directory.
- Preserve failure for an unreadable current result and original failed-test PNG/TXT exports.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: CI diagnostics select only current owned native results.

## Impact

Changes the CI helper, diagnostic exporter, retention action, and their two existing Python test modules. No app, Simulator selection, native acceptance, full artifact upload, dependency, or process-group behavior changes.
