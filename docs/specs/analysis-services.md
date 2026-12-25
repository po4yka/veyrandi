---
paths:
  - Sources/VeyrandiApplication/Analysis
  - Sources/VeyrandiApplication/AI
  - Sources/VeyrandiIntegrations/Analysis
  - Sources/VeyrandiIntegrations/AI
  - Sources/VeyrandiPersistence/Analysis
  - Sources/VeyrandiUI/Analysis
  - Sources/VeyrandiUI/AI/NativeAISettings.swift
  - Sources/VeyrandiUI/AI/NativeAIRouteMap.swift
  - Sources/VeyrandiUI/AI/NativeAIRouteThreads.swift
  - Sources/VeyrandiCore/Domain/Integration/AnalysisProposals.swift
  - Sources/VeyrandiCore/Domain/Integration/AnalysisRecords.swift
  - Sources/VeyrandiCore/Domain/Integration/AnalysisScope.swift
  - App/NativeAnalysisComposition.swift
  - App/NativeAIComposition.swift
---
# analysis-services Specification

## Purpose
Define consented native account analysis in Ask AI: the model route and its authorization, model output that selects facts without financial authority, the durable run lifecycle with interrupted, cancelled, and failed runs, protected history and review, the free conversation with validated amounts, and the reviewed application of a proposed change.

## Requirements

### Requirement: Consented native account analysis foundation

Application SHALL prepare immutable account facts from a trusted accepted
FinancialEngineRead. Core SHALL calculate every balance, deficit and coverage
state. Each request SHALL retain the exact principal, space, store, ledger
generation, access generation, financial cutoff, selected account units, run,
profile and explicit consent.

#### Scenario: Real on-device grounded account summary
- **WHEN** an eligible English on-device model receives explicitly consented synthetic account facts through the real ledger and history adapters
- **THEN** actual model generation selects valid stable fact identifiers and typed narrative structure, every displayed amount remains the exact Core fact and completed history survives store reopen

#### Scenario: Consent and current authority gate
- **WHEN** consent is revoked, expired, mismatched, or current principal, store or access generation differs from the reviewed read
- **THEN** generation is not dispatched and no generated result is accepted for that request; access changes also withhold historical facts through the history route

### Requirement: Native account analysis model route

The first native model adapter SHALL use only SystemLanguageModel on-device. It
SHALL reject remote recipients, remote profiles, unsupported language,
private-document scope and non-account domains before dispatch. It SHALL NOT
infer consent or silently use another model route.

#### Scenario: Russian or unavailable model
- **WHEN** the selected language is unsupported or the model is unavailable
- **THEN** preparation or dispatch identifies that exact state without generation, translation, remote fallback or a fabricated successful response

### Requirement: The settings page draws the data route

The analysis settings page SHALL draw the selected route: the data stays on
the device, or it leaves for a named recipient. For a cloud route, the page
SHALL name the payer. For OpenRouter, it SHALL show OpenRouter as a stop
before the model provider, and SHALL NOT name that provider: a request does not
select it, and the prefix of a model identifier names only the author. Each route row SHALL give its recipient and its
payer, also to VoiceOver and at the accessibility text sizes. The page SHALL
state that the app never changes the route itself. The drawing SHALL show the
stored preference and SHALL NOT start a request. It SHALL move only after a
change of the route or of the review, not when the page opens.

#### Scenario: Select another route
- **WHEN** the person selects a provider with a stored key and a model
- **THEN** the drawing shows the data leaving the device for that recipient and names the payer

#### Scenario: Analysis is off
- **WHEN** the person turns analysis off
- **THEN** no data leaves the device in the drawing, and the page states that Ask AI and cloud analysis are off

#### Scenario: The on-device model is unavailable
- **WHEN** the on-device route is selected and the device cannot run the model
- **THEN** the drawing has no point of analysis, the text below it states the reason, and the route does not change

#### Scenario: A provider is connected but the device is the route
- **WHEN** the on-device route is selected and a provider that serves AI-assisted entry has a stored key and a model
- **THEN** the page states that analysis on this device sends nothing, and that AI-assisted entry still offers a cloud provider

#### Scenario: The review is off
- **WHEN** the person turns off the review of the data
- **THEN** the page states that AI-assisted entry sends cloud requests without a review, and that Ask AI shows the data the first time after the app opens and then after a change of the route, the model, the key, the data scope, the prices or the analysis language, and the drawing opens the edge of the device if a cloud route is selected

#### Scenario: Reduced motion
- **WHEN** Reduce Motion or Low Power Mode is on and the route changes
- **THEN** the old drawing fades to the new one and no light moves along the threads

