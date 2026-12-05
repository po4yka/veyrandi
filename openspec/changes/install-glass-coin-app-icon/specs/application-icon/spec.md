## ADDED Requirements

### Requirement: Glass coin artwork

The primary icon SHALL show one translucent glass coin with a raised dollar sign on a field of thin threads. The coin SHALL be the main element. The sign SHALL be quieter than the coin. The icon document SHALL keep the threads, the coin body, the rim, and the sign as separate layers, each with a light, a dark, and a monochrome drawing.

#### Scenario: Inspect the installed artwork

- **WHEN** the six native appearances are exported from the installed icon document
- **THEN** each export shows the coin, its sign, and the threads
- **AND** no export shows a part of a former artwork

## REMOVED Requirements

### Requirement: Faithful layered artwork

**Reason**: The requirement names the skin and the textile of a character portrait. The installed artwork has no character, and no icon document in the repository has those parts.

**Migration**: None. `Native icon appearances` keeps the rule that no cut or extra highlight from a layer boundary crosses a continuous shape.

### Requirement: Continuous native material boundaries

**Reason**: The requirement names the neckline, the hair, and the braid of the Norn 04 portrait, which is no longer installed.

**Migration**: None. `Native icon appearances` keeps the seam rule for each continuous shape.
