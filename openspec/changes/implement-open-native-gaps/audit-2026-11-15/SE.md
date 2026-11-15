# Settings, connections and services: gap audit (2026-11-15)

### SE-36 Settings rows under This space and You here — DONE
- done: This space has Members and sharing, Categories and tags, Payees and rules, Commitments, Templates, Trash, Import and export (Sources/VeyrandiUI/Sheets/SettingsSheet.swift:56-117; Sources/VeyrandiUI/Sync/NativeSharingPresentation.swift:17)
- done: You in this space has Customize Overview and Default account (SettingsSheet.swift:22-44)
- note: label is "Commitments", not "Spending commitments" (SettingsSheet.swift:74); Customize Overview shows when a book exists, not "when the space has records" (SettingsSheet.swift:23)

### SE-29 Rename space — DONE
- done: "Rename space" row for a restored (non-Personal) open space opens a name sheet that calls session.rename (Sources/VeyrandiUI/Sheets/SettingsSpaces.swift:57-79, 162)

### SE-28 Space menu with every space — PARTIAL
- done: root space menu lists every stored space with the current one selected, then Settings (Sources/VeyrandiUI/Chrome/SpaceMenu.swift:15-48)
- done: New space sheet with Cancel and Create, disabled when empty with "Enter a name.", busy guard (Sources/VeyrandiUI/Sheets/SettingsSpaces.swift:37-48, 103-131); Join sheet with link field, preview and errors for invalid, expired, revoked, already joined (Sources/VeyrandiUI/Sync/NativeMembersSettings.swift:26-41, 348-420)
- missing: New space and Join with an invitation are not in the space menu (only in Settings and Members) (SpaceMenu.swift:15-48); iPad SidebarSpaceButton lists only the current space (SpaceMenu.swift:73-85)
- missing: join errors show as a section below the field, not an alert above it (NativeMembersSettings.swift:373-376)

### SE-31 About, Diagnostics, Setup guides, Help — PARTIAL
- done: Help group order What's new, Setup guides, Diagnostics (On/Off value), About (Sources/VeyrandiUI/Sheets/SettingsSheet.swift:152-171; Sources/VeyrandiUI/Preferences/NativeDiagnostics.swift:12)
- done: guides for Home Screen widgets, Shortcuts and Siri, Apple Pay capture, Shared spaces, plus Bank messages (Sources/VeyrandiUI/Preferences/NativeSetupGuides.swift:5-17)
- done: Diagnostics toggle off by default with the exact footer, MetricKit reports kept only while on, preview before Send (NativeDiagnostics.swift:25-37, 74-95; App/NativeDiagnosticsComposition.swift:7-15)
- done: About has Version, Privacy policy, Licenses (Geist OFL, Lucide, Thinking Orbs) from bundled texts (Sources/VeyrandiUI/Preferences/NativeAbout.swift:4-30, 39-63, 114-121)
- missing: "Exchange rates from the selected public sources." line in About (searched: "public sources" in Sources; only the per-feed Source link exists, NativeRateFeedPage.swift:104); toggle reads "Keep diagnostics", not "Share diagnostics" (NativeDiagnostics.swift:32)

### SE-32 Appearance: Haptics and App icon — PARTIAL
- done: "Haptics" switch stored in appearance preferences and applied through the environment to all result and scrub haptics (Sources/VeyrandiUI/Preferences/NativeAppearanceSettings.swift:55-58; Sources/VeyrandiApplication/Preferences/NativeAppearancePreferences.swift:17; Sources/VeyrandiUI/Preferences/NativeHaptics.swift:14-28)
- done: "App icon" group with "Default" and a one-icon footer (NativeAppearanceSettings.swift:19-28)
- missing: separate "Feedback" group and its footer "Native control feedback follows the iPhone setting."; Haptics sits in the Appearance group (NativeAppearanceSettings.swift:12-17)
- missing: footer "Text size, bold text, contrast, and motion follow the iPhone settings." (searched: "follow the iPhone", "Feedback" in Sources/VeyrandiUI)

### SE-23 Capture rows under Connections — PARTIAL
- done: Capture group with Apple Pay (live status), Bank messages, Share sheet; Automation group with Shortcuts and Siri and Personal data API (Sources/VeyrandiUI/Automation/NativeConnectionsPage.swift:12-29, 48-88); "No tokens" shows inside the API page (Sources/VeyrandiUI/Automation/NativePersonalAPIPage.swift:16)
- deferred: Accounts group ("No connected accounts", "Add a connection") is left out on purpose; read connections are not in the first release (NativeConnectionsPage.swift:5-6; docs/product-decisions.md:105, 208-214 conditional external routes)
- missing: On/Off values for the capture rows (Bank messages has none, Share sheet is a fixed "On") (NativeConnectionsPage.swift:60-70); "No tokens" value on the API row (NativeConnectionsPage.swift:20-26); page footer "Records come from entry, import, and capture." (searched: "entry, import" in Sources/VeyrandiUI)

