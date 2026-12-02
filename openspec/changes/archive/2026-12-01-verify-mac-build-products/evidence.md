## Product behavior

- In Pacific/Apia, the native journal showed Dec 31, 2011 for a stored Dec 30 expense. After the fix, the same scenario showed Dec 30, 2011 and −EUR 100.00.
- A real proposal with a fractional timestamp appeared outdated even though the ledger preview accepted the command. On the corrected Mac app, Accessibility read Dec 30, 2011 on the proposal and the operator approved it.
- Both new agent regression tests failed against the previous persistence objects. Swift Testing then passed all nine selected agent review and Mac unit tests with warnings treated as errors. The cases include the largest signed integer, integers above the exact binary floating-point range, a fractional number, and rejected out-of-range input.
- The desktop design review inspected the English journal in light appearance. The journal and proposal metadata now use the Footnote text style.

## Build and test checks

- The product check rejected the older Release executable that continued to the token check. The input contained a synthetic test book identifier and no grant.
- The runner enumerated the compiled desktop plan. It matched an actual Mac unit result to the compiled cases. Tool tests rejected skipped tests, an empty result, a missing case, a repeated handoff, and a Release app that reached the token check.
- The 236 portable tests, four desktop runner tests, Xcode project verification, repository lint, screen text lint, actionlint, ruff and the offline workflow scan passed.
- The owner chose to keep Automation Mode disabled. The full interactive XCTest run was omitted. Native journal and proposal checks used Accessibility and isolated books. Live iCloud and distribution signing were outside the change.
- The full VeyrandiMac Release build passed with local ad hoc signing, and its bundle passed strict signature verification. The product probe accepted the corrected Debug app and the newly built Release app. The optimized executable returned the store refusal before token authorization.
- The reviewer also inspected the final proposal screenshot. It shows Dec 30, 2011, the account, −EUR 1.00, and both review actions. Local screenshots are in `.local-output/followup/after-final.png` and `.local-output/followup/review-observed-1.png`.
