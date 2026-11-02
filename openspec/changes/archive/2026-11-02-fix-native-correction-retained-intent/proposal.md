## Why
Correction editors cleared local review state before authoritative abandonment, leaving failed commands executable after relaunch.
## What Changes
Preserve exact retained intent and raw fields until cancellation or accepted receipt resolves it. Retry retention without dispatch and reconcile already accepted commands.
## Capabilities
### Modified Capabilities
- `ledger-models`: Native retained correction recovery.
## Impact
Account and metadata forms, shared submission boundary and real persistence/native regressions. No schema or dependencies.
