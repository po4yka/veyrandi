# Design

## Streamed workbook part

`NativeZipArchive` keeps the bytes of the file as they came (no copy) and gives each entry as `NativeZipEntryStream`, an `InputStream` that inflates with `compression_stream` into the buffer of its reader. `XMLParser(stream:)` takes the stream buffer by buffer. Every part uses this path, so no call returns an inflated part. The limits stay: 64 MB of declared size for one entry, 100,000 rows, 256 columns. The read of an entry ends at its declared size; an entry that ends with fewer bytes is unreadable. The reader copies at most the last 4 MB of the file to read the central directory. The shared strings stay in memory as text, bounded by the 64 MB entry limit, because each sheet can name any of them.

## Character sets

The markets are the EU, the US, Russia and Georgia (`docs/product-decisions.md`). Their Windows code pages are 1250 (Central Europe), 1251 (Cyrillic), 1252 (Western), 1253 (Greek) and 1257 (Baltic). Georgian has no Windows code page; Georgian files are Unicode.

The bytes tell these cases apart:

- Words of bytes from 0xC0 are Cyrillic or Greek. A byte 0xDC to 0xDF after a small letter is a Greek accented vowel; in Windows-1251 it is a capital after a small letter, which text does not have. Foundation refuses the bytes 0xD2 and 0xFF in Windows-1253, so most Cyrillic text is not offered as Greek.
- `ł`, `ą`, `Ł`, `Ż` before a letter, `Ą`, `Ľ`, `ľ` next to a letter, or `ż` after a letter are Central European: Windows-1252 reads these bytes as `³ ¹ £ ¯ ¥ ¼ ¾ ¿`, which do not stand there. Foundation refuses the bytes of `Ź`, `Ť` and `ť` in Windows-1252.
- Czech, Hungarian, Romanian and Baltic letters are letters in Windows-1252 too. No byte tells these pages apart, so the first reading is Western and the person chooses the page on the map step.

UTF-16 without a mark: the digits, separators and line ends of a table are ASCII, so at least one unit in five has a zero byte, and the other side of the units has at most a tenth as many zeros. Text with a control character other than a tab or a line end is binary and is not read.

## Weight

Alone, the number before `pounds` is the only amount of the passage, and a finance note with one number states its amount: `2 pounds cheese` stays 2 GBP. Next to a price (an amount with a currency or a decimal part) the number is a quantity. A bare count is not a price: `25 pounds taxi for 2 people` stays two amounts. A function word after the unit (`for`, `on`, `at`, ...) is not a product. Two such numbers in one passage stay two amounts.

## Reminder after the last hour

The codec gives the reminder hour first. Only when none is left, `lateFire` gives the first whole minute that is 15 minutes after now. The center reads the fired record before it removes the pending requests, so the time of the pending request stays at the next publication and the reminder is not moved later each time the app publishes.

## Notifications that were off

The notification spec says that a pending request is not delivery evidence. The center cannot read a delivery, but it knows the authorization at each publication. It keeps the last time at which a publication found notifications allowed. A publication that finds them off removes each fired time after that moment. A time that came between two publications that both found notifications on still counts: the center has no evidence of the time between them. A reminder that the person got after the last allowed publication, and before the person turned notifications off, is removed too and can come a second time before the due date. A second reminder is the smaller error; a missed one is the defect.
