# Evidence

Base: `d248754122a602a54d89be9b57a60150315e3c54`, isolated `feat/artwork-lfs`
worktree. Existing main work and history are preserved. On 2026-10-17 the owner
authorized resolving the check failures, publishing main, then rewriting history.
The earlier local results below predate that authorization.

## Storage and gallery slices

- Red: `python3 -m unittest tools.tests.test_artwork_lfs -v` failed the graphics
  attribute and inline-gallery cases: five proposed paths had no filter, and
  22 galleries embedded image payloads. The metadata test passed.
- Green: the same command passed after attributes and URL conversion. The expanded
  suite passed all 9 initial tests, including raw-index rejection, noncanonical pointers,
  missing files, modified bytes and a real local bare-remote LFS push/clone/pull.
  The transfer fixture is synthetic; it is not proof of GitHub availability.
- `python3 tools/verify-artwork-lfs.py`: 520 staged media files hydrated; 30
  tracked gallery/template HTML files checked. 474 unique objects, 658,188,706 bytes.
- Conversion inventory checked all 374 replaced URLs against their original
  SHA-256. Every embedded image already had an identical tracked file. Images
  and ZIP bundles retain their original bytes. The 22 converted HTML files went
  from 616,310,088 bytes to 825,416 bytes.
- Ran all eight gallery/preview generators with repository sources, including an
  output directory outside the gallery folder. All generated image references
  resolved; no output embedded images. Retained comparison HTML was preserved.

- A further regression exposed unstaged `.gitattributes` masking broken staged
  rules. Red: `python3 -m unittest tools.tests.test_artwork_lfs.HydrationTests.test_unstaged_attributes_cannot_mask_broken_committed_rules -v`
  returned success where failure was required. The validator now checks both
  working and staged attributes. Green: `python3 -m unittest
  tools.tests.test_artwork_lfs -v` passed all 10 tests.
- `git lfs fsck --objects --dry-run`: passed for HEAD and the current index.

- Archive metadata regression: `python3 -m unittest
  tools.tests.test_artwork_lfs.ArtworkStorageTests.test_archive_indexes_match_retained_files -q`
  failed with 26 mismatches after gallery conversion. Updated current hashes and
  sizes for 24 study records and 2 history entries, preserving source hashes.
  Removed one pre-existing index row for an untracked generated Python cache;
  no file was removed. Green: `python3 -m unittest tools.tests.test_artwork_lfs -v`
  passed all 11 tests. This extra metadata check was added after the full gate's
  Python test discovery and was therefore verified by this separate focused run.

## Setup, CI and history plan

- `mise install git-lfs@3.8.0`: installed successfully.
- `actionlint`: passed. `zizmor --offline --no-progress --strict-collection
  --collect workflows actions dependabot -- .github`: no findings (7 existing
  suppressions). Five Apple checkout definitions bootstrap LFS before checkout,
  enable hydration, and retain disabled credential persistence.
- `git lfs install --local`: initialized repository-local filters and the previously
  absent pre-push hook. Only intended media paths were renormalized in this worktree.
- Read-only `git lfs migrate info --everything` and `git ls-remote --heads --tags
  origin` inform the separate plan in `docs/artwork-storage.md`. No import or force
  push was run. `git lfs migrate info --everything --skip-fetch
  --include='artwork/**/*.html,docs/brand-research/symbol-icons/index.html' --top=10`
  found 31 HTML blobs (about 617 MB). Historical base64 HTML is explicitly included
  in the plan; combined rounded candidates are about 1.37 GB before the rehearsal.
- Production app TDD is not applicable: source asset bytes and app behavior do not
  change. Tooling storage behavior uses the public Git/CLI tests above.

## Integration

- The pinned headless browser opened all 22 changed galleries through local file
  URLs: 2,076 displayed image instances loaded, no broken images or JavaScript
  errors. Available first artwork dialogs and theme controls were exercised.
  The two representative screenshots (Norse companion and symbol registry) were
  viewed and showed the retained illustrations and previews.
