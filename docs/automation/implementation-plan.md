# Automation implementation and validation boundaries

Status: target plan. The app has a part of it; the [automation overview](README.md)
names the features.

## Data movement and storage

| Boundary | Source, purpose, recipient | Controls and retention |
| --- | --- | --- |
| Trigger to app action | User-forwarded Wallet, notification, message, email, or image input for capture | Accept documented/runtime-tested fields; minimize raw evidence, keep candidate provenance, review uncertainty |
| App query to Shortcuts | Selected exact results or entities for composition | Authorize fields and current scope; disclose system/output exposure before returning sensitive data |
| Shortcuts storage | Defaults, checkpoints, references across runs/devices | Minimize and disclose sync/sharing; no keys, raw financial history, or ledger authority |
| System model/transcript | User-selected Shortcuts model receives action output | Distinct from app AI route; synthetic debugging, explicit context review, no guaranteed local processing |
| Index/donation/on-screen context | Minimal eligible entities and completed interactions | Exposed-property policy, hidden-amount protection, stale removal and withdrawal |
| Export file | Explicit report output for downstream steps | Scoped fields, protected temporary location, explicit lifetime and cleanup; cannot recall downstream copies |
| URL handoff | Reviewed shortcut name, optional minimized text, and return route | Encode components, validate callbacks and pending requests; no secrets in URLs or clipboard, no financial authority from success text |
| Run diagnostics | Minimum action outcome for troubleshooting | No raw notification, receipt, prompt, account credential, or private labels in logs |

Shortcuts privacy permissions can be granted and revoked separately. A permission
to run an action is not consent to another recipient, a paid model, or every book.
The app can govern its own actions and outputs; it cannot inspect and enforce the
entire arbitrary user workflow after content is returned. [System privacy controls](https://support.apple.com/guide/shortcuts/adjust-privacy-settings-apd961a4fc65/10.0/ios/27).

Set `IntentFile.removedOnCompletion` and temporary-file lifecycle deliberately;
Apple's default is false. File deletion does not revoke another app's received
copy. Secrets remain in approved app Keychain paths and never enter Shortcuts
parameters, system storage, URLs, exports, model inputs, or diagnostics.
[File cleanup](https://developer.apple.com/documentation/appintents/intentfile/removedoncompletion).

## Execution is more than a trigger setting

Define action and query authentication, modes, permitted processes, data protection,
foreground handoff, and current access separately. `requiresAuthentication` can
accept an unlocked originating device while the code runs on a locked phone;
`requiresLocalDeviceAuthentication` protects the execution device. Choose the
policy needed by the actual protected store; never weaken that store to make
unattended capture work. [Origin authentication](https://developer.apple.com/documentation/appintents/intentauthenticationpolicy/requiresauthentication),
[execution-device unlock](https://developer.apple.com/documentation/appintents/intentauthenticationpolicy/requireslocaldeviceauthentication).

`supportedModes` is a request subject to context and placement. Extension code
cannot freely transition to foreground. iOS 27 execution targets choose eligible
processes and do not grant data access or create a target. Extended work needs
regular progress and may be refused/cancelled. Long-running intent support is
neither an exact schedule nor unlimited ingestion. Keep cancellation, save
identity, unknown outcome, partial batches, and genuine undo explicit.
[Runtime](https://developer.apple.com/documentation/appintents/configuring-the-runtime-behavior-of-your-app-intents),
[long-running contract](https://developer.apple.com/documentation/appintents/longrunningintent).

## Candidate implementation slices

1. Typed synthetic expense draft, explicit account/book, current validation,
   typed result, in-app review, and persistent retry identity.
2. Exact read-only total and one saved entity chain; test stale references,
   locked data, private display, and revoked access before adding capture sources.
3. One user-configured Wallet or notification recipe after exact payload and
   trigger-mode checks. Keep manual recovery and cross-source duplicate review.
4. Selected image/communication capture with bounded parsing, source retention,
   optional approved draft processing, and no assumption of complete history.
5. Planning or report composition through existing owners, then conditional
   storage/shared templates, widget launcher, or extended work where a real flow
   needs them. Add intelligent composition only with its separate disclosure.

Each slice needs a spec update in `docs/specs/`, public command/query test
boundary, and observed red/green cycle. Keep adapters thin, UI on the main actor,
and async work structured with cancellation. No schema migration or old-format
adapter is selected under the project's pre-release policy. No extension or new
platform target is justified until the selected slice needs it.

## Required future validation

Use synthetic records for amounts/currencies, empty/invalid input, renamed/deleted
entities, revoked books, repeated operation identities, distinct equal purchases,
partial batches, failed saves, late completion, cancellation, undo conflicts,
repeat snippet rendering, export cleanup, and disclosure boundaries. Test URL
encoding, unsolicited/malformed callbacks, missing return, renamed shortcuts,
and retry after unknown completion.

When eligible, iOS 27 AppIntentsTesting can execute registered actions through
the app process and test chained entities, transfer representations, indexing,
and on-screen context. It does not prove speech recognition or trigger delivery.
Do not count direct `perform()` tests as complete system integration acceptance.
[Testing guide](https://developer.apple.com/documentation/appintentstesting/testing-your-app-intents-code),
[WWDC26 testing](https://developer.apple.com/videos/play/wwdc2026/295/).

Separately test the real selected Shortcuts recipe: exact Wallet/Notification/
Message/Email/Screenshot input fields, automatic/confirmed execution, locked and
unlocked storage, restart, denied/revoked permissions, offline operation, hidden
previews, grouped alerts, cancellation, and actual app result. Terminal, online,
in-app, Watch, refund, decline, and settlement variants need separate evidence.
A synthetic action run cannot prove these event routes. No real purchase or
personal account change is required as a default validation step.

Record OS/SDK, action subset, input schema, observed modes, source/region/language,
device and untested cases. Run applicable repository/unit/build/UI/e2e/screenshot
checks for each implementation slice. Voice, widgets, trigger delivery, and device
lock behavior remain unverified until observed on the selected supported setup.
