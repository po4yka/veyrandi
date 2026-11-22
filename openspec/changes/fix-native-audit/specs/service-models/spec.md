## ADDED Requirements

### Requirement: Scoped system output

Widget output SHALL preserve the configured financial scope and distinguish audiences. System output that must be withdrawn immediately SHALL contain no amounts that the operating system can retain.

#### Scenario: Scoped system output remains correct

- **WHEN** Privacy tightens or a selected widget scope cannot be read
- **THEN** The app blocks stale reads it controls and the widget retains its scope with safe content

### Requirement: Platform session completion

Audio and location work SHALL follow the lifetime of their requests. Background sync SHALL report actual changes and refresh affected mounted data. A temporarily busy space SHALL retain its pending link.

#### Scenario: Platform session completion remains correct

- **WHEN** The person stops audio, dismisses location, or receives a system link during work
- **THEN** Work stops at the request boundary and valid pending navigation survives
