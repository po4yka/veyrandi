# Tasks

## 1. Reconstruct the bounded candidate

- [x] 1.1 Inspect committed base and retained source contracts; verify the selected eleven sources and twelve public tests are the complete foundation ownership list.
- [x] 1.2 Validate this narrow contract with `./tools/openspec.sh validate integrate-native-connector-provenance-foundation --strict --no-interactive` before copying the approved candidate sources.
- [x] 1.3 Copy only the twenty-three approved files from the retained composite; verify byte identity and record SHA-256 hashes without modifying the live checkout.

## 2. Root integration validation

- [x] 2.1 Run the copied public connector test families through the machine build gate; verify actual disk reopen, unknown receipts, authority, CAS, clocks, callbacks and evidence scenarios.
- [x] 2.3 Build the composed Simulator source and review the staged foundation diff before committing; keep Data and UI activation as separate stages.

## 3. Evidence limits

- [x] 3.1 Record that reconstruction adds no new behavior, historical TDD is not repeated, and copied controlled adapters are not live-source proof.
- [x] 3.2 Append the observed Root public log results and distinguish the failed full check from targeted green; keep current integration gates open.

## Dropped checks

Owner decision (2026-11-13): the final check task 2.2 is removed and not run. The checks that `evidence.md` already records stay valid; this change makes no claim beyond them.