### Requirement: Model output selects facts without financial authority

The fixed questions of the service SHALL accept only typed narrative kinds and
stable fact identifiers. Application SHALL validate identifier membership,
distinctness and narrative compatibility against the immutable prepared facts.
The model SHALL NOT supply money, arithmetic, credentials or executable commands.
The free conversation adds prose under "Free conversation prose and amount
validation" and keeps these limits.

#### Scenario: Unknown or incompatible output
- **WHEN** generated output names a fact outside the prepared context or assigns an incompatible narrative kind
- **THEN** validation fails, no financial result is accepted and safe failed history retains the original request identity

### Requirement: Analysis context reuses run authorization

Context SHALL reuse the existing Core run authorization and manifest semantics
with resolved immutable calculation snapshots. No model output SHALL approve its
own financial application.

#### Scenario: No financial writer
- **WHEN** a model result completes
- **THEN** ledger generation, balances and accepted financial commands remain unchanged

### Requirement: Durable analysis lifecycle and explicit delivery failure

The application SHALL durably journal generation before model dispatch. It SHALL
retain completed, failed and cancelled records with their original source basis.
A failed journal write SHALL prevent dispatch. A failed final history write
SHALL return an explicit unsaved delivery associated with the original run
rather than claiming saved history.

#### Scenario: Initial history save fails
- **WHEN** the initial history transaction fails
- **THEN** no model call occurs and the request can be reviewed again without a false completed record

#### Scenario: Final history save fails after actual completion
- **WHEN** valid model output completes but final history persistence fails
- **THEN** delivery identifies the original completed result as unsaved, keeps it separate from unknown dispatch and does not show a saved acknowledgement

#### Scenario: Retry only a completed history receipt
- **WHEN** a completed unsaved result is retried under unchanged current authority
- **THEN** only its original journaled history transaction is retried, the original facts and run identity remain fixed, and no new model dispatch occurs

### Requirement: A failed question states its cause

When Ask AI cannot answer a question, the page SHALL state the cause of that failure. A failure of the model, an answer that does not match the records, and an answer with an amount that is not in the records SHALL each have their own text. No failure text SHALL say that the question was sent, and no failure text SHALL tell the person to check the accounts and access when the accounts and access did not cause the failure.

#### Scenario: The on-device model cannot answer a suggested question
- **WHEN** the on-device model is ready and fails to answer a question that Ask AI suggested
- **THEN** the page says that the model could not answer this question and offers to try again
- **AND** the text does not say that the question was sent or that the accounts and access need a check

### Requirement: Interrupted and cancelled analysis records

An interrupted generating record SHALL remain an unknown original attempt for
review and SHALL NOT trigger an automatic replay. Model cancellation SHALL
preserve a safe cancelled record and reject late output.

#### Scenario: Cancellation and interrupted history
- **WHEN** a dispatched task is cancelled or a retained generating record is reopened after interruption
- **THEN** cancelled or unknown state retains the original run and source basis, and no accepted result or automatic duplicate generation appears

### Requirement: Completion freshness and protected history
Before dispatch and delivery, Application SHALL recheck current repository authority. A ledger-generation change after model completion SHALL preserve the completed historical result with explicit changed-source freshness. It SHALL NOT claim that generation failed or replace original facts with a new read. A changed principal, store, access generation or denied read SHALL withhold financial facts. History queries SHALL first check current repository access.

#### Scenario: Records change during generation
- **WHEN** actual generation completes while ledger generation has changed but principal, store and access remain valid
- **THEN** the historical result retains its original exact facts and states the current generation differs; no financial command is applied

#### Scenario: Access changes during generation
- **WHEN** repository access is lost or its principal, store or access generation changes before delivery
- **THEN** delivery and history withhold the financial facts while preserving an appropriate original lifecycle receipt

### Requirement: Native account analysis review and history

Ask AI SHALL remain a pushed Analytics page. Before the first question, the page
SHALL show example questions from the records and the scope, and an explicit
statement of where the question and the data go. It SHALL show the model, the
model language, the readiness and the rule that answers change no records on
demand from that statement. An example question SHALL use the model language, both
on the page and in the request. A route that is not ready SHALL claim no
recipient, except that a state of the on-device model names this device. For
OpenRouter, the details and the review of the request SHALL state that OpenRouter
forwards each request to the provider of the model. Ask AI SHALL list excluded
notes, attachments, locations, other spaces and non-account domains.

#### Scenario: OpenRouter forwards the request
- **WHEN** OpenRouter is the route of Ask AI
- **THEN** the details and the review before the send state that OpenRouter forwards each request to the provider of the model

