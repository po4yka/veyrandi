# Continuous integration

`Apple CI` runs repository checks, Release exclusions, semantic analysis and all four iOS test layers only in the nightly run at 01:37 UTC and on manual requests. Ready pull requests to `main` and pushes to `main` run only the repository check (`tools/check.sh`). Draft PRs skip CI. A merge does not wait for CI: merge acceptance is the targeted local checks in [testing](testing.md#select-local-checks), and the nightly run catches what they miss. `main` has no required checks.

Every job runs on a GitHub-hosted runner. Apple jobs use the label `xcode-27` (macOS 27, arm64, 3 cores, 7 GB memory, 14 GB free disk). The `Security` jobs use `ubuntu-latest`. A hosted job stops after 6 hours, so every job limit is 350 minutes or less. Each job starts on a new empty machine: nothing persists between jobs or runs except artifacts. Standard hosted runners are free for a public repository.

In the nightly run, the `prepare` job analyzes all Swift files once, builds all eleven test targets, and discovers them. It publishes `discovery.json` as the artifact `ci-discovery-<run>-<attempt>`. The twelve `native` lanes run in parallel, each on its own runner. A lane downloads the discovery, builds its own signed products from the same source, runs its exact compiled inventory, and publishes its result receipt as the artifact `ci-lane-<lane>-<run>-<attempt>`. The `finalize` job downloads the discovery and all receipts, derives the plan again from the discovery, and verifies the exact result union and the native coverage floor. Native build products are never uploaded.

Concurrency is scoped to workflow, ref and purpose. Scheduled and manual normal runs share full-scope cancellation. PR/main repository checks and explicit screenshot recording each use separate groups, so different work does not cancel each other. Local `tools/test-ios.sh --full all` is unchanged.

Keep checkpoints local under [publication policy](../AGENTS.md#work-and-authority). Do not manually dispatch the same revision when its needed event run is already queued, running or passed. Dispatch for a concrete remote-only need or a diagnosed infrastructure failure; collect actionable findings before publishing fixes.

Semantic analysis runs only in the nightly and manual runs. Because the runner keeps nothing between runs, each run analyzes all files. Locally, `./tools/analyze.sh --changed-since origin/main` still limits the analysis to the changed files ([code quality](code-quality.md#semantic-analysis)). PR and main runs do not compile the iOS test targets. Before a push that changes a test target or an interface that tests use, compile all test targets locally with that command. The final nightly job also checks the native app coverage floor; [testing](testing.md) describes `config/native-coverage-floor.json`.

The workflow keeps PR/main branches and named jobs without top-level path filters. GitHub keeps [filtered workflow checks pending](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/skip-workflow-runs), while [skipped jobs report success](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-jobs-with-conditions). Ready PRs run the repository check. Before enabling a merge queue, add its `merge_group` event to the required workflows. Keep required check names aligned with the active repository rules. See [concurrency behavior](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency).

`Security` audits the npm lock, scans Git history for secrets, and validates workflow syntax and security on `ubuntu-latest`, nightly at 01:07 UTC and on manual request. Pull requests get the secret scan and workflow checks from `tools/check.sh`. See [dependency and security automation](dependency-security.md) for permissions, bot ownership, activation, update review, and local commands.

## Graphics checkout

The runner image documentation lists Git LFS 3.8.1 for the hosted macOS image; the first hosted run must confirm it. Checkout uses `lfs: true` and keeps `persist-credentials: false`. Missing LFS access or quota fails checkout; it must not fall back to pointer files. `tools/check.sh` checks staged pointers and sizes of hydrated graphics, and trusts Git's stat-based index comparison for their bytes, before running package tests. The other Apple jobs use the same hydrated checkout for asset catalogs and snapshot references.

Security jobs inspect source and Git history without downloading LFS media. History secret scanning remains enabled; it scans pointers after conversion, not the remote LFS payloads. A graphics review must explicitly hydrate its checkout. Do not put credentials in graphics. See [graphics storage](lfs-storage.md) for transfer and billing boundaries.

## Hosted runners

According to the runner image documentation, which the first hosted run must confirm, the `xcode-27` image has Xcode 27.2 (`27B52`) at `/Applications/Xcode_27.2.app`, the iOS Simulator runtimes 27.0, 27.1 and 27.2, Git LFS, Node and Python. The workflow sets `DEVELOPER_DIR` to the Xcode 27.2 path. The `apple-setup` action fails with a clear message when that path is absent, and verifies the build `27B52`, the SDK 27.2 and the arm64 architecture. `tools/ci-ios.py` has the same expected values as the named constants `XCODE_BUILD` and `SDK_VERSION`. Mise installs the pinned tools; npm installs the locked OpenSpec CLI.

Jobs run code from the repository only. Pull requests from forks and PRs opened by Dependabot or Renovate skip the `source` job. Each workflow has `contents: read` permission, and no workflow uses `pull_request_target` or gives a secret to a job. After you review a bot PR, run Apple CI on its branch: `gh workflow run ci.yml --ref <branch>`.

On the virtual machine of a hosted runner, Vision cannot load accurate text recognition in a macOS process: each request at the `.accurate` level fails with `e5rt_e5_compiler_compile call failed`, also when the request uses the CPU only. The fast level works, but it misreads the euro sign and Cyrillic text. The same accurate request passes in the iOS Simulator on that machine, so the Simulator lanes keep their text checks. The probe runs [46563479602](https://github.com/po4yka/veyrandi/actions/runs/46563479602) and [46564032882](https://github.com/po4yka/veyrandi/actions/runs/46564032882) of 2026-12-01 show this. Thus the Difference card render tests of `VeyrandiCardTests` draw the card and then cancel before text recognition when `kern.hv_vmm_present` is 1. Swift Testing reports such a test as cancelled, not as passed. A Mac that is not a virtual machine runs the recognition, so a change of the Difference card needs a local `./tools/check.sh`.

`build-gate` is the owner's local build slot. It does not exist on a hosted runner, and no workflow uses it. `tools/ci-ios.py` skips its gate check when `GITHUB_ACTIONS` is `true` and keeps the check for local use.

The job limits are: source 350 minutes, preparation 350, native lane 300, final verification 120, explicit recording 200. The named step limits are the execution limit plus five minutes for bounded ownership cleanup: 60 minutes for source checks, 15 for Release exclusions, 240 for semantic analysis, 30 for signed preparation, 75 for the per-lane signed build, 50 for each native lane, 10 for final verification and 20 for explicit candidate recording. `tools/ci-ios.py` enforces these limits in process and retains ownership of its child processes and devices. A deadline fails the phase; it does not omit tests or grant acceptance. These are upper failure bounds, not expected durations.

## Runtime evidence

Not run on a hosted runner yet. Only a real run can settle these risks: Simulator and Metal rendering in a virtual machine, snapshot pixel differences against the references of the `xcode27.1-ios27.0` profile, the 14 GB disk space of one lane that builds its own products, and the time of each lane on 3 cores. Keep exact run URLs and outcomes in the OpenSpec evidence of the change `run-ci-on-github-hosted-runners`.

## Compiled plan and receipts

`tools/ci-ios.py` owns the small compiled plan, exact per-child result receipts, and signed build in a mode0700 cache under `~/Library/Caches/dev.po4yka.veyrandi/ci/<repository-id>/<run-id>/<attempt>-<SHA>` on the job's own runner. Reuse inside a job requires the same absolute checkout, full source and dirty index, commit, uid, cache inode/device, host boot identity, architecture, Xcode/SDK/runtime and sealed product hashes. The plan is sealed too. Symlink ancestors, changed products, unknown discovery schemas and absent targets fail closed.

The job `prepare` runs `prepare` after its semantic analysis and signs the build in the analysis DerivedData. A native lane runs `prepare --plan-from <directory>`: it builds into its own cache, copies the received `discovery.json`, and derives the plan from it again. The `finalize` job runs `finalize --inputs <directory>`: it takes the discovery and the receipts from the downloaded artifacts and does not need products. The exact-union check is unchanged: finalization requires all twelve successful distinct receipts and exact SDK passed leaves, with zero skips or expected failures. A lane selects only its expected tests: a test that is missing from the lane's build fails the lane, but an extra test in the build is not detected. `finalize` also rejects a receipt whose repository, run, attempt or commit differs from its own, and it rejects absent, extra and renamed receipts.

Each child makes an owned xctestrun copy outside shared Products, preserves all settings except the three declared snapshot fields, and expands documented `__TESTROOT__` values to the original Products path. Normal recording remains off. Only snapshot lanes require an exact registered phone profile.

Each native lane creates and leases only its fresh fixed-runtime device. It records the exact UUID before boot, retains the owned phone Preferences Dark/Light preflight, and shuts down and deletes only that UUID. An always-run recovery step uses the same recorded identity and lease. Cancellation leaves absent results unaccepted.

The reusable diagnostics action retains compact facts first, original failed-test PNG/TXT attachments by exact SDK identity second, and complete results last. Every collector and upload has an explicit always condition. Three workflow calls bound these phases at 3, 5 and 10 minutes. Composite steps do not support their own timeout field; see [GitHub action metadata](https://docs.github.com/en/actions/reference/workflows-and-actions/metadata-syntax). The failed-attachment collector exports by filename filter rather than `--only-failures`, which can omit keepAlways images. Analysis logs and scope metadata are copied outside the private cache before cleanup. Products and host compilation scratch data stay private and are excluded from uploads. Diagnostic collection or upload success does not prove test success.

A job starts on a new machine, so checkout needs no cleanup of earlier files. A rerun of failed jobs alone raises the attempt number, so its downloads find no artifact of the earlier attempt and the run fails safely. Only **Re-run all jobs** works.

## Environment and dependency locks

The `xcode27.1-ios27.0` screenshot profile applies to the hosted runner. Its reviewed pixel comparisons must be confirmed in a real hosted run. Tests require iPhone 17, iPad Pro 11-inch (M5), and iOS 27.0; missing versions fail without a fallback. Duo acceptance uses its separate iOS 27.1 (`24A94425`) runtime, which supports only iPhone Duo. It does not replace the reference iPhone or iPad destinations.

SwiftPM resolves test-only packages from the tracked Xcode workspace `Package.resolved`. Build and test scripts forbid automatic version changes. The app does not link SnapshotTesting or its test helpers. Network access is needed for tools and locked source packages on a fresh runner. CustomDump 1.7.3 and XCTestDynamicOverlay 1.13.1 are pinned at the graph root so compilers resolve the same transitive package identities. The strict resolution flags remain enabled.

## Validation and candidates

1. `tools/check.sh` checks specifications, tooling regressions, generated project, skills, privacy plist, workflow syntax and security, lint, format, and host Swift tests. The source checks run at the same time; the host Swift tests start only after all of them pass. See [testing](testing.md).
2. `tools/analyze.sh` builds the unsigned app and all test targets in fresh data, rejects incomplete compiler evidence and first-party warnings, then runs strict SwiftLint semantic checks in parallel groups. CI runs it only in the nightly and manual runs, on all files. See [quality policy](code-quality.md).
3. Preparation makes one incremental ad hoc signed build from the fresh analysis DerivedData and captures all eleven targets with actual SDK enumeration. The parser fails on an unknown schema. It partitions UI classes into eight deterministic nonempty batches and records complete lane inventories.
4. Each native lane validates the source and cache, builds its own products, creates its exact owned fixed-runtime device and executes only its declared compiled inventory. Phone preflight opens Preferences, performs one Dark/Light cycle with getter and screenshots, then terminates Preferences. This source-neutral setup is not app-canvas acceptance. The iPad lane retains its sixteen exact methods and dark initial appearance. No assertions, diagnostics or comparison rules are removed.
5. Every lane exports SDK summary and full test-tree JSON. The exact expected inventory verifier rejects missing, extra, repeated, failed, skipped or expected-failure leaves. Finalization also checks the complete UI union. Separate SDK bundles, coverage, preflight captures, logs, failed attachments and image differences remain available for seven days. All installed test data stays synthetic.

Normal CI always compares references and never records or accepts images. An explicit `workflow_dispatch` with `record_snapshots: true` runs a separate candidate job with `tools/record-snapshots.sh`, without the twelve normal-result receipts. This creates baseline candidates for the runner profile and uploads them for review. Recording assertions fail by design; the wrapper checks the complete failure inventory and generated PNGs. A successful candidate job is not a successful regression run. Download, inspect, and commit approved images, then observe a normal comparison run. See [testing procedure](testing.md) for profile and review rules.

## Authority and pins

Apple CI permissions are `contents: read`; checkout does not persist credentials. No signing certificate, release secret, distribution, or App Store step is configured. Simulator validation needs no paid Apple Developer membership.

| Action | Release | Full commit |
| --- | --- | --- |
| `actions/checkout` | v7.0.1 | `3d3c42e5aac5ba805825da76410c181273ba90b1` |
| `jdx/mise-action` | v5.3.0 | `924e7c586e33d7d4bae9c14e26c5d22e2beb6e78` |
| `actions/upload-artifact` | v7.0.2 | `cf430e030ddbb5b0abf93d22962f4752f3646cd9` |
| `actions/download-artifact` | v8.0.2 | `9000827ccba6bdab643e8b6fd33ac0654aef8333` |

Pins were checked against upstream Git tag refs. Review source and inputs before updating them. [Checkout](https://github.com/actions/checkout/tree/3d3c42e5aac5ba805825da76410c181273ba90b1), [Mise](https://github.com/jdx/mise-action/tree/924e7c586e33d7d4bae9c14e26c5d22e2beb6e78), [Upload artifact](https://github.com/actions/upload-artifact/tree/cf430e030ddbb5b0abf93d22962f4752f3646cd9), [Download artifact](https://github.com/actions/download-artifact/tree/9000827ccba6bdab643e8b6fd33ac0654aef8333).

CI success must be observed at the intended revision. Local source validation alone does not prove execution on a hosted runner. Refresh profiles and review references when Xcode, its SDK, runtime build, device type, or architecture changes.

## Checks

[Rules and their checks](rules.md) maps the rules of this document to these checks: [`workflow-runner`](rules.md#repository-rules), [`workflow-permissions`](rules.md#repository-rules), [`workflow-triggers`](rules.md#repository-rules), [`action-pins`](rules.md#repository-rules), [`workflow-jobs`](rules.md#repository-rules), [`app-packages`](rules.md#repository-rules).
