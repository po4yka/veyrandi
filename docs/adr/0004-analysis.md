# 0004. Decisions in Analysis

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: AI accuracy

- No amount of a reply is final until the values still match the ledger. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisExecution.swift`)
- The model writes no number, so the app never corrects an amount. Each amount is a value that the app calculated. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisInspection.swift`)
- A reply that holds an amount that the app did not calculate shows no sentence. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisModels.swift`)
- Streamed partial sentences have no authority. Only the returned reply is checked and kept. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisModels.swift`)
- The finance core calculates every amount of the spending aggregate. A reply only names amounts by token. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisSpending.swift`)
- The snapshot id of a domain derives from the manifest, so a run rebuilt from history names the same snapshot. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisValidation.swift`)

### VeyrandiApplication: AI context

- A small on-device context cannot hold the full record list. The person sees the count in the review. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisService.swift`)
- Every turn on the page shares one context, also a failed turn. Only a checked answer goes to the model. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisService.swift`)
- A record with a split or a transfer has no single category to propose, so only single-category records are offered. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisService.swift`)

### VeyrandiApplication: AI cost

- A reply that arrives and is then withheld still has the usage that the provider reported for it, so the run keeps that usage. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisExecution.swift`)
- A cancelled caller still needs its original attempt receipt saved, so the save runs in a detached task. This task has no financial writer. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisExecution.swift`)
- answeredByAnotherModel means the provider answered with another model than the reviewed one. The answer is complete and paid for, and it does not show. routeChanged is found before a send, so nothing was sent then. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisModels.swift`)
- mayHaveCharge is the one rule for may-still-charge on every screen. The record keeps the failure that sets it. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisModels.swift`)
- The run keeps its upper estimate at the dated prices of the review. A later price change or a model that left the price table does not change what the turn shows. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisModels.swift`)
- withheldUsage keeps the usage of a reply that arrived and was then withheld. The reply is not kept, but what the provider reported for it is, so the turn can state the charge. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisModels.swift`)
- The estimate uses the prices that the send uses: the model list of the provider first, then the price table. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisService.swift`)

### VeyrandiApplication: AI models

- contextSize is nil when the provider does not list the limit. Unknown is not small. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisModels.swift`)

### VeyrandiApplication: AI privacy

- A route changed after the review never runs the reviewed request elsewhere. The model ID, provider, and key handle must match. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisExecution.swift`)
- None of the cloud route states switches to another route. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisModels.swift`)
- Earlier turns join a thread only under the same source, scope, and route, so a thread never mixes contexts. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisService.swift`)
- A category fact gets a random identity for the model. It has no meaning outside this run. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisSpending.swift`)
- The on-device route sends nothing and costs nothing. A cloud route is paid by the person's own account, names every recipient of the reviewed model, and uses a stored key or sign-in of the same service. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisValidation.swift`)
- Reconstructed snapshots are evidence values only. Dispatch still rechecks the current trusted repository read. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisValidation.swift`)
- A domain that is on but has no complete item sends nothing. The manifest names it as omitted. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisValidation.swift`)

### VeyrandiApplication: AI review

- With the review switch of Settings off, a later question on the same route, key, scope, and price date sends without a new review. Any change opens the review again. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisInspection.swift`)
- needsReview always reviews a comparison with work time. It reviews no other request on the device route. A cloud route reviews each request while the switch is on, and otherwise when no approval covers the request. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisInspection.swift`)

### VeyrandiApplication: AI scope

- Balances have no period, so the run scope has none. The compared periods come from the cutoff. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisValidation.swift`)

### VeyrandiApplication: AI spending facts

- A reopen and the freshness check convert with the exchange rates of the review, never newer ones. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisSpending.swift`)
- The comparison period uses the same day numbers of the previous month. A day that the previous month does not have becomes its last day. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisSpending.swift`)
- complete is false when a report row has no value or a value was rounded to the currency, so a total can miss an amount or be approximate. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisSpending.swift`)
- Accounts in one currency use it with no rate. Accounts in several currencies convert at the rates of the request. A missing rate leaves a row without a value, so the totals are approximate. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisSpending.swift`)
- Each change is calculated once, so a failed calculation stops the question instead of ranking as zero. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisSpending.swift`)

### VeyrandiApplication: AI suggestions

- Facts that miss a row without a rate are not exact, so they give no category question. (`Sources/VeyrandiApplication/Analysis/NativeAskAISuggestions.swift`)

### VeyrandiApplication: Ask AI

