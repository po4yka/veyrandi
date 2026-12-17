# 0008. Decisions in Automation

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Personal data API

- A token is shown once and the file keeps only its SHA-256 digest. A grant gives no bank authority and reaches only the open book of this device. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)
- An unreadable grants file gives no grants, so no token of it is accepted. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)
- An existing file that cannot be read or decoded throws. A change never replaces it with a shorter list. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)
- Each active record gives one row per account movement. The category is that of the part that moved the money, and a split part names each of its categories. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)
- Grants are device data, not book data, so no backup or sync holds them. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)
- A grant that the Mac makes holds one book. A grant without a book, such as a Shortcuts grant, gives an agent no access. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)
- The time of the last request is one file for each grant beside the grant file. The agent process writes only that file, so it cannot write an old grant list over a revocation. (`Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift`)

### VeyrandiPersistence and VeyrandiMCP: Agent access

- Each request checks the token again, so a revocation or an expiry ends the access at the next request. A request whose time cannot be recorded is refused, because the person reads that time to see the use of a grant. (`Sources/VeyrandiPersistence/Agent/NativeAgentAccess.swift`)
- The read-and-add level of Shortcuts gives an agent the read level only. An agent writes under the propose or edit level. (`Sources/VeyrandiPersistence/Agent/NativeAgentAccess.swift`)
- The Mac app and CLI use the official Swift MCP SDK through an in-memory transport. The host checks each request before the SDK can handle it. An SDK session can outlive a grant. The host reads one line at a time because the SDK standard input transport can queue more requests while a write waits. (`Sources/VeyrandiMCP/NativeAgentServer.swift`)
- The server handles one request to its end before it reads the next line, so a cancel notification changes nothing. A message with no method and with a result or an error is a client response and gets no reply. (`Sources/VeyrandiMCP/NativeAgentServer.swift`)
- A request with the revision in its metadata is on the stateless revision. A request without it is valid only after an initialize request of the same process. (`Sources/VeyrandiMCP/NativeAgentServer.swift`)
- A tool failure is a result with an error mark and no structured content, so that the model can correct its call and no failure breaks the output schema. An unknown tool name is a protocol error. (`Sources/VeyrandiMCP/NativeAgentServer.swift`)
- `list` and `get` encode the whole book in the canonical form for each call and take one section. This keeps one form for the agent and the command line. Encode one section only when a large book makes these calls slow. (`Sources/VeyrandiPersistence/Agent/NativeAgentReadTools.swift`)
- A search orders records by financial date, newest first, then by identifier, and its cursor holds that pair. A cursor therefore stays valid when the book changes. (`Sources/VeyrandiPersistence/Agent/NativeAgentRecords.swift`)
- `report` uses the analytics calculation of the app with no rate list, because the Mac has no rate source. It gives null for a total that has an amount without a rate, and for a category total when any category is incomplete. (`Sources/VeyrandiPersistence/Agent/NativeAgentReportTools.swift`)
- An error message names the field or the identifier that the agent sent and never a value from the book. (`Sources/VeyrandiPersistence/Agent/NativeAgentReadTools.swift`)
- The bookkeeping skill is a text constant of the module and not a resource file, so that the command-line host and the sandboxed Mac app need no resource bundle. The server makes the SKILL.md text from the name, the description, and the body, and calculates the size and the digest from the same bytes that a read returns. (`Sources/VeyrandiPersistence/Agent/NativeAgentSkill.swift`)
- The server declares resources on all three revisions. It declares the Skills extension only on the stateless revision. `skills/list` and `skills/get` answer a client that declares the extension in its capabilities; a different client gets the method-not-found error and uses the instructions. The Skills extension pages (read on 2026-12-01) define no client declaration, so the server reads the general `extensions` map of the client capabilities. A read of the skill file needs no declaration, because the resources capability is not an extension. (`Sources/VeyrandiMCP/NativeAgentServer.swift`)
- The instructions hold the short rules for each call and one pointer to the skill. The skill holds the procedure and the cases, and does not repeat the input fields that the tool list gives. (`Sources/VeyrandiPersistence/Agent/NativeAgentGuidance.swift`)
- A write checks the journal, local unchanged receipts, and proposals for its operation identifier before it builds a command. It checks the grant identifier and input digest. The journal stores the original response rows in the same commit as the command. The app builders put the time into their own digest, so a rebuilt command of a retry would not equal the first one. (`Sources/VeyrandiPersistence/Agent/NativeAgentWrite.swift`)
- The server compares the revision that the agent sent with the current revision before it calls a builder, because the builders take the expected revisions from the current book. (`Sources/VeyrandiPersistence/Agent/NativeAgentRecordWrites.swift`)
- A commit that fails with a conflict after the revisions matched means that a different process committed first. The write reads the book again and repeats, three times at most. (`Sources/VeyrandiPersistence/Agent/NativeAgentWrite.swift`)
- The write rate counts committed commands and proposals for the grant identifier in the last 60 seconds. An approved proposal counts once. (`Sources/VeyrandiPersistence/Agent/NativeAgentWrite.swift`)
- A transfer between two currencies takes the rate of the row, or the rate that the two amounts give at 12 decimals, as the manual rate basis that the entry form makes. (`Sources/VeyrandiPersistence/Agent/NativeAgentEntryRow.swift`)
- The duplicate check compares each row with the book and with the earlier rows of the call. A row that allows its duplicate still counts as an earlier row for the next one. (`Sources/VeyrandiPersistence/Agent/NativeAgentRecordWrites.swift`)
- `add_records` sets the origin of each new record to the name of its grant, on a commit and in a proposal. The record detail of the app shows the name. (`Sources/VeyrandiPersistence/Agent/NativeAgentRecordWrites.swift`)
- `apply` replaces the origin of each event in its input with the name of its grant, so an agent cannot add a record with no origin or with a different name. The book ignores that origin for a record that exists. (`Sources/VeyrandiPersistence/Agent/NativeAgentApply.swift`)
- Each operation identifier has one proposal file. Creation, review decisions and revocation hold the same cross-process lock. Creation and approval check the stored grant under the lock. Approve and Reject compare the complete proposal on screen with the stored proposal, so an old window cannot decide a new proposal that reuses the identifier. (`Sources/VeyrandiPersistence/Agent/NativeAgentProposals.swift`)
- The proposal holds the complete command and the revision of each entity it changes. Approval can proceed after an unrelated edit. A change to a required revision prevents approval. (`Sources/VeyrandiPersistence/Agent/NativeAgentProposals.swift`)
- The store records the start of approval before it commits the command. If the process stops, the next queue read checks the book journal. A matching committed command marks the proposal approved at the time of the commit. An uncommitted proposal still requires a decision. Recovery reads the journal without issuing a command. (`Sources/VeyrandiPersistence/Agent/NativeAgentProposals.swift`)
- Queue reads recover interrupted approvals before they reject waiting proposals whose grants expired or were revoked. The store removes resolved proposals after seven days. If the operation was purged or its book was removed, it removes the interrupted proposal. A failure to read the book leaves the proposal available for another recovery attempt. (`Sources/VeyrandiPersistence/Agent/NativeAgentProposals.swift`)
- The local proposal files keep unapproved commands out of the archive and the store of reviewed commands. (`Sources/VeyrandiPersistence/Agent/NativeAgentProposals.swift`)
- Review applies each waiting proposal to the current book with `LedgerBook.applying`. If the book cannot accept the command as a new change, Review shows it as outdated and offers Reject. If the app cannot read the book or the queue, Review shows a retry action. (`Sources/VeyrandiPersistence/Agent/NativeAgentReview.swift`, `Mac/MacAgentReviewView.swift`)
- Review identifies changes by entity kind and identifier. It shows each record's date, note, accounts, exact amounts, categories and tags, and the changed fields of its canonical form. It shows the changed canonical fields of other entities and the positions of reordered items. (`Sources/VeyrandiPersistence/Agent/NativeAgentReview.swift`)
- The Mac ledger takes the read of the approval commit and then starts its sync cycle, as after a save in the window. The Approve action has no Return shortcut: several proposals show the action at one time, and a key press must not approve a financial change. (`Mac/MacLedger.swift`, `Mac/MacAgentReviewView.swift`)
- The Mac window has no action that creates a book, so a Debug build adds a second book to an isolated test store when the test sets `VEYRANDI_MAC_TEST_SECOND_BOOK`. The UI test then selects a book with the picker of the sync panel, as a person with a joined book does. The agent process does not get that variable. (`Mac/MacBookStore.swift`)
- `apply` takes the revision of an existing entity as its own field, because the canonical forms hold their metadata at different depths. A new entity gets an identifier and metadata from the server when it has none. (`Sources/VeyrandiPersistence/Agent/NativeAgentApply.swift`)
- `apply` refuses trash and restore operations, so that the destructive annotation of each write tool is correct, and refuses the operations that hold a read basis of a review screen. (`Sources/VeyrandiPersistence/Agent/NativeAgentApply.swift`)
- The tool list holds only the tools of the grant level, and a call checks the level again. The effect of a tool gives its annotations, so one tool cannot be both additive and destructive. (`Sources/VeyrandiPersistence/Agent/NativeAgentTool.swift`)

