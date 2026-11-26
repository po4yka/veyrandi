## Context
The local ledger owns balances and command history. Plans retain references to accepted events.

## Decisions
Validate links by component, direction and date. Carry future opening facts into forecast reads. Check sync payloads before acknowledging duplicates. Store changed records and command evidence in one transaction. Retain replay identity after removing expired payloads. Bind statement evidence and any adjustment to one accepted write.

## Risks
Exercise restart, replay, stale basis and lost acknowledgement. Compare the same Debug workloads before and after the storage change.

Restored books retain source identity bindings so that expiry removes matching historical content. Existing backup files have a separate, explicit deletion operation.
