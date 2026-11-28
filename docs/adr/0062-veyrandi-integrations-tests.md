# 0062. Decisions in VeyrandiIntegrationsTests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### AI client

- A streamed error body has no events. The client checks the HTTP status first, so a repeated rate limit does not read as a cut answer with an unknown charge. (`Tests/VeyrandiIntegrationsTests/AI/NativeAIClientRetryTests.swift`)

### AI cost

- A reported charge is exact decimal text from the provider. A 16-digit number text added extra digits, so the client keeps the provider text and never converts through Double. (`Tests/VeyrandiIntegrationsTests/AI/NativeAINumberTextTests.swift`)

### Backup tests

- A tamper test changes a ciphertext byte, not a file byte. A file byte can be the `\/` escape of a base64 slash, and then the envelope check correctly refuses the file before authentication. (`Tests/VeyrandiIntegrationsTests/Data/NativeBackupAttachmentTests.swift`)

### CSV export

- Excel reads Cyrillic names only when the file starts with a UTF-8 byte order mark, so the CSV bytes start with one. (`Tests/VeyrandiIntegrationsTests/Data/NativeRecordCSVTests.swift`)

### Central bank rates

- A feed reads only its own bank, with no key, and gives official rates against the bank currency (owner decision 2026-11-09). (`Tests/VeyrandiIntegrationsTests/Exchange/NativeCentralBankRatesTests.swift`)
- West of UTC the bank day can start before the local day, so the latest table can be dated tomorrow. The client then reads again. (`Tests/VeyrandiIntegrationsTests/Exchange/NativeCentralBankRatesTests.swift`)

### Data delivery

- The exporter of the original attempt can still report after a resume. Its answer replaces the unknown state, and an answer for another attempt stays a conflict. (`Tests/VeyrandiIntegrationsTests/Data/NativeOperationalProtectionTests.swift`)

### FX Keychain tests

- These tests do not call the Keychain, so they run on macOS and on the unsigned iOS Simulator test host, which has no Keychain entitlement. (`Tests/VeyrandiIntegrationsTests/Exchange/FXKeychainTests.swift`)
- The round trip tests use a temporary file Keychain per test and never touch the login Keychain. They sit in a top-level `#if` so the iOS semantic analysis does not look up their macOS-only helpers. (`Tests/VeyrandiIntegrationsTests/Exchange/FXKeychainTests.swift`)
- The closure names no macOS-only symbol, because the iOS semantic analysis type-checks it. (`Tests/VeyrandiIntegrationsTests/Exchange/FXKeychainTests.swift`)

### FX rates

- A dated read of a timestamp-based provider must not return a publication from after the requested day. (`Tests/VeyrandiIntegrationsTests/Exchange/FXContractTests.swift`)
- A bad rate for a currency code outside the registry is ignored. A bad rate for a registered code fails the read. (`Tests/VeyrandiIntegrationsTests/Exchange/FXContractTests.swift`)
- Table order is a total order, so the same data in any input order gives the same FXTable. (`Tests/VeyrandiIntegrationsTests/Exchange/FXContractTests.swift`)
- A provider instant before 1990-01-01 is a wrong answer and fails the read. It does not become a 1970 table. (`Tests/VeyrandiIntegrationsTests/Exchange/FXContractTests.swift`)
- For NBG, the written effective calendar date is kept with the raw text. A Z-suffixed value that is not at midnight UTC keeps its written day, and the raw item date stays in the publication. (`Tests/VeyrandiIntegrationsTests/Exchange/FXGoldenTests.swift`)
- A nominal made of the factors 2 and 5 divides a power of ten, so the rate of one unit is an exact decimal. (`Tests/VeyrandiIntegrationsTests/Exchange/FXRealPayloadTests.swift`)
- A nominal with another factor, such as 3, gives no exact decimal for one unit. The row is left out and the other rows stay. (`Tests/VeyrandiIntegrationsTests/Exchange/FXRealPayloadTests.swift`)

### Keychain test fixtures

- A store takes its Keychain reference with `sending`, so Swift region checking needs a separate SecKeychain value for each store and each query. (`Tests/VeyrandiIntegrationsTests/Data/NativeDeferredDeliveryFixture.swift`)
- The file Keychain functions are deprecated and the build treats warnings as errors. The witnesses are marked deprecated and the calls go through the FileKeychainFunctions protocol, so no call site reports a deprecation. (`Tests/VeyrandiIntegrationsTests/Data/NativeDeferredDeliveryFixture.swift`)
- A store takes its Keychain reference with `sending`, so Swift region checking needs a separate SecKeychain value for each store and each query. (`Tests/VeyrandiIntegrationsTests/Exchange/FXKeychainTests.swift`)
- The file Keychain functions are deprecated and the build treats warnings as errors. The witnesses are marked deprecated and the calls go through the FileKeychainFunctions protocol, so no call site reports a deprecation. (`Tests/VeyrandiIntegrationsTests/Exchange/FXKeychainTests.swift`)

### Live AI tests

- Live checks compile only with -DVEYRANDI_LIVE_AI, so normal lanes, which reject skipped tests, never see them. The API key stays in memory and goes only to its own provider. (`Tests/VeyrandiIntegrationsTests/Live/NativeAILiveTests.swift`)

### Privacy manifest

- The opt-in live code uses ProcessInfo and Date. The normal build does not compile it, so the analyzer does not see these API uses. (`Tests/VeyrandiIntegrationsTests/Live/NativeAILiveTests.swift`)

### Purchase reminders

- The reminder text shows on a locked device. It names no purchase, payee, or amount. (`Tests/VeyrandiIntegrationsTests/Notifications/PurchaseReminderTextTests.swift`)

### Statistics

- Table sizes come from the response. A plain product of the sizes can overflow and stop the app, so the cell count uses checked arithmetic. (`Tests/VeyrandiIntegrationsTests/Statistics/NativeStatisticsCellCountTests.swift`)

### Sync

- Each sync rewrites device records under the newest key. Key-rotation checks must look at book records only. (`Tests/VeyrandiIntegrationsTests/Sync/NativeSharingTests.swift`)
- The merge writes the ledger before the sync state. A sync that fails after the merge must keep the conflict. (`Tests/VeyrandiIntegrationsTests/Sync/NativeSyncInterruptedMergeTests.swift`)
- The commit time is the first part of the fixed command order. Every device must hold the same commit time for a command. (`Tests/VeyrandiIntegrationsTests/Sync/NativeSyncInterruptedMergeTests.swift`)
- The test instant is one that changes on a round trip through the interval since 1970. A lossy conversion of the commit time then fails the test. (`Tests/VeyrandiIntegrationsTests/Sync/NativeSyncInterruptedMergeTests.swift`)

### Transport tests

- Machine load only adds time, so the fastest of several attempts measures the transport. A byte-at-a-time read of the body stays over the limit on every attempt. (`Tests/VeyrandiIntegrationsTests/Exchange/FXTransportTests.swift`)

### UI test fixtures

- The test cloud copies iCloud: the account that is signed in now writes the record, and the first writer stays its creator. (`Tests/VeyrandiIntegrationsTests/Sync/NativeSyncFixture.swift`)
- The unsigned test host has no iCloud entitlement. Any use of the CloudKit container in a test would fail. (`Tests/VeyrandiIntegrationsTests/Sync/NativeSyncKeychainRoundTripTests.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`live-ai-flag`](../rules.md#source-rules).
