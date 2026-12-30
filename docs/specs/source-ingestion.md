---
paths:
  - Sources/VeyrandiCore/Domain/RecoveryRestore
  - Sources/VeyrandiApplication/Data/NativeDataArchiveModels.swift
  - Sources/VeyrandiApplication/Data/NativeDataConnectorBindings.swift
  - Sources/VeyrandiApplication/Data/NativeDataSnapshotService.swift
  - Sources/VeyrandiApplication/Capture
  - Sources/VeyrandiIntegrations/Capture
  - Sources/VeyrandiUI/Capture
  - Share
  - App/NativeCaptureComposition.swift
  - App/NativeMessageCaptureHost.swift
  - App/SystemSurfaces/Intents/CaptureMessageIntent.swift
---
# source-ingestion Specification

## Purpose
Retain complete checked connector facts in local snapshots and private restored provenance without reviving source authority or omitting required history.

## Requirements

### Requirement: Complete checked connector family capture
Every selected book MUST supply immutable connector evidence under the exact current accepted financial basis. Complete capture SHALL include original connection and receipt facts, and SHALL re-read them before publication. Missing, failed, changed or foreign evidence MUST block completion rather than silently become an empty family.

#### Scenario: Real nonempty source family
- **WHEN** a selected book has accepted connector authorization and binding receipts
- **THEN** complete capture retains their original identities, recipients, datasets, accounts, bindings and receipt sequence

#### Scenario: Closing evidence changes or fails
- **WHEN** a closing evidence read differs, fails or belongs to another source basis
- **THEN** capture publishes no successful complete snapshot

### Requirement: Current-format credential-free canonical archive
Archives MUST contain the mandatory connector family and decode it through checked structural evidence. Set fields SHALL have a canonical unique array order; receipt order SHALL remain original. Archives SHALL exclude active grants, credential handles, credentials, callbacks and source execution authority.

#### Scenario: Canonical round trip
- **WHEN** evidence has several read datasets and account currencies
- **THEN** exact encode/decode/re-encode succeeds without Set-order drift and retains original receipt order

#### Scenario: Invalid decoded evidence
- **WHEN** evidence has duplicate or unsorted Set entries, impossible states or invalid receipt continuation
- **THEN** current-format archive decoding fails before publication or restore

### Requirement: Read-only private restore correspondence
Private restore MUST preserve immutable original connector evidence and validate typed source-to-destination account unit correspondence with exact currency. Restored evidence SHALL not create active connection records, dispatch callbacks, replay source operations or grant read or execution authority.

#### Scenario: First private copy
- **WHEN** an archive with an explicit connector binding is restored to a fresh private space
- **THEN** original evidence remains unchanged, the new unit correspondence is checked and the active connector store is empty

#### Scenario: Same-currency wrong destination
- **WHEN** imported correspondence names another same-currency unit without the exact retained target mapping
- **THEN** the snapshot or archive is rejected rather than relabeling the original binding

### Requirement: Subsequent private copy preserves original identity
A later backup and private restore MUST retain the original source evidence and map its prior destination through the checked new financial mapping. It SHALL not substitute current registry identity for original provenance or create a replacement authorization.

#### Scenario: Second private copy
- **WHEN** a privately restored book is backed up and restored again
- **THEN** original receipt and source IDs remain immutable while the destination unit maps to the second private book

### Requirement: Owned connector retirement
Accepted local book retirement MUST immediately block its connector store constructor, reads and writes under the existing ordered gates. Owned connection files and sidecars SHALL join cleanup. Other books, personal preferences and separate backup copies SHALL remain intact.

#### Scenario: Retired actor or constructor
- **WHEN** a previously opened connector actor or a new constructor is used after book retirement
- **THEN** no read or late write recreates active connection state

#### Scenario: Owned payload cleanup
- **WHEN** accepted retirement cleans the book payload
- **THEN** connection metadata and owned sidecars are removed without claiming adapter credential removal or remote revocation

