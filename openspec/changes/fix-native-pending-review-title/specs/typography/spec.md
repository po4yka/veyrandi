## ADDED Requirements

### Requirement: Retained review title is fully rendered
The native retained-command detail SHALL render its exact localized navigation title without ellipsis at the supported normal phone text size. It SHALL keep the native navigation typography and Done action. Title presentation SHALL NOT change the retained command, captured basis or save/recovery behavior.

#### Scenario: Failed save opens a readable retained review after relaunch
- **WHEN** a real failed-save review is retained and opened after relaunch on the phone
- **THEN** the complete title “Review unfinished changes” is visible in the navigation bar
- **AND** the entire title's bounds fit in the visible navigation bar and window
- **AND** pixel recognition reads the exact full phrase, with no truncated acceptance
- **AND** the original reviewed command can be confirmed once through the existing save action
