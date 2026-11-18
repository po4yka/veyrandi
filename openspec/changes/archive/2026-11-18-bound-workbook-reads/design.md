# Design

## Limits

The reader keeps each row of a sheet at the width of the widest row, because the map step reads a table. The memory of a sheet is thus its rows times its width, not its cell count. The limit counts that product for the whole workbook: 4,000,000 cells are about 64 MB of text values, and a statement of 100,000 rows with 40 columns fits. A sheet over the limit gives no sheet, as a sheet over the row limit does; the sheets that fit are read, and each takes its cells from the limit of the workbook.

A sheet list entry that names a sheet again (the same stream position in XLS, the same part in XLSX) is the same sheet. It is read once, so a list of repeated entries costs nothing. A workbook with more than 64 different sheets is unreadable: a silent cut of the list would hide data.

An XLS record has a header of four bytes. A file inside the 32 MiB limit that holds only empty records has about 8,000,000 of them, and the list of records takes many times the file size. No record with content is shorter than six bytes, and a workbook inside the row and cell limits has far fewer than 4,000,000 records, so a stream over that count is unreadable.

## Sheet lookup

The XLS reader made a scan of the record list for each sheet. It now builds one index from stream position to record.

## Alternatives

A sparse row format would remove the width from the memory of a sheet. It changes `NativeBankFileSheet` and each consumer of a table, which is outside this change.
