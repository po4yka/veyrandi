## Context

Jobs on one Mac shared the signed products, the compiled plan, and the result receipts through a private cache on disk. Hosted jobs share nothing except artifacts.

## Decisions

- Native build products are not uploaded: they are large, and their absolute paths belong to one machine. Each group runs `prepare --plan-from <dir>`, builds its own products, and takes the plan from the received `discovery.json`. The plan is derived again from the discovery, so the lane and `finalize` use the same compiled plan as `prepare`. A lane selects only its expected tests: a test that is missing from the lane's build fails the lane, but an extra test in the build is not detected. `finalize` rejects absent, extra, renamed, and foreign-run receipts.
- `finalize --inputs <dir>` takes the discovery and the lane receipts from artifacts and does not need products. Its exact-union and coverage-floor checks are unchanged.
- The analyzed-revision marker of the earlier runner is removed. Each nightly run analyzes all files; local `--changed-since` stays.
- `tools/ci-ios.py` skips its build-gate check when `GITHUB_ACTIONS` is `true` and keeps it for local use. The expected Xcode build and SDK are the named constants `XCODE_BUILD` and `SDK_VERSION`.
- Xcode 27.2 is selected with the workflow variable `DEVELOPER_DIR`. Writing to `GITHUB_ENV` from an action is avoided because zizmor reports it.
- Permissions stay `contents: read`. No workflow uses `pull_request_target` or a secret.

## Hosted execution after the audit

- Build Release for the arm64 Simulator. Split iOS and Mac compiler checks and preserve their combined file inventory.
- Check only allowed proposal inputs on the short path. Scan all incoming commits, including intermediate commits. Use the full scan when the range is unknown.
- Scope tools and hydrated graphics to their consumers. Keep test coverage profiles fresh. Keep the exact discovery and every receipt. Retain failure attachments only when they exist.
- Build once per native group. Only test execution needs a group member's device. Select the main scheme by SDK and exact targets. Use recorded UI timings when available and keep partitioning reproducible.
- Use the discovery artifact ID from the producer output. Resolve each group artifact by the latest actual producer for that group in the run. Verify commit, SDK, discovery digest and the complete test union on Linux.
- Expose timings for source checks, builds, analysis and native execution. Compare wall time and runner usage separately.

## Risks

Only a hosted run can settle: Simulator and Metal rendering in a virtual machine, snapshot pixel differences, the 14 GB disk space of a lane that builds its own products, and the time of a lane on 3 cores.
