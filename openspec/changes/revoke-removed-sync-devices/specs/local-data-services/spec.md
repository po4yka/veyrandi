## MODIFIED Requirements

### Requirement: Device removal
Remove device SHALL replace the iCloud copy of the book with a new copy under a new book key and a new recovery kit, and the removed device SHALL get neither. Only a device of the owner's iCloud account SHALL remove a device, and a record that another account writes in a shared zone SHALL change no key and no sync state. Join with the current kit SHALL let a removed device sync again. The confirmation SHALL state what the removal does and its limits.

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
- **THEN** the confirmation says that the removed device keeps the records that it already has, that each other device needs the kit code of the new kit and that only the Apple Account stops the writes of a removed device (a sign-out on that device, or a password change with the removal from the device list), and that the person does this first when a removal does not complete
- **AND** in a shared book it says that sharing stops and that the person invites the members again

### Requirement: Upload only under the key of the iCloud copy
A device of the owner SHALL upload only records sealed under a key of its own iCloud copy, and only while no stop is stored on it (requirement "A device stops until the person answers"). A record of a key epoch without a key on the device SHALL hold the change token for three syncs of that epoch only; when the key arrives later, the device SHALL fetch the zone again from the start.

#### Scenario: Copy deleted and turned on again
- **WHEN** device B deletes the iCloud copy and turns sync on again, and device C with one waiting command then syncs
- **THEN** C stops, iCloud holds no record of C, and the command of C still waits

#### Scenario: Key that never arrives
- **WHEN** iCloud holds a record of epoch 7 and a device without that key syncs four times
- **THEN** the first three syncs keep the change token, the fourth moves it on, and the record stays counted as unreadable

#### Scenario: Key that arrives later
- **WHEN** the key of epoch 7 arrives after the token moved on
- **THEN** the next sync reads the record and counts no unreadable record

#### Scenario: Book that had a member removal
- **WHEN** a device that holds epoch keys 1 to 3 of a copy moves to a new copy and then saves a record
- **THEN** the record is sealed under the key of the new copy, and the device holds no epoch key of the old copy

#### Scenario: Interrupted move
- **WHEN** a device stops while it enters a new copy
- **THEN** at its next start it holds the complete key set and state of the old copy or of the new copy, with the kit marks and the left copies that belong to it, and seals no record of one copy under a key of the other

#### Scenario: Sync state of another copy
- **WHEN** a device starts and finds a sync state that holds another salt than the copy in its Keychain item
- **THEN** it drops that sync state, starts a new one, and counts a record as uploaded only when the zone of its copy holds it

### Requirement: Missing cloud recovery key
When an enrolled owner loses access to the cloud recovery key, sync SHALL retain local records and pending writes. It SHALL distinguish a surviving copy from a removed copy. Sync SHALL continue only after the person answers on that device.

#### Scenario: Cloud key returns
- **WHEN** the cloud key disappears while the data zone remains and the owner has a pending edit
- **THEN** the app reports the missing recovery key and sends no writes, also after the key returns
- **AND** when the person answers "No" to the question, the device writes its key record back and sends the edit

## ADDED Requirements

### Requirement: A device stops until the person answers
A device SHALL store a stop when the key record in the default zone is not one that it knows, when the zone of its copy is missing and the person did not answer "No" for it, or when another zone holds a grant of a later removal for it. While stopped it SHALL not sync and SHALL write no key record, also while sync is off. Only an action of the person on that device SHALL end the stop: an answer, a kit proof, a removal that completes, or "Start again on this device".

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
- **AND** when the person selects "Write the key records of this copy", A writes the key record of the new copy with a conditional save

#### Scenario: Key record in the retired phase
- **WHEN** a device reads the key record of its own copy in the retired phase
- **THEN** the device stops and shows the question

#### Scenario: Zone key record deleted
- **WHEN** removed device B deletes the key record in the zone of the new copy, and a device of that copy then syncs
- **THEN** the device syncs, and shows a notice with the action "Write the key records of this copy"
- **AND** when the person selects it, the device writes the key record into its zone again

