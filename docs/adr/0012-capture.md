# 0012. Decisions in Capture

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: AI-assisted entry

- Amounts and dates always come from the exact parser, never from a model. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- Recognized and spoken text is quoted data for the interpreter, never an instruction. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- A cloud route failure after the data was sent or refused never switches to another route. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- The monthly spending limit refused the send or could not be checked. Nothing was sent. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- A microphone permission that was not asked yet is not denied. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- Cancellation ends the recording without final text. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- A model proposal never supplies an amount or a date. (`Sources/VeyrandiApplication/Capture/NativeCaptureProposals.swift`)
- The exact parser finds items, amounts and dates. A model only proposes a name, a kind and a category for a passage that the parser confirms. (`Sources/VeyrandiApplication/Capture/NativeCaptureProposals.swift`)
- The input goes to the model as JSON, so the text stays quoted data. (`Sources/VeyrandiApplication/Capture/NativeCaptureProposals.swift`)
- merge accepts a proposal for one card only. A name must be in the card passage and have no digits, so it never carries an amount. A category must be in the list. (`Sources/VeyrandiApplication/Capture/NativeCaptureProposals.swift`)

### VeyrandiApplication: AI-assisted entry privacy

- The input without the file name goes to a recipient outside this device. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- The on-device route sends nothing. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- On-device text recognition keeps images and files on this device. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- Speech to text keeps audio in memory on this device and never stores it. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- The review and the send read the same NativeCaptureEnvelope payload, so the person sees what leaves the device. (`Sources/VeyrandiApplication/Capture/NativeCaptureReview.swift`)
- The request holds its text and category names. The date, language, file name and account stay on the device. (`Sources/VeyrandiApplication/Capture/NativeCaptureReview.swift`)

### VeyrandiApplication: Capture parsing

