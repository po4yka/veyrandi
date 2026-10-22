## ADDED Requirements

### Requirement: Warning-free native manual input accessory
The native manual-entry numeric input completion area SHALL complete input without invalid-frame runtime warnings. Done SHALL dismiss the keyboard without changing raw input or saving. Existing Save eligibility, draft decisions, privacy and native actionability requirements SHALL remain enforced.

#### Scenario: Incomplete numeric input completion without layout warnings
- **WHEN** the user types incomplete English amount `12.` and activates the native Done action once
- **THEN** the keyboard disappears and the exact raw amount remains `12.`
- **AND** Save remains unavailable and Keep editing retains the unfinished entry
- **AND** only explicit Discard removes the unfinished draft
- **AND** the original native flow produces no SDK runtime warnings

#### Scenario: Native completion action preservation
- **WHEN** numeric input has focus on an owned iPad test device
- **THEN** the existing native Done action remains enabled, hittable and visible with its existing identifier
- **AND** existing actionability and touch-target assertions remain enforced without coordinate fallback or retries

#### Scenario: Adaptive focused input actions
- **WHEN** an entry field has focus at ordinary or accessibility text sizes
- **THEN** one localized Done action and the existing Save action remain visible in one native action area
- **AND** compact height with field focus uses native navigation confirmation actions without a duplicate bottom action area
- **AND** other layouts retain the ordinary action row or regular-height accessibility stack
- **AND** controls have complete readable labels and hit regions of at least 44 by 44 points
- **AND** Done only ends focus and never changes raw input, saves or discards the entry
- **WHEN** focus ends
- **THEN** Done disappears and the existing Save area remains available under its unchanged eligibility rules

#### Scenario: Russian largest input actions through rotation
- **WHEN** the user opens a real manual entry at the largest Russian text size and types incomplete raw amount `12,`
- **AND** the focused form is shown in portrait and then landscape on iPhone or iPad
- **THEN** one localized Done and one localized Save remain complete and non-overlapping, either in the native navigation bar or in its form-owned bottom area
- **AND** both targets remain at least 44 by 44 points and clear the actual keyboard and system input assistant
- **AND** native navigation actions do not overlap the existing Cancel or Choose method controls
- **AND** the complete focused field and its separate visible caption remain below native navigation and above any bottom action area or keyboard UI without changing focus or raw input
- **AND** one ordinary Done activation in each pose dismisses the keyboard and removes Done while retaining exact `12,`, the unfinished form and unavailable Save
- **AND** no record is saved by Done

#### Scenario: Focus survives adaptive row direction changes
- **WHEN** a focused manual amount row changes between compact height and regular-height compact-width accessibility layout
- **THEN** its keyboard remains available without another field activation or a new focus assignment
- **AND** its exact raw input, separate readable caption and unchanged native input completion remain available
