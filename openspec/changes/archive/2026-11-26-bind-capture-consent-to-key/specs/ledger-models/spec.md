## ADDED Requirements

### Requirement: Credential changes during AI-assisted entry

AI-assisted entry and Ask AI SHALL bind approval to the credential used to send the text. This includes a request to count tokens during AI-assisted entry.

#### Scenario: Credential changes before transmission

- **WHEN** the user reviews a cloud capture and the credential changes before generation or token counting
- **THEN** no reviewed text is sent with the replacement credential and the user can review the current route.

#### Scenario: Key replacement while Ask AI starts a reviewed request

- **WHEN** the user approves an Ask AI request and the credential changes after the readiness check
- **THEN** the request cannot use the replacement credential.
