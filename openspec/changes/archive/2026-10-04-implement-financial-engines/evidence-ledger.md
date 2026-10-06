> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Accounting evidence

## Boundary and scope

The approved boundary is `LedgerBook`: a complete immutable value read, atomic
`applying`, financial balances, selected-date activity and reconciliation
proposals. `LedgerCommand` binds operation identity to typed operations and
expected revisions. An adapter must persist the returned read atomically.
Reconstruction retains command and revision state; it does not prove physical
storage, encryption, authorization or relaunch of a financial UI.

All fixtures are synthetic. Other contributors share the main checkout. After
the first three loops, tests used a mirror of `git archive HEAD` under
`.local-output/ledger-tdd/veyrandi` with only owned Ledger source and tests
overlaid. Compiler failures were repaired and were not counted as red evidence.
No correct guard was removed to manufacture a red test.

## Observed red and green loops

The initial public shape supported correct empty reads and read-only anchored
balances. Atomic creation was then the narrow supported command boundary.
Each new behavior below failed through a compiling public test before its
implementation was added. The final source has no placeholder branch.

| Slice | Test name | Red observation | Green observation |
| --- | --- | --- | --- |
| 1 | `unresolvedRead` | Expected missing account error; no error was thrown. 2 tests, 1 failed. | 2 tests passed. |
| 2 | `readIntegrity` | Duplicate anchors and unresolved movement were accepted. 3 tests, 2 assertion failures. | 3 tests passed. |
| 3 | `replacementAndReplay` | Correcting an event raised duplicate identity in the append-only command boundary. 5 tests, 1 failed. | 5 tests passed; balance 85, replay returns the reconstructed read unchanged. |
| 4 | `groupedRecovery` | Recovery operation raised unsupported lifecycle error. 6 tests, 1 failed. | 6 tests passed; whole event removed, archived state restored, exact 30-day expiry rejected. |
| 5 | `activeAnchorSelection`, `categoryReference` | Old trashed anchor hid the live anchor; missing category was accepted. 8 tests, 2 failures. | 8 tests passed. |
| 6 | `periodConsumption` | Nonempty activity had no totals. 2 tests, 1 failed. | 2 tests passed; expense 20 minus refund 5 gives 15; missing booking date remains visible. |
| 7 | `reconciliationProposal` | Nonzero difference returned no adjustment proposal. 3 tests, 1 failed. | 3 tests passed; explicit accepted adjustment changes 100 to 80; bank-date anchor use is rejected. |

Commands run from the repository root:

```sh
swift test --filter LedgerBookExecutionTests
swift test --package-path .local-output/ledger-tdd/veyrandi --filter LedgerBookExecutionTests
swift test --package-path .local-output/ledger-tdd/veyrandi --filter LedgerBookProjectionTests
```

The first command produced logs `ledger-red-1.log`, `ledger-green-1.log`,
`ledger-red-2.log`, `ledger-green-2.log` and `ledger-red-3.log` under
`.local-output`. The isolated commands produced `ledger-green-3-isolated.log`,
`ledger-red-4.log`, `ledger-green-4.log`, `ledger-red-5.log`,
`ledger-green-5.log`, `ledger-red-6.log`, `ledger-green-6.log`,
`ledger-red-7-assertion.log` and `ledger-green-7.log`.
The earlier slice 3 type-inference compilation failure and the slice 7 missing
import and throwing-macro compilation failures do not count as red evidence.

## Regression and format checks

Additional public regression tests cover a changed typed payload with the same
caller digest, stale atomic batch failure, opening correction, separate deficit,
category and counterparty commands, and foreign transfer principal plus fee.
The transfer test shows source -2 with deficit 2, destination 90, consumption 2,
whole-group removal and one restoration effect.

```sh
swift test --package-path .local-output/ledger-tdd/veyrandi --filter LedgerBook
swift test --package-path .local-output/ledger-tdd/veyrandi --filter Ledger
```

Observed: 15 new tests in 4 suites passed. The wider Ledger lane passed 51 tests
in 11 suites (`.local-output/ledger-final-focused.log`). Strict SwiftLint and
strict swift-format passed for the owned `LedgerBook*`, `LedgerCommand*`,
`LedgerProjection*` source files and `LedgerBook*` tests. No rules were disabled.

Repository, semantic, Simulator and integration gates are the parent's final
validation. This worker did not run them or perform Git publication.

## Limits

The command journal retains typed payloads in this in-memory read. Physical
retention, opaque replay markers and final payload purge belong to the storage
adapter. Recovery revalidates Ledger references, exact effects, revisions and
lifecycle state. Obligation coverage and funding relation validation belong to
the complete financial read before an adapter accepts the replacement. This
worker does not claim those external relations are stored inside `LedgerBook`.
