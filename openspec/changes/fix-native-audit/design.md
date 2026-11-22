# Design

## Decisions

- Use the shared token boundary for share and intent text. Retain one stable identity for each message item.
- Calculate periods on Gregorian financial dates and use the accepted locale for the week start.
- Keep explicit widget selections and apply privacy before publishing. System-cached output needs a safe projection because refresh has no delivery acknowledgement.
- Keep platform work within the request lifetime. Use cancellable work away from the interface for provider, audio, search, and document work.
- Exercise native keyboard setup on the dedicated phone and preserve the existing viewport and hit assertions.
