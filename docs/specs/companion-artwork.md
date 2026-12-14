---
paths:
  - docs/mascot.md
---
# companion-artwork Specification

## Purpose
Define the selected Nordic companion's visual identity and size-specific illustration review without changing native application flows.

## Requirements

### Requirement: Selected character identity

Companion artwork SHALL retain design 04's face, hairstyle, side braid with white thread, hood, and Scandinavian garment construction. Restrained dimensional shading SHALL be limited to this character and its props. App surfaces, charts, icons, and controls SHALL retain their existing rules.

#### Scenario: Simplified Nordic artwork

- **WHEN** a companion pose is adapted for a hint
- **THEN** the selected character and costume remain recognizable
- **AND** detailed embroidery and engraved fasteners do not return

### Requirement: Size-specific composition

Each of the twelve reviewed poses SHALL have a compact composition for 64 CSS pixels and a regular composition for larger review sizes. Compact poses SHALL emphasize the face and one readable gesture or prop. Poses in the same framing class SHALL keep a consistent apparent head scale and lower crop.

#### Scenario: Compact money and thread poses

- **WHEN** a reviewer views the money or thread poses at 64 CSS pixels
- **THEN** enlarged simple props remain distinct from the clothing and jewellery
- **AND** a text explanation remains available

#### Scenario: Regular framing

- **WHEN** all waist-up poses are viewed at the same size
- **THEN** the older explanation and thread poses no longer appear more distant than the added poses

### Requirement: Accurate gallery review

Both gallery groups SHALL use the selected light or dark appearance. A chosen image size SHALL equal the rendered square image dimensions on desktop and narrow screens. The page SHALL reflow cards instead of silently shrinking the image. Selecting 64 SHALL load compact artwork; larger sizes SHALL load regular artwork. Unknown size values SHALL select 144.

#### Scenario: Large artwork on a narrow screen

- **WHEN** the reviewer chooses 208 CSS pixels at a 390-pixel viewport
- **THEN** all twelve gallery images render at 208 by 208 CSS pixels
- **AND** the page has no horizontal overflow

#### Scenario: Dark appearance across the set

- **WHEN** the reviewer selects dark appearance
- **THEN** all twelve cards use the same dark review surface with readable captions and links

#### Scenario: Compact artwork selection

- **WHEN** the reviewer changes the gallery size from 96 to 64 CSS pixels
- **THEN** all twelve cards load their compact composition
- **AND** each displayed size is 64 by 64 CSS pixels

#### Scenario: Invalid review size

- **WHEN** a review address contains an unsupported image size
- **THEN** the gallery selects and displays 144 CSS pixels
