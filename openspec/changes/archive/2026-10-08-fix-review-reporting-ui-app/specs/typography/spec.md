## ADDED Requirements

### Requirement: Resilient font registration
The product SHALL register every bundled font face, and a face that is already registered SHALL count as available. It SHALL NOT stop at the first face that fails to register. A missing resource bundle SHALL leave the system font in use and SHALL NOT end the process.

#### Scenario: Face registered by another component
- **WHEN** one Geist face is already registered in the process
- **THEN** registration still makes all four faces available and display styles use Geist

#### Scenario: Missing resource bundle
- **WHEN** the UI resource bundle is absent from the host
- **THEN** a display style falls back to the system font and the process keeps running
