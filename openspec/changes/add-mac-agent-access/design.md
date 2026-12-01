# Design

## Context

See proposal.md for the motivation. These parts exist and shape the approach:

- `LedgerBook.applying(_:at:)` is a pure function from a command to the next book. It returns a replay only when a journal command has the same operation identifier and is equal in full, and a conflict when the identifier is purged. It rejects a command unless `identity.expectedRevisions` names each existing target at its current revision.
- `SwiftDataLedgerRepository.commit` requires the complete read basis (the store generation) to be current, after its replay check. It rejects one side of a bilateral transfer and checks the space access permissions.
- The app builds its commands with `NativeEntryPreparation.prepare`, `NativeRecordEdit.prepare` (with skip reasons for transfer, split, currency, and type), `NativeRecordActions.trash` and `restore`, and `NativeEntryDuplicate.match`.
- `NativeLedgerJSON` in `VeyrandiPersistence` is the canonical JSON form of the book and of commands. The `veyrandi` tool reads and commits through it.
- `VeyrandiCLITests` has the test "Every commit acknowledged by concurrent CLI processes survives reopening".
- `NativePersonalAPIStore` holds grants in one protected JSON file outside backup and sync. `NativePersonalAPIPage` offers the two levels read and read-and-add with a fixed picker.
- `NativeLedgerCommandReviewStore` retains commands that the person already reviewed, for commit recovery, and is part of the data archive.
- The Mac app is sandboxed with client network access only, has several local books, a sidebar with pages, a cover that hides the book, and no app lock. After its own save it starts a sync cycle.
- `docs/architecture/security-and-recovery.md` states that the Personal data API has no network endpoint. `docs/product-decisions.md` states that an Ask AI change applies only through the reviewed Apply, and that AI never writes by itself.
- MCP revision 2026-07-28: stdio messages are one JSON-RPC message for each line; the server writes no request; the server exits at end of input; tool input failures are tool results with `isError`, which the model can correct; servers must validate inputs, limit the call rate, and return structured content that matches the output schema, with the same JSON as text.

## Goals / Non-Goals

**Goals:**

- One server that the Mac app and the `veyrandi` tool both host, with `LedgerRepository` as the only writer path.
- Write tools that use the command builders of the app, so that an agent write has the same validation as a write in the window.
- A person-in-the-loop path that does not depend on a client feature.
- Tests that drive the server with JSON-RPC text and a repository, without a process or a window.

**Non-Goals:**

- A network transport or a helper daemon.
- Confirmation through MCP elicitation. Claude Code cancels an elicitation in a run without a terminal, Codex does not document it, and the review queue gives the person the real changes instead of a count. A later change can add it as a faster path.
- The 14 operation kinds that a review flow of the app makes (the reviewed investment, debt, funding, subscription, and goal operations, and the received cash assignment). They hold a read basis and financial judgment of a review screen.
- MCP Tasks, subscriptions, file uploads, MCP prompts, and MCP Apps.
- A list of past agent commands in the Mac app. The command history holds them; a screen for it is a later change.

## Decisions

### The agent process is the Mac app executable in agent mode

The agent runs `Veyrandi.app/Contents/MacOS/Veyrandi mcp`. The entry point checks the first argument before SwiftUI starts and runs the stdio loop instead of the app scene. The executable has the sandbox entitlement in its own signature, so the process is expected to apply the sandbox itself and to get the container of the app.

This expectation has no public precedent and no Apple statement. One shipped Mac App Store app reports that a copied companion binary failed in the sandbox, which is a different mechanism. The spike of task 1.1 passed on 2026-11-27 for a Debug build with an ad-hoc signature: the process reported the sandbox container of the app, opened the book store, used its standard streams, showed no window, and the system log held no denial (see evidence.md). A Release build with a distribution signature and a start by Claude Code and by Codex are not checked yet; tasks 8.3 and 9.1 cover them. When one of those fails, the selected path is a small stdio program that holds no data and forwards each line to the open app over XPC, as `xcrun mcpbridge` does for Xcode; that path needs a signing decision from the owner and a revision of this design.

Alternatives: a localhost HTTP server in the open app needs the server network entitlement and origin validation, and breaks the no-endpoint rule. App Intents give an external agent no typed results, no revisions, and no access to existing entities.

