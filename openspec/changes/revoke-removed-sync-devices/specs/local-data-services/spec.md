## MODIFIED Requirements

### Requirement: Device removal
Remove device SHALL replace the iCloud copy of the book with a new copy under a new book key and a new recovery kit, and the removed device SHALL get neither. After the removed device reads the new key record, it SHALL upload nothing, SHALL download nothing, and SHALL keep its records. Only a device of the owner's iCloud account SHALL remove a device; a member of a shared book SHALL get no Remove device action, and a record that another account writes in the shared zone SHALL have no effect on the keys or the sync state of a device. Join with the current kit SHALL let a removed device sync again. The confirmation SHALL state what the removal does and its limits.

#### Scenario: Removal during a sync of the removed device
- **WHEN** device A removes device B while B's sync is between its download and its own device record write
- **THEN** B's next sync uploads nothing, shows that sync stopped, and keeps B's records

#### Scenario: Removal from another account
- **WHEN** an editor signed in to another iCloud account writes a device record and a grant record in the zone of a shared book
- **THEN** every device of the owner keeps sync on and keeps its keys

#### Scenario: Removed device with a waiting command
- **WHEN** device B has one waiting command, device A removes B, and B then syncs
- **THEN** B uploads nothing, the new iCloud copy holds no record of that command, and the record stays on B

#### Scenario: Join after a removal
- **WHEN** a removed device joins again with the kit that the latest removal showed
- **THEN** it syncs, and the other devices list it again

#### Scenario: Removal confirmation states the limit
- **WHEN** the person asks to remove a device
- **THEN** the confirmation says that the removed device keeps the records that it already has, that it cannot read a record saved after each other device confirmed the removal, that each other device needs the kit code of the new kit, and that only the removal of a device from the Apple Account device list stops its writes to iCloud
- **AND** in a shared book it says that sharing stops and that the person invites the members again

### Requirement: Upload only under the key of the iCloud copy
Before each sync, a device of the owner SHALL read the key record in iCloud. When the read gives anything other than the key record of the device's own copy in the active phase, the device SHALL store a stop: it SHALL upload nothing, SHALL download nothing, SHALL make no zone, SHALL write no key record, and SHALL keep its waiting commands, also when the key record of its own copy comes back. Only the person SHALL end the stop, on that device, with the recovery kit of the copy in iCloud, with the kit code of the kit that this device's grant holds, or with the answer that no device was removed and the copy was not replaced. A record of a key epoch without a key on the device SHALL hold the change token for three syncs of that epoch only; when the key arrives later, the device SHALL fetch the zone again from the start.

#### Scenario: Copy deleted and turned on again
- **WHEN** device B deletes the iCloud copy and turns sync on again, and device C with one waiting command then syncs
- **THEN** C fails with the key-replaced state, iCloud holds no record of C, and the command of C still waits

#### Scenario: Key that never arrives
- **WHEN** iCloud holds a record of epoch 7 and a device without that key syncs four times
- **THEN** the first three syncs keep the change token, the fourth moves it on, and the record stays counted as unreadable

#### Scenario: Key that arrives later
- **WHEN** the key of epoch 7 arrives after the token moved on
- **THEN** the next sync reads the record and counts no unreadable record

#### Scenario: Remaining device confirms with the kit code
- **WHEN** device A removes device B, and the person enters the kit code that A shows on device C
- **THEN** C opens its grant, moves to the new copy, opens A's new records, and uploads its waiting commands under the new key

#### Scenario: Wrong kit code
- **WHEN** the person enters a kit code on device C that does not match the kit in C's grant
- **THEN** C changes no key, uploads nothing, and asks again

#### Scenario: Ten wrong kit codes
- **WHEN** device C got 10 wrong kit codes for one key record
- **THEN** C accepts only the recovery kit for that key record

#### Scenario: Copy replaced by a removed device
- **WHEN** removed device B replaces the key record with a key record of its own and writes a grant for device C with a kit that B chose
- **THEN** C uploads nothing and moves to no copy, because the person holds no kit code that matches
- **AND** when the person answers that no device was removed, C writes its own key record back with a conditional save and syncs with its own copy

#### Scenario: Key record that comes back
- **WHEN** device C read the key record of a removal and stopped, and removed device B then writes the old key record back
- **THEN** C's next sync uploads nothing, downloads nothing, and still shows the question

#### Scenario: Key record in the preparing phase
- **WHEN** a device reads a key record in the preparing phase that it did not write, and iCloud holds no zone for it
- **THEN** the device makes no zone and stops

#### Scenario: Old key record restored
- **WHEN** removed device B restores the key record from before its removal, and device A, which made the removal, then syncs
- **THEN** A uploads nothing, writes no key record, and shows that an old key record is back
- **AND** when the person answers that no device was removed, A writes the key record of the new copy back and syncs

#### Scenario: Device without a grant
- **WHEN** the key record holds another key and the zone of that copy holds no grant for this device
- **THEN** the device asks for the recovery kit and accepts no kit code

