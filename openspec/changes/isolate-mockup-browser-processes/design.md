# Design

Use a unique owned profile and process group for every Chrome launch. Clean up only that owned group on completion or failure. Preserve exact assertions and timeout values.

## Test boundary

Use the public tool command and actual child processes with isolated synthetic files. Tests first establish the failure; no heavy compiler run is part of the lightweight fixture. Root must run the real integrated validation gate before closure. Keep source/compiler and browser/runtime evidence separate.

## Scope

No ignored files, diagnostic suppression, timeout increase, retries or personal browser mutation. No migration or compatibility path.

## Denied cleanup follow-up

A denied process-group signal must not skip launcher reaping or pipe closure. Always finish direct launcher cleanup, signal no unrelated group, and preserve both failures: the original timeout/nonzero exit remains the raised failure with cleanup denial chained as its cause. Cleanup denial after an otherwise successful browser command remains a failure. This does not claim that denied descendant cleanup succeeded. Do not extend time limits or retry browser launches.
