## MODIFIED Requirements

### Requirement: Device removal
Remove device SHALL revoke the device in the book's signed rotation chain and SHALL stop sync on the removed device at its next download, even when that device was syncing while it was removed. A removal SHALL count only when a device of the person signed it; another account's removal SHALL change nothing and SHALL count as one unreadable record. Join with the current kit SHALL let a removed device sync again under a new sync device ID.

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
- **WHEN** a removed device joins again with the kit that the latest removal showed
- **THEN** it syncs under a new sync device ID, and the other devices list it again

#### Scenario: Removal confirmation states the limit
- **WHEN** the person asks to remove a device
- **THEN** the confirmation says that the device stops sync when it next connects and can still write records under the keys that it holds, and asks the person to open the app on the other devices
- **AND** in a shared book it says that the removal gives no confidentiality against that device

## ADDED Requirements

### Requirement: Device removal rotates the book key and the kit
Remove device SHALL list every other device with its join date, SHALL revoke the devices that the person selects, and SHALL create a new key epoch and a new recovery kit. Records sealed after the rotation SHALL use the new epoch. The new kit SHALL open every epoch; the old kit SHALL open no epoch of the stored chain and SHALL not join it. The person SHALL confirm the new kit before any cloud write; the pending key SHALL not seal records before the commit.

#### Scenario: Removed device keeps its keys
- **WHEN** device A removes device B, B keeps its book keys and the old kit, and A then saves a record
- **THEN** B cannot open that record or the new epoch, and B still opens the records that it held before

#### Scenario: Old kit after a removal
- **WHEN** a device tries to join with the kit from before the removal, and iCloud holds the real chain
- **THEN** the join fails and changes nothing

#### Scenario: Join with the new kit
- **WHEN** a new device joins with the kit that the removal showed
- **THEN** it opens every epoch and syncs every record, including those from before the removal

#### Scenario: Interrupted rotation
- **WHEN** the directory write of a removal fails after the pending key and kit were saved
- **THEN** no record uses the pending key, and the next sync of that device completes the rotation with the same kit

#### Scenario: Lost reply, then another rotation
- **WHEN** device A's removal save succeeds but A loses the reply, and device C saves a later removal before A syncs
- **THEN** A finds its own manifest in the chain, finishes that removal, accepts C's, and never uses its pending key again

#### Scenario: Lost reply, then a rollback
- **WHEN** A's removal save succeeds but A loses the reply, and B then restores the directory from before it
- **THEN** A saves the same manifest bytes again, and no device sees two different removals at that position

#### Scenario: Devices that the removed device added
- **WHEN** device B, while still authorized, joins new device IDs of its own, and the person then removes B
- **THEN** the removal list shows each of them with its join date, and every device that the person selects with B gets no key of the new epoch

#### Scenario: Remover that joined with the kit
- **WHEN** a new phone joins with the kit and then removes the lost phone
- **THEN** the new phone is in the roster of the new epoch and can remove another device later

### Requirement: The rotation chain is signed and only grows
Each join and rotation SHALL be a manifest that names its position, the previous manifest's hash, the key commitments, the authorized devices, and the cumulative revoked devices, signed by a device that it does not revoke; a removal's signer SHALL be authorized before it. A device SHALL accept only a chain that holds its last accepted manifest, and SHALL use an epoch key only when it matches the commitment of an accepted manifest.

#### Scenario: Removed device writes its own rotation
- **WHEN** removed device B writes a manifest after the manifest that revokes it
- **THEN** the other devices reject it, count one unreadable record, and keep their keys

#### Scenario: Removed device injects an epoch
- **WHEN** B adds an epoch record sealed under the old kit with a key that B chose
- **THEN** no device uses that key

#### Scenario: Rollback of the directory
- **WHEN** B restores a directory from before the rotation
- **THEN** a device that accepted the rotation keeps its head, rejects the older chain, and counts one unreadable record

#### Scenario: Member removal keeps the chain
- **WHEN** the owner removes a member of a shared book and later removes a device
- **THEN** both rotations are manifests of the chain, and every remaining member and device opens the newest epoch

#### Scenario: Removal of a full directory
- **WHEN** the directory is near its size limit
- **THEN** a device removal prunes the chain and succeeds, and a join or member removal over the limit is refused

#### Scenario: Pruned head
- **WHEN** a device that was offline finds a chain that no longer holds its head and that is newer
- **THEN** it uploads nothing and asks for the current kit

#### Scenario: Device record replayed or unsigned
- **WHEN** a device record has no valid signature from its device, or repeats an older counter
- **THEN** the device list ignores it

#### Scenario: Two removals at once
- **WHEN** device A removes B while device C removes D
- **THEN** the second removal builds on the first; B gets no key of either new epoch, and D gets no key of the epoch of the removal that revokes it

#### Scenario: Invalid manifest after the removal
- **WHEN** B appends an invalid manifest after the manifest that revokes it
- **THEN** every other device still accepts the removal and every valid manifest before the invalid one

#### Scenario: Wiped or rolled-back chain
- **WHEN** B deletes the directory or restores an older one after its removal
- **THEN** no device writes a new genesis, and a device that accepted the removal writes its accepted manifests back

### Requirement: Remaining devices get the new key without input
After a rotation, each authorized device SHALL get the new kit in a grant that only its private key opens and that the rotating device authenticated. A device SHALL apply a grant only with its accepted manifest. When the chain names an epoch whose key a device does not hold, the device SHALL upload nothing and SHALL show that it waits for the new key.

#### Scenario: Other devices keep syncing
- **WHEN** device A removes device B and device C syncs next
- **THEN** C opens its grant, gets the new kit and every epoch key, and opens A's new records without any input

#### Scenario: Grant from a removed device
- **WHEN** removed device B writes a grant for device C with a kit that B chose
- **THEN** C does not apply it and keeps using the epoch keys that it holds

#### Scenario: Device without its grant
- **WHEN** the chain names a newer epoch but this device's grant is missing
- **THEN** the device uploads nothing, keeps its commands, and shows that it waits for the new key