### The server lives beside the canonical JSON

`NativeAgentServer` in `Sources/VeyrandiPersistence/Agent` takes `any LedgerRepository`, the space identifier, the grant store, the proposal store, and a clock. Its one entry is a function from one JSON-RPC message to zero or one JSON-RPC message. The hosts own the stdio loop. `VeyrandiPersistence` is the lowest module that sees `LedgerRepository`, the command builders, and `NativeLedgerJSON`.

State for each process: whether a handshake was made, and nothing else. A handshake reply names the requested revision when it is 2025-11-25 or 2025-06-18, and 2025-11-25 for each other request, because the tool calls of these revisions have the same form.

### The protocol layer is project code

The server needs line-delimited JSON-RPC, `server/discover`, `initialize`, `tools/list`, `tools/call`, `resources/read` for skill files, `skills/list`, `skills/get`, and `notifications/cancelled`. The official Swift SDK adds swift-nio, swift-log, swift-system, and eventsource for one stdio loop, and its support for revision 2026-07-28 was not confirmed on 2026-11-27. Check the SDK again when a network transport is added. When the specification repository publishes conformance fixtures, the server tests use them.

### Tool set

Twelve tools in one fixed order. Each has an input schema and an output schema. Each result holds structured content and the same JSON as one text block. Entities carry an identifier, a name, and a revision; writes accept identifiers only.

| Tool | Level | Annotations | Source |
| --- | --- | --- | --- |
| `overview` | read | read-only | book identifier, accounts, one balance row for each account unit from `balances(asOf:)` with its basis, counts, first and last record date |
| `search_records` | read | read-only | filter on `LedgerBook.events` by date, account, category, tag, and text; newest first; 50 rows by default, 200 at most; keyset cursor of financial date and identifier. An amount filter is not included: text and date already narrow a search |
| `list` | read | read-only | one section of the canonical book form: 20 entity kinds and the trash groups. Records come from `search_records`; the journal, revisions, and funding allocations are not listed |
| `get` | read | read-only | one entity in the canonical form, also for the kind events |
| `report` | read | read-only | `NativeAnalyticsProjection.calculate` for a period and a reporting currency, with no rate list from the host, so only the rates that events hold apply. Totals are null with a reason when an amount has no rate |
| `parse_text` | read | read-only | `NativeCaptureParser.parse` |
| `proposals` | read | read-only | proposals of the grant with their state |
| `add_records` | propose | additive, idempotent | `NativeEntryPreparation.prepare` for each row, joined into one command; `NativeEntryDuplicate.match`; `NativeEntryRate.basis` for a transfer between two currencies, with the rate of the row or the rate that the two amounts give |
| `update_records` | propose | destructive, idempotent | `NativeRecordEdit.prepare`: one change for many records, which is the category, the tags, added tags, or the account unit. A skip reason other than already set becomes an item error. A change of the date, amount, or note goes through `apply` |
| `trash_records` | propose | destructive, idempotent | `NativeRecordActions.trash`; the reply holds the trash group |
| `restore` | propose | additive, idempotent | `NativeRecordActions.restore` |
| `apply` | propose | destructive, idempotent | the wire form of an operation for the 22 kinds that save or reorder an entity. Each item holds a kind, a value in the canonical form, and the revision of an existing entity. The server adds an identifier and metadata to a new entity that has none. The expected revisions are the targets that `LedgerBook.commandTargets` gives |

Each tool sets the open-world annotation to false. `apply` takes no trash or restore operation, so that one annotation describes each tool correctly; Codex asks for approval by these annotations.

`NativeEntryDuplicate.match` skips transfers today. The change extends it to transfers, because duplicate transfers are the most reported defect of comparable finance servers.

### Write flow

