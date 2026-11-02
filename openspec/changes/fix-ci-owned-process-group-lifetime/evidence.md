# Evidence

The initial candidate was held under ignored preparation. The parent later applied and committed it on Main; the following historical preview evidence does not claim native or whole-check acceptance.

Observed public red in the preview against byte-identical current helper: two unittest methods, completed exits0/7 raise PermissionError at stop_owned_group; reaped-leader rejection fails. The first attempted unittest module resolution loaded the root test module and did not find the new methods; this bootstrap error is not the public red. Direct import of the preview test module exercised the intended cases.

Read-only probes used only owned finite synthetic processes and signal0, not codesign or devices. PID48283 was zombie/EPERM before wait and absent/ESRCH after wait. Twelve short reaped commands returned0/ESRCH. PID48298 left live descendant48299 until its finite exit. PID49901 kqueue NOTE_EXIT left Popen.returncode unset and a zombie leader until wait0.

Historical Goal5 outcome da2ee07245d3c961e3016661221b38bb87c247f9b0c3b09c62c96ad63f52f54a remains failed before build/native; original group44896 is now absent. This does not prove its historical membership or exact EPERM cause. No native acceptance is credited.

Held preview result after strict validation: complete `test_ci_ios` plus `test_test_lanes` modules passed 87 tests in 47.983s. The public owned-command cases include preserved exits0/7, normal lingering descendant cleanup, phase/command timeouts, INT/TERM cancellation at Popen receipt and during cleanup, live denial, live-to-zombie signal race, failed denial recheck, malformed/missing/foreign/unknown metadata and reaped-leader refusal. Fixture fallback signaling first verifies exact PID/PGID/effective UID. These are synthetic host-tool tests, not native Goal acceptance.

The earlier targeted 24-test run passed in 28.413s before the final fixture cleanup confirmation; its five affected cases then passed in 4.985s. Two initial held-candidate mistakes (incorrect text replacement and kqueue context-manager use on Python3.11) were corrected before final verification; they are not product failures or accepted implementations.

On current Main a9faa958, the planning patch passed strict validation before production changes. The two public regression methods failed on the unchanged helper: completed exits 0/7 raised PermissionError, and the reaped-leader refusal assertion failed (2 methods, 1 failure and 2 subtest errors). This initial command used the current unpinned system Python 3.15; the subsequent complete verification used pinned mise Python 3.11.14.

After the reviewed helper patch, `mise exec -- python3 -m unittest tools.tests.test_ci_ios tools.tests.test_test_lanes` passed 92 tests in 70.433 seconds, exit 0. This includes the current Duo and snapshot-profile tests and preserves their changes. Log: `.local-output/owned-group-current-main-tests.log`, SHA256 af8f5a7026e9a04c68b635c52219b00fe617473f0af9db3cec36a85e552a341c. Strict validation and `git diff --check` passed. Full repository and new Goal native acceptance remain pending; this result proves the host-tool boundary only.

## Main full-check metadata timeout

At Main 5244265482da203da481915c575592c1e40db27b, .local-output/remediation-current-main-check/check.log ended 1: 3,148 tests across 197 workers, one failing worker. AdmittedPhaseTests.test_public_phase_accepts_held_marker_without_slot_and_preserves_child_status failed for semantic/status 0 because whole-machine ps -axo pid=,pgid=,uid=,stat= timed out after 1 second. Previous targeted 92 Python passes do not establish full-check acceptance.

The installed Darwin man ps and official Apple adv_cmds ps.c confirm that modern -g selects one process group, using KERN_PROC_PGRP. A finite own no-TTY leader 15678 and descendant 15679 were returned exactly by the single-group query in 0.010 seconds, with no foreign rows or modifying signals. Context7 lookup failed with ENOSPC; the installed primary manual and official Apple source were used instead. No process arguments or environment values were logged.

The new public regression test_owned_metadata_queries_only_the_exact_group_and_keeps_child_status was run with pinned mise Python before the source change. It returned 1 in 0.048 seconds: both actual child statuses 0 and 7 failed at the rejected broad metadata query. This is the intended red; earlier missing-method errors after ENOSPC prevented test materialization were bootstrap errors, not red evidence.

The minimum source change selects one modern process group and rejects wrong-PGID rows. It keeps the one-second bound, deadlines and failure policy. Unknown process states still fail closed; the error now retains at most eight PID/state pairs with at most 16 characters per state. No unknown state is admitted without further primary evidence.

After the narrow-query source change, mise exec -- python3 -m unittest tools.tests.test_ci_ios tools.tests.test_test_lanes returned 0: 93 tests in 73.236 seconds. This includes the new narrow-query public case for statuses 0/7 and unrelated live-process isolation, wrong-PGID rejection, unknown-state diagnostics, existing unavailable-metadata/denial/race/cancellation/timeout and descendant cleanup cases. This targeted result does not replace the still-open full repository check or native Goal/Budget qualification.