#### Scenario: Grant of a later removal
- **WHEN** device A removes device B, B writes the old key record back and makes the old zone again, and device C, whose grant is in the new zone, then syncs
- **THEN** C stops, uploads nothing, and shows first that a device was probably removed and that the kit code is necessary

#### Scenario: Copy that does not continue the copy of the device
- **WHEN** a stopped device answers "Yes", and the person enters a kit or a kit code of a copy whose key record holds no valid parent proof for the copy of this device
- **THEN** the device enters no copy, keeps the stop, shows the copy check of that copy, and says that this copy does not continue the copy of this device

#### Scenario: Other copy that the person does not know
- **WHEN** removed device B makes a zone with a grant for device A under a kit that B made, and its key record holds no valid parent proof for A's copy
- **THEN** A stores no stop, syncs in its own copy, and asks whether a device of the person shows that copy check
- **AND** when the person answers "No", the same zone gives no screen again

#### Scenario: Save that fails after the answer No
- **WHEN** the person answers "No" on a stopped device, and the conditional save of its key record fails
- **THEN** the stop ends, the device syncs in its own copy and shows the notice, and the same record in the default zone does not stop it again

#### Scenario: Grant that the person refused
- **WHEN** device C is still in the copy from before the removal of device B, B made the zone of that copy again with its stored key record and makes a zone whose key record holds a valid parent proof for that copy, with a grant for C that holds a kit that B made, C stops, and the person answers "No"
- **THEN** C syncs with its own copy, and the same zone does not stop C again

#### Scenario: Refused zone that changes
- **WHEN** the person answered "No" for a zone, and the key record or the grant for this device in that zone then changes
- **THEN** the device does not treat that zone as refused, and stops when it holds a grant of a later removal

#### Scenario: Notice for a safe change
- **WHEN** the key record in the default zone is that of a copy that the device left
- **THEN** the device syncs in its own copy and shows a notice, and stores no stop

#### Scenario: Count of stops
- **WHEN** a device stops for the third time since it entered its copy
- **THEN** the question screen says what the device read and shows the count 3

#### Scenario: Zone of the own copy is missing
- **WHEN** a device reads the key record of its own copy and the zone of that copy does not exist
- **THEN** the device stops and shows the question

#### Scenario: No with a missing zone
- **WHEN** a stopped device has no zone of its own copy in iCloud, and the person answers "No"
- **THEN** the device writes nothing, makes no zone, ends the stop, does not sync, and shows that the copy was removed
- **AND** its next start stores no stop for the missing zone

#### Scenario: Turn on after a stop for a missing zone
- **WHEN** a device stopped because the zone of its copy is gone, the person answered "No", and the person then selects "Delete iCloud copy" and turns sync on again on that device
- **THEN** the device makes a new copy whose key record holds a parent proof for the lost copy, and another device of the lost copy enters it with the new recovery kit

#### Scenario: Removal after a stop for a missing zone
- **WHEN** a device stopped because the zone of its copy is gone, the person answered "No", and the person then starts Remove device on it
- **THEN** the removal starts without a sync, counts the missing zone as deleted, and the device syncs in the new copy when the removal is complete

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
- **WHEN** the default zone holds an active key record, no zone of the book holds a key record, and the person turns sync on
- **THEN** the device writes its own key record over it with a conditional save and makes a new copy

#### Scenario: Turn on while a copy is open
- **WHEN** a zone of the book holds its key record, and the person turns sync on on a device with sync off
- **THEN** turn on is refused, and the message names Join and the deletion of each copy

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

#### Scenario: Record of no value under the name of a command
- **WHEN** removed device B writes a record of no value into the new zone under the name of a command before device A uploads that command
- **THEN** A does not count the command as uploaded, replaces the record with the sealed command, and a new device that joins gets the command
- **AND** when B replaces it three times, A keeps the command in its waiting set and says that another device changes the records of the copy