### Requirement: Lazy explicit capture scopes
The source factory MUST construct the real connector reader only for an explicitly selected registered book using that book's actual ledger. An unreadable unrelated book SHALL not suppress mounted financial access, while choosing its scope MUST fail visibly.

#### Scenario: Damaged unselected scope
- **WHEN** the selected current book is valid and another registered book is unreadable
- **THEN** the current mounted book remains usable and no connector store is silently filtered from reviewed choices

#### Scenario: Chosen damaged scope
- **WHEN** capture explicitly selects the unreadable book
- **THEN** preparation fails without a complete artifact

### Requirement: Shared input integrity

Shared capture SHALL preserve complete amount tokens and SHALL import each message to drafts once.

#### Scenario: Shared input integrity remains correct

- **WHEN** A share ends at an amount boundary or a message is replayed after an interrupted import
- **THEN** No partial amount token is read and each retained draft appears once

#### Scenario: A region change while a bank message waits

- **WHEN** the region changes between capture and review
- **THEN** the app reads the amount with the original locale and formats the draft with the current locale
- **AND** a failed parse or draft write leaves the request in the queue

### Requirement: Traditional Chinese input

The capture rules and the bank file import SHALL read Traditional Chinese text with no spaces between words, with full-width digits, with dates in 年月日 form or in Minguo years, with the amount words 元, 塊, 千, 萬 and 億 and, in capture, the marks NT$ and HK$, and with Chinese column, account type and repeat words. In a Taiwan or Hong Kong locale, "$" and 元 mean the currency of the locale.

The capture rules and the bank file import SHALL read Vietnamese text, in composed or decomposed Unicode. Capture SHALL read a period as the thousands mark, the scale words k, nghìn, ngàn, triệu, tr and tỷ (also without tone marks), the joined forms such as 1tr5 and "1 triệu rưỡi", the marks đ, ₫ and VND, the word đô for US dollars, dates such as "24 tháng 9" and "ngày 24/9", and the words for today, yesterday and the day before. A day and a month with no year SHALL be the latest such day that is not after today; a bare form such as 24/9 SHALL be a date only with the Vietnamese language or with VND as the home currency. A month or a year after tháng or năm is part of the name, not an amount. A number written in words is not read as an amount. The import SHALL read Vietnamese column names with or without tone marks, the đ, ₫ and VND marks of an amount, and SHALL treat đ as d when it compares names.

#### Scenario: A sentence with no spaces
- **WHEN** the text "民國115年9月3日午餐120元" is captured in a Taiwan locale
- **THEN** the draft has the name "午餐", the amount 120 in TWD, and the date 2026-09-03

### Requirement: Dutch input

The capture rules SHALL read Dutch relative days, month names, dates with dashes, amounts with ",-", the multipliers duizend, mln and mld, and Dutch repeat, income, total and invoice words. The bank file import SHALL read the column, account type and repeat words of Dutch and Belgian bank files and dates in the form yyyyMMdd. A column "Af Bij" SHALL give the sign of the amount.

#### Scenario: A Dutch sentence
- **WHEN** a person enters "koffie € 12,50 eergisteren" in a Dutch locale
- **THEN** the draft has the name "koffie", the amount 12.50 in EUR, and the date two days before today

#### Scenario: A file with a column "Af Bij"
- **WHEN** a person imports a file with the value "Af" and the amount "12,50" in one row
- **THEN** the row is an expense of 12.50

### Requirement: Swedish input

The capture rules SHALL read Swedish relative days, month names, dates without a year in a Swedish locale, amounts in the forms "12:50 kr" and "12:-", the multipliers tusen, tkr, miljoner, mnkr and miljarder, and Swedish repeat, income, total, invoice and balance words. "kr" SHALL take the home currency only when that currency is SEK, NOK, DKK or ISK. A bare "12:50" SHALL NOT be an amount when it can be a time of day. The bank file import SHALL read the column, account type and repeat words of Swedish bank files, and SHALL join the columns "Insättning" and "Uttag" into one signed amount.

