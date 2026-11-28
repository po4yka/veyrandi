# Tasks

## 1. Prepared books

- [x] 1.1 Add `NativeTestBook` (DEBUG) and its seeding through the account setup, catalog, entry, goal, and debt commands; open it from `NativeFirstLaunchView` only for an empty isolated test store.
- [x] 1.2 Add `launchPreparedShell`; make `launchAcceptedShell` open the shell fixture book (owner decision of 2026-11-26); keep the real setup in the e2e bundle as `launchSetUpShell`.
- [x] 1.4 Run the callers that the modified requirements name on the prepared book: the two ShellAccessibilityTests every-root audits, the six ShellToolbarTests, and the three ShellSearchTests. Observed: 11/11 passed (run of 2026-11-26 15:52Z).
- [x] 1.3 Add `ShellPreparedBookTests`: the accounts, balances, and the record appear, and a relaunch does not seed again; the owner items (goal, debt, holding, cash budget, foreign-currency expense) show on their roots. Observed: 2/2 passed with ShellPrivacyTests 9/9 (run of 2026-11-26 16:55Z).

## 2. Complete lane on clones

- [x] 2.1 Default the complete local `ui` lane to four workers; keep one device for filtered runs and other lanes; cover it in `tools/tests/test_test_lanes.py`.
- [x] 2.2 Update `docs/testing.md` and the ADRs. Done: `docs/testing.md` (prepared books, four clones), `docs/adr/0006-app.md`, `docs/adr/0057-uitests.md`.

## 3. Evidence

- [x] 3.1 Record the time split of representative slow tests before the change, and before and after times for the converted tests, in `evidence.md`. Done: `evidence.md` sections "Time split before the change" and "After the change".
- [x] 3.2 Run the Shell and Launch classes and `./tools/lint.sh` on the final commit. Observed: 74/74 Shell and Launch tests passed on four clones at 78e9d238 (`evidence.md`); `./tools/lint.sh` exit 0 on the merged main at 2a9ccb0e9.
