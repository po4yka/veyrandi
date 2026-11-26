# Verification

- Deposit settlement evidence: the plan deposit, workflow, refusal and analysis host filter passed 44 tests. The regression checks the original outgoing payment, incoming return, retained amount and recorded deposit entry.
- Plan figures: 64 tests passed in seven plan and purchase suites, including dated settlements, missing exchange rates and record eligibility.
- Sync regression cases check equal retries, conflicting payloads and a server-side insert race. The receiver validates the entire incoming page before it advances the checkpoint.
- Forecast validation passed 38 host tests. Coverage includes future opening balances, dated movements and crossing the opening date without counting it twice.
- The on-disk regression records row identifiers and payloads before and after one expense. It reopens the store and compares the result with the accepted book.
- Statement comparisons: 21 host tests passed across the filtered suites. Persistence covers an exact match, a recorded difference, its optional adjustment, replay and source-basis validation.

## Local write measurement

One Debug sample per size on the same Mac, with fresh synthetic stores. A single command seeded 100 or 1,000 expenses. The timer covered acceptance of the next expense on the same repository handle.

| Existing expenses | Before | After |
| ---: | ---: | ---: |
| 100 | 0.141335625 s | 0.012589708 s |
| 1,000 | 1.620727458 s | 0.339203250 s |
- The two expiration suites passed. They open two handles, check the stored rows and attachment bodies, reject stale retries, restore two books and create a backup in reverse selection order. The shared delivery facts keep the other book intact. The existing multi-book scope check also passed.

## Synchronization and local backup deletion

The final host filter for sync, deletion, sharing and deposits passed 155 tests. It covers identical command retries, conflicting receipts, stale checkpoint writes, first enable, disable and re-enable, and merging independently expired records. Previously uploaded encrypted CloudKit records remain in the remote zone. The tests used a synthetic transport.

The backup disk tests use files in temporary directories. They check selection, cancellation, file replacement, a failed key operation and retry after interruption. The comparison history and adjustment flow passed on an iPhone 18 Pro Simulator.

The final full SwiftPM run in the shared checkout passed 5,409 tests in nine test products. The simulator test for account comparison passed after editing the statement, saving a matching statement and reopening its history.

On an iPhone 18 Pro Simulator with cloud sync disabled, the backup deletion UI showed the selected filename, kept the backup after Cancel and removed it after Delete. The test passed in 40.131 seconds.