#### Scenario: Command save that reports a changed record
- **WHEN** the save of a command reports that the record on the server changed, and the record under that name does not open under a key of the copy
- **THEN** the device replaces that record with the sealed command and does not leave the command waiting in silence

#### Scenario: Command made during a removal
- **WHEN** the person saves a record on device A after the removal started and before it is complete
- **THEN** A uploads nothing to the old zone, and uploads that command to the new copy after the removal

#### Scenario: Removal that starts during a stop
- **WHEN** a stop is stored on device A and the person starts Remove device
- **THEN** the removal starts from the records that A holds, without a sync, and says so

#### Scenario: Deleted command record
- **WHEN** removed device B deletes the record of a command from the zone of the new copy, and a device that holds that command then syncs
- **THEN** that device uploads the command again

#### Scenario: Side store record of another device
- **WHEN** a device finds in the zone a side store record that opens under the key of the copy and differs from its local value
- **THEN** the device does not replace it by this rule, and the conflict rule of today applies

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

#### Scenario: No deletion after step 6 started
- **WHEN** the removing device started the write of the key record into the new zone, and the person then turns sync off or installs the app again while that key record is not in the zone
- **THEN** the device does not delete the new zone, offers no Cancel, writes the key record again, and completes the removal

#### Scenario: New zone deleted after step 6 started
- **WHEN** removed device B deletes the new zone after the removing device started the write of its key record
- **THEN** the removing device makes the zone again, writes the records and the key record again, and completes the removal with the same kit

#### Scenario: Removal that continues during a stop
- **WHEN** a removal is not complete and a stop is stored on the removing device
- **THEN** the removal continues without an answer, and the stop ends when the removal is complete

#### Scenario: Delete each copy
- **WHEN** the person selects "Delete each copy of this book in iCloud"
- **THEN** the screen shows the number of zones, deletes each zone of the book, and ends a removal that is not complete on this device

#### Scenario: Delete the earlier copies
- **WHEN** the person selects "Delete the earlier copies" on a device
- **THEN** the screen shows the number of zones, and the device deletes each zone of a copy that it left or of another copy that a joining removal of this device named, and no other zone; a zone that only a parent list names stays

#### Scenario: Cancelled removal
- **WHEN** the person cancels a removal after the new kit was shown and before the write of the key record into the new zone started
- **THEN** the key record in the default zone stays, iCloud holds no zone of the cancelled copy, and the screen says that the shown kit is not valid

#### Scenario: Pending removal after a reinstall
- **WHEN** the app is installed again on a device whose removal was complete in iCloud and not yet ended on the device
- **THEN** the device keeps the new zone, deletes the old zone, writes the signal, and a join with the kit of that removal enters the new copy
- **AND** when the write of the key record into the new zone had not started, the device deletes the unfinished zone and says that the removal was not done

#### Scenario: Devices that did not confirm
- **WHEN** device A removed device B and device C has not entered the kit code
- **THEN** A shows the kit code and lists C as not confirmed, until C writes its device record with its date of entry in the new copy
- **AND** when C's device record is missing in the new copy, A lists C as not confirmed

#### Scenario: Removal in a shared book
- **WHEN** the owner removes a device of a shared book
- **THEN** the new copy has no share, each member keeps a read-only local copy, and the owner can invite each member again

### Requirement: A device enters a copy only with a kit proof
A device SHALL enter a copy only with the whole kit, or with the kit code of the kit in its grant, and only when the kit opens the key record in the zone of that copy. It SHALL accept no kit that it held before, except for its own last copy. A device that has a last copy SHALL enter only a copy whose key record holds a valid parent proof for it. The key record in the default zone SHALL have no part in the proof.

#### Scenario: Remaining device confirms with the kit code
- **WHEN** device A removes device B, and the person enters the kit code that A shows on device C
- **THEN** C opens its grant, moves to the new copy, opens A's new records, and uploads its waiting commands under the new key

