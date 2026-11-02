## Context
Core already has `ImportMapping`, `ImportRow`, and `ImportBatch`. The native app writes through `LedgerCommand`, `NativeLedgerSession.commit`, and the retained review in `NativeCorrectionSubmission`. Core has no category group type; a category has an optional parent.

## Decisions
- **Readers without a dependency.** XLSX is a ZIP archive of XML parts: the reader inflates entries with the Compression framework (raw DEFLATE) and parses parts with `XMLParser`. XLS is a BIFF8 stream in an OLE compound file; the reader follows the FAT and mini FAT. A compound file with `EncryptionInfo`, or a BIFF `FILEPASS` record, is a locked workbook.
- **Typed workbook cells become text.** A number with a date format becomes `yyyy-MM-dd`; other numbers keep their typed value with a full stop. The header is the fullest of the first twenty rows, so title rows are skipped. A formula gives its cached value.
- **Bank files state their mapping.** OFX, QFX, and QIF give fixed columns and `yyyy-MM-dd`, a full stop, and negative expenses. A file with two or more accounts gets Account and Account type columns with synthetic names; an OFX account number is never read.
- **A group is a parent category.** `Group:Category`, `Group > Category`, or a Group column name a group. An existing category keeps its parent; a new group is a category with applicability both.
- **No unexplained rate.** A row goes only to an account unit in its own currency; otherwise the row fails.
- **Stable identities.** Entity identities derive from the space, the file digest, and the row identity, so a second import of the same file finds its rows as already imported, without a new store.
- **One command.** New accounts (zero opening balance on the day before the earliest row), groups, categories, and records commit together through the retained review, or nothing is written.

## Risks
- Large files are evaluated on the main actor at each map change. The reader limit is 32 MB; very large tables can be slow.
- Transfer pair review for QIF and OFX transfers is out of scope: a `[Account]` row imports as an ordinary record with the note `Transfer to {account}`.
- Emoji are removed from names and notes; no category icon is mapped, because Core categories have no icon field.