### SE-20 Personal data API (F-094) — PARTIAL (conditional)
- done: named token with rights (Read / Read and add) and expiry, shown once, revoke with a confirm (Sources/VeyrandiUI/Automation/NativePersonalAPIPage.swift:15-65, 136-167; Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift:40-103)
- done: App Intents read records in a date range and add an expense through the reviewed entry handoff, with expired/revoked/scope errors (App/SystemSurfaces/Intents/PersonalAPIIntents.swift:24-110)
- missing: request limit and foreground-request grant terms; current-book pagination and opaque versions; Income, Transfer, Refund creation, updates, paired transfer correction, reviewed deletion; replay of an accepted result and stale-version refusal (searched: limit, cursor, version in NativePersonalAPI.swift)
- conditional: "API ... require a backend-free mechanism and verified provider rights" (docs/product-decisions.md:105, 213-214); the row also says a local interface decision comes first

### SE-21 Spreadsheet destinations — PARTIAL (conditional)
- done: Connections > Spreadsheet destinations: choose a folder (security-scoped), "Deliver this month" writes one stable CSV per month and verifies the bytes, Forget folder keeps delivered files (Sources/VeyrandiUI/Automation/NativeSpreadsheetPage.swift:27-111; Sources/VeyrandiApplication/Data/NativeSpreadsheetDelivery.swift:26-35)
- missing: separate export authorization, period/category/field choice, optional transaction/income/expense/chart sheets, review step before delivery (page has one fixed current-month action, NativeSpreadsheetPage.swift:30-36)
- missing: partial copy and retry-extends semantics, unknown-result identity check (deliver overwrites atomically, no delivery identity) (NativeSpreadsheetDelivery.swift:31-34)
- conditional: "spreadsheet delivery ... require a backend-free mechanism and verified provider rights" (docs/product-decisions.md:105)

### SE-10 Sync delivery and recovery detail (F-073) — PARTIAL
- done: Sync and backup page with status, store, last sync, Sync now, waiting count and one row per waiting record (Sources/VeyrandiUI/Sync/NativeSyncSettings.swift:83-148; Sources/VeyrandiUI/Sync/NativeSyncReviewSections.swift:147-160)
- done: states storage full, Low Power Mode, signed out, device removed, missing key, access ended, damaged records (NativeSyncSettings.swift:25-29, 169-198)
- done: whole operations travel as one command; acknowledged batches are durable and incoming operation IDs are deduplicated, so a repeat has no second effect (Sources/VeyrandiApplication/Sync/NativeSyncEngine.swift:227-230, 276-282)
- missing: separate upload vs device acknowledgement states and the "Original upload acknowledged. No new write." / "No acknowledgement found..." check; key-state row; stale access and "Authorize this device before delivery." states (searched: acknowledg, "Authorize this device" in Sources/VeyrandiUI)
- missing: "Review sync enrollment" step naming book, cloud contents, recipients and recovery; only a two-line footer before Turn on (NativeSyncSettings.swift:57-79)

### SE-11 Sync conflict choice — PARTIAL
- done: "Needs review" list of conflicts, "Choose a version" page with both versions as record rows, keep either one through engine.keepRejected (Sources/VeyrandiUI/Sync/NativeSyncSettings.swift:152-167; Sources/VeyrandiUI/Sync/NativeSyncReviewSections.swift:67-145; Sources/VeyrandiApplication/Sync/NativeSyncEngine.swift:356)
- missing: rows are "This device"/"Other device", not "You" and the member name, and show no prior value or change time (NativeSyncReviewSections.swift:93-102)
- missing: result text naming what was kept ("You kept {name}'s change. {record} updated."); only "Both devices have the same version now." (NativeSyncReviewSections.swift:122-123); footer "Financial data syncs end-to-end encrypted..." (searched: "end-to-end" in Sources/VeyrandiUI)

### SE-12 Device list and Remove device — PARTIAL
- done: Devices group with this device marked and others with last sync; Remove by swipe or menu, behind a confirm, writes a removal record (Sources/VeyrandiUI/Sync/NativeSyncReviewSections.swift:7-58; Sources/VeyrandiApplication/Sync/NativeSyncEngine.swift:169-185)
- missing: removal does not rotate the key, so "can no longer open the synced data" is not true; confirm says it stops sync when it next connects (NativeSyncEngine.swift:174-185; NativeSyncReviewSections.swift:57); no post-removal footer
- missing: Devices and recovery kit are shown only when sync is on (backup stays) (Sources/VeyrandiUI/Sync/NativeSyncSettings.swift:31-32, 120-131)

