# Design

Use a unique owned profile and process group for every Chrome launch. Clean up only that owned group on completion or failure. Preserve exact assertions and timeout values.

## Test boundary

Use the public tool command and actual child processes with isolated synthetic files. Tests first establish the failure; no heavy compiler run is part of the lightweight fixture. Root must run the real integrated validation gate before closure. Keep source/compiler and browser/runtime evidence separate.

## Scope

No ignored files, diagnostic suppression, timeout increase, retries or personal browser mutation. No migration or compatibility path.