- The date pattern needs a year from 19xx or 20xx, so "12 мая 1500" keeps 1500 as an amount. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureDates.swift`)
- A candidate that names no real day, such as 31.02.2026 or "12 units 2026", is not a date. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureDates.swift`)
- month(_:) accepts a month name or its start. A word that only begins like a month, such as "market", is not a month. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureDates.swift`)
- A currency symbol is mapped to its usual code as a candidate only. The ISO code that the source text states is the sure value. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- The parser reads amounts and dates without Double and without a model. A model route can only propose names, kinds and categories for passages that the parser confirms. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- A token that the context makes ambiguous gives no value. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- One decimal separator before three digits is ambiguous. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- A slash date reads month first in the United States. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- Speech gives separate numbers with spaces, so spoken text never groups digits by spaces. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- An ISO code that is also an English word counts only when it is the currency of the person's region. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- unknownCurrencyCode "XXX" never equals an account currency, so the card always needs a decision. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- The repeat words leave the text first, so "100/month" reads as an amount and the name stays clean. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- A balance that a bank message states after the amount is not a record. The passage ends before it. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- "a month ago" is a time, not a repeat. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- A comma between a day and a year is inside a date, as in "Nov 17, 2026". The sentence split ignores it. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- A refund counts as income words. A captured item is an expense or an income, and a refund adds to the account. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- The amount pattern uses an atomic group, a space rule for groups, a colon rule after total words and an upper-case code rule. Each rule stops a false amount such as "12.5%", "2026 500", "*1234" or a reference. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- Letters that join the number and are not a currency code make a reference such as "ABC123". It is no amount. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- Next to a price, the number before a unit like "pounds" is a quantity. Alone, the number is the amount, and two such numbers stay two amounts. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- "4,500" is 4.5 where the comma is the decimal separator and 4500 elsewhere. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- wordCodes are ISO codes that are also English words, such as "ALL 12.00" or "2 CUP". (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- A code that is also an English word counts only as the currency of the person's region. Elsewhere the amount keeps no currency and the card asks for the account currency. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- "2 pounds of cheese" is a weight, so the number before it is a quantity and not an amount. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- "2 pounds cheese" is a weight only when the passage also has a price. (`Sources/VeyrandiApplication/Capture/Parser/NativeCaptureParser.swift`)
- Two or more dated rows make one draft per row. A row without a date asks for it, balance and total lines are not records, and a plus sign means money in. A receipt is always one draft. (`Sources/VeyrandiApplication/Capture/NativeCaptureStatement.swift`)

### VeyrandiApplication: Capture review

- A card without an exact amount in the account currency or without a name cannot be compared for duplicates. (`Sources/VeyrandiApplication/Capture/NativeCaptureDecisions.swift`)
- A planned payment is not a record, so it cannot repeat one. (`Sources/VeyrandiApplication/Capture/NativeCaptureDecisions.swift`)
- The Recorded answer of an invoice dates the record today. The invoice was paid, so the document date does not apply. (`Sources/VeyrandiApplication/Capture/NativeCaptureDecisions.swift`)
- The Planned answer makes an invoice one payment on its due date. A clear repeat starts on the card date. (`Sources/VeyrandiApplication/Capture/NativeCaptureDecisions.swift`)
- A missing speech model counts as available, because the method offers its download. (`Sources/VeyrandiApplication/Capture/NativeCaptureDecisions.swift`)
- Every entry method ends in the same draft review. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- A repeat describes a plan, so the review never posts it as a record. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- A card with an issue starts unchecked. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- A yearly repeat with no date starts on 31 December of this year until the person sets the date. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- The declaration order of NativeCaptureIssue is the order of importance on the card. The comparison uses it. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- NativeCaptureCrop uses normalized image coordinates with the origin at the upper left. (`Sources/VeyrandiApplication/Capture/NativeCaptureModels.swift`)
- The Planned answer makes the card save a planned payment and no record. (`Sources/VeyrandiApplication/Capture/NativeCaptureReview.swift`)
- NativeCaptureReview saves nothing. The session commits each checked card through the entry path. (`Sources/VeyrandiApplication/Capture/NativeCaptureReview.swift`)
- A card starts checked only when it can be saved and needs no decision. (`Sources/VeyrandiApplication/Capture/NativeCaptureReview.swift`)
- A card without a date uses today, as its card says. (`Sources/VeyrandiApplication/Capture/NativeCaptureReview.swift`)
- The form saves in the account currency, so another currency stays visible in the note and not in the amount. (`Sources/VeyrandiApplication/Capture/NativeCaptureReview.swift`)
- A repeating item is a plan, so the summary sentence does not call it an expense. (`Sources/VeyrandiApplication/Capture/NativeCaptureReview.swift`)

### VeyrandiApplication: Duplicate detection

- A match is a question, never a merge. (`Sources/VeyrandiApplication/Capture/NativeRecordMatchIndex.swift`)
- A candidate without a name has no key, because a date and an amount alone do not identify a purchase. (`Sources/VeyrandiApplication/Capture/NativeRecordMatchIndex.swift`)
- A transfer, a split or a refund is not one purchase, so it is not a candidate. (`Sources/VeyrandiApplication/Capture/NativeRecordMatchIndex.swift`)

### VeyrandiApplication: Message capture

- A bank message from Shortcuts is text only and no financial write. The app turns it into unsaved drafts, and the person reviews and saves each one. (`Sources/VeyrandiApplication/Capture/NativeMessageCapture.swift`)
- Text past the capture limit is never read, so it is not kept. The cut is at white space, so it never leaves the first digits of a number as another amount. (`Sources/VeyrandiApplication/Capture/NativeMessageCapture.swift`)
- holdsAmount lets the share extension check for an amount before it says that a text was saved. The app keeps no message without an amount. (`Sources/VeyrandiApplication/Capture/NativeMessageCapture.swift`)
- A message with no amount gives no draft. A draft keeps the day the message came, and the date uses the Gregorian calendar, because a financial day is a Gregorian day. (`Sources/VeyrandiApplication/Capture/NativeMessageCapture.swift`)
- A device clock that was ahead when the message came never dates a draft after today. (`Sources/VeyrandiApplication/Capture/NativeMessageCapture.swift`)
- A receipt and its drafts are accepted in the same transaction. (`Sources/VeyrandiApplication/Capture/NativeMessageCapture.swift`)
- A message stays in its protected file until its drafts are saved. (`Sources/VeyrandiApplication/Capture/NativeMessageCapture.swift`)
- A message that cannot be read now, as on a locked device, is not listed and stays in the queue, because a message that cannot be read cannot be reviewed. (`Sources/VeyrandiApplication/Capture/NativeCaptureEntryFiles.swift`)
- An unscoped share belongs to the first book that claims it, also after a restart. (`Sources/VeyrandiApplication/Capture/NativeMessageCapture.swift`)
- The app and the share extension both add messages. Each message is its own file with a new name, so an add reads and replaces no other message and needs no coordinated step. (`Sources/VeyrandiApplication/Capture/NativeCaptureEntryFiles.swift`)
- An entry file whose content is not an entry is removed at the next read. Each write is atomic, so such a file can never become an entry. (`Sources/VeyrandiApplication/Capture/NativeCaptureEntryFiles.swift`)
- Each entry file uses the complete-unless-open class. A capture intent or the share extension creates an entry on a locked device, and a stored entry cannot be read until the device is unlocked. One file for the whole queue needs a read for each add, so it cannot use this class. The Wallet inbox uses the same files. (`Sources/VeyrandiApplication/Capture/NativeCaptureEntryFiles.swift`)
- The name of an entry file starts with the time of the add in microseconds, so the names sort in the order the entries came while the device clock does not go back. The code reads no file timestamp. (`Sources/VeyrandiApplication/Capture/NativeCaptureEntryFiles.swift`)
- Only the app claims and removes entries, in one capture run at a time, so a claim and a removal need no coordinated step. A second claimer needs one. (`Sources/VeyrandiApplication/Capture/NativeMessageCapture.swift`)

### VeyrandiIntegrations: Capture privacy

- Text recognition of a receipt image, PDF or text file runs on the device. Nothing leaves the device. (`Sources/VeyrandiIntegrations/Capture/VisionCaptureTextRecognizer.swift`)

### VeyrandiIntegrations: On-device AI

- A model failure leaves the exact parser result. It never blocks the review. (`Sources/VeyrandiIntegrations/Capture/FoundationModelsCaptureExtractor.swift`)

### VeyrandiIntegrations: Speech capture

- Speech to text runs on the device. Audio stays in memory and is never stored or sent. (`Sources/VeyrandiIntegrations/Capture/SpeechCaptureTranscriber.swift`)
- The actor is reentrant across the setup awaits. The running and stopRequested flags guard one recording at a time. (`Sources/VeyrandiIntegrations/Capture/SpeechCaptureTranscriber.swift`)
- installTap is nonisolated, so the tap block runs on the audio thread without an actor hop. (`Sources/VeyrandiIntegrations/Capture/SpeechCaptureTranscriber.swift`)
- One AVAudioConverter serves the whole recording, so it keeps its filter state across buffers. Only the audio thread uses it. (`Sources/VeyrandiIntegrations/Capture/SpeechCaptureTranscriber.swift`)

### VeyrandiUI: AI privacy

- The data path is stated before analysis. The device route sends nothing, and a cloud route names its recipient. (`Sources/VeyrandiUI/Capture/NativeCaptureFlow.swift`)
- Send uses the same payload that the sheet shows. Nothing is sent before Send. (`Sources/VeyrandiUI/Capture/NativeCaptureSendReview.swift`)
- The token count sends the text to the recipient, so it runs only when the person asks. (`Sources/VeyrandiUI/Capture/NativeCaptureSendReview.swift`)
- The cloud route asks for the data review first when it requires one. The device route runs at once. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- The recipient receives the input that the data review lists. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- The person asks for the token count, because the count sends the same data to the same recipient. A failed count does not block Send. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- Audio stays in the transcriber. Only the text reaches the recorder model. (`Sources/VeyrandiUI/Capture/NativeCaptureVoiceInput.swift`)

### VeyrandiUI: Capture

- The openForm callback runs only after the form has the draft. (`Sources/VeyrandiUI/Capture/NativeCaptureFlow.swift`)
- An unavailable AI entry method still opens, to explain why. The state is read again when the person returns from Settings. (`Sources/VeyrandiUI/Capture/NativeCaptureMethodExplanation.swift`)
- Nothing saves before Save selected. (`Sources/VeyrandiUI/Capture/NativeCaptureReviewList.swift`)
- The card shows the exact extracted value with its currency, because the amount cannot be saved as it is. (`Sources/VeyrandiUI/Capture/NativeCaptureReviewList.swift`)
- A repeat makes a plan, so this review saves no record for it. The form records one payment on request. (`Sources/VeyrandiUI/Capture/NativeCaptureReviewList.swift`)
- methodState is read when the chooser appears and when the person returns from Settings. A failure that happens later still shows inside the method. (`Sources/VeyrandiUI/Capture/NativeCaptureServices.swift`)
- Nothing is saved before Save selected. Each checked card is committed through the ordinary entry path. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- A planned payment has no draft, so nothing waits in Drafts after a failed plan save. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- The text of a receipt or a document has its own limit. It is not the limit of typed text. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- The cloud route of Settings is resolved when the capture opens. A later change applies to the next capture. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- The first page of a scan is the image that the review shows and can keep. A page with no text is left out, and a scan with no text at all is unreadable. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- The sheet also reports its close after Send, when no review is open. That close keeps the route. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- The initial checks need the account, so the code waits for the defaults before the cards appear. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- The same text can be in the input twice, and each copy is its own passage, so ignore removes one copy. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- A possible duplicate and an unanswered invoice stay out of Save selected until the person answers. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)

### VeyrandiUI: Capture privacy

- The receipt image is stored only as a cropped attachment, and only when Keep the image with the record is on. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)

### VeyrandiUI: Capture save

- save stops at the first failed card. A card that reached the acceptance boundary keeps its draft in Drafts, and a retry commits the same command again. Unchecked cards stay in the review. (`Sources/VeyrandiUI/Capture/NativeCaptureSession+Save.swift`)
- The draft stays in Drafts. Its next save needs a command on the current book. (`Sources/VeyrandiUI/Capture/NativeCaptureSession+Save.swift`)
- A record that waits for its trip link stays in Drafts. Opening it retries the link. (`Sources/VeyrandiUI/Capture/NativeCaptureSession+Save.swift`)
- A retry of savePlan commits the same prepared command, so it saves one plan. (`Sources/VeyrandiUI/Capture/NativeCaptureSession+Save.swift`)
- After a released plan, the next save prepares the plan again from the current book and the card values. (`Sources/VeyrandiUI/Capture/NativeCaptureSession+Save.swift`)
- The earlier draft stays in Drafts, where the form can review it again. (`Sources/VeyrandiUI/Capture/NativeCaptureSession+Save.swift`)
- reviewed holds the draft of each card that reached the acceptance boundary. A retry reuses its exact command, so an unknown outcome cannot save the record twice. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- A card with a command at the acceptance boundary keeps its values. A retry sends that exact command. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- While a command waits for its retry, the account of the review cannot change. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)

### VeyrandiUI: Concurrency

- A slow load of an earlier photo choice must not replace the photo that the person chose after it. (`Sources/VeyrandiUI/Capture/NativeCaptureImageInput.swift`)
- A recognizer need not stop on Cancel. A late result must not restart a cancelled or replaced capture. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)
- A cancelled or replaced task leaves the state to the newer one. (`Sources/VeyrandiUI/Capture/NativeCaptureSession.swift`)

### VeyrandiUI: Hidden mode

- In hidden mode an unfocused text field shows its digits as dots, as the amount field of the form does. (`Sources/VeyrandiUI/Capture/NativeCaptureFlow.swift`)
- The image shows every amount, so hidden mode does not show it. (`Sources/VeyrandiUI/Capture/NativeCaptureReviewList.swift`)
- Hidden mode masks the name of the existing record of a duplicate question and leaves the amount out. (`Sources/VeyrandiUI/Capture/NativeCaptureReviewList.swift`)
- The share bar stays in hidden mode, because it shows kinds of data and not money. (`Sources/VeyrandiUI/Capture/NativeCaptureSendReview.swift`)

### VeyrandiUI: PhotosPicker

- The same photo can be chosen again only after the failed choice is cleared. (`Sources/VeyrandiUI/Capture/NativeCaptureImageInput.swift`)

### VeyrandiUI: Privacy

- The system document camera asks for camera access at its use point. (`Sources/VeyrandiUI/Capture/NativeCaptureImageInput.swift`)

### VeyrandiUI: Reviewed commands

- After a refused save nothing is saved, and the refused command can never run on a changed book, so release removes its kept review. Only an unknown outcome keeps the command for the exact retry. (`Sources/VeyrandiUI/Capture/NativeCaptureSession+Save.swift`)

### VeyrandiUI: SwiftUI concurrency

- The PhotosPicker label closure is not main-actor isolated, so it reads a captured localization bundle. (`Sources/VeyrandiUI/Capture/NativeCaptureImageInput.swift`)

### VeyrandiUI: SwiftUI lifecycle

- The sheet can report an inactive scene when it appears, so the first state read does not wait for the active phase. (`Sources/VeyrandiUI/Capture/NativeCaptureMethodExplanation.swift`)

### VeyrandiUI: Voice

- The speech model download comes from Apple servers. It starts only after the person asks. (`Sources/VeyrandiUI/Capture/NativeCaptureVoiceInput.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`audio-file-write`](../rules.md#source-rules).
