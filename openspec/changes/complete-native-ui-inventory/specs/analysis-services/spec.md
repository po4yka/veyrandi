## ADDED Requirements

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

### Requirement: Model output selects facts without financial authority

Model output SHALL contain only typed narrative kinds and stable fact
identifiers. Application SHALL validate identifier membership, distinctness and
narrative compatibility against the immutable prepared facts. The model SHALL
NOT supply money, arithmetic, arbitrary financial prose, credentials or
executable commands.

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

Ask AI SHALL remain a pushed Analytics page. It SHALL show actual on-device
readiness, the selected model language, and an explicit on-device recipient
explanation. It SHALL list excluded notes, attachments, locations, other spaces
and non-account domains.

#### Scenario: Unavailable native model still explains its route
- **WHEN** the chosen device or language cannot run the on-device model
- **THEN** the native page states the actual readiness reason and offers a recheck without dispatch, remote fallback or fabricated answer

#### Scenario: Protected and interrupted native result
- **WHEN** amounts are hidden, the page leaves the foreground, the person cancels, or current source authority changes
- **THEN** hidden output omits financial direction and amounts, cancellation preserves the original lifecycle receipt, and changed authority withholds the original financial facts

#### Scenario: History-only recovery
- **WHEN** a completed result cannot be saved to history
- **THEN** the native page retains that original unsaved result and offers only a history-save retry, without another model request

### Requirement: Native account analysis review authorizes dispatch

The person SHALL select account units and a cutoff, approve that account-only
context, inspect the exact immutable Core facts, and explicitly start
generation. A context or model-language change SHALL invalidate the old review.
No default account selection or inferred consent SHALL authorize dispatch.

#### Scenario: Native reviewed account summary and durable history
- **WHEN** the person explicitly selects a synthetic account, accepts the disclosed local account-only context, reviews it and starts an eligible request
- **THEN** the page replaces progress with the validated grounded account facts, states saved or unsaved history accurately, and the original completed history can be opened after relaunch