### SE-13 Sync state on each root — PARTIAL
- done: every root gets one sync line (needs review, offline with waiting count, storage full, signed out, removed) with Details to the sync page; no amounts; per-space engine counts its own queue (Sources/VeyrandiUI/Chrome/RootChrome.swift:88; Sources/VeyrandiUI/Sync/NativeSharingPresentation.swift:166-219; Sources/VeyrandiApplication/Sync/NativeSyncBanner.swift:3-21)
- missing: line sits at the bottom safe-area inset, not at the top of the lead (RootChrome.swift:88); conflict uses "Details", not "Review"; no "Offline · Changes sync when the connection returns" when nothing waits (NativeSyncBanner.swift:18)

### SE-14 Background sync — DONE
- done: silent CloudKit push and BGAppRefresh run sync for every enabled book; Low Power Mode skips the run (App/SystemSurfaces/SystemSurfaceLinkInbox.swift:58-68; App/NativeBackgroundSync.swift:8-40; App/VeyrandiApp.swift:49; Sources/VeyrandiIntegrations/Sync/CloudKitSyncTransport+Changes.swift:15; App/Info.plist:16-26)

### SE-15 Automatic backup — DONE
- done: "Backup" group with "Encrypted backup" and the last backup date ("No backup yet" before), "Automatic backup" off by default with "Every night at 03:00" / "Off", Back up now, failure note (Sources/VeyrandiUI/Data/NativeAutomaticBackupSection.swift:16-70; Sources/VeyrandiApplication/Data/NativeAutomaticBackup.swift:5-9, 33-52, 77-84)
- done: BGProcessing task at the next 03:00 runs it when due (App/NativeAutomaticBackupComposition.swift:77-99)
- note: wording differs slightly: "Off" instead of "Off · would run every night at 03:00"; a date instead of "Backed up just now" (NativeAutomaticBackupSection.swift:24, 35)

### SE-16 Replace-current restore — DONE
- done: restore goes to a new space by default; "Replace {space}" toggle only for the owner of a restored space keeps the current records as "{name} · Recovery copy" after the accepted restore (Sources/VeyrandiUI/Data/NativeRestoreChoices.swift:45-56, 87-108; Sources/VeyrandiUI/Data/NativeDataRestoreSession.swift:32-34, 138-148)
- done: authenticated encrypted backup with attachment checksums fails before change; staging with rollback; unknown outcome resolves the original (Sources/VeyrandiApplication/Data/NativeBackupProtection.swift:7, 52-66; Sources/VeyrandiApplication/Data/NativeDataAttachmentArchive.swift:22; Sources/VeyrandiPersistence/Data/NativeRestoreStagingReservation.swift; Sources/VeyrandiUI/Data/NativeDataRestoreReview.swift:24-26)
- note: the ask is the toggle plus the restore review, no separate confirm dialog; a failed recovery rename is ignored silently (`try?`, NativeDataRestoreSession.swift:142-144)

### SE-19 User-owned file sync (F-115, Planned) — PARTIAL
- done: Sync and backup > File sync: choose a Files folder (any provider), fixed named encrypted file "Veyrandi.veyrandisync", Upload now with coordinated write and read-back check, code kept in device-only Keychain and shown on request (Sources/VeyrandiUI/Data/NativeAutomaticBackupSection.swift:52; Sources/VeyrandiUI/Data/NativeFileSyncPage.swift:39-134; Sources/VeyrandiApplication/Data/NativeFileSync.swift:17-48; Sources/VeyrandiUI/Data/NativeFileSyncSession.swift:9-11, 71)
- done: missing or changed file keeps local data; a conflict offers Replace (explicit) or restore into a new space; no routine upload overwrites a changed file (NativeFileSync.swift:20-37; NativeFileSyncPage.swift:87-105; Sources/VeyrandiUI/Data/NativeRestoreChoices.swift:58-66)
- missing: named storage account and a contents/recipient/key disclosure before first upload (only a one-line footer, NativeFileSyncPage.swift:64-67); separate device authorization and a deduplicated per-device receipt (state is one digest and date, NativeFileSync.swift:47); no handling for expired/revoked access or key loss beyond a generic write failure

### SE-27 Setup flow — DONE
- done: first run opens the isolated example with a top banner "Start with my data" (answers the open question: yes) (App/NativeFirstLaunchView.swift:9, 52-54, 86-91, 240)
- done: Currency step with common EUR, GEL, RUB, USD then A to Z, nothing selected, docked Continue with "Choose a currency." reason (Sources/VeyrandiUI/Entry/NativeSetupView.swift:19, 71-98, 101-118, 209-227)
- done: account step with name, type, currency, dated balance label, docked "Create account" off while saving with its reason; failure keeps the entries and offers recovery for an unknown outcome (NativeSetupView.swift:127-200, 231-240)
- note: two full-screen steps (currency; account with opening balance), not three; DESIGN spec 12 names the three inputs, not three screens (docs/design/spec/12-setup-spaces-and-privacy.md:5-12)

