## ADDED Requirements

### Requirement: Pending notification budget

Integrations SHALL keep the pending local notification requests of the app at or below 64, the number that the system keeps. The centers SHALL have these shares, in order of importance: daily logging 1, budget warning 7, upcoming due 32, purchase reminder 16, warranty reminder 8. A center SHALL keep the requests that fire first, and requests with the same fire date SHALL keep the order of the caller.

#### Scenario: Shares in full use
- **WHEN** the purchase center holds 16 requests and the warranty center holds 8 requests
- **THEN** the upcoming-due center schedules at most 32 requests, those that fire first

### Requirement: Unused notification shares are lent

The upcoming-due, purchase and warranty centers SHALL lend their unused shares to each other; the other two shares SHALL NOT be lent. A center that replaces its requests SHALL leave each other lending center the requests that it holds and, below its share, a reserve of one quarter of that share. The same pending requests SHALL always give the same result.

#### Scenario: Unused shares are lent
- **WHEN** the upcoming-due center replaces its requests while the purchase center holds 3 requests and the warranty center holds none
- **THEN** the upcoming-due center schedules at most 47 requests

#### Scenario: Owner takes its share back
- **WHEN** the upcoming-due center holds 41 requests, the warranty center holds 8, and the purchase center, which held 3, replaces its requests with 10
- **THEN** the purchase center schedules 7 requests
- **AND** after the next replacement of the upcoming-due center the purchase center can schedule 11

### Requirement: Lending follows the order of importance

A center SHALL schedule more than its share only when no center of higher importance holds its share or more.

#### Scenario: Center of higher importance at its share
- **WHEN** the upcoming-due center holds 32 requests and the warranty center holds none
- **THEN** the purchase center schedules at most 16 requests