The original B canceled attempt retained only a generic unknown-state cleanup note, without its PID or raw state. Neither that attempt nor a later process snapshot establishes that its token was '?'; no additional state was admitted. The official [Apple ps selection source](https://github.com/apple-oss-distributions/adv_cmds/blob/main/ps/ps.c) supports the exact process-group query; legacy mode is overridden only for this child command.

## Complete Main repository check

At Main ad4d94b5ff11475c548e6ce98f858db00e7c2513, `build-gate -- mise exec -- ./tools/check.sh` completed with exit 0. The run passed 3,149 Python tests in 197 workers with no failed workers or import errors, all Swift package test runs, strict OpenSpec validation for 112 items, project verification, lint, color gates and secret checks. Production line coverage was 94.05% (39,215/41,695), above the unchanged 94.02% floor. Log: `.local-output/remediation-current-main-narrow-check/check.log`, SHA256 4a5fdb069be5a7e3a42e0220fa6decb9a4ddac4f6549ad2031d011b1aa64febc. This completes the repository-check tasks only. New Goal and Budget native qualification remains pending; no native result is inferred from the host check.


## Late kqueue registration (22 October 2026)

Settings diagnostic receipt `.local-output/settings-privacy-no-footer/outcome.json` SHA256701b5e1a57118aab18ce2e9faa1d7810865bf10dff91f1ef557fdac6091d7c13 failed before build/native: signature observation14 raised ProcessLookupError3 after0.6905s. Its child membership was not recorded. Source/toolchain guards and owned cleanup passed; final product/config/signature guards were not recorded. This supplies no UI or codesign-status acceptance.

The owned finite probe `.local-output/owned-exit-registration-race-20261022/probe.py` returned0: live registration reports NOTE_EXIT; exact direct unreaped zombie registration reports EV_ERROR/ESRCH for actual0/7. Parent/group/UID, stateZ and returncodeNone were observed before and after; reaping followed observation. Official [Apple XNU filt_procattach](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/kern/kern_event.c) returns ESRCH before its NOTE_EXITSTATUS branch. Pinned Python3.11 has no waitid; no runtime upgrade or ctypes is added.

After strict preview validation, `mise exec -- python3 -B .local-output/owned-exit-registration-race-20261022/run-held-tests.py test_already_exited_direct_children_preserve_status_without_group_signals test_already_exited_leader_still_cleans_live_owned_descendants` returned1 against byte-identical original7c4d246e:2 public methods/3 errors in4.548s, actual0/7 and lingering descendant. The unchanged public boundary then passed5 methods in6.205s with the held candidate. `run-held-tests.py --all-admitted` passed27 methods in10.733s, including the additional reaped-receipt refusal, timeout/cancellation, live denial, metadata failures and descendant/unrelated isolation. These are observed preview host-tool results; tracked application, full modules/check and native qualification remain separate.

The reviewed source was applied in the Settings isolation worktree after strict validation. `mise exec -- python3 -B -m unittest tools.tests.test_ci_ios tools.tests.test_test_lanes` completed0:100tests in100.572s. Main then received the same source and tests; `mise exec -- python3 -B -m unittest tools.tests.test_ci_ios.AdmittedPhaseTests` completed0:27tests in10.264s. Both source byte comparisons and scoped diff checking passed.

The earlier Main `check.sh` run completed0 with3156Python/2795Swift tests and94.05% coverage, but preceded this helper edit and does not qualify it. The current full repository check and affected native signature/build path remain pending because internal free space is below the8GiB native reserve. No UI acceptance is inferred. SanDisk was not used.


## Deterministic public deadline wiring (22 October 2026)

Apple run 39749935490, source job 119727656064, failed the record subcase of `test_native_public_commands_install_their_cap_in_process_before_identity`: `seen` was empty. The unchanged production deadline starts before identity validation. The test incorrectly required work to start within its 30 ms synthetic deadline. A read-only probe added a controlled 50 ms identity-read delay to the unchanged public test and reproduced the same empty-work assertion in all four subcases. No production cap was raised.

This fixture-only correction has no production or workflow contract change. The public wiring test now observes the timer installation and active phase in `current_identity`, checks the same process and dispatch order, and invokes the exact installed SIGALRM handler inside work. A separate deterministic identity-expiry case verifies that work is not called and that the timer, original handler and phase state are restored. Existing real-alarm, cancellation and teardown tests are unchanged. The observed hosted failure and controlled probe provide the red boundary; this does not establish a cause for the three independent Node VM timeouts in that run.

The two wiring cases plus four unchanged real-alarm/cancellation/teardown cases passed: `mise exec -- python3 -B -m unittest` with the six exact `AdmittedPhaseTests` selectors returned 0, six tests in 0.088 seconds. The first complete helper/lane command ran 101 tests in 93.815 seconds and returned 1: the unchanged CacheGuard product-seal test rejected a changed checkout source/index state. This evidence file was edited while that command was running, so that result cannot qualify a stable source. After that edit, the same complete command, `mise exec -- python3 -B -m unittest tools.tests.test_ci_ios tools.tests.test_test_lanes`, returned 0: 101 tests in 70.274 seconds, with no concurrent owned source or evidence writes. Strict validation and scoped diff checking also passed. No UI or full repository acceptance is inferred.

## Bookkeeping (2026-11-02)

- Task 1.4 (Goal requalification) moved to fix-native-goal-keyboard-completion task 10.1, which owns the same five Goal methods. It is checked here only to show the move; no qualification is claimed.