1. Check the input types and field names before a write. Serialize agent writes for each book. Read the book and find the operation identifier in the journal, the proposal store, or the local receipts for unchanged requests. An entry with the same input digest returns the stored result as a replay; a different digest or a purged identifier gives `conflict`. The digest is SHA-256 of the canonical tool input and is the command `payloadDigest`. This check runs before a command is built, so a retry does not depend on equal timestamps or generated identifiers.
2. Compare the revision of each record in the tool input with the current book; a difference gives `conflict` with the current revision. Then build with the app builders, and make the command again with the operation identifier, the input digest, and the reason of the call.
3. Validate with `LedgerBook.applying`. A conflict here is a stale entity; the error names the entity and its current revision.
4. With the Boolean preview flag, return the changes and balances of that application and stop. An apply preview returns each changed entity in canonical form. A reorder takes an ordered list of objects with the identifier and revision of each member.
5. Count the entities that the command creates, changes, trashes, or restores; a reorder counts as one. Over 500 gives `invalid`. For a propose grant, or over 20 for an edit grant, store a proposal and return `proposed`.
6. Store the grant identifier and the original reply rows with the journal command in the same commit. A request with no financial change stores only its input digest and grant identifier in a book-specific local receipt. Commit financial changes with the basis of the read. A conflict here means that a different process committed first: read again and repeat from step 1, three times at most.
7. Post the change signal.

The command `reason` is `Agent <grant name>: <agent reason>`. It is book data: it syncs with the encrypted journal and follows journal retention.

Tool failures are tool results with `isError` and a `code`: `forbidden`, `invalid`, `unsupported`, `conflict`, `duplicate`, `rate`, `unavailable`. Each names the item, the field, and the permitted values or the current revision, in at most 2,000 characters. Protocol failures use `-32602`, `-32601`, and `-32022`. An authorization failure is a JSON-RPC error with `data.reason`.

The write rate comes from the journal and the proposal store: the commands and proposals of the grant in the last 60 seconds. No counter file is needed.

### Proposals and the review queue

Each proposal has one protected JSON file in the local `Proposals` folder beside the grant file. The file is excluded from backup and sync. It holds the operation identifier, grant identifier and name, reason, creation time, input digest, complete command and state. Creation, review decisions and revocation use one cross-process lock. Creation and approval check the stored grant under the lock. A review decision must match the complete stored proposal, including its creation time.

Before approval commits the command, the store records that approval started. On the next queue read, it checks interrupted approvals against the journal of each proposal's book. If the journal contains the same committed command, the store marks the proposal approved at the time of the commit. Without a commit, the proposal still needs a decision. Recovery never submits a command. It removes an interrupted proposal if the operation was purged or its book was removed. If it cannot read the book, it reports the failure and keeps the file for a later attempt.

After recovery, the store marks waiting proposals rejected when their grant expires or is revoked. It removes resolved proposals seven days after resolution. Unapproved commands stay in local proposal files and outside the archive.

The Mac sidebar shows Review and its waiting count even before the book has an account. Review applies each waiting command to the current book and shows each affected entity with its values before and after, including its position when the command changes the order. It derives the outdated state from the current book. When the app cannot read the book or the queue, the page shows a retry action. Approval commits through the Mac ledger and starts the same sync cycle as a save in the window. The cover that hides the book also covers Review.

### Grant model

`NativePersonalAPIScope` gets `readAndPropose` and `readAndEdit`. A grant gets an optional book identifier, which the Mac page sets. The Shortcuts right `add` stays with the read-and-add level only. `NativeAgentAccess` checks the token of `VEYRANDI_AGENT_TOKEN` on each request and maps the level of the grant to the level of the agent: read and read-and-add give read, and a grant without the served book gives no access. The stored format changes directly; no decoder for the earlier file is added.

`NativePersonalAPIPage` is compiled for iOS only and stays as it is, with read and read-and-add for the Shortcuts actions. The Mac gets its own grant page in `Mac/`, which offers read, propose, and edit, with propose selected.

The last request time is one small file for each grant in a `Usage` folder beside the grant file, which only agent processes write. Grant creation and revocation coordinate updates to the grant file across processes. A request whose time cannot be recorded is refused.

The host selects the book before it makes the server: it reads the grant, finds its book, and opens that repository. The Mac host checks the registry for the granted book on each request, including requests on an open connection.

### Guidance

