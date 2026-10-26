## ADDED Requirements

### Requirement: Local restore input completion preserves recovery authority

The native local-restore view SHALL expose one localized native Done confirmation action only while its existing recovery-code SecureField is focused. The whole target SHALL be at least44 by44 points, enabled, hittable and show its complete label. Done SHALL clear only that focus and dismiss the keyboard without changing raw code, preparing a restore or granting disclosure. The view SHALL NOT contribute a keyboard toolbar host.

#### Scenario: Recovery code completion precedes review

- **WHEN** a person activates Done during recovery-code input
- **THEN** the keyboard and input Done disappear while the entered code, selected source, destination name and original pending identity remain unchanged
- **AND** the original Review eligibility and resume-versus-prepare authority still decide whether an operation may start
- **AND** the complete original before-Save restore/discard assertions, empty SDK runtime-warning array and own-device cleanup are required for qualification

#### Scenario: File choice and revoked disclosure

- **WHEN** recovery code is not focused, including file choice, or disclosure is revoked
- **THEN** Restore contributes no input Done or keyboard toolbar host
- **AND** original importer cancellation, retained preparation, retry/discard and busy predicates remain unchanged
- **AND** loss of disclosure, disappearance, successful review and discard retain their original recovery-code wiping rules


#### Scenario: Cold system file destination readiness precedes Restore

- **WHEN** the existing backup export requests a native system file destination and its remote service has not started
- **THEN** the fixture waits at most60seconds for the actual system Save action after the original export action
- **AND** expiry still fails without another tap, retry, substitute destination or delivery claim
- **AND** the original On My iPhone, verified file delivery and Restore assertions remain required
- **AND** application-action and code Done waits remain ten seconds and the whole method retains its600-second bound

#### Scenario: Existing Restore journey qualifies Done without secret artifacts

- **WHEN** the original complete Restore journey has entered the real recovery code and is ready for its existing single Done activation
- **THEN** it captures only the original native Done bar, checks one complete Done label and a clear enabled44-by44 target, and activates Done once
- **AND** the original keyboard/Done disappearance predicate remains required while Boolean comparisons retain the secure field value and destination without printing recovery text
- **AND** the same input route remains without prepared or saved acknowledgement until the original explicit Review
- **AND** no full-window image, full AX tree or plaintext recovery-code diagnostic is added
- **AND** actual verified delivery, review, failed retention, discard, financial relaunch facts and all existing timeout bounds remain required
