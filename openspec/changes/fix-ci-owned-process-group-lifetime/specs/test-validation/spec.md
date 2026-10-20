## ADDED Requirements

### Requirement: Owned command groups retain a cleanup anchor

The native CI command helper SHALL retain its unreaped group leader until all live group members have finished. It SHALL observe completion without releasing this ownership anchor, preserve the actual command exit, and signal only a verified owned group with live members. A zombie-only owned group SHALL be reaped without group signals. Unknown membership, a reaped leader, foreign ownership, live cleanup denial or surviving live descendants SHALL fail closed. Original phase deadlines and cancellation SHALL remain effective, and cleanup SHALL reap the direct child even on failure.

#### Scenario: A completed command has no live descendants
- **WHEN** an owned command exits with any status and its group contains no live members
- **THEN** cleanup reaps the original leader without signaling a zombie-only or recycled group and preserves the command status

#### Scenario: A command leaves live descendants
- **WHEN** an owned command exits or is interrupted while live owned group members remain
- **THEN** bounded cleanup retains its leader, terminates those members and reaps the leader, preserving timeout or cancellation and any cleanup denial

#### Scenario: Ownership cannot be proved
- **WHEN** group metadata is malformed, unavailable, foreign or lacks the original unreaped leader
- **THEN** the helper does not signal that group and reports failure instead of assuming cleanup succeeded

#### Scenario: The last live member exits before a signal
- **WHEN** group signaling returns EPERM after a live member was observed
- **THEN** cleanup finishes only if a fresh successful observation of the same unreaped owned group proves no live members; a live or unknown result preserves the original failure

#### Scenario: Metadata stays scoped to the owned group
- **WHEN** a command completes or needs cleanup
- **THEN** metadata observation queries only its exact owned PGID in modern Darwin mode with PID, PGID, effective UID and state
- **AND** a broad query, a different returned group, an unavailable observation or timeout cannot qualify successful cleanup
