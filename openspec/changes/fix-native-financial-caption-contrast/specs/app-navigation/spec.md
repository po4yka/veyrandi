## ADDED Requirements

### Requirement: Native financial read-only captions meet normal contrast
Native regular Difference captions, account currency captions, and balance-date captions SHALL meet the 4.5:1 normal text floor. Captions SHALL use the canonical secondary-label role required by DESIGN.md, through the generated ShellSecondaryLabel asset. Its base colors and four appearance alphas SHALL come from the unchanged token source; Estimate SHALL remain explicitly primary. Control tint, exact financial values, owner masking and reviewed source policy SHALL remain unchanged.

#### Scenario: Overview light captions
- **WHEN** a real accepted account is shown in light appearance with an empty report
- **THEN** actual Difference, ISO currency and balance-date glyphs meet at least 4.5:1 against their native surfaces

#### Scenario: Capital light values diagnostic
- **WHEN** an accepted personal debt is opened in light appearance
- **THEN** its regular readonly remaining principal, interest, fees and overpayment values meet at least 4.5:1 without changing their exact amounts


### Requirement: Native canonical secondary-label asset has complete generator parity
The color token tool SHALL generate and check ShellSecondaryLabel from system.labelBase and system.label2Alpha for light, dark, increased-contrast light and increased-contrast dark. A missing asset, changed RGB component or changed alpha SHALL fail the existing colorset check. Palette tint/ink assets and obsolete-tint cleanup SHALL keep their existing behavior. No palette, source token or HTML value SHALL change for this bridge.

#### Scenario: Four source appearance alphas
- **WHEN** the color token tool writes native colorsets
- **THEN** the secondary-label asset contains each original appearance base color and alpha without flattening the color onto a guessed surface

#### Scenario: Missing or drifted native secondary label
- **WHEN** the generated secondary asset is missing or one of its color/alpha components changes
- **THEN** the colorset check fails and names ShellSecondaryLabel
