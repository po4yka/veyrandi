## MODIFIED Requirements

### Requirement: Device removal
Remove device SHALL replace the iCloud copy of the book with a new copy under a new book key and a new recovery kit, and the removed device SHALL get neither. After the removed device reads the signal of the removal, it SHALL upload nothing, SHALL download nothing, and SHALL keep its records. Only a device of the owner's iCloud account SHALL remove a device; a member of a shared book SHALL get no Remove device action, and a record that another account writes in the shared zone SHALL have no effect on the keys or the sync state of a device. Join with the current kit SHALL let a removed device sync again. The confirmation SHALL state what the removal does and its limits.

#### Scenario: Removal during a sync of the removed device
- **WHEN** device A removes device B while B's sync is between its download and its own device record write
- **THEN** B's next sync uploads nothing, shows that sync stopped, and keeps B's records

#### Scenario: Removal from another account
- **WHEN** an editor signed in to another iCloud account writes a device record and a grant record in the zone of a shared book
- **THEN** every device of the owner keeps sync on and keeps its keys, lists no device for that record, and a removal writes no grant for it

#### Scenario: Removed device with a waiting command
- **WHEN** device B has one waiting command, device A removes B, and B then syncs
- **THEN** B uploads nothing, the new iCloud copy holds no record of that command, and the record stays on B

#### Scenario: Join after a removal
- **WHEN** a removed device joins again with the kit that the latest removal showed
- **THEN** it syncs, and the other devices list it again

#### Scenario: Removal confirmation states the limit
- **WHEN** the person asks to remove a device
- **THEN** the confirmation says that the removed device keeps the records that it already has, that each other device needs the kit code of the new kit and uses the old copy until then, and that only the Apple Account stops the writes of a removed device: a sign-out on that device, or a password change with the removal from the device list
- **AND** in a shared book it says that sharing stops and that the person invites the members again

### Requirement: Upload only under the key of the iCloud copy
Before each sync, a device of the owner SHALL read the key record of the book in the default zone and SHALL check the zone of its own copy. It SHALL sync only when that zone exists and the record is the key record of its own copy or of a copy that it left. For the record of a copy that it left it SHALL show a notice. In each other case of a read that succeeds, the device SHALL store a stop: it SHALL upload nothing, SHALL download no command, SHALL make no zone, SHALL write no key record, and SHALL keep its waiting commands, also when the key record of its own copy comes back and while sync is off. Only the person SHALL end the stop, on that device, with an answer to the question whether a device was removed or the iCloud copy was replaced on another device after this device entered its copy: "Yes" together with a kit proof, or "No", after which the device writes the key record of its own copy back. A record of a key epoch without a key on the device SHALL hold the change token for three syncs of that epoch only; when the key arrives later, the device SHALL fetch the zone again from the start.

#### Scenario: Copy deleted and turned on again
- **WHEN** device B deletes the iCloud copy and turns sync on again, and device C with one waiting command then syncs
- **THEN** C stops, iCloud holds no record of C, and the command of C still waits

#### Scenario: Key that never arrives
- **WHEN** iCloud holds a record of epoch 7 and a device without that key syncs four times
- **THEN** the first three syncs keep the change token, the fourth moves it on, and the record stays counted as unreadable

#### Scenario: Key that arrives later
- **WHEN** the key of epoch 7 arrives after the token moved on
- **THEN** the next sync reads the record and counts no unreadable record

#### Scenario: Copy replaced by a removed device
- **WHEN** device C entered the new copy, and removed device B then replaces the key record in the default zone with a key record of its own and writes a grant for C with a kit that B chose
- **THEN** C stops and moves to no copy, because the person holds no kit code that matches
- **AND** when the person answers "No", C writes its own key record back with a conditional save and syncs with its own copy

#### Scenario: Key record that comes back
- **WHEN** device C read the signal of a removal and stopped, and removed device B then writes the old key record back
- **THEN** C's next sync uploads nothing, downloads no command, and still shows the question

#### Scenario: Key record in the preparing phase
- **WHEN** a device that holds no turn on mark for it reads a key record in the preparing phase
- **THEN** the device makes no zone and stops

#### Scenario: Old key record restored
- **WHEN** removed device B restores the key record from before its removal, and device A, which made the removal, then syncs
- **THEN** A syncs in the new copy, writes no key record, and shows the notice that the key record in iCloud is that of an earlier copy
- **AND** when the person selects "Write the key record of this copy", A writes the key record of the new copy with a conditional save

#### Scenario: Zone of the own copy is missing
- **WHEN** a device reads the key record of its own copy and the zone of that copy does not exist
- **THEN** the device stops and shows the question

#### Scenario: No with a missing zone
- **WHEN** a stopped device has no zone of its own copy in iCloud, and the person answers "No"
- **THEN** the device writes nothing, makes no zone, and shows that the copy was removed

