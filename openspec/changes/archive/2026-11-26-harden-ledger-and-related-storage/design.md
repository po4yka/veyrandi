## Context

A record revision orders writes. A wall clock supplies evidence about their time. The journal also supplies replay protection and readable history. Reuse the current storage and sync boundaries.

## Decisions

- Preserve the original command time and financial date. Use record revisions and command order to resolve causality.
- Treat period activity as gross movement. Financial reports retain their own exclusion rule.
- Keep archive scope, receipts and unknown-field checks. Accept equivalent encodings of current-format input.
- Limit reads by purpose. Check permissions for each effect of a command. Run maintenance with a writable store that owns the relevant files.
- Start restored personal sync under the destination identity. Commit both transfer sides for locally available books with authority over both. Keep person-owned Overview and Purchases data private to that person. Transfer book-owned data only within the authorized destination. Keep past analysis as evidence. Keep the published FX source and date policy.
- Retain exact amounts and replay evidence through compaction. Measure the same synthetic workload before and after each performance change.

## Risks

Cross-book writes need atomic acceptance and recovery. Shared access must retain its scope. Acceptance on physical devices needs configured accounts and hardware.
