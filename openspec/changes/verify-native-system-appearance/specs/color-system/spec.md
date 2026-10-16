## ADDED Requirements

### Requirement: Stable native window appearance authority

The native application and privacy windows SHALL apply the accepted appearance mode through their own stable window authority. System SHALL follow the real OS interface style; explicit Light and Dark SHALL override it. A mode change SHALL preserve the current page and open native Settings state.

#### Scenario: Foreground System changes

- **WHEN** the accepted app remains foreground in System mode and the OS changes Light, Dark and Light
- **THEN** its actual opaque native account canvas follows each requested appearance with unchanged pixel barriers
- **AND** the accepted page and System setting preference remain present

#### Scenario: Return from a selected mode

- **WHEN** a person opens Settings from Capital, selects Dark and then returns to System
- **THEN** Settings stays open, real subsequent OS changes reach its native canvas, and closing it returns to Capital
- **AND** palette and accepted financial data remain unchanged

#### Scenario: Separate privacy window

- **WHEN** the lock or privacy window covers the scene
- **THEN** it retains the accepted appearance and existing opacity, visibility, accessibility and disclosure rules
- **AND** System follows the OS without retaining an earlier resolved source-window style
