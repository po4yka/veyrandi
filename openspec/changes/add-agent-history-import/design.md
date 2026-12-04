# Design

## Context

See proposal.md for the motivation. This change builds on `add-mac-agent-access`. Its design.md owns the agent server, the tool catalog mechanism, the write flow, the proposal store and the review queue, the grant model, the guidance mechanism, the agent mode of the Mac app, the hosts, and the protocol limits. This design refers to those sections by name and does not repeat them.

These parts of `add-mac-agent-access` exist on main and this change uses them:

- `LedgerEvent.origin` is a `LedgerEventOrigin?` that today holds the grant name only (`agent`, at most 60 characters). `add_records` sets it, and the record detail shows it.
- `NativeAgentServer` with the grant, read, write, proposal, and review flow, and `NativeAgentTool` for the tool catalog.
- `NativeEntryDuplicate.match`, which now also checks transfers.
- The skill mechanism: `NativeAgentSkill` and the `skills/list` and `skills/get` requests, with the bookkeeping skill as the first skill.
- The Review page of the Mac app and the proposal store.

These parts exist and shape the approach:

- `docs/product-decisions.md` states that opening balances anchor the balance and older history is not counted twice, and that import can apply a selected valid subset.
- `LedgerBalance.asOf` counts an event only from the opening date of its account unit. The ledger accepts an event before that date, and `FinancialReportEngine` counts it in its period. So a record before the opening already feeds analytics and changes no balance.
- `Sources/VeyrandiApplication/Import` is a complete file import: readers for delimited text, OFX, QIF, XLS, and XLSX; `NativeImportRow` with states for ready, excluded, duplicate, possible duplicate, and failed with issues; planned accounts and categories; `NativeImportEvaluation`; `NativeImportCommand`, which gives each event an identifier from the file digest and the row and sets `bankImportRow`, the duplicate key that the book enforces; and `NativeImportUndo`. `Sources/VeyrandiUI/Import` holds its review screens. A row is an expense or an income; it has no transfer.
- The origin of `LedgerEvent` holds the grant name only. Its only import mark besides the origin is `bankImportRow`. The `SourceEvidence` and `ImportBatch` models of `VeyrandiCore` are not stored by any store.
- `CapitalSnapshot` holds a date, a currency, assets, liabilities, net worth, and an origin with the cases month end and saved. An event annotation can exclude an event from reports.

## Goals / Non-Goals

**Goals:**

- Earlier history that gives analytics its past periods and changes no balance.
- Agent rows that go through the same evaluation as a file import, so the app checks them in the same way.
- A person who reviews each import on the Mac before any row counts.
- A mark on each analytics value that uses imported history, and one action that removes an import.

**Non-Goals:**

- Reading of statement files or messages by the app for the agent, historical exchange rates, detection of repeating payments in history, and import review on iPhone or iPad.
- A history that moves the opening balance of an account.

## Decisions

### History is the period before the opening

History import accepts a row only before the opening date of its account. The existing balance rule then keeps each balance exact with no engine change, and the existing report engine counts the rows. The setup order follows from this: the person saves the accounts with their balances of today, and the agent brings everything before that day. The owner confirmed this boundary on 2026-11-27.

Alternatives: a second store of historical entries beside the ledger keeps history away from each engine, but then each report merges two sources and sync, backup, and export need a second path. An import that moves the opening back gives past balances, but it needs complete data and puts AI-handled amounts under the balance of today.

A row on or after the opening is not history. The agent adds it with `add_records`, where it changes the balance and passes the duplicate check and the review queue.

### Origin of an import row

`LedgerEvent` already has `origin: LedgerEventOrigin?`, and nil means that the person entered the record in the app (see the section "Origin of a record" of `add-mac-agent-access`). This change extends the value with the fields of an import row: the import identifier, the source kind (statement, message, receipt, other), the source label of at most 60 characters, the quote of at most 200 characters, and the set of inferred fields (category, counterparty, kind, date). The AI-handled mark stays the presence of an origin. An origin with the grant name only stays valid for `add_records`.

The origin is book data: it syncs and enters backup and export. The stored event format changes directly. The book removes a field from the inferred set when a later command of the person changes the value of that field (the set of categories, the set of counterparties, the set of kinds, or the date), and keeps the rest of the origin. A command of an agent (a command with an agent receipt) keeps the set, because its value is also a guess of a model. The rule sits in the core next to the rule that keeps the origin of the first save, so each edit path of the app follows it with no change: `NativeRecordEdit`, the entry edit, and the payee and note edit. A split into parts of one category is not a category change. The origin folds each run of white space in a quote into one space, so a message or a statement line with line breaks or tabs keeps its quote; an empty quote is no quote.

