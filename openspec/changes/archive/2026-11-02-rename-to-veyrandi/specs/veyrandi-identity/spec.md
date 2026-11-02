## ADDED Requirements

### Requirement: Public identity

The application SHALL use Veyrandi as its public name and dev.po4yka.veyrandi
as its bundle identifier. The developer SHALL remain po4yka.

#### Scenario: Read the shared identity

- **WHEN** a caller reads AppIdentity
- **THEN** name is Veyrandi, bundleIdentifier is dev.po4yka.veyrandi, and developer is po4yka

#### Scenario: Launch and restore the application

- **WHEN** the app launches, resumes, or relaunches
- **THEN** its home navigation title is Veyrandi

### Requirement: Technical identity

The package, modules, targets, scheme, and project SHALL use the Veyrandi prefix.
The repository and checkout folder SHALL be veyrandi. Tool environment variables
SHALL use VEYRANDI. The generated graph MUST match project.yml.

#### Scenario: Build and test the renamed graph

- **WHEN** the validation tools run
- **THEN** all modules resolve and all four test lanes remain available
- **AND** supported snapshot profiles compare against reviewed Veyrandi images

#### Scenario: Open the repository

- **WHEN** the owner opens the GitHub repository or its local checkout
- **THEN** each uses veyrandi and origin points to po4yka/veyrandi

### Requirement: Product idea

README SHALL state that Veyrandi is a phonetic reworking of Verðandi. It SHALL
explain that financial decisions determine how a person uses life time: work
turns time into money, and purchases, subscriptions, and savings show where that
resource goes.

#### Scenario: Read the product introduction

- **WHEN** a reader opens README
- **THEN** the name origin and the owner's life-time idea appear in the introduction

### Requirement: Preservation

The rename MUST retain existing local application data and recorded outcomes.
Historical evidence normalized to current names MUST carry a clear notice.

#### Scenario: Change an unpublished bundle identity

- **WHEN** the new development app is installed
- **THEN** existing app containers remain and no compatibility adapter is added
