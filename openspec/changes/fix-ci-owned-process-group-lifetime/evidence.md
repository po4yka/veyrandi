# Evidence

The change is held under ignored preparation. No tracked helper or native test was changed.

Observed public red in the preview against byte-identical current helper: two unittest methods, completed exits0/7 raise PermissionError at stop_owned_group; reaped-leader rejection fails. The first attempted unittest module resolution loaded the root test module and did not find the new methods; this bootstrap error is not the public red. Direct import of the preview test module exercised the intended cases.

Read-only probes used only owned finite synthetic processes and signal0, not codesign or devices. PID48283 was zombie/EPERM before wait and absent/ESRCH after wait. Twelve short reaped commands returned0/ESRCH. PID48298 left live descendant48299 until its finite exit. PID49901 kqueue NOTE_EXIT left Popen.returncode unset and a zombie leader until wait0.

Historical Goal5 outcome da2ee07245d3c961e3016661221b38bb87c247f9b0c3b09c62c96ad63f52f54a remains failed before build/native; original group44896 is now absent. This does not prove its historical membership or exact EPERM cause. No native acceptance is credited.

Held preview result after strict validation: complete `test_ci_ios` plus `test_test_lanes` modules passed 87 tests in 47.983s. The public owned-command cases include preserved exits0/7, normal lingering descendant cleanup, phase/command timeouts, INT/TERM cancellation at Popen receipt and during cleanup, live denial, live-to-zombie signal race, failed denial recheck, malformed/missing/foreign/unknown metadata and reaped-leader refusal. Fixture fallback signaling first verifies exact PID/PGID/effective UID. These are synthetic host-tool tests, not native Goal acceptance.

The earlier targeted 24-test run passed in 28.413s before the final fixture cleanup confirmation; its five affected cases then passed in 4.985s. Two initial held-candidate mistakes (incorrect text replacement and kqueue context-manager use on Python3.11) were corrected before final verification; they are not product failures or accepted implementations.

On current Main a9faa958, the planning patch passed strict validation before production changes. The two public regression methods failed on the unchanged helper: completed exits 0/7 raised PermissionError, and the reaped-leader refusal assertion failed (2 methods, 1 failure and 2 subtest errors). This initial command used the current unpinned system Python 3.15; the subsequent complete verification used pinned mise Python 3.11.14.

After the reviewed helper patch, `mise exec -- python3 -m unittest tools.tests.test_ci_ios tools.tests.test_test_lanes` passed 92 tests in 70.433 seconds, exit 0. This includes the current Duo and snapshot-profile tests and preserves their changes. Log: `.local-output/owned-group-current-main-tests.log`, SHA256 af8f5a7026e9a04c68b635c52219b00fe617473f0af9db3cec36a85e552a341c. Strict validation and `git diff --check` passed. Full repository and new Goal native acceptance remain pending; this result proves the host-tool boundary only.
