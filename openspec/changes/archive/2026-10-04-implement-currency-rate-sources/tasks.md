# Tasks

## 1. Exact model and query boundary
- [x] 1.1 Add module graph and compiling public interfaces, then observe a runtime red conversion test; record the command and result.
- [x] 1.2 Implement exact evidence and coherent conversion; verify direct, inverse, nominal, conflicts and cutoff tests and document the API.

## 2. Provider adapters
- [x] 2.1 Observe runtime red tests for each source at the public fetch boundary, with current request and payload contracts recorded.
- [x] 2.2 Implement all twelve source routes, exact JSON/XML/CSV decoding and bounded date/range handling; verify provider success, malformed responses and explicit unsupported or empty states and document capability limits.

## 3. Transport, credentials and use cases
- [x] 3.1 Observe runtime red cache/freshness tests; verify transport failure, credentials, quota and cancellation boundaries.
- [x] 3.2 Implement native bounded transport, local Keychain store, typed failures and rate query/cache service; verify red tests pass and record privacy and usage documentation.

## 4. Integration closeout
- [x] 4.1 Regenerate the Xcode project and pass check, analyze, build and the complete Simulator lane; record exact outcomes and public smoke checks separately.
- [x] 4.2 Review the intended patch, resolve confirmed findings, validate completed artifacts for archive.

## Authorized Git handoff
After implementation validation and archive, commit only intended paths on `main`,
push to `origin`, and verify its SHA. Report actual Git outcomes in the handoff;
a commit cannot contain its own resulting SHA.