### SE-30 More menu commands per root — PARTIAL
- done: Hide/Show amounts first on every root; outside Personal one "Members and space settings" item (Sources/VeyrandiUI/Chrome/MoreMenu.swift:92-104, 31-37)
- done: Overview Customize Overview; Transactions Select, Filters, Import statement, Export these records, Calendar, Trash; Planning Month calendar, Set a budget/New budget, Add subscription, Plans, New purchase, New expense or event; Capital Add account, Reorder accounts, Save snapshot; Analytics Compare periods, Categories report (MoreMenu.swift:47-75, 105-130; Sources/VeyrandiUI/Chrome/NativeRootMenus.swift:40-57, 86-96; Sources/VeyrandiUI/Planning/NativePlanningMenu.swift:28-35)
- missing: Analytics "Export report" with scope "This report" (searched: "Export report", "This report" in Sources/VeyrandiUI); Planning "Edit budget" when a budget exists (it says "New budget", NativePlanningMenu.swift:28)
- missing: Capital "Snapshots" and "Valuation basis" are not More items (only the lead info button and page sections, Sources/VeyrandiUI/Capital/NativeCapitalLead.swift:91, 159; Sources/VeyrandiUI/Capital/NativeCapitalSnapshots.swift:30); Members and Space settings are one item, not two

### SE-37 Author of a shared record — PARTIAL
- done: record page shows "Added by" {member} in a shared book when another member added it, resolved from the sync device-to-participant map; a private book shows nothing (Sources/VeyrandiUI/Sync/NativeSharingPresentation.swift:127-164; Sources/VeyrandiUI/Finance/NativeTransactionDetail.swift:59)
- missing: author at the end of each list row ("... · Anna" / "You") (searched: author, sharing, member in Sources/VeyrandiUI/Finance/NativeTransactionRow.swift); own records show no "You" (NativeSharingPresentation.swift:161)
- missing: "Added by" sits in the summary section, not in the Source and dates group; RU text is «Добавил(а)», not «Автор» (NativeTransactionDetail.swift:56-59; Sources/VeyrandiUI/Resources/*.xcstrings "Added by")

### SE-38 Local storage full — DONE
- done: ENOSPC / out-of-space / SQLITE_FULL detection through nested errors (Sources/VeyrandiApplication/Data/NativeStorageFull.swift:4-23); ledger session flags it on a failed save (Sources/VeyrandiUI/Finance/NativeLedgerSession.swift:27, 105, 157)
- done: entry keeps values and says "Nothing was saved; your entry is kept. Free space, then save."; Save stays the retry (Sources/VeyrandiUI/Entry/NativeEntrySession.swift:189-197; Sources/VeyrandiUI/Entry/NativeEntryStatusSections.swift:43-44)
- done: sync queues only accepted journal operations, so drafts and edit calculations queue no upload (Sources/VeyrandiApplication/Sync/NativeSyncEngine.swift:120-127)
- note: the storage-full text was found only in the entry form; other forms not checked

### SE-7 Automation features F-223 to F-237 — PARTIAL
- done: App Intents Record expense/income/transfer (foreground, open an unsaved draft for review; two identical requests stay two), Wallet payment, Capture a bank message, Find, Budget left, Category spending, Subscription count, Upcoming due, Check purchase, Export records, token actions (App/SystemSurfaces/Intents/RecordEntryIntents.swift:120-210; Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift:17-20; App/Purchases/CheckPurchaseIntent.swift:9-15; App/SystemSurfaces/Intents/PersonalAPIIntents.swift:114-119)
- done: hub page lists the real actions; lock closes record actions; hidden mode strips amounts from the intent catalog (F-232 mask) (Sources/VeyrandiUI/Automation/NativeShortcutsHub.swift:7-66; Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift:3-16, 49)
- missing: F-224 guided profiles with validator, active/paused/archive/Trash states and invocation health; F-227 checkpoints and templates; F-228 imported inactive profiles; F-229 named shortcut launcher; F-233 intelligent workflow; F-234 time/NFC/location/app/keyboard templates; F-236 report/fact output with disclosure preview; F-237 Run/Edit URL. Core types AutomationProfile, ActionBinding, ReviewCheckpoint, AutomationOutcome have no use outside Core (Sources/VeyrandiCore/Domain/Integration/AutomationRecords.swift:38-159; searched: Sources/VeyrandiUI, Sources/VeyrandiApplication, App)
- missing: F-231 undo to Trash and F-235 plan funding/contribution/payment-matching actions (searched: intent list above)
- note: unattended delivery (F-236) needs a supported user connection (docs/product-decisions.md:211-212); not deferred by the 2026-11-11 row (docs/product-decisions.md:81)