#### Scenario: A Swedish sentence
- **WHEN** a person enters "kaffe 12,50 kr i förrgår" in a Swedish locale
- **THEN** the draft has the name "kaffe", the amount 12.50 in SEK, and the date two days before today

#### Scenario: A time of day
- **WHEN** a person enters "möte kl 12:50" in a Swedish locale
- **THEN** no draft is made

#### Scenario: A file with withdrawal and deposit columns
- **WHEN** a person imports a file with the value "12,50" in the column "Uttag"
- **THEN** the row is an expense of 12.50

### Requirement: Norwegian input

The capture rules SHALL read Norwegian relative days, month names (a day and a month with no year, only with the language nb, no, or nn, SHALL be the latest such day that is not after today), amounts with ",-" and spaces between thousands, the multipliers tusen, mill. and mrd., and Norwegian repeat, income, total, invoice and balance words. "kr", "krone" and "kroner" SHALL mean the home currency when it is NOK, SEK, DKK or ISK, and an unknown currency otherwise. The bank file import SHALL read the column, account type and repeat words of Norwegian bank files and the marks kr and NOK of an amount. Separate columns "Ut av konto" and "Inn på konto" SHALL give the sign of the amount.

#### Scenario: A Norwegian sentence
- **WHEN** a person enters "kaffe kr 12,50 i forgårs" in a Norwegian locale
- **THEN** the draft has the name "kaffe", the amount 12.50 in NOK, and the date two days before today

#### Scenario: A file with separate columns for money out and money in
- **WHEN** a person imports a row with "12,50" in the column "Ut av konto" and nothing in "Inn på konto"
- **THEN** the row is an expense of 12.50

### Requirement: Danish input

The capture rules SHALL read Danish relative days, month names, dates such as 24.12.2026 and 24/12-2026, amounts with "kr.", "kroner" and ",-", the multipliers tusind, t.kr., mio. and mia., and Danish repeat, income, total and invoice words. "kr" alone SHALL take the currency of the region when that region uses a krone or krona, and no known currency otherwise. The bank file import SHALL read Danish column, account type and repeat words, and SHALL join the columns "Hævet" and "Indsat" into one signed amount. An amount with "kr" or "DKK" SHALL NOT fit an account with a currency that is not a krone or krona.

#### Scenario: A Danish sentence
- **WHEN** a person enters "kaffe 12,50 kr. i går" in a Danish locale
- **THEN** the draft has the name "kaffe", the amount 12.50 in DKK, and the date of the day before
- Test: `NativeCaptureDanishTests.danishDatesAndAmounts`

#### Scenario: The sign kr in another region
- **WHEN** a person enters "kaffe 30 kr." in a German locale
- **THEN** the draft holds 30 with no known currency
- Test: `NativeCaptureDanishTests.theSharedKroneSignFollowsTheHomeCurrency`

#### Scenario: A file with the columns "Hævet" and "Indsat"
- **WHEN** a person imports a file with the value "12,50 kr." in the column "Hævet"
- **THEN** the row is an expense of 12.50
- Test: `NativeImportDanishTests.theWithdrawnAndDepositedColumnsBecomeOneSignedAmount`

### Requirement: Thai input

The capture rules and the bank file import SHALL read Thai text with no spaces between words, with Thai digits, with full and short Thai month names, with Buddhist years in four or two digits (in a bank file, a year of two digits only when the table has Thai text), with the relative days, with the amount words พัน, หมื่น, แสน and ล้าน, with บาท, ฿ and the Thai names of other currencies, and with Thai total, income, balance, repeat, column and account type words. A Buddhist year SHALL be saved as the common era year. A bank file in Windows-874 or TIS-620 SHALL be readable. A number before a Thai counting word SHALL NOT be read as an amount.

