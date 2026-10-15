## ADDED Requirements

### Requirement: Lifecycle fixtures exercise accepted native content

Lifecycle fixtures SHALL create the first account through real native setup in an isolated namespace. They SHALL retain original scene-state and app-switcher privacy assertions and SHALL inspect current account and analysis content.

#### Scenario: Account and analysis context survive lifecycle transitions

- **WHEN** the accepted app backgrounds, resumes and then relaunches with the same test namespace
- **THEN** analysis context and hidden state survive resume
- **AND** process relaunch returns to Overview with amounts shown and the saved account present

#### Scenario: Accepted content receives the app-switcher privacy cover

- **WHEN** an accepted root or Settings sheet enters the app switcher with amounts hidden
- **THEN** the original positive control, real system-card capture and image assertions execute unchanged