#### Scenario: Unavailable native model still explains its route
- **WHEN** the chosen device or language cannot run the on-device model
- **THEN** the native page states the actual readiness reason and offers the action that can change it, without dispatch, remote fallback or fabricated answer
- **AND** the example questions stay on the page and cannot start a request

#### Scenario: The model does not support the language
- **WHEN** the on-device model does not support the model language
- **THEN** the page says so, and offers English and the choice of another route
- **AND** after the choice of English the example questions change to English

#### Scenario: The book has no records
- **WHEN** the open space has no record or no account
- **THEN** the page states that there are no records and offers to add one, with no example question

#### Scenario: A question is in progress
- **WHEN** a request runs
- **THEN** the page shows the asked question, the processing state and a Cancel action until the run ends

#### Scenario: Protected and interrupted native result
- **WHEN** amounts are hidden, the page leaves the foreground, the person cancels, or current source authority changes
- **THEN** hidden output masks each amount and account name (model prose can still state a direction, owner decision 2026-11-05 follows `DESIGN.md` section 7), cancellation preserves the original lifecycle receipt, and changed authority withholds the original financial facts

#### Scenario: History-only recovery
- **WHEN** a completed result cannot be saved to history
- **THEN** the native page retains that original unsaved result and offers only a history-save retry, without another model request

### Requirement: Native account analysis review authorizes dispatch

The page SHALL show the data scope that the next question reads: its period and
accounts, editable before Send. Send on the device route SHALL be the affirmative
action, because no data leaves the device. While the switch "Review the data to
send" is on, a cloud route SHALL open the review of the exact payload before each
request. While it is off, a cloud route SHALL open that review when no approval in
memory covers the request. An approval SHALL cover only the same model, key, space,
accounts, period, currency, data domains, language and price date. When the review
opens, only Send in it SHALL dispatch. A scope, route or model-language change SHALL
invalidate an old review. Text that is typed but not sent SHALL NOT start a request.

#### Scenario: Native reviewed question and durable history
- **WHEN** the person sends a question with the visible scope, on the device route, after the cloud review, or on a cloud route with an approval that covers the request
- **THEN** the page replaces progress with the checked answer, states saved or unsaved history accurately, and the completed turn can be opened after relaunch

### Requirement: Free conversation prose and amount validation

Native Ask AI SHALL accept a free question. The model MAY write prose and SHALL write each amount as a token that names a value that Application calculated from the ledger. Application SHALL check the complete reply against the run context, and read the ledger again, before the answer shows as checked or is stored. Application SHALL show the amount of the value, never model text. The model SHALL be told to answer in the language of the question (owner decision 2026-12-23). A reply with an unknown token, a currency symbol, a currency code, an amount word, or a number that the count rule does not accept SHALL be refused with no sentence of it kept. Application SHALL drop evidence that names another item of the request, such as a category or a budget, and SHALL refuse a reply whose evidence names an item that the request does not hold (owner decision 2026-12-23).

#### Scenario: Reply with a checked amount
- **WHEN** a reply writes a token for a value of the run and names its evidence
- **THEN** the answer shows the exact amount of that value and its evidence chip
- **AND** hidden mode masks that amount

#### Scenario: Evidence that names a category
- **WHEN** the evidence of a sentence holds a value of the run and a category of the request
- **THEN** the answer shows with the evidence chip of the value only

#### Scenario: Reply with an unvalidated amount
- **WHEN** a reply writes an amount in its text, or a token that the run does not hold
- **THEN** the run state is refused with the failure `unverifiedAmount`
- **AND** no sentence of the reply stays on the page and no amount of the reply is stored as an answer

#### Scenario: Ledger changes during generation
- **WHEN** a value of the run changes before the reply check finishes
- **THEN** the run fails with `staleReview` and no sentence shows

### Requirement: Counts and periods in digits

A reply SHALL write a count or a period in digits, never in words (owner decision 2026-11-18). Application SHALL accept a number in the text only as a date in the form of the input (year-month-day), as a count that the request context bounds, or as a year or a day beside its month. Application SHALL refuse a number word or a currency word of any interface language, in words or in Chinese, Japanese or Korean numerals, and each other number, as `unverifiedAmount`; the reply language does not limit the word lists, because a model can answer in another language. Application SHALL ignore a listed word only when it is an ordinary word of the reply language, such as `due` in English or `sei` in German; `once` is a number word in every reply language except English. The forms of `one`, `один` and the like, and a single 一, are also pronouns or articles and are not number words here. A Thai number word is refused only beside a scale or counting word, so that an ordinary word with the same letters, such as สัมพันธ์ or บทบาท, passes; a Thai date MAY have a Buddhist year. Chinese, Japanese and Korean dates and count words count as dates and counts. A Vietnamese word is one syllable, so a syllable with an ordinary meaning, such as hai, năm or đồng, SHALL count as a number or a currency word only in a phrase with another number, scale or currency syllable; a number after ngày, tháng or năm is a day, a month or a year. Application SHALL read these Vietnamese phrases and calendar numbers only when the reply language is Vietnamese.