#### Scenario: Damaged key record
- **WHEN** the read of the key record succeeds and gives a record that the device cannot decode
- **THEN** the device stores the stop and writes nothing

#### Scenario: Sync off during a stop
- **WHEN** device C stored a stop, the person turns sync off on C, and then starts a join on C
- **THEN** C shows the question first, and refuses each kit that C held before for a copy that is not C's last copy

#### Scenario: Turn on that was interrupted
- **WHEN** a device wrote a key record in the preparing phase at turn on and stopped before the phase was active, and it starts again
- **THEN** it stores no stop and completes the turn on with the same key and the same kit

#### Scenario: Turn on over a key record without an open copy
- **WHEN** the default zone holds an active key record, no zone holds a key record with its salt, and the person turns sync on
- **THEN** the device writes its own key record over it with a conditional save and makes a new copy

#### Scenario: Book that had a member removal
- **WHEN** a device that holds epoch keys 1 to 3 of a copy moves to a new copy and then saves a record
- **THEN** the record is sealed under the key of the new copy, and the device holds no epoch key of the old copy

#### Scenario: Interrupted move
- **WHEN** a device stops while it enters a new copy
- **THEN** at its next start it holds the complete key set of the old copy or the complete key set of the new copy, and seals no record of one copy under a key of the other

### Requirement: Missing cloud recovery key
When an enrolled owner loses access to the cloud recovery key, sync SHALL retain local records and pending writes. It SHALL distinguish a surviving copy from a removed copy. Sync SHALL continue only after the person answers on that device.

#### Scenario: Cloud key returns
- **WHEN** the cloud key disappears while the data zone remains and the owner has a pending edit
- **THEN** the app reports the missing recovery key and sends no writes, also after the key returns
- **AND** when the person answers "No" to the question, the device writes its key record back and sends the edit

## ADDED Requirements

### Requirement: Device removal replaces the iCloud copy, the book key, and the kit
Remove device SHALL remove the devices that the person selects and SHALL create a new book key, a new recovery kit, and a new iCloud copy that holds the book under the new key. The person SHALL confirm the new kit before any write to iCloud. The old kit and the old book key SHALL open nothing in the new copy. The removal SHALL be complete when the new zone holds its key record. In a shared book the removal SHALL end sharing.

#### Scenario: Removed device keeps its keys
- **WHEN** device A removes device B, B keeps its book key and the old kit, and A then saves a record
- **THEN** B cannot open that record, and B still holds the records that it had before

#### Scenario: Old kit after a removal
- **WHEN** a device tries to join with the kit from before the removal, and iCloud holds no zone of the old copy
- **THEN** the join fails with the wrong-kit message and changes nothing

#### Scenario: Join with the new kit
- **WHEN** a new device joins with the kit that the removal showed
- **THEN** it syncs every record that the new copy holds, including those from before the removal

#### Scenario: Removed device writes into the new copy
- **WHEN** removed device B writes a command sealed under a key of the old copy into the zone of the new copy
- **THEN** every device of the new copy counts one unreadable record and does not have that command

#### Scenario: Records that the removing device cannot open
- **WHEN** the person asks to remove a device on a device where two records wait for an epoch key
- **THEN** the removal shows that two records will not be in the new copy, and continues when the person confirms

#### Scenario: Interrupted removal
- **WHEN** the removal stops after the new zone was written and before its key record was written
- **THEN** no other device can enter the new copy, and the next sync of the removing device completes the removal with the same kit and the same devices

#### Scenario: Lost reply
- **WHEN** the write of the key record into the new zone succeeds and the removing device does not get the reply
- **THEN** its next sync finds that key record in the new zone and completes the removal without a second copy

#### Scenario: Signal that cannot be written
- **WHEN** a removal is complete, and three conditional saves of the key record in the default zone fail because another device changes it
- **THEN** the removing device syncs in the new copy, saves nothing without the condition, and shows that the other devices got no signal and need the kit code

#### Scenario: Cancelled removal
- **WHEN** the person cancels a removal after the new kit was shown and before the removal is complete
- **THEN** the key record in the default zone stays, iCloud holds no zone of the cancelled copy, and the screen says that the shown kit is not valid

#### Scenario: No during a pending removal
- **WHEN** a device with a removal that is not complete stops because another device changed the key record, and the person answers "No"
- **THEN** the device continues the removal with the same kit and the same devices

#### Scenario: Pending removal after a reinstall
- **WHEN** the app is installed again on a device whose removal was complete in iCloud and not yet ended on the device
- **THEN** the device keeps the new zone, and a join with the kit of that removal enters the new copy
- **AND** when the removal was not complete, the device deletes the unfinished zone and says that the removal was not done