- First `build-gate -- ./tools/check.sh`: strict specs, workflow lint/security,
  secret scanning and browser integrity passed. The 2,979 tooling-test run found
  two failures: the new 5-minute LFS bootstrap exceeded the native job's declared
  aggregate budget (280 < 282), and a cache seal check observed the index changing
  while archive metadata was being updated during the run. The native job budget
  is now 285 minutes, preserving its prior slack. No cache assertion was weakened.
  Focused reruns passed: all 3 `test_ci_phase_budgets.py` tests and
  `test_ci_ios.CacheGuardTests.test_product_link_to_another_session_is_rejected`.
  The full gate was rerun with no concurrent source or index edits.
- Second full gate: all 2,980 tooling tests ran. Three unchanged process/security
  tests prevented a green aggregate: one `test_chrome_capacity` case received
  `PermissionError: [Errno 1] Operation not permitted` during process-group cleanup,
  another timed out during process startup, and the hash-markup case in
  `test_root_mockup_security.RootMockupSecurityTests` saw Node exit with signal 11. The LFS and CI-budget tests passed.
- A diagnostic focused run of those three cases passed the shared-capacity and
  Node-security tests. `test_completed_launches_keep_the_original_slot_inodes`
  still failed, this time with its unchanged 3-second process timeout. This is
  an unresolved full-gate blocker; no timeout or assertion was weakened and no
  process-management code was changed. These reruns are diagnosis, not a fix.
- Remaining lightweight checks ran separately and passed: `verify-project.py`,
  `verify-skills.py` (44 skills), color-token gate, all six token matrices,
  privacy-manifest plist lint, and `tools/lint.sh`.
- The package-test and coverage portion of `check.sh` was not reached. No unsigned
  app build, Simulator acceptance, GitHub upload, or hosted CI is claimed.
  Next full check after resolving the process-test blocker:
  `build-gate -- ./tools/check.sh` in this worktree.
- Final staged diff and whitespace review passed. One remaining README reference
  to embedded PNGs was corrected after the gate; this is documentation only.

## Authorized delivery follow-up