#### Scenario: Count and period in digits
- **WHEN** a reply writes "Spending rose over 3 days in 2 categories since 2026-10-01." and the context holds two categories and a period of more than three days
- **THEN** the sentence passes the check and shows as written

#### Scenario: Number word or bare number
- **WHEN** a reply writes "你花了三百元。", "You spent about fifty on food.", "Это заняло три дня.", "You spent 50 on food.", "There was a 1200 charge." or "It rose by 20%."
- **THEN** the run state is refused with the failure `unverifiedAmount`

### Requirement: Provisional streamed sentences

While the model writes, the page MAY show the complete sentences that arrived, in order, marked as provisional. This follows `DESIGN.md` section 7 and `docs/architecture/ai-and-insights.md`. Each provisional sentence SHALL pass the same amount check as the final answer and SHALL show a placeholder in place of each amount. The first sentence that fails the check SHALL end the provisional text. A refused, stale or failed reply SHALL show its failure state in place of the provisional text.

#### Scenario: Sentences arrive before the reply is complete
- **WHEN** two complete sentences of a reply arrived and the second one names a value token
- **THEN** the page shows both sentences as provisional, with a placeholder in place of the amount
- **AND** the amount shows only after the complete reply passes the check

#### Scenario: Streamed sentence with an unvalidated amount
- **WHEN** a streamed sentence writes an amount in its text
- **THEN** that sentence and each later one do not show as provisional text

### Requirement: Conversation threads

A follow-up SHALL join a thread only while the source basis, selected accounts, period, model, provider and key stay the same. Otherwise a new thread SHALL start. Each turn SHALL have its own run and consent. A completed turn SHALL stay durable and immutable.

#### Scenario: Same-scope follow-up
- **WHEN** a person asks again with no change to the scope, route or source
- **THEN** the new run joins the thread and the model receives the earlier turns

#### Scenario: Changed source
- **WHEN** a record changed after the earlier turn
- **THEN** Application refuses that thread with `threadChanged` and the page starts a new thread

#### Scenario: Restart
- **WHEN** the app restarts after completed turns
- **THEN** the history shows each turn with its question and its answer

### Requirement: Reviewed application of a proposed change

A model reply SHALL only propose a change. A proposed change SHALL apply only after the person activates Apply in the change preview, through the same reviewed record command as a manual edit. Application SHALL compare each change with the revision that the run saw. Each row SHALL report its real result. Generation SHALL have no write path.

#### Scenario: Apply a reviewed change
- **WHEN** a person applies an included change whose record has not changed
- **THEN** the ledger accepts one reviewed command and the row shows Saved

#### Scenario: Reply never writes
- **WHEN** a reply with changes completes
- **THEN** the ledger receives no command until Apply

#### Scenario: Conflict at Apply
- **WHEN** the record changed after the run
- **THEN** the row shows Not changed with the conflict, and no command for that row reaches the ledger

#### Scenario: Partial failure
- **WHEN** one included change saves and a later one fails
- **THEN** the first row shows Saved and the later row shows Not saved with its reason

#### Scenario: Apply is cancelled
- **WHEN** the Apply task is cancelled after the first of two included rows was saved
- **THEN** the second row sends no command and shows no result, and the first row stays Saved

### Requirement: Count bounded by the request context

A count SHALL be a whole number of at most four digits before the word that it counts, in the form that agrees with the number; a Russian number MAY carry its ending and a Korean word MAY carry its particle. A Korean count word SHALL join its digits, and a Chinese, Japanese or Thai count word MAY follow its digits with no space between the words. Application SHALL refuse a count above the bound of its word: for a record, a payment or a charge, the records, subscriptions and planned payments of the context; for a category, an account, a subscription, a budget or a plan, those items of the context; for a period, the span of the context dates.

#### Scenario: Amount before a count word
- **WHEN** a reply writes "There were 1200 charges." or "It took 900 days." and the context holds two records and a period of two months
- **THEN** the run state is refused with the failure `unverifiedAmount`

