## ADDED Requirements

### Requirement: Native Settings privacy caption contrast

The authentication explanation and Hide amounts footer in native Settings SHALL use the existing secondary-label role and meet the regular-text contrast floor on their actual surfaces. Their copy, Form layout, privacy actions and authentication authority SHALL remain unchanged.

#### Scenario: Meaningful captions in normal light appearance

- **WHEN** a user opens native Settings after first-account setup in normal light appearance
- **THEN** both complete captions remain visible and readable
- **AND** each actual native caption screenshot has at least 4.5:1 core-glyph contrast measured by the existing native pixel helper

#### Scenario: Caption fails the existing floor

- **WHEN** either meaningful caption is below 4.5:1
- **THEN** its native regression test fails and retains the actual crop, screen, frame, hierarchy and ratio
- **AND** no skipped assertion, filtered issue, altered floor or accepted baseline can make that result pass
