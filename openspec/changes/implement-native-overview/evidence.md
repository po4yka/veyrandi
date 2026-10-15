# Evidence

The implementation is published in draft PR https://github.com/po4yka/veyrandi/pull/12.
Acceptance is in progress. The change is not complete or ready to merge.

## Observed checks

- Public projection tests observed behavioral red, then the initial category and snapshot cases passed. The expanded projection/sample regression command is still waiting for the machine build gate. See `overview-projection-evidence.md`.
- Content/store/domain tests observed behavioral red, then 15 tests passed; five session/context cases also passed. The combined archive/recovery regression red is recorded. Its final green command is still waiting for the gate. See `ancillary-evidence.md`.
- Two native tests observed behavior red on the frozen reference: the accepted account setup reached Overview without a chart mode, and a fresh store showed setup without the Example data banner. See `ui-evidence.md`.
- `mise exec -- ./tools/lint.sh` passed after the final removal-confirmation formatting correction.
- Generated color parity, component crosswalk, project and skill checks passed during implementation. Strict OpenSpec validation passed. These checks do not prove native interaction or appearance.

- Local Security equivalents passed: `actionlint`, strict offline `zizmor`, `gitleaks git` (1,619 commits; no leaks), and `node tools/audit-npm.mjs` (no unaccepted High/Critical findings under the existing owner-approved exception). Logs: `.local-output/overview/security-{workflow,secrets,dependencies}.log`.

## Pending acceptance

The first final unsigned build and the first final targeted UI command each timed out after 3,600 seconds while waiting for `build-gate`; neither reached compilation. Both were requeued with `BUILD_GATE_TIMEOUT=0`. The focused worker commands also reached that wait limit. Duplicate waiting commands were then cancelled before compilation and consolidated into one sequential top-level gated build, Overview UI, repository, analysis, phone and iPad pipeline. It runs every package case once through `check.sh`. No test pass is inferred from a queue or compiler failure.

Run the following from the feature worktree, through the shared gate:

```sh
BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/build.sh
BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/check.sh
BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/analyze.sh
VEYRANDI_SIMULATOR_ID=2A44BB0B-3B25-4BE9-B4EE-4320EFAAE4E7 BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/test-ios.sh all
VEYRANDI_SIMULATOR_ID=2843EAA1-1596-4588-AF0D-B7C308325572 BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/test-ios.sh ipad
```

List the dedicated Simulators before installation or testing. Do not run two commands against the same Simulator or derived-data directory concurrently. Inspect the actual native loaded, incomplete, hidden, English/Russian, both appearance, AX5, iPad, Reduce Motion and Reduce Transparency states. Complete two independent render critique rounds with the same critic and the native copy taste review. None of those final render checks has been completed.

Apple CI run 38778196948 started on the published source. Security run 38778196381 failed all three jobs before starting. The connector returned missing log blobs; the authenticated GitHub run page states that recent account payments failed or the spending limit must be increased. This hosted-runner account restriction requires owner action in Billing & plans. No payment, limit, workflow guard or security setting was changed, and no hosted security pass is claimed.

The owner explicitly excluded hosted CI from readiness. Continue local validation; the billing restriction is recorded only as a historical diagnostic, not as a prerequisite for this request.