#### Scenario: Part of a count
- **WHEN** a reply writes "Rose in 9 of 5 categories." or "You spent 1500 of 2026 on rent."
- **THEN** the run state is refused with the failure `unverifiedAmount`

#### Scenario: Russian number ending
- **WHEN** a reply writes "Рост в течение 3-х дней с 1-го сентября." and the context holds a period of more than three days
- **THEN** the sentence passes the check and shows as written

### Requirement: Year and day beside a month in digits

Application SHALL accept a year of four digits inside the years of the dates of the request context, when a word for a year follows it, or when no counted word follows it and a word that leads to a year ("in", "since", "в", a month name) stands before it. Application SHALL accept a day from 1 to 31 directly before or directly after its month name. It SHALL accept a number from 1 to 31 before 日, 号 or 號 as a day, with or without a month.

#### Scenario: Year and day beside a month
- **WHEN** the dates of the context are in 2026 and a reply writes "Spending rose in 2026." or "It rose on September 1, 2026."
- **THEN** the sentence passes the check and shows as written

#### Scenario: Year outside the context
- **WHEN** the dates of the context are in 2026 and a reply writes "It rose in 1999.", "You spent 2026 on food." or "There were 2026 charges."
- **THEN** the run state is refused with the failure `unverifiedAmount`

### Requirement: Analysis retains the originating selection
An analysis opened from a card SHALL keep its period, eligible accounts and data basis. Opening it SHALL send nothing.

#### Scenario: Two completed weeks
- **WHEN** the person asks about November 2–8 and November 9–15 on November 18
- **THEN** the prepared comparison uses those two weeks with the card's import selection

#### Scenario: Annual subscriptions
- **WHEN** the person asks about the next twelve months of subscriptions
- **THEN** the scope describes the future charges for that interval

### Requirement: Match the selected card facts
An analysis SHALL retain the meaning of the figures on the source card and require a new review when its source changes.

#### Scenario: Work equivalent
- **WHEN** the person asks about a work comparison
- **THEN** the prepared request uses that comparison and excludes unrelated spending
- **AND** the person confirms its cost and hours on the device or cloud route before the model runs

#### Scenario: Historical accounts
- **WHEN** a completed week contains expenses on a subsequently archived account
- **THEN** the analysis keeps the comparison consistent with the card or reports a scope change before sending

#### Scenario: Repeat an old question
- **WHEN** the same person asks again after another transaction
- **THEN** the app offers a fresh review with the selected period or a return to the source card and sends nothing automatically

#### Scenario: Converted comparison
- **WHEN** conversion leaves fractions of a minor unit across several categories
- **THEN** the prepared comparison uses the exact report totals before rounding and discloses conversion

#### Scenario: Repeat a saved work comparison
- **WHEN** the person reopens a work question from history with the same ledger generation
- **THEN** the app requires review of the saved cost and hours before another submission, even with a previous approval

#### Scenario: Review a converted comparison
- **WHEN** the app displays a weekly comparison in a reporting currency after conversion
- **THEN** the person can identify estimates during consent and in the answer, including with VoiceOver, without revealing hidden amounts

### Requirement: Preserve the facts behind a repeated question
An analysis SHALL keep the reviewed scope and distinguish missing conversion data from rounding.

#### Scenario: A week lacks a rate
- **WHEN** a selected week has an expense without a required rate
- **THEN** the person can see why comparison is unavailable and no partial change goes to the model

#### Scenario: Full refund
- **WHEN** spending and refunds cancel
- **THEN** the contributing records still count

#### Scenario: Repeat from a conversation
- **WHEN** a person repeats an earlier question after changing the scope
- **THEN** the app restores the relevant context or directs the person to review it again before sending

### Requirement: OpenRouter credential validation
The app SHALL validate the OpenRouter account response and model list before it replaces an active key. It SHALL use the checked catalog for the new key.

#### Scenario: Malformed response during key replacement
- **WHEN** a pasted key or a sign-in receives an empty or malformed account or model response with a successful HTTP status
- **THEN** the app rejects the change and keeps the active key, selected model and last accepted catalog

### Requirement: OpenRouter usage after an interrupted request
The app SHALL estimate an unknown charge only from two usage readings for the credential handle of the request.

#### Scenario: The key changes before the second reading
- **WHEN** an OpenRouter request fails with an unknown charge and another key becomes active
- **THEN** the app records one unknown charge without an amount and does not read usage from the new key

#### Scenario: The request has no credential handle
- **WHEN** the app cannot identify the key of an interrupted request
- **THEN** it keeps the charge unknown without making an account request
