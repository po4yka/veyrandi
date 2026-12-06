## MODIFIED Requirements

### Requirement: Selected primary icon

The iPhone and iPad application SHALL use one primary app icon that the owner selected. The artwork SHALL be free in subject: it can be an abstract mark, an object, a character, or a combination of elements. It MUST keep one recognizable identity in each native appearance. The application SHALL advertise no alternate icon other than the alternate icon that this specification names.

#### Scenario: Install the application

- **WHEN** a person installs the application on a supported iPhone or iPad
- **THEN** the Home Screen shows the selected primary icon with the Veyrandi label
- **AND** the icon has no missing-artwork placeholder

#### Scenario: Replace the selected artwork

- **WHEN** the owner selects a new artwork, with or without a character
- **THEN** the application target holds one primary icon document with that artwork
- **AND** the installed application does not contain the former artwork

### Requirement: Native icon appearances

The primary icon and the alternate icon SHALL use native Default, Dark, Clear Light, Clear Dark, Tinted Light, and Tinted Dark rendering. The visible silhouette and source details MUST remain consistent without artificial seams from layer boundaries.

#### Scenario: Customize the Home Screen

- **WHEN** a person switches among the six icon appearances on a supported system
- **THEN** the installed icon retains the selected identity and a complete silhouette
- **AND** no cut or extra highlight from a layer boundary crosses a continuous shape

## ADDED Requirements

### Requirement: Alternate icon with no sign

The iPhone and iPad application SHALL offer one alternate app icon: the glass coin of the primary icon with no sign. Its icon document SHALL keep the threads, the coin body, and the rim of the primary icon document with no change. The primary icon SHALL be the icon of a new installation. The Mac application SHALL have the primary icon only.

#### Scenario: Inspect the alternate artwork

- **WHEN** the six native appearances are exported from the alternate icon document
- **THEN** each export shows the coin and the threads
- **AND** no export shows a sign on the coin

#### Scenario: Inspect the installed icons

- **WHEN** the iPhone and iPad application is built
- **THEN** its bundle holds the primary icon and the alternate icon, each in the light, the dark, and the tintable appearance
- **AND** the bundle of the Mac application holds the primary icon only

### Requirement: Icon choice in Settings

Appearance settings SHALL list the primary icon and the alternate icon, each with a preview and a name, and SHALL mark the icon that the system shows for the application. A selection SHALL change the icon through the system. The mark SHALL follow the state of the system and not a stored preference of the application.

#### Scenario: Select the alternate icon

- **WHEN** a person selects the icon with no sign in Appearance settings
- **THEN** the Home Screen shows the coin with no sign
- **AND** Settings marks that icon as selected, also for an assistive technology

#### Scenario: Return to the primary icon

- **WHEN** a person selects the icon with the dollar sign after the alternate icon
- **THEN** the Home Screen shows the coin with the dollar sign
- **AND** Settings marks that icon as selected

#### Scenario: Start the application again

- **WHEN** the application starts again after a selection
- **THEN** Settings marks the icon that the Home Screen shows

#### Scenario: The system refuses the change

- **WHEN** the system reports an error for a selection
- **THEN** Settings keeps the mark on the icon that the system shows
- **AND** Settings states that the app icon did not change

#### Scenario: The system does not allow a change

- **WHEN** the system does not let the application change its icon
- **THEN** Appearance settings show no icon choice