#### Scenario: Two removals at once
- **WHEN** device A removes B while device C removes D, both removals are complete, and A's signal is written first
- **THEN** C stops; after the person answers "Yes" and enters the kit code of A's removal, C moves to A's copy, deletes its own new zone, and shows that the removal of D is not in effect and that its kit must be destroyed

#### Scenario: Devices that did not confirm
- **WHEN** device A removed device B and device C has not entered the kit code
- **THEN** A shows the kit code and lists C as not confirmed, until C writes its device record with its date of entry in the new copy

#### Scenario: Removal in a shared book
- **WHEN** the owner removes a device of a shared book
- **THEN** the new copy has no share, each member keeps a read-only local copy, and the owner can invite each member again

### Requirement: A device enters a copy only with a kit proof
A device SHALL enter a copy only with the whole kit, or with the kit code of the kit in its grant, and only when the kit opens the key record in the zone of that copy. It SHALL accept no kit that it held before, except for its own last copy. The key record in the default zone SHALL have no part in the proof. The person SHALL be able to give the proof at any time, also when the device did not stop.

#### Scenario: Remaining device confirms with the kit code
- **WHEN** device A removes device B, and the person enters the kit code that A shows on device C
- **THEN** C opens its grant, moves to the new copy, opens A's new records, and uploads its waiting commands under the new key

#### Scenario: Removed device restores the key record before a device syncs
- **WHEN** device A removes device B, B writes the old key record back and makes the old zone again, and device C then syncs
- **THEN** C syncs in the old copy and shows no question
- **AND** when the person enters the kit code that A shows in the sync settings of C, C moves to the new copy

#### Scenario: Join while the key record in the default zone is that of another copy
- **WHEN** a new device joins with the kit of the new copy while the default zone holds the key record of the old copy
- **THEN** the device enters the new copy

#### Scenario: Wrong kit code
- **WHEN** the person enters a kit code on device C that does not match the kit in C's grant
- **THEN** C changes no key, uploads nothing, and asks again

#### Scenario: Ten wrong kit codes
- **WHEN** device C got 10 wrong kit codes since it entered its copy
- **THEN** C accepts only the recovery kit

#### Scenario: Old kit in a copy of a removed device
- **WHEN** removed device B makes a copy of its own under the kit from before its removal, and the person enters that kit on device C
- **THEN** C refuses the kit, says that the newest kit is necessary, and moves to no copy

#### Scenario: Old kit in a grant
- **WHEN** removed device B makes a copy of its own under the kit from before its removal with a grant for device C, and the person enters the kit code of that kit on C
- **THEN** C changes no key and uploads nothing

#### Scenario: Grant that a removed device overwrites
- **WHEN** removed device B replaces the grant that a removal wrote for device C with a grant that holds a kit that B made, and the person enters the kit code that device A shows
- **THEN** C changes no key, asks again, and accepts the recovery kit that A shows

#### Scenario: Two zones that pass
- **WHEN** two zones hold a grant for device C whose kit has the kit code that the person enters
- **THEN** C enters no copy and asks for the recovery kit

#### Scenario: Device without a grant
- **WHEN** the person answers "Yes" on a stopped device and no zone holds a grant for this device
- **THEN** the device asks for the recovery kit and accepts no kit code

### Requirement: Remaining devices get the new kit in a grant
Each device SHALL publish a public key in its device record and SHALL keep the private key on the device only. A device record with another key SHALL be another device in the list. A removal SHALL write one grant with the new kit for each device that its list showed and that the person did not select, and only the private key of that device SHALL open it. The person SHALL be able to remove with no grants.

#### Scenario: Grant for another device
- **WHEN** device C reads the grant that a removal wrote for device D
- **THEN** C cannot open it

#### Scenario: Device record with another key
- **WHEN** a device record shows the name of device C with another public key than the record that device A read before
- **THEN** A lists it as another device with its own date of first read, and the list marks the two equal names

#### Scenario: Device that moves keeps its sync ID
- **WHEN** device C moves to the new copy with the kit code
- **THEN** C's device record in the new copy has the sync ID and the public key that C had in the old copy

#### Scenario: Deleted device record
- **WHEN** the device record of device C disappears from the zone after device A read it
- **THEN** A still lists C, with the mark that its record was deleted

#### Scenario: Device that joined after the list was shown
- **WHEN** a device joins after device A showed the removal list and before the removal is complete
- **THEN** that device gets no grant and needs the recovery kit

#### Scenario: Removal with no grants
- **WHEN** the person selects that each other device needs the recovery kit
- **THEN** the removal writes no grant, and each other device asks for the recovery kit

#### Scenario: Kit code with the kit
- **WHEN** the person opens "Show recovery kit" on a device of the copy
- **THEN** the screen shows the kit and its kit code
