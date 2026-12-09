# Continuous integration

Ready same-repository pull requests and pushes to `main` run source validation. Changes confined to allowed OpenSpec proposal files take a shorter path. Mixed and unknown inputs take the full path. Nightly at 01:37 UTC and on manual request, Apple CI also checks the Release app, both semantic platforms and the native Simulator tests. Merge acceptance follows the [local test selection](testing.md#select-local-checks). A ready pull request that changes native Mac inputs also builds the Mac app and both test bundles, runs its logic tests, builds Release with no optimization, and checks the store response of both packaged apps. The store check needs only the Release compile conditions, and an unoptimized build takes about a quarter of the time. The nightly Release job builds the optimized Mac app. The desktop window tests use a local interactive session.

Every job uses a fresh GitHub-hosted runner. Apple jobs run on `xcode-27`. Portable validation and result verification run on `ubuntu-latest`. Hosted runners exchange evidence through immutable artifacts. Caches are for build inputs and tools. A cached test result cannot satisfy a coverage or test requirement.

In a full run, Release, Mac semantic analysis, iOS preparation and three more iOS analysis jobs can start independently. Preparation builds and discovers eleven native test targets. One group builds signed products once and executes the unit and snapshot lanes. The XCUITest lanes (the eight UI batches, e2e and iPad) do not run on a hosted runner. In the run [46736591965](https://github.com/po4yka/veyrandi/actions/runs/46736591965) each UI batch passed its 50 minute bound after 8 to 14 of its cases, and many of these failed on waits; the 117 UI cases take about 160 minutes on the owner's 12-core Mac and about four times as long on 3 cores. In the run [46805384320](https://github.com/po4yka/veyrandi/actions/runs/46805384320) the iPad lane finished 2 of its 16 cases in 50 minutes and e2e lost 3 of about 18 cases on waits. The owner decided on 2026-12-02 that all XCUITest lanes run only on the owner's Mac, with `./tools/test-ios.sh --full ui`, `--full e2e` and `--full ipad` before a release and with targeted classes for each change. The Linux finalizer verifies the receipts of the two hosted lanes against the compiled discovery. Signed products stay on their producer's machine.

Concurrency is scoped to workflow, ref and purpose. Scheduled and manual normal runs share full-scope cancellation. PR/main repository checks and explicit screenshot recording each use separate groups, so different work does not cancel each other. Local `tools/test-ios.sh --full all` is unchanged.

Keep checkpoints local under [publication policy](../AGENTS.md#work-and-authority). Do not manually dispatch the same revision when its needed event run is already queued, running or passed. Dispatch for a concrete remote-only need or a diagnosed infrastructure failure; collect actionable findings before publishing fixes.

Hosted semantic analysis reads all first-party Swift files on each full run. The Mac and iOS jobs compute disjoint analysis sets from the same revision. Four jobs divide the iOS set: preparation analyzes part 1 with `./tools/analyze.sh --platform ios --shard 1/4`, and the `ios-semantic` jobs analyze parts 2 to 4. Each part takes every fourth file of the same sorted list, so the parts are disjoint and together cover each file once. A hosted job analyzes about 9 files in a minute; the iOS set of about 3100 files needs about 6 hours in one job, which is more than the job limit (run [46592205093](https://github.com/po4yka/veyrandi/actions/runs/46592205093) reached 1863 files in 207 minutes). Each job builds its own compiler evidence and checks the complete evidence, build diagnostics and strict SwiftLint results of its part. The final check needs each of these jobs. Locally, `./tools/analyze.sh --changed-since origin/main` selects the changed files. See [code quality](code-quality.md#semantic-analysis) and the [coverage contract](testing.md).

Job conditions select checks inside the workflow. Before enabling a merge queue, add the `merge_group` event to required workflows and match required check names to the repository rules.

`Security` runs on Linux. The scheduled and manual checks include the full Git history scan, workflow validation and the npm advisory database. The workflow also supplies read-only checks for external and dependency-bot pull requests. See [dependency and security automation](dependency-security.md).

## Graphics checkout

Source validation hydrates all tracked graphics for the LFS consistency check. Apple build jobs hydrate the resources their targets require. Snapshot comparison and recording also need the reference images in the checkout. A required graphic that remains a pointer fails validation. The Linux finalizer reads no graphics.

Security jobs inspect source and Git history without downloading LFS media. History secret scanning remains enabled; it scans pointers after conversion, not the remote LFS payloads. A graphics review must explicitly hydrate its checkout. Do not put credentials in graphics. See [graphics storage](lfs-storage.md) for transfer and billing boundaries.

## Host package cache

Source validation keeps the host package build (`.build`) in the Actions cache. Only runs on `main` save it, and pull requests only restore it. The key has two parts: the toolchain and package graph, then the Git tree of the package inputs. If the full key is the same, the tests run with `--skip-build`. If only the second part is different, the job restores the newest build with the same first part. SwiftPM then compiles only the changed files and the modules that depend on them. If the restore or the save fails, the job continues and builds the package from the start.

A checkout gives each file a new modification time, and SwiftPM then compiles all products again. So `tools/ci-source.py align-source-times` sets the modification time of each tracked file from its blob ID. The same bytes always get the same modification time.

In `tools/check.sh` the package build runs at the same time as the source checks. Only the tests wait for these checks.

## Hosted runners

The workflow sets `DEVELOPER_DIR` to the Xcode 27.2 path. Apple setup checks build `27B52`, SDK 27.2 and arm64. Native tests require the exact iOS runtime and device type. Jobs install only the pinned tools they use.

Apple jobs skip fork PRs and PRs opened by Dependabot or Renovate. A maintainer can dispatch a reviewed branch. Workflows use read permissions. The finalizer uses `actions: read` to verify producers and download artifacts. Checkout discards credentials.

On the virtual machine of a hosted runner, Vision cannot load accurate text recognition in a macOS process: each request at the `.accurate` level fails with `e5rt_e5_compiler_compile call failed`, also when the request uses the CPU only. The fast level works, but it misreads the euro sign and Cyrillic text. The same accurate request passes in the iOS Simulator on that machine, so the Simulator lanes keep their text checks. The probe runs [46563479602](https://github.com/po4yka/veyrandi/actions/runs/46563479602) and [46564032882](https://github.com/po4yka/veyrandi/actions/runs/46564032882) of 2026-12-01 show this. Thus the Difference card render tests of `VeyrandiCardTests` draw the card and then cancel before text recognition when `kern.hv_vmm_present` is 1. Swift Testing reports such a test as cancelled, not as passed. A Mac that is not a virtual machine runs the recognition, so a change of the Difference card needs a local `./tools/check.sh`.

`build-gate` is the owner's local build slot. It does not exist on a hosted runner, and no workflow uses it. `tools/ci-ios.py` skips its gate check when `GITHUB_ACTIONS` is `true` and keeps the check for local use.

The workflow declares bounds for each step and job. Admitted limits are 60 minutes for source and Release, 240 for semantic analysis, 50 for signed preparation, 75 for a group build, 50 per native lane, 10 for final verification and 20 for recording. A deadline fails the phase. A native coordinator also owns the cleanup of its child processes and devices.

## Runtime evidence

A [hosted source and Release job](https://github.com/po4yka/veyrandi/actions/runs/46592205093/job/142452559467) took 57 minutes before the jobs were split. For the new graph, record the runner wait, group build and execution times, free disk space, snapshot result, exact-union result and measured coverage in the [change evidence](../openspec/changes/archive/2026-12-03-run-ci-on-github-hosted-runners/evidence.md).

## Compiled plan and receipts

`tools/ci-ios.py` owns the small compiled plan, exact per-child result receipts, and signed build in a mode0700 cache under `~/Library/Caches/dev.po4yka.veyrandi/ci/<repository-id>/<run-id>/<attempt>-<SHA>` on the job's own runner. Reuse inside a job requires the same absolute checkout, full source and dirty index, commit, uid, cache inode/device, host boot identity, architecture, Xcode/SDK/runtime and sealed product hashes. The plan is sealed too. Symlink ancestors, changed products, unknown discovery schemas and absent targets fail closed.

Preparation selects the main Simulator scheme by its product configuration and exact target inventory. It publishes `discovery.json`. Each group consumes the producer's artifact ID, builds its own sealed products and reconstructs the same plan. Each lane executes the declared inventory on its own device and records the discovery digest in its receipt. A lane runs the `Veyrandi` scheme with `test-without-building` on the signed DerivedData; the scheme reads the snapshot settings from the process environment. The run does not change the sealed products there. The hosted finalizer verifies the two distinct receipts of the hosted lanes, exact passed leaves and SDK identity. A local final verification still needs all twelve receipts and the exact UI union.

Each lane still checks the master xctestrun with its own copy outside shared Products, but the scheme run reads the snapshot fields and `VEYRANDI_HOSTED_RENDERER` from the process environment, not from that copy. Normal recording remains off. Only snapshot lanes require an exact registered phone profile.

Each native lane creates and leases only its fresh fixed-runtime device. It records the exact UUID before boot, retains the owned phone Preferences Dark/Light preflight, and shuts down and deletes only that UUID. An always-run recovery step uses the same recorded identity and lease. Cancellation leaves absent results unaccepted.

The diagnostics action retains compact facts, original failed-test PNG/TXT attachments by SDK identity, and full results. Failed attachments use a separate path. Source validation retains its coverage and logs. On a hosted SwiftPM timeout, `check/swiftpm-timeout.log` identifies the last test product, functions that started without an end event, and open parameter cases by their one-based index in the Swift Testing inventory. The raw Swift Testing events stay in private temporary storage. Three workflow calls bound these phases at 3, 5 and 10 minutes. Composite steps do not support their own timeout field; see [GitHub action metadata](https://docs.github.com/en/actions/reference/workflows-and-actions/metadata-syntax). The failed-attachment collector exports by filename filter rather than `--only-failures`, which can omit keepAlways images. Analysis logs and scope metadata are copied outside the private cache before cleanup. Products and host compilation scratch data stay private and are excluded from uploads. Diagnostic collection or upload success does not prove test success.

To retry a failed group, use **Re-run failed jobs**. The finalizer reads the jobs for all attempts of this run. For each group it requires one latest successful producer for the same commit and fetches its exact artifact. It rejects an older success if a newer execution failed. It also checks the ZIP digest, member names, run identity, SDK and discovery digest before counting test results.

## Environment and dependency locks

The `xcode27.1-ios27.0` screenshot profile applies to the hosted runner. Its reviewed pixel comparisons must be confirmed in a real hosted run. Tests require iPhone 17, iPad Pro 11-inch (M5), and iOS 27.0; missing versions fail without a fallback. Duo acceptance uses its separate iOS 27.1 (`24A94425`) runtime, which supports only iPhone Duo. It does not replace the reference iPhone or iPad destinations.

SwiftPM resolves test-only packages from the tracked Xcode workspace `Package.resolved`. Build and test scripts forbid automatic version changes. The app does not link SnapshotTesting or its test helpers. Network access is needed for tools and locked source packages on a fresh runner. CustomDump 1.7.3 and XCTestDynamicOverlay 1.13.1 are pinned at the graph root so compilers resolve the same transitive package identities. The strict resolution flags remain enabled.

## Validation and candidates

1. The portable and Apple source jobs check specifications, tooling, project generation, skills, privacy plists, workflow definitions, code quality, package tests and coverage. Local `tools/check.sh` runs the complete repository check. See [testing](testing.md).
2. `tools/analyze.sh` builds the unsigned app and all test targets in fresh data, rejects incomplete compiler evidence and first-party warnings, then runs strict SwiftLint semantic checks in parallel groups. CI runs it only in the nightly and manual runs, on all files. See [quality policy](code-quality.md).
3. Preparation makes one incremental ad hoc signed build from the fresh analysis DerivedData and captures all eleven targets with actual SDK enumeration. The parser fails on an unknown schema. It partitions UI classes into eight nonempty groups using measured test durations in `config/ci-ui-test-milliseconds.json`. New methods use a fallback weight. All consumers derive the same plan at the same revision.
4. Each group validates the source, builds signed products and runs its two logical lanes on fresh owned devices. Each phone test lane completes the appearance preflight before testing. The iPad lane starts in dark appearance. The fixture staging step serves only the tests that use the system file and photo pickers.
5. Every lane exports SDK summary and full test-tree JSON. The exact expected inventory verifier rejects missing, extra, repeated, failed, skipped or expected-failure leaves. Finalization also checks the complete UI union. Separate SDK bundles, preflight captures, logs, failed attachments and image differences remain available for seven days. All installed test data stays synthetic.

Normal CI always compares references and never records or accepts images. An explicit `workflow_dispatch` with `record_snapshots: true` runs a separate candidate job with `tools/record-snapshots.sh`, without the twelve normal-result receipts. This creates baseline candidates for the runner profile and uploads them for review. Recording assertions fail by design; the wrapper checks the complete failure inventory and generated PNGs. A successful candidate job is not a successful regression run. Download, inspect, and commit approved images, then observe a normal comparison run. See [testing procedure](testing.md) for profile and review rules.

## Authority and pins

Apple CI uses read-only permissions and discards checkout credentials. It uses ad hoc signing for Simulator tests. Distribution signing and App Store delivery are outside this workflow.

| Action | Release | Full commit |
| --- | --- | --- |
| `actions/cache/restore` | v6.1.0 | `55cc8345863c7cc4c66a329aec7e433d2d1c52a9` |
| `actions/cache/save` | v6.1.0 | `55cc8345863c7cc4c66a329aec7e433d2d1c52a9` |
| `actions/checkout` | v7.0.1 | `3d3c42e5aac5ba805825da76410c181273ba90b1` |
| `jdx/mise-action` | v5.3.0 | `924e7c586e33d7d4bae9c14e26c5d22e2beb6e78` |
| `actions/upload-artifact` | v7.0.2 | `cf430e030ddbb5b0abf93d22962f4752f3646cd9` |
| `actions/download-artifact` | v8.0.2 | `9000827ccba6bdab643e8b6fd33ac0654aef8333` |

Pins were checked against upstream Git tag refs. Review source and inputs before updating them. [Checkout](https://github.com/actions/checkout/tree/3d3c42e5aac5ba805825da76410c181273ba90b1), [Mise](https://github.com/jdx/mise-action/tree/924e7c586e33d7d4bae9c14e26c5d22e2beb6e78), [Upload artifact](https://github.com/actions/upload-artifact/tree/cf430e030ddbb5b0abf93d22962f4752f3646cd9), [Download artifact](https://github.com/actions/download-artifact/tree/9000827ccba6bdab643e8b6fd33ac0654aef8333).

CI success must be observed at the intended revision. Local source validation alone does not prove execution on a hosted runner. Refresh profiles and review references when Xcode, its SDK, runtime build, device type, or architecture changes.

## Checks

[Rules and their checks](rules.md) maps the rules of this document to these checks: [`workflow-runner`](rules.md#repository-rules), [`workflow-permissions`](rules.md#repository-rules), [`workflow-triggers`](rules.md#repository-rules), [`action-pins`](rules.md#repository-rules), [`workflow-jobs`](rules.md#repository-rules), [`app-packages`](rules.md#repository-rules).
