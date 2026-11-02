# application-icon Specification

## Purpose
Define the single installed Veyrandi app icon and preserve its identity in system appearances.

## Requirements

### Requirement: Selected primary icon

The iPhone and iPad application SHALL use the approved Norn 04 artwork as its single primary app icon. It MUST preserve the visible face, hair, braid ribbon, and hood details. No alternate icon SHALL be advertised.

#### Scenario: Install the application

- **WHEN** a person installs the application on a supported iPhone or iPad
- **THEN** the Home Screen shows Norn 04 with the Veyrandi label
- **AND** the icon has no missing-artwork placeholder

### Requirement: Native icon appearances

The primary icon SHALL use native Default, Dark, Clear Light, Clear Dark, Tinted Light, and Tinted Dark rendering. The visible silhouette and source details MUST remain consistent without artificial seams from layer boundaries.

#### Scenario: Customize the Home Screen

- **WHEN** a person switches among the six icon appearances on a supported system
- **THEN** the installed icon retains the selected identity and a complete silhouette
- **AND** no horizontal cut or extra highlight crosses the face or neck

### Requirement: Faithful layered artwork

Retained native icon materials MUST preserve visible source detail when semantic parts are combined. Layer preparation MUST NOT assign part of a continuous exposed skin region to a textile surface.

#### Scenario: Inspect the neck of Norn 02

- **WHEN** the exact source parts and native render are inspected
- **THEN** the visible neck belongs to the face part through its actual clothing boundary
- **AND** no artificial bright stripe crosses it

### Requirement: Continuous native material boundaries

Retained native appearances MUST NOT add a bright artificial seam across continuous skin or at semantic cut edges. Color source pixels, masks, and visible source detail MUST remain exact.

#### Scenario: Inspect the Norn 04 Clear neckline

- **WHEN** effects 26 and 27 Clear renders are compared at full and Home Screen sizes
- **THEN** the neckline, hair, and braid retain natural source boundaries without an extra bright cut line
- **AND** exact Color assembly and Mono alpha remain unchanged

### Requirement: Readable tonal and optical hierarchy

The collection SHALL preserve recognizable silhouettes and material separation across native appearances. Optical placement SHALL be evaluated at small sizes and remain consistent across appearances.

#### Scenario: Inspect dark tinted symbols

- **WHEN** the selected dark tints render coins, ribbon, and textile
- **THEN** their source shapes remain distinguishable through tonal hierarchy
- **AND** the composition has no clipped foreground detail

### Requirement: Traceable system appearance acceptance

System captures MUST state runtime, device, wallpaper, tint, brightness, and size where applicable. Actual system surfaces and physical-device observations MUST be distinguished from static exports and unverified conditions.

#### Scenario: Review extended appearance evidence

- **WHEN** a reviewer opens the comparison
- **THEN** representative hue, luminance, background, and size observations link to original captures
- **AND** physical acceptance is claimed only for a connected signed iPhone that was actually inspected

#### Scenario: Inspect the physical primary icon across appearances

- **WHEN** the connected signed iPhone shows the current primary icon in Default, Dark, Clear Light, Clear Dark, Tinted Light and Tinted Dark
- **THEN** the review records each observed appearance and representative endpoint, middle and opposite endpoint positions of the lower tint control, without inventing numeric luminance
- **AND** any corrected artwork is checked again in the affected conditions without losing source details
- **AND** only isolated icon crops are published
- **AND** the owner's 2026-10-20 acceptance excludes photographic wallpaper and final restoration verification for this delivery, while the review retains both as unverified

### Requirement: Deterministic icon artifact validation

The public validation CLI SHALL fail for missing, corrupt, stale, unsafe, or inconsistent collection artifacts. It SHALL verify exact visible pixel assembly, masks, Mono alpha, native linked assets, exports, archives, the primary icon copy, and capture crops without external Python dependencies.

#### Scenario: Reject pixel drift with refreshed hashes

- **WHEN** a semantic part is changed and its file hash is refreshed without changing the canonical source
- **THEN** the CLI exits nonzero and identifies the assembly mismatch

#### Scenario: Reject inconsistent delivery copies

- **WHEN** the App icon, a native linked asset, archive member, or raw capture crop differs from its declared source
- **THEN** the CLI exits nonzero with an actionable path

### Requirement: Staged icon delivery coherence

The repository icon validator SHALL offer an index check that follows the complete eligible icon inventory. It SHALL reject staged bytes or LFS descriptors that differ from the validated working files, including new unstaged icon artifacts. The normal check command SHALL include this index check.

#### Scenario: An export returns to an older worktree base

- **WHEN** valid working files and current metadata include an export whose bytes match an older detached base, but the index still contains another export revision
- **THEN** the index check fails and names the inconsistent path
- **AND** it passes only after the reviewed bytes are staged

#### Scenario: Metadata or a new proof artifact is not staged

- **WHEN** an eligible metadata file differs from its index entry or a new eligible icon proof file has no index entry
- **THEN** the index check fails instead of accepting only the working collection

#### Scenario: Inspect a large staged inventory

- **WHEN** the staged icon collection contains many unique Git objects
- **THEN** the index check reads every object's metadata and content and returns a terminal result without blocking on Git input or output
- **AND** the same delivery coherence rules apply to every object
