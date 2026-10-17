## ADDED Requirements

### Requirement: Measured raster recognition input

Native complete-phrase recognition SHALL analyze actual screenshot pixels inside the measured visible text region. It SHALL retain original captures and geometry. It MUST fail for empty or invalid regions, missing text, ellipsis and unexpected recognized characters. It SHALL NOT repair the recognized phrase from the expected text.

#### Scenario: Leading decorative image in a combined native label

- **WHEN** the native label capture includes a decorative image before the complete title
- **THEN** recognition input excludes only pixels outside the measured title viewport
- **AND** the original complete title comparison remains exact

#### Scenario: Fractional native geometry

- **WHEN** native point bounds do not divide evenly on the actual screenshot grid
- **THEN** the recognition crop stays inside the measured viewport and actual raster bounds
- **AND** an empty or invalid crop fails instead of passing with accessibility text

#### Scenario: Scaled app-switcher image with a decorative leading symbol

- **WHEN** a visible Add positive control reads the actual scaled app-switcher card
- **THEN** it maps the complete measured title viewport after the native keyboard image into the actual card raster
- **AND** it recognizes those original pixels with the same exact complete-title comparison
- **AND** it retains the complete original card, measured geometry and raw recognition observations
- **AND** hidden-card privacy checks still inspect the complete card without this title crop
