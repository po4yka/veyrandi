## MODIFIED Requirements

### Requirement: Selected primary icon

The iPhone and iPad application SHALL use one primary app icon that the owner selected. The artwork SHALL be free in subject: it can be an abstract mark, an object, a character, or a combination of elements. It MUST keep one recognizable identity in each native appearance. No alternate icon SHALL be advertised.

#### Scenario: Install the application

- **WHEN** a person installs the application on a supported iPhone or iPad
- **THEN** the Home Screen shows the selected icon with the Veyrandi label
- **AND** the icon has no missing-artwork placeholder

#### Scenario: Replace the selected artwork

- **WHEN** the owner selects a new artwork, with or without a character
- **THEN** the application target holds one icon document with that artwork
- **AND** the installed application does not contain the former artwork

### Requirement: Native icon appearances

The primary icon SHALL use native Default, Dark, Clear Light, Clear Dark, Tinted Light, and Tinted Dark rendering. The visible silhouette and source details MUST remain consistent without artificial seams from layer boundaries.

#### Scenario: Customize the Home Screen

- **WHEN** a person switches among the six icon appearances on a supported system
- **THEN** the installed icon retains the selected identity and a complete silhouette
- **AND** no cut or extra highlight from a layer boundary crosses a continuous shape
