## ADDED Requirements

### Requirement: Ambiguous hidden account context needs explicit reveal
Native analysis SHALL require an explicit reveal before selecting, reviewing or generating a hidden account context whose selected currency has multiple active account units. The gate SHALL use the full accepted source read, not partial reviewed facts or retained history. It SHALL preserve selected identities, captured reviews, consent and history. One-account and distinct-currency hidden contexts SHALL remain usable. Reveal SHALL use the existing Hide amounts action and SHALL NOT dispatch a model or imply new consent.

#### Scenario: Two accepted EUR accounts while hidden
- **WHEN** two active EUR account units exist and amounts are hidden
- **THEN** neither ambiguous choice can be selected and a clear Show account details action reveals their actual names before selection

#### Scenario: Hide an already reviewed ambiguous context
- **WHEN** one EUR unit from a two-EUR source has already been reviewed and hidden mode is enabled
- **THEN** generation is blocked without clearing the original review or retained history until an explicit reveal

#### Scenario: Unambiguous hidden context
- **WHEN** a hidden source has one active unit per currency
- **THEN** selection, review and generation remain available with the existing explicit consent

### Requirement: A changed disclosure basis fails visibly without replacing the original
The native analysis Session SHALL keep the exact source-basis and selected-unit guards. A source-generation mismatch during Review or Generate SHALL publish a stale-review failure. A source store, principal or access mismatch during Generate SHALL publish an access-changed failure. Rejected generation SHALL preserve the original prepared request and retained history, and SHALL NOT invoke the model or write history. Busy and hidden-ambiguity guards SHALL remain unchanged.

#### Scenario: Accepted financial write after account review
- **WHEN** an actual accepted command advances the source after Review and Generate receives its current disclosure basis
- **THEN** Generate returns a visible stale-review failure without dispatch, while preserving the original prepared request and history

#### Scenario: Source changes between captured disclosure and preparation
- **WHEN** Review captures one disclosure basis and service preparation returns a different source generation
- **THEN** the Session publishes a stale-review failure without publishing mismatched prepared facts or dispatching the model

#### Scenario: Source authority changes after review
- **WHEN** Generate receives a different source store, principal or access revision
- **THEN** it publishes an access-changed failure and preserves the original prepared request and history without model dispatch