- A sentence can name a NativeConversationValue, but only the app supplies its digits. The model never writes an amount. (`Sources/VeyrandiApplication/Analysis/NativeConversation.swift`)
- NativeConversationReply is raw model output. It has no authority until answer(_:) accepts it. (`Sources/VeyrandiApplication/Analysis/NativeConversation.swift`)
- An empty category identifier in a NativeConversationReply.Change removes the category. (`Sources/VeyrandiApplication/Analysis/NativeConversation.swift`)
- NativeConversationChange is a draft only. Only NativeConversationApply can turn it into a command. (`Sources/VeyrandiApplication/Analysis/NativeConversation.swift`)
- The review estimates the same request that the send uses. The estimate matches what the route receives. (`Sources/VeyrandiApplication/Analysis/NativeConversation.swift`)
- prompt() is the JSON that every model receives. It holds only the names and amounts that the data review disclosed. (`Sources/VeyrandiApplication/Analysis/NativeConversation.swift`)
- conversationValues keep one stable order, so the same source gives the same identifiers. A thread keeps its value tokens. (`Sources/VeyrandiApplication/Analysis/NativeConversation.swift`)
- answer(_:) is the single check between a model reply and the screen. It runs on delivery and on each load from history. (`Sources/VeyrandiApplication/Analysis/NativeConversation.swift`)
- An account move keeps the movement in the account currency. An entry with a rate holds its amount in another currency, so source and target accounts must share one currency. (`Sources/VeyrandiApplication/Analysis/NativeConversation.swift`)
- A stored reply passes the same check as a live reply each time it loads. (`Sources/VeyrandiApplication/Analysis/NativeConversation.swift`)
- NativeChangeSkip.notApplicable means the reviewed edit does not apply to the record, for example a refund, a linked record or an archived account. (`Sources/VeyrandiApplication/Analysis/NativeConversationApply.swift`)
- NativeChangeResult.unknown means the store did not report the outcome. The row claims neither saved nor failed. (`Sources/VeyrandiApplication/Analysis/NativeConversationApply.swift`)
- NativeBalanceEffect.change is nil when the balance has no anchored value at the cutoff. No exact change exists then. (`Sources/VeyrandiApplication/Analysis/NativeConversationApply.swift`)
- NativeConversationApply is the only path from a proposed change to a write. Only the person's Apply calls it. (`Sources/VeyrandiApplication/Analysis/NativeConversationApply.swift`)
- apply runs each row as one reviewed command. A failed row never hides a saved one, and cancellation keeps the saved results. (`Sources/VeyrandiApplication/Analysis/NativeConversationApply.swift`)
- balanceEffects compares the current book with the book after the reviewed command. A balance that is unknown before an opening has no exact change. (`Sources/VeyrandiApplication/Analysis/NativeConversationApply.swift`)
- blocker keeps a category row open, because the person can still choose another category. A tag or account edit that the command would skip cannot be included. (`Sources/VeyrandiApplication/Analysis/NativeConversationApply.swift`)
- Each Data scope list keeps a stable order, so the same source gives the same value tokens in a thread. An item without a complete exact amount is left out and no amount is estimated. (`Sources/VeyrandiApplication/Analysis/NativeConversationDomainSource.swift`)
- A budget with a record that has no rate is incomplete. budgets(read:cutoff:rates:) leaves it out. (`Sources/VeyrandiApplication/Analysis/NativeConversationDomainSource.swift`)
- Streamed sentences show as provisional text. An amount shows only after financial validation, so each value token shows as a placeholder. (`Sources/VeyrandiApplication/Analysis/NativeConversationProvisional.swift`)
- partialReply counts an object only when its closing brace has arrived. The open last object waits. (`Sources/VeyrandiApplication/Analysis/NativeConversationProvisional.swift`)
- Each streamed sentence passes the same amount check as the final answer. The first sentence that fails ends the provisional text, so nothing unchecked shows. (`Sources/VeyrandiApplication/Analysis/NativeConversationProvisional.swift`)

### VeyrandiApplication: Ask AI amount check

- Models also list a category or a budget of the request as evidence. This changes no amount, so the check drops that evidence and keeps the answer. Evidence that the request does not hold still refuses the reply. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- exactWords holds currency names that also occur inside ordinary words. They match as whole words only. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- wordParts match inside words. Compounds such as "полмиллиона" and "half-million" are refused too. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- Counts and periods are written in digits, so a number word can only stand for an amount. "one", "один" and "семью" stay out because they are ordinary words. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- The request context bounds each Counted kind. A number that exceeds the context cannot pass as a count, so an amount cannot pass as a count. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- The unit form must agree with the number. "a 900 payment" is refused and "3 payments" passes. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- countedStarts list the longest start first where two starts overlap. The order decides the match. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- "may" stays out of the month names because it is an ordinary verb. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- countedForms match whole words only. The instrumental singular stays out because "1500 платежом" states an amount. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- Only an upper-case ISO code counts as a currency. Lower-case codes are ordinary words such as "all" or "try". (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- containsUncountedNumber lets a digit number pass only as a date, a year, a day beside its month, or a count of a known unit within the context. Any other number can be an amount. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)
- In "3 of 5 records" the second number must be a count that the context holds. A year or a day after "of" does not make the first number a part. (`Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`)