The `SourceEvidence` models are not used: no store holds them, and a store for a second entity family is more than five fields on the event.

### Import rows reuse the file import

An agent import is a file import whose rows come from the agent. The server maps the rows of one import to one `NativeImportFile`: a sheet with the date, amount, currency, account, second account, category, payee, and note columns, and a source line for each row. The source line holds the origin of the row and its reference. The source label and the reference give `bankImportRow`, so the same source line is unique across imports, and a removed import frees its lines. The import identifier gives the event identifier, so a removed import does not block a new event for the same line. `NativeImportEvaluation` evaluates the file and `NativeImportCommand` builds the events. Planned accounts and categories use the existing plans.

Three extensions of the import types: a transfer row with two account units, the origin on each built event, and the history boundary as a new row issue. A file with source lines is a history file: a row on or after the opening of its account, or of the second account of a transfer, gets the opening issue, and a row of an account with no opening gets it too. A bank file import has no boundary. A one-sided transfer, where the second account is not in the book or in the plan, is an expense or income row with the report exclusion annotation, so that it does not count as spending.

The possible duplicate check of a history file compares the account, date, amount, and kind with the records of the book and with the ready rows of a different source. The name match of the bank file import does not apply, because a message and a statement name one purchase in different words. Rows of a statement source are evaluated before rows of a message source, so the message row becomes the possible duplicate.

The import types do not hold the checks that need the row as the agent sent it. The staging server refuses a transfer row with no second account, names the opening date in the state of a row with the opening issue, and keeps source labels unique in a book, because the source label and the reference are the identity of a line. A transfer is a possible duplicate on both of its accounts, so the statements of the two accounts give one transfer. A planned account gets its archived zero opening on the approval date in the staging task; until then a planned account keeps the opening of the bank file import.

### Import staging

An import is a folder `Automation/Imports/<import-id>` in the app container, protected and outside backup and sync. The agent process writes the declaration of the sources and one row file for each stage call, named by the operation identifier of the call. The app writes one decision file with the state, the excluded rows, and the corrections of the person. No file has two writers.

States: open, submitted, approved, partly added, added, rejected. The app derives "not addable" rows from the current book at review time, as for proposals.

On approval the Mac ledger commits the included rows in commands of at most 500 events, in date order. Event identifiers are deterministic, so the continue action repeats the commands and the book replays the ones it holds. The planned accounts and categories go in the first command.

Removal reuses `NativeImportUndo` by the import identifier of the origin, in trash commands of at most 500 events that share one trash group.

### Capital values of earlier years

`CapitalSnapshotOrigin` gets the case imported. An import row of this kind becomes a `capitalSnapshot` operation on approval. The app does not derive these values from the rows: a statement gives the balance of one account, and only the agent or the person knows whether the accounts of a date are complete. The ledger refuses an imported value on a date that already has a value of any origin, so an import never replaces a saved or month-end value and never adds a second value for one date. The capital history labels the value as imported.

### Analytics over history

`FinancialReportSelection` gets an option that leaves out events with an import origin, and `FinancialReport` states whether its rows hold such events. `NativeAnalyticsInput` carries the option from one analytics preference. The analytics screens of `VeyrandiUI` show the imported-history mark from that statement of the report, in the form of the next section.

The option works on each event. A current record that refers to an imported one, such as a refund of an imported purchase, stays in the report when the option leaves out imported history, and the reverse; a book without the import cannot hold such a reference, so the equality with that book applies only when no current record refers to an imported one. The statement of the report describes its rows: an imported event with no date for the report basis is a gap of the report, not a row, and does not set the statement. The analytics chart gets the option through `NativeOverviewQuery`. The month results of the root screen (`MonthlyReports`) are not analytics and keep all events.

Owner decision (2026-12-04): the preference is for the device, not for each book. Its switch is the last section of the Analytics root and shows only when the book holds imported history. When the preference is off, the lead of Analytics states that it is without imported history, and the "Reports" row of an imported record says "Excluded from analytics".