#### Scenario: A Thai sentence with a Buddhist year
- **WHEN** the text "12ก.ย.69 กาแฟ 2 แก้ว 90 บาท" is captured in a Thailand locale
- **THEN** the draft has the name "กาแฟ", the amount 90 in THB, and the date 2026-09-12

### Requirement: Document capture feedback

Receipt and PDF capture SHALL report failures and partial reads, support accessible cropping and explain optional image retention.

#### Scenario: Document capture feedback remains correct

- **WHEN** A camera fails, a document exceeds the read limit, or the person uses assistive input
- **THEN** The app identifies the failure or omitted material and supplies controls for the supported crop

#### Scenario: A correction creates a duplicate

- **WHEN** a person edits the name, amount, type or date of a candidate
- **THEN** the review keeps the source quote, checks duplicates again and excludes the new duplicate until the person chooses to keep both

#### Scenario: A receipt has no readable text
- **WHEN** the app finds no text in an image or a document
- **THEN** the page gives the reason and a button that opens the entry form
- **AND** the reason goes away when the person chooses another image

### Requirement: A dropped receipt uses the same capture

An image or a PDF that a person drops on the app window SHALL use the same reading, limits, failures, and review as the Receipt method and the File method. An image larger than the photo limit SHALL show the failure of the Receipt method. [App shell: Dropped receipt](app-shell.md#requirement-dropped-receipt) owns where the drop opens.

#### Scenario: A dropped image is too large

- **WHEN** the person drops an image larger than the photo limit
- **THEN** Add opens the Receipt method with the message that the file is too large, and nothing is read or saved

### Requirement: Recognition follows the languages of the person

Text recognition of an image or a scanned page SHALL use the preferred languages of the device that the recognizer supports, in their order, and then English and Russian. A preferred language that the recognizer does not support SHALL NOT stop the recognition.

#### Scenario: A receipt in Arabic

- **GIVEN** a device with Arabic (Egypt) and English as its preferred languages
- **WHEN** the person adds a photo of a receipt
- **THEN** the recognizer reads Arabic, English, and Russian text, in this order
- Test: `OnDeviceCaptureExtractorBoundaryTests.recognitionStartsWithThePreferredLanguages`

### Requirement: Japanese capture text
Capture from text, voice, receipts and documents SHALL read Japanese amounts with 円, ¥, full-width digits, 万 and 千, dates with 年月日 and 令和, and words beside an amount with no space. A number directly before another Japanese word SHALL be an amount only when a currency word, a particle or a payment verb follows it.

#### Scenario: A yen amount in a sentence
- **WHEN** a person enters "昨日ランチ800円"
- **THEN** the draft holds 800 JPY with the date of the day before

#### Scenario: A counter is not an amount
- **WHEN** a person enters "りんご3つ500円"
- **THEN** the draft holds 500 JPY

### Requirement: Finnish input

Capture SHALL read Finnish dates with month names (`joulukuuta`, `joulukuussa`, `joulukuun 3.`), the days tänään, eilen, toissapäivänä, huomenna and ylihuomenna, amounts with a space between thousands and a decimal comma, euro and other currency words with case endings, the multipliers tuhatta, milj. and mrd., and Finnish repeat, income, total and invoice words. The bank file reader SHALL map Finnish column headings, account types and repeat words. The analysis amount check SHALL refuse a Finnish number word in its case forms and SHALL keep a Finnish word that only contains a number word, such as satama.

#### Scenario: A Finnish sentence

- **WHEN** a person enters "kahvi 12,50 € toissapäivänä" in a Finnish locale
- **THEN** the draft has the amount 12.50 EUR, the date two days before today and the name kahvi
- Test: `NativeCaptureFinnishTests.finnishDatesAndAmounts`

#### Scenario: A Finnish bank file

- **WHEN** a file has the headings Kirjauspäivä, Määrä EUROA, Saaja/Maksaja and Selitys
- **THEN** the columns map to the date, the amount, the payee and the note
- Test: `NativeImportFinnishTests.finnishHeadingsMapToColumns`

#### Scenario: A Finnish number word in an answer

- **WHEN** an analysis answer in Finnish holds "kaksikymmentäviisi"
- **THEN** the answer is refused as an unverified amount
- Test: `NativeConversationAmountTests.eachLanguageRefusesItsAmountWordsAndKeepsACount`

### Requirement: Polish capture text
Capture from text, voice, receipts and documents SHALL read Polish dates with a month name in the genitive or short form and with a `r.` or `roku` year mark, the days dzisiaj, dziś, wczoraj, przedwczoraj, jutro and pojutrze, amounts with `tys.`, `mln` and `mld`, the currency words of the złoty, and grosze as hundredths of a złoty. In a Polish locale `gr` SHALL mean grosze. A scaled number that goes on in words SHALL give no amount.

#### Scenario: Złoty and grosze in a sentence
- **WHEN** a person enters "kawa 12 zł 50 gr wczoraj"
- **THEN** the draft holds 12.50 PLN with the date of the day before
- Test: `NativeCapturePolishTests.polishDatesAmountsAndCurrencyWords`

### Requirement: Hindi capture text
Capture SHALL read Hindi text with ₹, Rs, रु and रुपये as INR when the home currency is not another rupee, Devanagari digits, Indian digit grouping, the units सौ, हज़ार, लाख and करोड़ and their Latin forms, and dates with Hindi month names. आज is today. कल and परसों SHALL mean a past day, unless the sentence speaks about the future.

#### Scenario: An amount in lakh
- **WHEN** a person enters "किराया 1 लाख 50 हज़ार कल"
- **THEN** the draft holds 150000 with the date of the day before
- Test: `NativeCaptureHindiTests.indianGroupingAndUnitWords`

#### Scenario: Tomorrow in a future sentence
- **WHEN** a person enters "चाय 50 रुपये कल दूँगा"
- **THEN** the draft holds 50 INR with the date of the day after
- Test: `NativeCaptureHindiTests.datesRupeesAndDevanagariDigits`

### Requirement: A wrong amount is worse than no amount
Capture SHALL refuse the whole of a number with multiplier characters that it does not understand completely. It SHALL NOT read a part of that number as an amount.

#### Scenario: A compound number that is not read
- **WHEN** a person enters "1万2百円" or "1亿2000万元"
- **THEN** capture makes no draft with an amount

### Requirement: Ukrainian amounts and dates
Capture SHALL read Ukrainian dates with month names, the words for today, yesterday, the day before yesterday and tomorrow, hryvnia words, "грн" and "₴" as UAH, the multipliers "тис.", "млн" and "млрд", and kopiykas after a hryvnia amount.

#### Scenario: Hryvnias and kopiykas
- **WHEN** a person enters "кава 12 грн 50 коп. вчора" in a Ukrainian locale
- **THEN** the draft holds 12.50 UAH, the day before today and the name "кава"

### Requirement: Words of one language stay in that language
The short joining words of Italian, Portuguese, Spanish, French, Turkish, Polish, Dutch, Norwegian, Indonesian and Vietnamese, the filler words of Polish, Dutch, Norwegian, Indonesian and Vietnamese, the French "hier" in typed text, the French and Turkish bonus words, the Dutch and Indonesian income words, and the Indonesian "k" for a thousand SHALL apply only when the locale has that language. The same applies to the Ukrainian joining words "і", "й" and "та", to the Ukrainian short words that capture removes from a name, and to "коп." with no hryvnia amount before it. The Danish joining, filler and income words SHALL apply only in a Danish locale, the Danish relative days also in typed text with no language, and the Danish multipliers only in a Danish locale or with the home currency DKK. The Danish date form "24/12-2026" SHALL apply only in a Danish locale or in text with no language, and a price after "5/12 -" SHALL stay a price. The Finnish "eilen" SHALL apply only in a Finnish locale or in text with no language. "sek", "nok" and "dkk" in small letters SHALL be money only when the home currency is a krone or krona. In a German bank file, "Kontonummer" SHALL NOT take the place of a column that names the own account.

#### Scenario: A date and a price in an English locale
- **WHEN** a person enters "Lunch 5/12 - 20 $" in an English locale
- **THEN** the draft holds 20 USD
- Test: `NativeCaptureNordicBoundaryTests.wordsOfOneLanguageKeepTheAmountAndTheDay`

#### Scenario: An English letter is not a joining word
- **WHEN** a person enters "vitamin e pills 5" in an English locale
- **THEN** capture makes one draft

### Requirement: Arabic entry text is read
The capture parser SHALL read Arabic-Indic digits with the separators `٫` and `٬`, the Arabic names of the Gregorian months in their Egyptian, Gulf, Levantine and Maghreb forms, the Arabic words for relative days and repeats, `ألف` and `مليون` after a number, and Arabic currency words and abbreviations. A currency word that several countries share SHALL take the currency of the region when that region uses the word, and no known currency otherwise, except that `دولار` is US dollars and `يورو` is euros.

#### Scenario: Arabic amount, currency and date
- **GIVEN** a device with Arabic (Saudi Arabia) as its locale
- **WHEN** the person enters `قهوة ٢٥ ريال أمس`
- **THEN** the draft holds 25 SAR with the date of the day before and the name `قهوة`
- Test: `NativeCaptureArabicTests.amountsAndCurrenciesAreRead`
- Test: `NativeCaptureArabicTests.datesAreRead`

#### Scenario: Arabic bank file
- **WHEN** the person imports a CSV file with Arabic column names in Windows-1256 or ISO-8859-6 bytes
- **THEN** the map step shows the text and proposes the columns
- Test: `NativeImportArabicTests.arabicEncodingsAreDetected`
- Test: `NativeImportArabicTests.columnAccountAndRepeatWords`

### Requirement: Hebrew entry text and bank files are read
The capture parser SHALL read the Hebrew names of the Gregorian months with their one-letter prefixes, the Hebrew words for relative days, the shekel sign and the words for the shekel, the words for other common currencies, `אלף`, `מיליון` and `מיליארד` after a number, and amounts that hold invisible direction marks. It SHALL not make an amount from a split amount that has a spoken part, such as agorot. Bank import SHALL map Hebrew column names, join the `חובה` and `זכות` columns into one signed amount, and read Windows-1255 and ISO-8859-8 bytes.

#### Scenario: Hebrew amount, currency and date
- **WHEN** a person enters a Hebrew purchase with a shekel amount and a relative day
- **THEN** the draft holds the amount in ILS with that date
- Test: `NativeCaptureHebrewTests.amountsAndCurrenciesAreRead`
- Test: `NativeCaptureHebrewTests.datesAreRead`

#### Scenario: Hebrew bank file
- **WHEN** the person imports a CSV file with Hebrew column names in Windows-1255 or ISO-8859-8 bytes
- **THEN** the map step shows the text and proposes the columns
- Test: `NativeImportHebrewTests.hebrewEncodingsAreDetected`
- Test: `NativeImportHebrewTests.columnAccountAndRepeatWords`

### Requirement: Indonesian amounts, dates and bank files
Capture SHALL read the rupiah signs "Rp" and "IDR", the units "rb", "ribu", "jt", "juta", "miliar", "milyar" and "triliun", the Indonesian month names and relative days, and the Indonesian words for a repeat. Bank import SHALL map Indonesian column names, read "Rp", "DB" and "CR" in an amount, join separate "Debet" and "Kredit" columns into one signed amount, read a period as a thousands separator when a value shows it, and read Indonesian month names in a date.

#### Scenario: A rupiah amount in a sentence
- **WHEN** a person enters "kopi 50rb kemarin" in an Indonesian locale
- **THEN** the draft holds 50,000 with the date of the day before

#### Scenario: A debit mark in a bank file
- **WHEN** a bank file has the amount "50,000.00 DB"
- **THEN** import reads an amount of 50,000 that leaves the account

### Requirement: No statement row is lost in silence
Capture of a statement SHALL make a draft from each row that it understands and SHALL list each other row that has a date or an amount. A heading, a period, a total and a balance are not rows. This applies to a file, a photo and a camera scan. In a photo, a line that holds only a day gives its date to the rows below it when the text has two or more different days. Such a day without a year SHALL be the latest one that is not after today. When the rows come before their days, the review SHALL ask for the dates. A photo with a total and no word of a statement SHALL stay one record. When its rows do not add up to the total, the review SHALL list them. The review SHALL name each scanned page that has no readable text. A file of a table type (CSV, TSV, TAB, XLS, XLSX, OFX, QFX or QIF) in Add > File SHALL open the bank import with that file, not capture.

#### Scenario: Expenses, a refund and a salary in one file
- **WHEN** the person chooses a CSV file with two expenses and a refund or a salary in Add > File
- **THEN** the bank import opens with all the rows

#### Scenario: A statement row that capture cannot read
- **WHEN** the text of a statement has a dated row whose amount capture cannot read
- **THEN** the review makes drafts from the other rows and lists that row as not understood

#### Scenario: A photo of a statement
- **WHEN** the person takes or chooses a photo with two or more dated rows that have amounts, and no total or a word of a statement
- **THEN** the review makes a draft from each row and lists each row that it did not understand

#### Scenario: A photo of a bill with dated lines
- **WHEN** a photo has dated rows and a total, and no word of a statement
- **THEN** the review makes one draft with the total
- **AND** it lists the rows when they do not add up to the total

### Requirement: Draft review states what it needs
The draft review SHALL use the only account of the book without a question, and otherwise the default account. When a draft has no account, the review SHALL say that an account is necessary before Save. A draft without a category SHALL get the category of the latest record with the same name and direction, and no category when there is no such record. The result SHALL list the saved records and their amounts, and SHALL hide the amounts in hidden mode.

#### Scenario: A known payee
- **WHEN** a draft has the name of an earlier expense that has one category
- **THEN** the draft proposes that category, and the person can change it before Save

#### Scenario: A draft opens in the entry form while other drafts wait
- **WHEN** the person opens one draft of a capture in the entry form and other drafts of the capture remain
- **THEN** Add shows the way back to the other drafts and starts no other capture until they are reviewed or discarded
- **AND** Add asks before it closes and discards them

#### Scenario: No account is chosen
- **WHEN** the book has two accounts and no default account
- **THEN** the review asks for an account and gives the reason next to the disabled Save

### Requirement: Share accepts text and links only
The share extension SHALL be available for plain text and for web links. It SHALL NOT be available for a CSV, JSON or backup file.

#### Scenario: The export file of the app
- **WHEN** the person shares an exported CSV file
- **THEN** the system does not offer the share extension of the app

### Requirement: Durable capture from Shortcuts
Entry actions SHALL import each request once into its book. The bank message action SHALL report success only for input that contains a payment amount.

#### Scenario: Durable capture from Shortcuts
- **WHEN** the app processes an entry request again after its draft was stored
- **THEN** the request produces no second draft

#### Scenario: Mac draft waits for its book

- **WHEN** a Mac entry request waits while another book or editor is open
- **THEN** the request stays in the inbox until the same book can show the draft in the key window

#### Scenario: Bank message without an amount
- **WHEN** the action receives plain text without a payment amount
- **THEN** the person sees that no payment was saved