### VeyrandiApplication: Money rounding

- A share can give a value with more decimals than the currency. The value is then quantized to the minor units and the facts are marked approximate. (`Sources/VeyrandiApplication/Analysis/NativeAnalysisSpending.swift`)

### VeyrandiIntegrations: On-device AI

- The on-device analysis session has no tools, provider credentials or cloud route. (`Sources/VeyrandiIntegrations/Analysis/FoundationModelsAnalysisModel.swift`)
- The fallback input size is a conservative byte upper bound. It is not reported as measured token usage. (`Sources/VeyrandiIntegrations/Analysis/FoundationModelsAnalysisModel.swift`)

### VeyrandiPersistence: Analysis storage

- A usage that reports no field is still a usage, so hasUsage is stored apart from its fields. A record with a reply holds it as the usage of that reply. A record without one holds the usage of a withheld reply. (`Sources/VeyrandiPersistence/Analysis/AnalysisWireRecord.swift`)
- The charge is not stored. It comes again from the stored prices and the token counts. (`Sources/VeyrandiPersistence/Analysis/AnalysisWireRecord.swift`)
- The stored prices give the same charge again. The price table of a later app version can differ, and the model list of a provider is not in the table. (`Sources/VeyrandiPersistence/Analysis/AnalysisWireRecord.swift`)
- The key reference of a cloud route is stored once, in the reviewed request. (`Sources/VeyrandiPersistence/Analysis/AnalysisWireRecord.swift`)
- The wire request stores the route, recipients, payer and key reference. It never stores the key itself. (`Sources/VeyrandiPersistence/Analysis/AnalysisWireRequest.swift`)

### VeyrandiUI: AI answers

- AskAITurnScope is the scope that the Ask AI page would ask with now. An answer of another scope is stale. (`Sources/VeyrandiUI/Analysis/NativeConversationTurn.swift`)
- Outside the Ask AI page, scope is nil. Only a records change makes an answer stale there. (`Sources/VeyrandiUI/Analysis/NativeConversationTurn.swift`)

### VeyrandiUI: AI changes

- An AI proposal reaches the ledger only when the person chooses the rows and activates Apply. (`Sources/VeyrandiUI/Analysis/NativeChangePreviewSheet.swift`)
- Each apply makes new commands, so a refused command is never sent again. The app releases its kept review. Only an unknown outcome stays in Unfinished changes. (`Sources/VeyrandiUI/Analysis/NativeChangePreviewSheet.swift`)

### VeyrandiUI: AI consent

- Only the affirmative account-context review command calls request. A cloud route names its recipients and the person own account as payer. (`Sources/VeyrandiUI/Analysis/NativeAnalysisConsent.swift`)
- A follow-up keeps the thread identity with its own consent. A thread gives no standing permission. (`Sources/VeyrandiUI/Analysis/NativeAnalysisConsent.swift`)
- approval keeps the last cloud request that the person sent from a review. It covers the next question while the review switch is off. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)
- A stop before the run was saved leaves no retained review to send again. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)
- Settings can change the review switch while this page stays open, so each ask reads it again. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)
- needsReview is true for each cloud request while the review switch is on. Otherwise it is true for a request that the last approval does not cover. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)
- A cloud route sends nothing until Send. The sheet states the real payload of this request. (`Sources/VeyrandiUI/Analysis/NativeConversationScope.swift`)
- The review is where the person agrees to the send. It lists the exact names, also in hidden mode. (`Sources/VeyrandiUI/Analysis/NativeConversationScope.swift`)
- The request review lists each name that the request sends, so the person sees the exact names before Send. (`Sources/VeyrandiUI/Analysis/NativeConversationScope.swift`)

### VeyrandiUI: AI cost

- A stopped or declined cloud run may already have reached the provider, so a charge is possible. (`Sources/VeyrandiUI/Analysis/NativeAnalysisResult.swift`)
- A cloud run that ended without a reported charge may have reached the provider after the request. (`Sources/VeyrandiUI/Analysis/NativeAnalysisResult.swift`)
- A reply that arrived was work that the provider can charge for, whatever stopped the run after that. (`Sources/VeyrandiUI/Analysis/NativeAnalysisResult.swift`)
- A reply that arrived and is hidden still states what the provider reported for it. (`Sources/VeyrandiUI/Analysis/NativeConversationTurn.swift`)