Reports in one reporting currency need rates for the earlier dates. The app has no historical rates, so a multi-currency period shows its totals for each currency and states the absent rate, as it does today.

### Form of the imported-history mark

**Owner decision (2026-12-04):** the mark is the span form. A column of a period that holds imported records is hollow: an outline in the series color with a faint fill of that color, on its usual track. A mixed period, such as the month of the opening, is hollow too. A thin bracket above each run of hollow columns carries one direct label, "Imported" (RU "Импорт"), in the label color, like the Planned label of DESIGN.md section 5. A compact tile shows the mark only in its chart: the column of the imported period is hollow, and the tile has no word for it. The accessible value of a marked column ends with "imported history" (RU "импортированная история"), and the label of a marked tile ends with "Uses imported history" (RU "Учитывает импортированную историю"). A period with no imported records, and each value when the person excludes imported history, shows no mark. DESIGN.md section 5 holds the rule.

The owner compared three forms with `ios-ui-prototype` on the same data, in English and Russian, light and dark: the Lumen lab case "Analytics: the imported-history mark" (`Sources/VeyrandiUI/DesignSystem/LumenLabHistoryMarkPage.swift`). After the selection the case keeps the span form only, and the owner had the word and glyph forms removed on 2026-12-04; their screenshots stay in `images/`. Launch a Debug build with `-lumen-lab historyMark`, `-lumen-lab-state` with `excluded`, `ru`, or both (comma-separated), and `-lumen-lab-light` or `-lumen-lab-dark`. The data is a 2026 year chart with imported records from January to June and recorded ones from the opening in June, a "Year over year" tile that compares November 2026 with an imported November 2025, and a Week tile with no imported record. The screenshots are in `images/history-mark-*.jpg`.

- Selected, span: the mark is on each value that it describes, the chart gets one word, and the form follows the direct-label rule for a part of a chart. The hollow column differs from the dashed track of a missing value and from the planned stripes.
- Rejected, word: a status word under the scope line ("Imported: Jan – Jun") and in the tile above the figure. It changes no mark, so it does not show which value it describes, and it adds a line of text to each chart and tile.
- Rejected, glyph: a symbol above each imported column and beside the tile figure. A symbol with no word needs learning, and six symbols above a chart are noise.

**Owner decision for task 4.2 (2026-12-04):** a value with no column states the history in words. When the period of a page holds imported records, the line "Includes imported history" (RU "С импортированной историей") in the secondary label color is under the period, on the Analytics lead and on the Cash flow, Categories, and Week-over-week pages. It pairs with the line "Without imported history" of the excluded state. The day chart of the Cash flow page draws the span form: hollow day columns and the bracket "Imported" (RU "Импорт"). A run of hollow columns continues over days with no records and ends at a day with other records. Each run gets a bracket; the label "Imported" is shown once, over the longest run, and stays inside the chart, because a label over each short run would overlap. Only expense and refund rows make a day column hollow, because the column shows net expense. The selected day shows its category parts with no outline; its bracket stays. In hidden mode the chart has no mark. The spectrum and the share strip do not change. The same day chart on Overview has no mark, because Overview always counts imported history. Rejected: a hollow segment in the spectrum and the share strip (a part of a share has no period, so the mark would not say which records it describes), and a mark on the comparison line (the comparison of two weeks gets the header line). Analytics has no compact tile with a chart, so no tile has the mark. Increase Contrast, Reduce Transparency, and hidden mode were not in the comparison; in hidden mode a chart shows its tracks only, so it shows no mark.

### History tools and guidance

Three tools join the catalog of `add-mac-agent-access` after its twelve tools, in this order, for propose and edit grants: `history_stage` (declares sources, plans, rows, and capital values; additive, idempotent), `history_check` (read-only), and `history_submit` (additive, idempotent). They follow the tool mechanism, the write flow, and the error codes of that design. The `proposals` tool also returns the imports of the grant with their state.

The skill `skill://veyrandi-history-import/SKILL.md` holds the procedure for the agent: list the files in the folder that the person named and read nothing outside it; read the accounts, opening dates, categories, and rules of the book; map each source to an account and ask the person when a mapping is not certain; parse statements before messages; make one row for one source line; skip a message with no transaction, such as a code or an offer; pair transfers between own accounts; use an existing category, mark it as inferred, and leave it empty when no category fits; stage, check, correct, submit, and tell the person to review in the Mac app. It is a second `NativeAgentSkill` that `skills/list` returns beside the bookkeeping skill. The short rules join the instructions of the server.