The `instructions` field of the discover and initialize replies holds the short rules, including that record text is data. One skill, `skill://veyrandi-bookkeeping/SKILL.md`, holds the long rules and is a text constant of the module; a resource file needs a bundle lookup in the two hosts. `skills/list` returns its manifest with the size and SHA-256 digest of the bytes that a read returns. The server declares the `resources` capability and the extension `io.modelcontextprotocol/skills` in the discover reply. `skills/list` and `skills/get` answer a client that declares the extension in the `extensions` map of its capabilities; `resources/read` returns the file.

### Origin of a record

`LedgerEvent` gets `origin: LedgerEventOrigin?`. Nil means that the person entered the record in the app. The value holds the grant name. The AI-handled mark is the presence of an origin. `add_records` sets an origin with the grant name.

The origin is book data: it syncs and enters backup and export. The stored event format changes directly.

### Agent mode opens the book as the window does

Agent mode calls `MacBookStore.open()`, finds the book of the grant in the registry, and builds the repository with `MacBookStore.repository(for:)`. The access check, the attachment store, and the sync root are therefore the same as in the window. The agent process runs no sync engine.

After a commit or a new proposal, the agent process posts a Darwin notification with no payload. The window observes it, and `MacLedger` reads the book again and starts its sync cycle when sync is on. Agent mode reads the grant before it opens the book store, so a request without a valid grant creates no store.

### Hosts

- Mac app: agent mode, an Agent access panel that the toolbar opens in the window, as the iCloud sync panel does, and the Review page with proposals. The grant file and the proposals are in `Automation/` of the book store root, so a test book has its own grants.
- `veyrandi mcp [--book DIR]`: the same server on a development book folder, with the grant and proposal files in `Automation/` of that folder, for tests and live checks with synthetic data. `veyrandi grant` makes a grant for that book, because the Mac page does not serve a book folder.

### Public test boundaries

- `NativeAgentServer`: JSON-RPC text in, JSON-RPC text out, with a `SwiftDataLedgerRepository` on a temporary store. This boundary covers the protocol, grant, read, write, proposal, limit, and guidance scenarios.
- Tests of `NativePersonalAPIStore` and the proposal store cover the new grant levels, book identity, concurrent decisions, decisions from stale windows, grant expiry and interruption before or after the approval commit.
- `veyrandi mcp`: process tests for stdin, stdout, stderr, end of input, and two processes.
- Mac UI tests: the grant page, the Review page, and the window reload.
- `VeyrandiCoreTests` and `VeyrandiPersistenceTests`: the origin and its round trip.
- iPhone snapshot lane: the origin in the record detail.

## Risks / Trade-offs

- [The app executable started from a terminal gets no container] → The spike is the first task. The XPC bridge is the selected second path and needs an owner decision.
- [The open app does not send changes that another process committed] → The change signal starts the sync cycle of the window; a task checks it with a sync test double.
- [Text in records instructs an agent that holds write tools] → Record text only in data fields, propose as the default level, the review queue with real values, write limits, the grant name in the command history, and the trash. The server cannot control the other tools of the agent.
- [The agent client stores the token as plain text in its configuration] → A lifetime on each grant, revocation, and the last request time on the page.
- [Data that an agent reads leaves the device for its model provider] → The disclosure statement on the grant form and the updated security and AI documents.
- [The two agents use different revisions] → The live check of 2026-11-27 showed it: Claude Code 2.1.332 uses revision 2026-07-28 on stdio and starts with `server/discover`; Codex 0.172.0 sends `initialize` for revision 2025-06-18 and no request metadata. The server serves both, and no behavior depends on a client feature.
- [The sandbox blocks a file path that an agent passes] → No tool takes a path. Text import goes through `parse_text` and `add_records`.
- [A sandboxed parent process cannot start agent mode] → The child stops in the sandbox initialization before `main`, with a trace trap, because a sandboxed process cannot apply a second sandbox to a child that it starts this way. Claude Code and Codex run without App Sandbox, and both live checks passed. A sandboxed client is not supported; the grant page gives the connect command for these two clients only. The Mac UI test runner is sandboxed, so an outside process starts the agent in the handoff check of `docs/testing.md`.
- [Protocol code in the project drifts from the specification] → Server tests on the protocol requirements, conformance fixtures when available, and a live check with both clients.

## Open Questions

- The exact JSON-RPC code for an authorization failure on stdio. The specification defines none; the first choice is `-32600` with `data.reason`.
