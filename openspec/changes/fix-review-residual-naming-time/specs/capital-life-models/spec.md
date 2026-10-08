## ADDED Requirements

### Requirement: Stable entity tags

Every `DomainEntity` type SHALL declare an explicit static `stableTag`. The tag of a type SHALL equal the declared name of the type, and no two types SHALL share a tag. An entity pointer SHALL keep the tag of its target type, and every order over entity pointers SHALL use the tag, never a name that the runtime derives from the module or the type.

#### Scenario: Order follows the tag

- **WHEN** two entity types have tags that sort in the opposite order of their declared names
- **THEN** pointers to them sort by the tag, in every input permutation, in a calculation basis and in the text of missing-record gaps

#### Scenario: Tags are unique and match the type name

- **WHEN** the tags of all domain entity types are listed
- **THEN** each tag equals its type name and no tag appears twice

## MODIFIED Requirements

### Requirement: Calculation snapshot and query invariants
A calculation query SHALL order its selection by space, stable type tag and identity. A calculation definition SHALL store source vintages sorted and without duplicates, and each vintage MUST be a valid name. A calculation result with an unavailable value MUST carry an unavailable coverage with the same reason. Snapshot creation MUST require active record metadata at the initial revision.

#### Scenario: Same identity in two spaces
- **WHEN** a selection holds pointers with the same type and UUID in two spaces
- **THEN** their order does not depend on the input order

#### Scenario: Unsorted vintages
- **WHEN** a definition is created with vintages b, a, b
- **THEN** it stores a, b

#### Scenario: Different coverage reason
- **WHEN** a result has an unavailable value with reason "x" and unavailable coverage with reason "y"
- **THEN** creation fails with an invalid-value error

#### Scenario: Trashed snapshot metadata
- **WHEN** a snapshot is made from trashed metadata
- **THEN** creation fails with an invalid-state error
