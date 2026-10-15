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