### VeyrandiUI: AI evidence

- A record removed after the answer stays out of the evidence list. The answer keeps its original value. (`Sources/VeyrandiUI/Analysis/NativeConversationEvidence.swift`)

### VeyrandiUI: AI failures

- retainedRequest keeps the request of the failure on screen. An action can then repeat its context after the form is gone. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)
- When the failure action already returns to the account context, New account summary would repeat it. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)

### VeyrandiUI: AI history

- A run in Trash returns until its thirty days end. Then it is gone. (`Sources/VeyrandiUI/Analysis/NativeAnalysisHistory.swift`)

### VeyrandiUI: AI privacy

- NativeAnalysisAccountDisclosure authorizes display only. It does not grant access to financial sources. (`Sources/VeyrandiUI/ModelDisclosure/NativeAnalysisAccountDisclosure.swift`)
- Hidden mode exports no amount and no account name. The export sheet states what an export holds before the share sheet opens. (`Sources/VeyrandiUI/Analysis/NativeAnalysisHistory.swift`)
- An exported run holds only the checked answer. It never holds the raw reply of the model. (`Sources/VeyrandiUI/Analysis/NativeAnalysisHistory.swift`)
- A typed question can hold an amount or an account name. Hidden mode therefore exports neither. (`Sources/VeyrandiUI/Analysis/NativeAnalysisHistory.swift`)
- NativeAskAISuggestionText.sent builds the question that is sent and kept in run history. It has no figure, so hidden mode, Ask again, and an export never show an amount from it. (`Sources/VeyrandiUI/Analysis/NativeConversationProvenance.swift`)
- A typed question can hold an amount or an account name. Hidden mode therefore shows neither. (`Sources/VeyrandiUI/Analysis/NativeConversationTurn.swift`)
- NativeConversationSentenceView writes amounts from Money and never from model text. Hidden mode then masks them like any amount. (`Sources/VeyrandiUI/Analysis/NativeConversationTurn.swift`)
- accountNames lists the names that hidden mode masks, also where the model repeats one in its prose. (`Sources/VeyrandiUI/Analysis/NativeConversationTurn.swift`)

### VeyrandiUI: AI provenance

- A stored answer is not new. Only an answer delivered after this load draws its checkmark. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)

### VeyrandiUI: AI readiness

- The runtime text is a raw system build string. The person needs only the readiness. (`Sources/VeyrandiUI/Destinations/AskAIRouteSheet.swift`)

### VeyrandiUI: AI routes

- A route that is not ready claims no recipient. An unavailable cloud route then never reads as this device. (`Sources/VeyrandiUI/Destinations/AskAIRouteSheet.swift`)
- A failure action never moves a request to another route. (`Sources/VeyrandiUI/Analysis/NativeAnalysisRecoveryButton.swift`)
- Veyrandi never moves a failed request to another route. The short route promise appears only with a retry or a route choice, once on this surface. (`Sources/VeyrandiUI/Analysis/NativeAnalysisRecoveryButton.swift`)
- A review names its route. After a route change, the app does not offer the reviewed facts for sending. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)
- A retry keeps the route and the approval. After a route change, only a new review can send the facts. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)

### VeyrandiUI: AI scope

- Owner decision 2026-11-09. Ask AI reads only the open space. (`Sources/VeyrandiUI/Analysis/NativeConversationScope.swift`)
- Records are always read. Each other domain joins only when the person turns it on. (`Sources/VeyrandiUI/Analysis/NativeConversationScope.swift`)

### VeyrandiUI: AI streaming

- provisional holds the provisional sentences of a streamed answer while it runs. It is empty before the first one and after the end. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)

### VeyrandiUI: AI threads

- A thread that no longer matches starts a new thread once, with a visible notice. The service refuses the old thread. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)

### VeyrandiUI: AI voice

- The Voice sheet in question mode saves nothing and shows no draft review. Ask hands the spoken question to the same request path as a typed one, so needsReview decides about the review in the same way. (`Sources/VeyrandiUI/Analysis/NativeAskByVoiceSheet.swift`)

### VeyrandiUI: Accessibility

- A screen reader never reads the four dots of a hidden amount. (`Sources/VeyrandiUI/Analysis/NativeConversationTurn.swift`)

### VeyrandiUI: Concurrency

- A second submit during the first await must not count as another attempt. (`Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift`)