- Reproduced the Node failure by repeating the unchanged
  `test_root_mockup_security.RootMockupSecurityTests.test_hash_markup_cannot_create_elements_or_survive_canonical_url`.
  Node 24.13.1 crashed with signal 11 on iteration 10. The macOS crash report
  identifies `ClearStaleLeftTrimmedPointerVisitor::VisitRootPointers` at address
  `0xe`, matching [nodejs/node#62393](https://github.com/nodejs/node/issues/62393).
- [Node 24.22.0](https://nodejs.org/en/blog/release/v24.22.0) includes V8 backport
  `0b94a9fd23ba`. Installed the pinned official release with mise, then ran the same
  unchanged test 40 consecutive times through `mise exec node@24.22.0 -- python3`:
  all passed. No JIT flag, assertion, deadline, or security check was disabled.
  Updated the tool pin, package engine floor, and setup documentation. The gate
  now rejects a stale Node executable rather than silently running it.
- Process diagnosis: the unchanged slot-inode case passed 60 consecutive runs;
  all 10 capacity tests also passed, with 8 workers and a peak of 4 render slots.
  The prior process errors have not reproduced in this diagnostic window. This
  does not establish a process-management fix; the next full gate remains required.
- App TDD is not applicable to this runtime-only dependency update. The existing
  security test supplied the observed failing and passing regression boundary.
- Updated the isolated branch to main `ebc921360aac7e0345167f634a20a5a64a9fe532`
  before committing. The original staged integration is also retained in a local
  stash. Included the new native iOS icon assets in LFS without changing payloads.
  The combined index has 932 files and 886 distinct objects, totaling
  1,353,569,713 unique bytes. The validator passed (932 assets, 31 galleries), and
  all 11 LFS regression tests passed in 7.977 seconds. No unrelated worktree changed.


## Green integration and history rehearsal

- Included published main `7e38b1eb8f9381b1668d43a3b8a3a6d0fbeacd02` by fast-forward.
  The queued earlier check had not started and was stopped before the update.
  No other worktree or unpublished commit was changed.
- `BUILD_GATE_TIMEOUT=14400 CARGO_BUILD_JOBS=4 CMAKE_BUILD_PARALLEL_LEVEL=4
  build-gate -- mise exec -- ./tools/check.sh`: exit 0 on 2026-10-17.
  The larger admission bound only controls waiting for a machine slot; test
  deadlines and worker limits are unchanged. All 112 specification items,
  workflow checks, secret scanning, browser integrity, 2,985 Python tests,
  project/skill/token/privacy checks, lint, and 2,758 Swift tests passed.
  Production line coverage: 94.06% (39,135/41,608), above the 94.02% floor.
  Log: `.local-output/artwork-lfs-check-main-integrated.log` in the isolated
  integration worktree. The previously failing process tests passed in this run;
  no process-management fix is claimed.
- The new iOS icon gallery was opened in the pinned browser from an ignored
  inspection copy with its original base URL: 54 images loaded, no broken images
  or JavaScript errors. Viewed `.local-output/lfs-ios-icons.png`; default icons
  and their source images remained visible.
- Created an independent mirror, an all-ref bundle, an LFS object copy, and
  snapshots of all six dirty worktrees under the owner-only backup directory
  `veyrandi-lfs-backup-20261017T085749Z`. The original worktrees remain intact.
  Bundle verification, mirror fsck, and a bare restoration rehearsal passed.
  All 886 backed-up LFS payloads passed SHA-256 and size validation.
- A separate six-remote-head rehearsal converted all 1,837 reachable commits.
  The verifier compared author/committer headers, parent mapping, changed blob
  identities, and every decoded payload: 1,080 objects, 1,892,768,260 bytes.
  Git LFS added only a final newline to 16 previously unterminated commit
  messages; it preserved their text. Existing signatures no longer validate
  against changed commit IDs. No replacement signatures were created.
- The six-head Git pack measured 1,583,162,956 bytes before conversion; the
  rewritten six-head Git bundle measured 20,254,375 bytes, excluding LFS payloads.
  This does not measure server reclamation or shrink the retained old clones.
- Rehearsed all five additional branch tips. Two contained 10 embedded galleries;
  extracted 27 exact image payloads per branch where separate files were absent,
  preserved source hashes, and returned current HTML to Git text. Hydration
  validation, actionlint, workflow security and whitespace checks passed for
  all five tips. Both newer branches also passed all three CI-budget tests.
  These are LFS/setup checks; no full application gate is claimed for old branches.
- GitHub's read-only account usage response reported no LFS download usage rows
  and zero LFS net charges for the current month. Storage usage is reported in
  GiB-hours and is not treated as current GiB. No budget, billing, branch-protection,
  or archive setting was changed. Publication and final remote verification are
  still pending at this checkpoint.


## Published integration and final transfer preparation

- Committed the green integration as `1d909132025e366d83eff098678d6a137b6fe835`.
  `git lfs fsck --objects --pointers HEAD` passed. The upload completed for all
  886 objects. The first Git push exited 141 after the idle SSH connection closed;
  a second push reused the uploaded payloads and successfully updated remote main
  from `7e38b1eb8f9381b1668d43a3b8a3a6d0fbeacd02` to the integration commit.
  An incremental bundle was verified and restored on top of the original backup.
- The final isolated conversion verified all 1,841 mapped commits, 1,102 pointer
  blobs, and 1,893,593,676 LFS bytes before branch-tip restoration. All six remote
  heads matched the saved publication inventory before conversion.
- Returning the current gallery bytes and attributes produced staged tree
  `f21d476e7d0d054974d1144dbf9002846464d4e0`, exactly equal to the green integration
  tree. The migration checkout initially left HTML pointers, so removing the
  attribute alone was insufficient; the restored bytes came from the verified
  integration commit.
- Added a regression for gallery pointers in the index and working tree.
  Red: `mise exec -- python3 -m unittest
  tools.tests.test_artwork_lfs.HydrationTests.test_gallery_pointers_fail_in_the_index_and_working_tree -v`
  failed because the validator returned 0. The validator now rejects both states
  and accepts restored staged HTML. Green: `mise exec -- python3 -m unittest
  tools.tests.test_artwork_lfs -v` passed all 12 tests in 15.657 seconds. A new full
  check is required for this validator change before publishing rewritten refs.
- [Security run 39024316855](https://github.com/po4yka/veyrandi/actions/runs/39024316855)
  failed before any job step ran. GitHub's annotation reports failed recent account
  payments or a spending limit that needs to be increased. This is an external
  hosted-runner blocker, not a successful security run. No billing change was made.
  Apple CI was pending when inspected. Final hosted acceptance remains open.

- While the final validator gate still waited for admission, published main advanced
  by four commits to `8a32d14c48e0499a05814126db2ff30b9e16276e`. Stopped only that
  queued invocation, included the published commits by fast-forward, and restarted
  the full gate on the combined tree. The existing rewrite leases were not used
  to overwrite this advancement; the migration base and backup must include it.

- Included published main through `97a60441f20e5b867b6b519eb352172b6de2110e`.
  The final full gate on the earlier `3cf5f669` base found two new mockup regression
  workers among 3,009 Python tests. The provenance-render mutation was reproduced
  and corrected under the existing provenance change; the default-route audit now
  checks the approved four suggestion actions. All 25 targeted tests passed.
  See `add-ask-ai-provenance/evidence.md`; another full gate is required.

- Full check on the combined `97a60441` tree passed 112 OpenSpec items, secret
  scanning, and all 3,012 Python tests (189 workers, zero failed workers/import
  errors). Swift failed only in the Difference card OCR suite: Vision could not
  create a precompiled compute operation (`e5rtError`, code 13). The log is
  `.local-output/artwork-lfs-check-regressions-integrated.log`. This is a failed
  gate; no rewritten refs were published. A focused unchanged-suite reproduction
  is pending before any test or environment correction.

- The unchanged focused `DifferenceCardRenderTests` reproduced all eleven Vision
  errors in 53.163 seconds. An experimental supported-CPU configuration also
  failed in 46.872 seconds, so it was removed with its proposed contract change.
  No OCR assertion, test selection in the full gate, or production code was changed.
- A separate Swift diagnostic used the actual exported positive-card PNG. Both
  the default Vision request and a CPU request selected before device discovery
  recognized the correct amount and complete sentence. Device discovery succeeded;
  the earlier failure occurred while performing recognition. This narrows the
  issue to runtime/process state, but does not establish a root-cause repair.
  Logs: `.local-output/artwork-lfs-vision-repro.log`,
  `.local-output/artwork-lfs-vision-cpu.log`, and
  `.local-output/artwork-lfs-vision-differential.log`. The unchanged SwiftPM suite
  and whole gate must now be checked; no retry or fallback was added to either.

- The restored unchanged SwiftPM OCR suite initially still failed with the same
  eleven errors in 56.529 seconds. A temporary diagnostic then compared actual
  ImageRenderer output with PNG-decoded pixels inside SwiftPM: both forms passed.
  The large-text card and every cropped line also passed with normal coverage
  flags. This ruled out a persistent image-format or large-text defect in these
  cases. The diagnostic file was removed; it is not acceptance-test evidence.
- The unchanged actual `DifferenceCardRenderTests` then passed at parallelization
  widths 1 (6.212 seconds) and 4 (5.525 seconds), including all ten parameterized
  states and the narrow/wide comparison. No Swift source, assertion, OCR device,
  retry, or test parallelization change remains. Vision's earlier runtime failure
  is not a proven code fix. A fresh complete gate follows with the original Swift
  tests and the repository's normal width of four.

- The next complete attempt (`artwork-lfs-check-verified-final.log`) failed one of
  3,012 Python cases before Swift: a fresh shell executable exceeded a three-second
  successful-child fixture budget. A focused second case reproduced this. The
  installed-program comparison and two-line fixture correction are recorded in
  `isolate-mockup-browser-processes/evidence.md`; deadlines and assertions remain
  unchanged. All 18 capacity/ownership regressions passed.

- Final combined gate passed: `BUILD_GATE_TIMEOUT=14400 CARGO_BUILD_JOBS=4 CMAKE_BUILD_PARALLEL_LEVEL=4 build-gate -- mise exec -- ./tools/check.sh` exited 0. All 112 OpenSpec items, 3,012 Python tests (189 workers, zero failures/import errors), and 2,758 Swift tests passed. Production coverage was 94.06% (39,135/41,608 lines), above the 94.02% floor. Log: `.local-output/artwork-lfs-check-stable-child.log`.
- The unchanged 70-test card target, including OCR, passed in 5.987 seconds. The earlier Vision runtime error remains a diagnostic limitation, not a claimed code repair. No Swift change, retry, test exclusion or timeout increase is included. Hosted acceptance remains separate from this local pass.

## Published rewritten refs (2026-10-17)

- Atomic six-head push passed with explicit old-SHA leases. Main changed from
  `97a60441f20e5b867b6b519eb352172b6de2110e` to
  `3ee7ecdcb3d8aca59627de88677969659cd775ac`; an immediate remote inventory
  matched all six prepared heads. No tags, stash refs or private branches were
  published. The combined migration map contains 1,850 original commits.
- The final source correction is preserved as local commit
  `1d8e2d4e1963afc6202cf47c6b49a126487e5e74` and a verified incremental
  backup bundle. Its tree and published rewritten main have the identical tree
  `fd139d264d3e3ad9275f3103701dfb88b5509d19`.
- Git LFS pre-push completed for all 1,102 objects. Independent inventory hashing
  verified the same set and 1,893,593,676 bytes before publication.
- Security run `39041874930` failed before any job steps: GitHub reported failed
  recent account payments or an insufficient spending limit. Apple CI run
  `39041874925` was in progress. Billing settings were not changed. This is not
  green hosted acceptance; it remains an explicit open requirement.
- Apple CI `39041874925` later ended cancelled. Its source and receipt jobs
  failed before tests: runner-wide mise tool resolution hit three-second network
  timeouts, checkout recreated the repository, and checkout including LFS exceeded
  its five-minute budget. Native jobs were skipped. Log:
  `published-apple-ci-failed.log` in the retained backup. This is a runner/setup
  blocker, not observed Swift or Python test failure.
- Subsequent published main through `06c053cf16bd256a7512095e58c0551d06104662`
  descends from rewritten main and was retained by fast-forward before the final
  documentation receipt. The full local gate above validates the integration tree
  at `3ee7ecdc`; it is not claimed as a full gate for later unrelated mockup edits.

## Fresh remote clone acceptance

- Created `veyrandi-lfs-verified-20261017` directly from GitHub with smudge disabled
  and verified an empty LFS cache before fetching. No LFS objects were copied from
  local backups or another checkout. The full remote fetch completed with exit 0;
  an interrupted transfer resumed from remote bytes. GitHub limits batch requests
  to 100 objects; the successful invocation retained that limit and used 16
  temporary concurrent transfers. Transfer tuning was command-local; no account
  billing setting changed.
- All 1,102 unique objects matched the pre-publication inventory, exact sizes and
  SHA-256 values: 1,893,593,676 bytes. `git fsck --full --no-reflogs` and
  `git lfs fsck --objects --pointers HEAD` passed. Hydration and the repository
  validator passed for all 932 managed files and 31 galleries/templates.
- Pinned-browser rendering loaded all 13 Norn-gallery images, 54 iOS-icon images
  and 70 symbol-gallery images with no broken images or JavaScript errors. All
  three screenshots were visually inspected. These are gallery checks, not native
  app or full interaction acceptance.
- The fresh Git pack is 32,524,190 bytes, compared with 1,583,162,956 bytes for
  the original six-head pack. LFS payloads are separate; this is not a claim that
  all repository data was reduced by the same ratio or that GitHub reclaimed old
  unreachable objects.
- Original bundles, worktree snapshots, all original LFS payloads, the 1,850-entry
  commit map and fresh-clone reports remain in the verified local backup. Existing
  user worktrees were not reset or rebased.

## Owner waiver (2026-11-02)

- Waived by owner 2026-11-02: task 4.4 needs hosted acceptance after the account billing and runner checkout blockers are solved. It was not done. The `.gitattributes` LFS rules are in place and local validation was recorded before.
- No hosted result is claimed.