#### Scenario: Book that had a member removal
- **WHEN** a device that holds epoch keys 1 to 3 of a copy moves to a new copy and then saves a record
- **THEN** the record is sealed under the key of the new copy, and the device holds no epoch key of the old copy

### Requirement: Missing cloud recovery key
When an enrolled owner loses access to the cloud recovery key, sync SHALL retain local records and pending writes. It SHALL distinguish a surviving copy from a removed copy. Sync SHALL continue only after the person answers on that device.

#### Scenario: Cloud key returns
- **WHEN** the cloud key disappears while the data zone remains and the owner has a pending edit
- **THEN** the app reports the missing recovery key and sends no writes, also after the key returns
- **AND** when the person answers that the copy was not deleted, the device writes its key record back and sends the edit

## ADDED Requirements

### Requirement: Device removal replaces the iCloud copy, the book key, and the kit
Remove device SHALL remove the devices that the person selects and SHALL create a new book key, a new recovery kit, and a new iCloud copy that holds the book under the new key. The person SHALL confirm the new kit before any write to iCloud. The old kit and the old book key SHALL open nothing in the new copy. A removal that stops before the key record changes SHALL change no other device. In a shared book the removal SHALL end sharing.

#### Scenario: Removed device keeps its keys
- **WHEN** device A removes device B, B keeps its book key and the old kit, and A then saves a record
- **THEN** B cannot open that record, and B still holds the records that it had before

#### Scenario: Old kit after a removal
- **WHEN** a device tries to join with the kit from before the removal, and iCloud holds the key record of the new copy
- **THEN** the join fails with the wrong-kit message and changes nothing

#### Scenario: Join with the new kit
- **WHEN** a new device joins with the kit that the removal showed
- **THEN** it syncs every record, including those from before the removal

#### Scenario: Removed device writes into the new copy
- **WHEN** removed device B writes a command sealed under a key of the old copy into the zone of the new copy
- **THEN** every device of the new copy counts one unreadable record and does not have that command

#### Scenario: Record that waits for a key
- **WHEN** the person asks to remove a device on a device where a record waits for an epoch key
- **THEN** the removal does not start

#### Scenario: Interrupted removal
- **WHEN** the removal stops after the new copy was written and before the key record changed
- **THEN** no other device changes its copy, and the next sync of the removing device completes the removal with the same kit and the same devices

#### Scenario: Lost reply
- **WHEN** the key record write of a removal succeeds and the removing device does not get the reply
- **THEN** its next sync finds its own key record in iCloud and completes the removal without a second copy

#### Scenario: Key record that changes during a removal
- **WHEN** three conditional saves of the key record fail because another device changed it, and the key record is still that of the old copy
- **THEN** the removal waits, the removing device shows that it is not complete, and it saves nothing without the condition

#### Scenario: Cancelled removal
- **WHEN** the person cancels a removal after the new kit was shown
- **THEN** the key record stays, iCloud holds no zone of the cancelled copy, and the screen says that the shown kit is not valid

#### Scenario: Two removals at once
- **WHEN** device A removes B while device C removes D, and A's key record write is first
- **THEN** C's removal does not complete, C asks for the kit code of A's removal, and C then shows that the removal of D must be done again

#### Scenario: Devices that did not confirm
- **WHEN** device A removed device B and device C has not entered the kit code
- **THEN** A shows the kit code and lists C as not confirmed, until C writes its device record in the new copy

#### Scenario: Removal in a shared book
- **WHEN** the owner removes a device of a shared book
- **THEN** the new copy has no share, each member keeps a read-only local copy, and the owner can invite each member again

### Requirement: Remaining devices get the new kit in a grant
Each device SHALL publish a public key in its device record and SHALL keep the private key on the device only. A device record with another key SHALL be another device in the list. A removal SHALL write one grant with the new kit for each device that its list showed and that the person did not select, and only the private key of that device SHALL open it. The person SHALL be able to remove with no grants.

#### Scenario: Grant for another device
- **WHEN** device C reads the grant that a removal wrote for device D
- **THEN** C cannot open it

#### Scenario: Device record with another key
- **WHEN** a device record shows the name of device C with another public key than the record that device A read before
- **THEN** A lists it as another device with its own date of first read, and the list marks the two equal names

#### Scenario: Deleted device record
- **WHEN** the device record of device C disappears from the zone after device A read it
- **THEN** A still lists C, with the mark that its record was deleted

#### Scenario: Device that joined after the list was shown
- **WHEN** a device joins after device A showed the removal list and before A wrote the key record
- **THEN** that device gets no grant and asks for the recovery kit

#### Scenario: Removal with no grants
- **WHEN** the person selects that each other device needs the recovery kit
- **THEN** the removal writes no grant, and each other device asks for the recovery kit

#### Scenario: Kit code with the kit
- **WHEN** the person opens "Show recovery kit" on a device of the copy
- **THEN** the screen shows the kit and its kit code