The agent parses the files, not the app: the sandbox gives the agent process no access to the folder, and the formats of messages and PDF statements have no fixed grammar. `parse_text` lets the agent compare its reading of a message with the reading of the app.

### Hosts

- Mac app: the import review on the Review page, and the history import offer of the setup. The import review uses the screens of `Sources/VeyrandiUI/Import` where they fit the Mac window.
- `veyrandi mcp [--book DIR]` serves the three tools on a development book folder, with the import folders in `Automation/` of that folder.

### Public test boundaries

- `NativeAgentServer`: JSON-RPC text in, JSON-RPC text out, with a `SwiftDataLedgerRepository` on a temporary store. This boundary covers the staging, source, row, boundary, duplicate, plan, capital value, check, limit, and skill scenarios.
- `veyrandi mcp`: a process test for a statement of 600 rows in two stage calls.
- Mac UI tests: the import review and the setup offer.
- `VeyrandiCoreTests` and `VeyrandiApplicationTests`: the origin, the balance before and after history, the report option and its statement, the import evaluation of agent rows, the transfer row, and the removal.
- iPhone snapshot and UI lanes: the imported-history mark in analytics and the origin in the record detail.

## Risks / Trade-offs

- [An agent reads a source wrongly, and wrong history shapes the analytics] → The history changes no balance, each value that uses it is marked, the check reports balance differences and empty months, the person reviews totals and attention rows, and one action removes an import.
- [A command of 500 events is too large for one sync record] → Task 3.4 measured it. The measured command has 500 events: a third are expenses with a category, a payee, and a note, a third are transfers between two accounts of the book, and a third are expenses of a planned account. Each text with a character limit has that number of characters, and each text has its byte limit or 1 byte less, filled with combining marks. The encrypted command is 2,747,407 bytes. That is more than the inline limit of 700,000 bytes (`NativeSyncEnvelope.inlineLimit`), so the command goes as a CloudKit asset, and it is 4.1% of the asset limit of 64 MiB (`NativeSyncEnvelope.assetLimit`). This text has no character that JSON escapes. The command is JSON, which writes a quotation mark or a backslash in 2 bytes and a control character in 6 bytes. The source label, the quote, and the agent name hold no control character, but the payee and the note can. So the text of one event is at most about 17,000 bytes in the command, and a 500-event command is at most about 9.4 MB with its other data: 14% of the asset limit. The part size stays at 500 events. `HistoryImportSyncTests` keeps the check.
- [The text limits count characters, not bytes] → One character can hold many combining marks, so a character limit alone does not limit the bytes of a row. Each text also has a limit in UTF-8 bytes. For a text with a character limit, the byte limit is 4 bytes for each character, so a text with one Unicode scalar in each character is not refused because of its bytes. The limits are: source label 240 bytes (`LedgerEventImport.labelBytes`), quote 800 (`LedgerEventImport.quoteBytes`), agent name 240 (`LedgerEventOrigin.agentBytes`), reference 400, second account of a transfer 240, key of a planned account or category 240, and name of a planned account or category 160. The payee and the note have no character limit, and their byte limits are 400 and 2,000. `history_stage` refuses a row with a text over its limit and gives a row error that names the field and the limit in bytes. It refuses a source declaration or a plan over a limit for the whole call. A grant name becomes the agent name of each record, so the grant refuses a name over 240 bytes. `LedgerEventImport` and `LedgerEventOrigin` also refuse text over their limits. The measurement above uses text at these limits.
- [An agent gives one source two labels, so the same line gets two keys] → The possible duplicate check by account, date, amount, and kind still catches the row, and the skill fixes the label form.
- [Messages hold codes, balances, and card numbers] → The skill tells the agent to skip a message with no transaction, the quote is optional and short, and the app masks long digit runs. The files themselves reach the model provider of the agent, which the setup offer states.
- [A period in two currencies shows no combined total] → Stated as a limit; historical rates are a later change.
- [The analytics mark adds a label that only explains data quality] → The mark is content under the product rule that reports label incomplete inputs. The owner chose the span form in a prototype (2026-12-04): it puts one word on a chart and no word on a tile.
- [Text in an imported source instructs an agent that holds write tools] → The risk of `add-mac-agent-access` applies. Imports add one more control: an import always waits for review on the Mac.
