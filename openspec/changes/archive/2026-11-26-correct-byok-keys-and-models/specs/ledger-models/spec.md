## ADDED Requirements

### Requirement: Recoverable provider key changes

If a change to the active credential fails to save, the previous credential SHALL remain usable. A successful removal SHALL disable its use.

#### Scenario: Settings cannot save

- **WHEN** the person replaces or removes an active key and the settings store rejects the write
- **THEN** the previous account remains usable and the app reports the failure.

### Requirement: Key recipient before validation

Veyrandi SHALL reject a recognized key for another provider before transmission and show the destination of the check before the user submits a key.

#### Scenario: Key belongs to another service

- **WHEN** a person enters an identifiable Anthropic key on the OpenAI page
- **THEN** the app sends no credential and identifies the input error.

### Requirement: Provider model response validation

A key check or catalog refresh SHALL accept only a valid model list response from its provider. A malformed response SHALL preserve the last accepted state.

#### Scenario: Invalid response body

- **WHEN** the model service returns an empty body or an invalid list with a successful HTTP status
- **THEN** the app reports failure and keeps the previous credential or catalog.

### Requirement: OpenAI model request compatibility

The OpenAI model picker SHALL offer only models present in the account catalog with a verified request format for Responses and strict JSON output.

#### Scenario: Model-specific request options

- **WHEN** the provider returns models with different reasoning options
- **THEN** each offered model uses compatible request options and other models are omitted.

### Requirement: Model catalog ownership

The list of models SHALL be bound to the credential used to fetch it. A late response for a replaced key SHALL NOT authorize selection or use with the new key.

#### Scenario: Account replacement

- **WHEN** a new key has access to a different set of models
- **THEN** only the new account catalog can confirm or replace its previous model selection.

### Requirement: Model availability in assisted entry

Ask AI and assisted entry SHALL verify the selected model against a current catalog for the active key before offering or using the cloud route.

#### Scenario: Selected model leaves the catalog

- **WHEN** the selected model disappears before the user sends a reviewed cloud entry or asks to count tokens
- **THEN** the app stops the request and keeps the input available.
