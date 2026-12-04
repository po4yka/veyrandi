# Spec Delta

## ADDED Requirements

### Requirement: Member device key for shared book keys
After a join, a member device SHALL make a key pair on the device and SHALL publish the public key with proof that the device holds the invitation secret. The owner SHALL seal each book key for a member only for a public key with a valid proof. The private key SHALL stay in device-only protected storage.

#### Scenario: Key rotation after confirmation
- **WHEN** the owner rotates the book key after it confirmed the device key of a member
- **THEN** the member device opens the new key with its private key
- **AND** the invitation secret opens no key of the new epoch

#### Scenario: Substituted public key
- **WHEN** a person who holds the book key but not the invitation secret replaces the published public key of a member
- **THEN** the owner seals no key for the replaced public key
- **AND** the owner shows that the member needs a new invitation

### Requirement: Invitation secret ends after the first confirmed join
The invitation secret SHALL open book keys only until the owner confirms the device key of the member. After the confirmation the owner SHALL remove the keys that the secret opens, and the member device SHALL delete the secret.

#### Scenario: Old link after confirmation
- **WHEN** a person uses an invitation link after the owner confirmed the device key of its member
- **THEN** the join fails as an invitation that is no longer available
- **AND** no book key opens with the secret of that link

#### Scenario: Join before the owner syncs
- **WHEN** a member joined and the owner did not sync yet
- **THEN** the member reads the book with the keys that the invitation secret opens
- **AND** the device keeps the secret until the first key sealed for its public key opens

### Requirement: Invitation link form
An invitation SHALL be a universal link on a domain that the app declares, with the secret in the fragment. The app SHALL NOT accept an invitation through the custom URL scheme.

#### Scenario: Custom scheme invitation
- **WHEN** the app receives a `veyrandi://join` link
- **THEN** it opens no join sheet and changes nothing

#### Scenario: Universal link invitation
- **WHEN** the person opens an invitation link of the declared domain
- **THEN** the app shows the join preview with the space name and the role
