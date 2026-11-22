## ADDED Requirements

### Requirement: Responsive file sync

File-provider work SHALL run away from the interface. A failed new bookmark SHALL preserve the accepted folder and its state.

#### Scenario: Responsive file sync remains correct

- **WHEN** A provider is slow or a chosen folder cannot be retained
- **THEN** The interface stays responsive and the accepted destination survives
