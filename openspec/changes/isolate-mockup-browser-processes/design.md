# Design

Use a unique owned profile and process group for every Chrome launch. Clean up only that owned group on completion or failure. Preserve exact assertions and timeout values.

## Test boundary

Use the public tool command and actual child processes with isolated synthetic files. Tests first establish the failure; no heavy compiler run is part of the lightweight fixture. Root must run the real integrated validation gate before closure. Keep source/compiler and browser/runtime evidence separate.

## Scope

No ignored files, diagnostic suppression, timeout increase, retries or personal browser mutation. No migration or compatibility path.

## Denied cleanup follow-up

A denied process-group signal must not skip launcher reaping or pipe closure. Always finish direct launcher cleanup, signal no unrelated group, and preserve both failures: the original timeout/nonzero exit remains the raised failure with cleanup denial chained as its cause. Cleanup denial after an otherwise successful browser command remains a failure. This does not claim that denied descendant cleanup succeeded. Do not extend time limits or retry browser launches.

## Shared render capacity

Use four persistent POSIX lock slots in one private per-user directory under `/tmp`. Verify directory and slot ownership, type and private permissions through file descriptors; do not follow symlinks. Never remove lock slots, which would allow another process to lock a replacement inode. Each adopting helper holds one exclusive lease through launch, collection and cleanup. Operating-system descriptor closure releases the lock. Existing personal or unrelated profiles are never read or removed.

Serialize slot creation under an exclusive lock on the verified directory descriptor, within the same deadline. Release that initializer lock before competing for render slots. This preserves the same persistent slot inodes without concurrent creation or an inverted lock order.

Start one monotonic deadline before lease acquisition. Waiting consumes the existing timeout; a waiting call that exhausts it reports a distinct capacity-wait timeout and never launches Chrome. A browser receives only the remaining time. Release the lease on success, launch failure, browser failure or timeout. No browser retry or timeout extension is introduced. Older helpers and external browser launches do not participate in this contract; passing lease tests does not establish the cause or cure of the observed operating-system errors.

## Printed nonzero-exit diagnostics

Python CalledProcessError retains captured stderr as a field, but its default text omits that field. The parallel unittest worker retains the printed traceback, so a nonzero Chrome failure otherwise loses its useful diagnostic after worker exit. Add an exception note containing captured stderr, with an explicit empty marker when needed. Bound printed stderr to 16,384 characters from its beginning and end; report the omitted character count and retain the full stderr field. Keep stdout separate and keep the original exception type, status, arguments, attributes and cleanup cause. No successful fallback, render retry or timeout change is introduced.

A real synthetic child emits known stdout/stderr and exits 2. Assert that standard traceback formatting includes stderr, preserves the complete captured fields and retains the cleanup-denial chain. This proves diagnostic transport only; the earlier real Chrome status 2 still needs one explicit focused reproduction to identify its actual cause.

## Dedicated renderer pin and public boundary

Use the official Chrome for Testing headless-shell 155.0.8059.79 mac-arm64 archive, its reviewed SHA-256 and a complete file manifest. The existing CI host is macOS ARM64. Reject other platforms explicitly. Store the runtime under `.local-output/mockup-browser/<version>/`; derive paths from the repository, independent of the caller's working directory.

An explicit setup command downloads the fixed HTTPS artifact once without retries, verifies exact size and digest before extraction with the native archive tool, checks all installed files and executable permissions, and atomically publishes the complete directory. Keep upstream license files. Refuse altered existing caches without replacing them. Verification is offline and performs no installation. Local `check.sh` and CI use that same verification; CI runs setup before checking. No app dependency, user browser, signature, quarantine or security setting changes.

Keep all render flags, assertions, private profiles, process cleanup, four shared leases and original total deadlines. Remove conditional layout-test skips so missing setup cannot be accepted as geometry evidence. First observe the existing public renderer-path contract fail for the unpinned application path. Test offline integrity failures through real isolated files, then exercise actual official installation and unchanged layout methods. Full-suite shell qualification and the final composed gate are required before integration. Retain original reds and contention limits; do not claim that a different runtime proves the original hang repaired.

## Deterministic remaining-budget fixture

The remaining-budget regression uses the public `run_chrome` boundary, real held lease descriptors, a real release thread and a real owned child. Its monotonic clock advances from zero to 0.1 seconds when the slot is released. A 0.3-second total budget must therefore forward exactly 0.2 seconds to collection, with the original positive and less-than-0.25 assertions retained. Exercise normal and deliberately delayed process creation. A separate three-second fixture watchdog uses the saved real monotonic clock; release-thread errors and unfinished release fail explicitly. This isolates deadline arithmetic from host scheduling while existing real-time contention and cleanup tests retain their boundaries. Production helpers, render limits and deadlines do not change.

This is a test-fixture correction, not a production behavior change. A real startup delay can exhaust a real remaining budget; a zero collection timeout is valid. The original full-check red and controlled reproduction remain recorded. No focused pass repairs the separate intermittent actual-browser timeout.

## Stable successful-child fixture

Two capacity fixtures need only a successful child exit: persistent slot identity and denied group cleanup. Invoke the installed `/usr/bin/true` program instead of a newly created executable shell script. Both tolerate the browser-profile arguments and exit zero. Keep the public `run_chrome` boundary, real children, isolated leases, existing assertions and three-second deadlines. Other fixtures and production helpers remain unchanged. TDD for new production behavior does not apply; the full-gate timeout and focused denied-cleanup timeout provide the observed red. A bounded comparison measures fresh-script execution separately from installed-process execution.
