## Why
The owner needs an accurate recovery status when the cloud key disappears. Shared books also need background updates and correct author names.

## What Changes
Stop owner writes when the enrolled copy has no recovery key. Subscribe to both CloudKit databases. Resolve visible participants in the database that owns the share.

## Capabilities
### Modified Capabilities
- `local-data-services`: Recovery status, background notifications and shared record authors.

## Impact
Personal sync, CloudKit sharing, sync status and focused tests.
