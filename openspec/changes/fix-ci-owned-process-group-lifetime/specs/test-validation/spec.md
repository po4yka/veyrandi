## ADDED Requirements

### Requirement: Owned command groups retain a cleanup anchor

The native CI command helper SHALL retain its unreaped group leader until all
live group members have finished. It SHALL observe completion without releasing
this ownership anchor, preserve the actual command exit, and signal only a
verified owned group with live members. A zombie-only owned group SHALL be
reaped without group signals.

#### Scenario: A completed command has no live descendants
- **WHEN** an owned command exits with any status and its group contains no live members
- **THEN** cleanup reaps the original leader without signaling a zombie-only or recycled group and preserves the command status

#### Scenario: A command leaves live descendants
- **WHEN** an owned command exits or is interrupted while live owned group members remain
- **THEN** bounded cleanup retains its leader, terminates those members and reaps the leader, preserving timeout or cancellation and any cleanup denial

#### Scenario: The last live member exits before a signal
- **WHEN** group signaling returns EPERM after a live member was observed
- **THEN** cleanup finishes only if a fresh successful observation of the same unreaped owned group proves no live members; a live or unknown result preserves the original failure

#### Scenario: Metadata stays scoped to the owned group
- **WHEN** a command completes or needs cleanup
- **THEN** ordinary group cleanup queries only its exact owned PGID in modern Darwin mode with PID, PGID, effective UID and state
- **AND** only the separately specified late-exit proof may query its exact direct-child PID with parent identity
- **AND** a broad query, a different returned group, an unavailable observation or timeout cannot qualify successful cleanup

#### Scenario: The direct child exits before kqueue registration
- **WHEN** the exact owned PID and PROC/NOTE_EXIT registration returns EV_ERROR with ESRCH while Popen has not reaped the child
- **THEN** observation completes only after a single bounded modern ps query proves exactly one direct zombie child with matching PID, parent PID, PGID equal to PID and effective UID
- **AND** no wait, poll, group signal, retry or assumed success substitutes for that proof
- **AND** the unchanged group cleanup still handles all live descendants before reaping the leader and returning its actual zero or nonzero status

### Requirement: Owned command group cleanup fails closed

Unknown membership, a reaped leader, foreign ownership, live cleanup denial or
surviving live descendants SHALL fail closed. Original phase deadlines and
cancellation SHALL remain effective, and cleanup SHALL reap the direct child
even on failure.

#### Scenario: Ownership cannot be proved
- **WHEN** group metadata is malformed, unavailable, foreign or lacks the original unreaped leader
- **THEN** the helper does not signal that group and reports failure instead of assuming cleanup succeeded

#### Scenario: Late-exit ownership proof is not established
- **WHEN** the event identity, filter, NOTE_EXIT flag or error differs, or the direct-child proof is live, missing, malformed, duplicate, foreign, unknown, unavailable or already reaped
- **THEN** the original observation error remains a failure and the helper grants no command or native acceptance
- **AND** metadata timeouts and cancellation propagate unchanged, while existing bounded group cleanup still handles owned descendants, reaps only the owned direct child and preserves cleanup errors
