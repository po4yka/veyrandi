## MODIFIED Requirements

### Requirement: Grant token on each request

The server SHALL authorize each request with a token from the process environment or a token in the device-only Keychain under a registered grant identifier. The server SHALL reject a request when the token is absent, unknown, expired, or revoked. A rejection SHALL name its reason and SHALL contain no book data.

#### Scenario: Valid token

- **WHEN** the environment holds the token of an active grant
- **THEN** the server handles the request with the level of that grant

#### Scenario: Revoked grant

- **WHEN** the person revokes a grant in the app and the agent then sends a request with its token
- **THEN** the server rejects the request and names the revocation
- **AND** the reply contains no account, record, or amount

#### Scenario: Absent token

- **WHEN** the process has no grant token from either source
- **THEN** the server rejects each request and names the absent token

#### Scenario: Grant expires between two requests

- **WHEN** a grant expires after the first request of an agent
- **THEN** the next request fails and names the expiry

### Requirement: The Mac app signs the grant and proposal files

The Mac app SHALL write the grant file and each proposal file with an authentication tag from a key that only the device Keychain holds. The tag SHALL cover the purpose of the file, and for a proposal its identifier. The Mac app SHALL refuse a file whose tag is wrong or absent: such a grant file SHALL give no access, and such a proposal file SHALL NOT be shown or approved. When the key is not available, agent access SHALL fail.

#### Scenario: Changed grant file

- **WHEN** another process changes the level in the grant file
- **THEN** the token of that grant is refused

#### Scenario: Unsigned grant file

- **WHEN** another process replaces the grant file with a file that has no tag
- **THEN** no token is accepted

#### Scenario: New token after a refused grant file

- **WHEN** the person tries to make a token while the grant file has a wrong tag
- **THEN** the app leaves the unreadable file in place and asks the person to confirm replacement
- **AND** after confirmation the new signed grant file holds only the new grant

#### Scenario: Earlier grant file

- **WHEN** another process puts back the signed grant file from before a revocation
- **THEN** the revoked token is refused

#### Scenario: Changed proposal

- **WHEN** another process changes a waiting proposal file
- **THEN** the review queue does not show or approve that proposal

#### Scenario: Copied proposal

- **WHEN** another process copies a signed proposal file under another identifier
- **THEN** the copy is refused

## ADDED Requirements

### Requirement: Register a Mac agent without disclosing its token in arguments

The Mac connection command SHALL send the token through standard input to Veyrandi. Veyrandi SHALL store it in the device-only Keychain and give the client only a grant identifier. The Mac host SHALL use that token under the same authorization rules as a token from the environment.

#### Scenario: Connect a supported agent client

- **WHEN** the person enters a valid token at the connection command prompt
- **THEN** the command registers the Mac host with the grant identifier
- **AND** the token is absent from the client arguments and configuration
- **AND** the host refuses later requests after the grant ends
