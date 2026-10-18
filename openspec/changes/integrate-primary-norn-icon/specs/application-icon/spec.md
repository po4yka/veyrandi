# Spec Delta

## Purpose

Define the single installed Veyrandi app icon and preserve its identity in system appearances.

## ADDED Requirements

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
