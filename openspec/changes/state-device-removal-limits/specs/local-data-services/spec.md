## MODIFIED Requirements

### Requirement: Device removal
Remove device SHALL stop sync on the removed device at its next download, even when that device was syncing while it was removed. Only a removal from the iCloud account that owns the device SHALL stop it; another account's removal SHALL change nothing and SHALL count as one unreadable record. Join with the kit SHALL let a removed device sync again. A removal SHALL NOT change the book key, and its confirmation SHALL say that a device that ignores the removal can keep reading and changing the space.

#### Scenario: Removal during a sync of the removed device
- **WHEN** device A removes device B while B's sync is between its download and its own device record write
- **THEN** B's next sync stops sync on B and keeps B's records

#### Scenario: Removal from another account
- **WHEN** an editor signed in to another iCloud account writes a removal for device B of a shared book
- **THEN** B keeps sync on and reports one unreadable record

#### Scenario: Removed device with a waiting command
- **WHEN** device B has one waiting command, device A removes B, and B then syncs
- **THEN** B stops sync, iCloud holds no record of that command, and the record stays on B

#### Scenario: Join after a removal
- **WHEN** a removed device joins again with the kit of the book
- **THEN** it syncs, and the other devices list it again

#### Scenario: Removal confirmation states the limit
- **WHEN** the person asks to remove a device
- **THEN** the confirmation says that the device stops sync and deletes its keys when it next connects, and that a device that someone else holds can ignore this and keep reading and changing the space