### VeyrandiApplication: Shortcuts automation

- The catalog holds no credential and no ledger authority. Hidden mode removes every amount before the host app writes it. (`Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift`)
- totals is empty when amounts are hidden or the catalog is truncated. A partial total is no total. (`Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift`)
- A due item before today is no longer due, however old the catalog is. Records stop at the day of the catalog. (`Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift`)
- A due item with no amount or an estimated amount makes the total inexact, so there is no total. A transfer record has no amount by design and does not change the total. (`Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift`)
- A record with detailed components has no single signed amount in the catalog. The coverage is partial. (`Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift`)
- A Shortcuts run can fill a required amount with a default in the device currency. The action asks for the amount again instead of ending. (`Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift`)
- NativeAutomationEntryRequest holds stable identifiers only and is no financial write. The host app turns it into an unsaved draft, and the shared ledger path saves it after review. (`Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift`)
- Two requests with the same values are two requests, because the person sent the action twice. The id is the identity. (`Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift`)
- A name never replaces a missing identifier when validate checks the request. (`Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift`)
- draft(in:locale:) checks the current book again, because the catalog can be older than the ledger. (`Sources/VeyrandiApplication/Automation/NativeAutomationEntryRequest.swift`)
- The request file has complete protection, so it cannot be read while the device is locked. A request stays until the host saves its draft. (`Sources/VeyrandiPersistence/Store/NativeAutomationRequestStore.swift`)
- An unreadable file gives no requests, because a request that cannot be read cannot be reviewed. (`Sources/VeyrandiPersistence/Store/NativeAutomationRequestStore.swift`)
- A file that exists but cannot be read stops the change. A write would replace the waiting requests with the new list. (`Sources/VeyrandiPersistence/Store/NativeAutomationRequestStore.swift`)

### VeyrandiUI: First-release scope

- Read connections to banks are not in the first release, so the page has no account row. (`Sources/VeyrandiUI/Automation/NativeConnectionsPage.swift`)

### VeyrandiUI: Personal API

- A token shows once after it is made. Revoke ends it at once. (`Sources/VeyrandiUI/Automation/NativePersonalAPIPage.swift`)

### VeyrandiUI: Shortcuts

- The system owns installed shortcuts and their runs. The page therefore shows no install state and no run history. (`Sources/VeyrandiUI/Automation/NativeShortcutsHub.swift`)

### VeyrandiUI: Spreadsheet export

- Forget folder ends the access. Files that were delivered stay in the folder, under the control of its provider. (`Sources/VeyrandiUI/Automation/NativeSpreadsheetPage.swift`)
- The folder belongs to the device. A delivery belongs to one space. (`Sources/VeyrandiUI/Automation/NativeSpreadsheetPage.swift`)
