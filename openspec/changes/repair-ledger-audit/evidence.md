# Verification

- Deposit settlement evidence: the plan deposit, workflow, refusal and analysis host filter passed 44 tests. The regression checks the original outgoing payment, incoming return, retained amount and recorded deposit entry.
- Plan figures: 64 tests passed in seven plan and purchase suites, including dated settlements, missing exchange rates and record eligibility.
- Sync regression cases check equal retries, conflicting payloads and a server-side insert race. The receiver validates the entire incoming page before it advances the checkpoint.
- Forecast validation passed 38 host tests. Coverage includes future opening balances, dated movements and crossing the opening date without counting it twice.
- The on-disk regression records row identifiers and payloads before and after one expense. It reopens the store and compares the result with the accepted book.
- Statement comparisons: 21 host tests passed across the filtered suites. Persistence covers an exact match, a recorded difference, its optional adjustment, replay and source-basis validation.