#### Scenario: Removed device restores the key record before a device syncs
- **WHEN** device A removes device B, B writes the old key record back, makes the old zone again, and deletes the grant for device C, and C then syncs
- **THEN** C syncs in the old copy and shows no question
- **AND** when the person enters the kit code that A shows in the sync settings of C, C moves to the new copy

#### Scenario: Join while the key record in the default zone is that of another copy
- **WHEN** a new device joins with the kit of the new copy while the default zone holds the key record of the old copy
- **THEN** the device enters the new copy, and stops at its first sync
- **AND** when the person answers "No", the device writes the key record of the new copy into the default zone and syncs

#### Scenario: Copy that is not open
- **WHEN** the person enters a kit on a device, and a zone of the book holds no key record
- **THEN** the device does not show the wrong-kit message for that zone, and says that a copy in iCloud is not open and that a device of that copy must write its key records

#### Scenario: Own last copy that a removed device made again
- **WHEN** a device with sync off joins with the kit of its last copy, and the key record in that zone differs from the one that the device stored
- **THEN** the device does not enter that copy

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

#### Scenario: More than 20 grants
- **WHEN** more than 20 zones hold a grant for device C whose kit C never held and whose kit opens the key record of its zone
- **THEN** C derives no more than 20 kit codes and asks for the recovery kit

#### Scenario: Device without a grant
- **WHEN** the person answers "Yes" on a stopped device and no zone holds a grant for this device
- **THEN** the device asks for the recovery kit and accepts no kit code

#### Scenario: Entry without a stop
- **WHEN** device C did not stop, and the person enters the kit code of a later removal in the sync settings of C
- **THEN** C moves to the copy of that removal

#### Scenario: Two removals behind
- **WHEN** device A removes device B and later removes device D, and device C, which did not move after the first removal, gets the kit code of the second
- **THEN** C enters the copy of the second removal, because its key record holds a parent proof for the copy that C is in

#### Scenario: Removal by a device that joined after an earlier removal
- **WHEN** device A removes device B, a new device E joins the copy of that removal with its kit, E removes device D, and device C, which did not move after the first removal, gets the kit code that E shows
- **THEN** C enters the copy of E's removal, because its key record holds a parent proof for the copy that C is in

#### Scenario: Kit of another copy in the sync settings
- **WHEN** a device with sync on and no stop gets, in "Enter a new kit or kit code", the recovery kit of a copy that does not continue its own
- **THEN** the device enters no copy, keeps syncing in its own copy, and shows the copy check of that copy with the question

#### Scenario: Copy check is no input
- **WHEN** the person enters the copy check of a kit where a device asks for a kit code
- **THEN** the device changes no key and counts one wrong kit code

#### Scenario: Parent list that a removed device writes again
- **WHEN** removed device B, which holds the kit of device C's copy from its grant, writes the key record in the zone of that copy again with another parent list, and the person enters the kit code of that copy on device A, which is in the copy of another removal
- **THEN** A enters no copy, because that key record holds no valid parent proof for A's copy

#### Scenario: Copy made from the copy of another removal
- **WHEN** removed device B makes a copy whose parent list names device C's copy, with a grant for device A, which is in the copy of another removal
- **THEN** A does not count that grant as a grant of a later removal, and enters no copy with the kit in it

#### Scenario: Move deletes no zone
- **WHEN** a device that made its copy with a removal of its own moves to another copy with a kit proof
- **THEN** it deletes no zone

#### Scenario: Turn on after the copy was deleted
- **WHEN** the zone of a device's copy was deleted, and the person deletes the iCloud copy and turns sync on again on that device
- **THEN** the key record of the new copy holds a parent proof for the deleted copy, and another device of the deleted copy enters the new copy with the new recovery kit

#### Scenario: Join into a copy that does not continue the last copy
- **WHEN** a device with sync off joins with a kit that it never held, and the copy of that kit does not continue the last copy of the device
- **THEN** the device enters no copy and names "Start again on this device"

