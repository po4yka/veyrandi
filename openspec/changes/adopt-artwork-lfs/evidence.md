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
