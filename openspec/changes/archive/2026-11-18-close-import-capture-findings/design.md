# Design

## Character set

A text file states no character set. `NativeTextEncoding.choices` gives the sets that can read the bytes, the most likely first: UTF-16 with a byte order mark, valid UTF-8, or the two Windows code pages. Cyrillic text is words of bytes from 0xC0, so most such bytes have a neighbour of the same kind; Western text has single accented letters. The result is a guess, so the map step shows the choice when two sets fit. The session keeps the bytes and reads them again; the file digest and the row identities do not change.

## Second import after Trash

The doc comment of the evaluation states the single-record rule: a record that the person moved to Trash alone is not brought back. The same reason holds for each record when the person moved all of them one by one. The code now starts a new generation only when one Trash group holds every known record of the import. The earlier code started one whenever no record had a financial effect; the spec text did not state the case, so the code changes and the spec gains the rule.

## Late reminder

The Application gives the first possible fire day: the lead day, or today when the lead day is past. The codec takes the first reminder hour after now on a day before the due date. Without a record, a reminder that already fired would fire again on each later day, so the center keeps the fire time of each request in the defaults and skips a reminder whose time has come. When no reminder hour is left before the due date, no reminder is added.

## Evaluation off the main actor

The import session evaluates in a task. A newer map choice cancels the older evaluation. `commit()` waits for the preview of the latest choices, evaluates again against the current book off the main actor, and commits only when the choices and the shown preview did not change during that check.