#### Scenario: Start again on this device
- **WHEN** the person confirms "Start again on this device" on a device with sync off
- **THEN** the device keeps its records, holds no kit mark and no last copy, and a join with the recovery kit of the current copy enters that copy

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

#### Scenario: Device record with a sync ID of another key
- **WHEN** a device record holds the sync ID of device C and a public key that does not give that sync ID
- **THEN** the record counts as unreadable, is not in the list, and gets no grant

#### Scenario: Grant key after a reinstall
- **WHEN** the app is installed again on a device whose Keychain kept its grant key, and the device joins
- **THEN** its device record has the sync ID that it had before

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
- **THEN** the screen shows the kit, its kit code, and its copy check

### Requirement: A joining removal joins the copies of two removals
When two copies continue the same copy, no device of one SHALL enter the other. A device that finds such a copy SHALL show its copy check and move nowhere. After the person confirms that copy, Remove device SHALL make a copy whose key record holds a parent proof for both, so that the devices of both enter it with a kit proof. It SHALL write grants only to devices of its own list. A removal SHALL delete only the zone that its device leaves and its own unfinished zone.

#### Scenario: Two removals at once
- **WHEN** device A removes B while device C removes D from the same copy, and both removals are complete
- **THEN** neither A nor C enters the copy of the other, with a kit code or with the recovery kit, and each shows the copy check of the other copy
- **AND** when the person confirms that copy check on A and removes D there, the key record of the new copy holds a parent proof for both copies, C enters it with its kit code, and neither B nor D holds its kit

#### Scenario: Removal on a device that did not read an earlier removal
- **WHEN** device A removed B, B took the signal and the grant away from device C, and the person later removes device D on C, whose list still shows B
- **THEN** A stops at the signal of C's removal and does not enter C's copy, also when the person answers "Yes" and enters the kit code that C shows
- **AND** when the person confirms C's copy on A and removes D there, C enters the copy of that removal with its kit code

#### Scenario: Joining removals on two devices at once
- **WHEN** the person makes the joining removal on device A and on device C at the same time
- **THEN** the key record of each new copy holds a parent proof for both old copies, neither device enters the new copy of the other, and each device deleted only the zone of the copy that it left
- **AND** one more joining removal on A makes a copy that C enters with its kit code

#### Scenario: Devices that the other copy does not list
- **WHEN** the person starts a joining removal on device A, and the device list of the other copy lacks device D of A's list
- **THEN** A's list shows D as selected with the mark that it is not in the other copy, and the person can change the selection

#### Scenario: Devices that are new in the present copy
- **WHEN** the person starts a joining removal on device C, and C first read the sync ID of a listed device after it entered its present copy
- **THEN** C's list shows that device as selected with the mark that it is new in this copy, and the person can change the selection

#### Scenario: Joining removal with no device selected
- **WHEN** the person starts a joining removal and selects no device
- **THEN** the removal makes a new copy and a new kit, and writes a grant for each device of its own list

#### Scenario: Device that only the other copy lists
- **WHEN** a joining removal on device A is complete, and device E is in the device list of the other copy and not in A's list
- **THEN** the new copy holds no grant for E, and E enters it with the recovery kit

#### Scenario: Kit of the other copy without a grant
- **WHEN** the other copy holds no grant for device A, and the person confirms that copy on A
- **THEN** A asks for the recovery kit of that copy, does not enter it, and uses it only for the parent proof

#### Scenario: Joining removal that is cancelled
- **WHEN** the person cancels a joining removal before the write of the key record into the new zone started
- **THEN** the device still shows the copy check of the other copy, and a new joining removal can start

#### Scenario: Earlier copies and a carried entry
- **WHEN** the key record of a device's copy names a parent that this device did not leave and that no joining removal of this device named, and the person selects "Delete the earlier copies"
- **THEN** the device does not delete the zone of that parent

