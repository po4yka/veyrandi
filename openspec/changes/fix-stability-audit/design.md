## Context

A change of the sync key creates a separate copy. A local book also has a store identity. Code that refers to a retired store must keep that identity even if a new local store has the same book ID.

## Decisions

- Give each copy operation an explicit source and destination. Open the destination only after the required writes succeed. Retain retry information and keep the source until the copy is safe.
- Keep local deletion receipts tied to the retired store. Validate the remote copy or invitation before a new local store can use the book ID.
- Check authorization and book identity at the point of use. Keep a pending history import distinct from an import the person already approved.
- Bind a UI callback to its item or session. Apply privacy state before presentation and end tasks when their owner or system time ends.
- Bound arithmetic before integer conversion or iteration. Parse the syntax of a source format before interpreting its values. Keep an AI request's reservation and stream state consistent through cancellation and retry.

## Risks and verification

Use an injected transport and independent local stores to verify partial copy failures and retries. Use Simulator for iOS acceptance and an interactive macOS session for Mac acceptance. The live iCloud check remains in the device removal change and uses signed test clients with independent stores and device identities. Use package tests for parsing, accounting and calculation boundaries.
