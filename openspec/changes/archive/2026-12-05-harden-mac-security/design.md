## Context

Owner decisions of 2026-12-04, after the Mac security audit: 100 entities in one hour for an edit grant; the owner check for three actions; an HMAC for the grant and proposal files, with no agent access in a build that has no Keychain; a new kit and key at a device removal.

## Decisions

1. **Hourly total from the journal.** The write path sums the entities of the commands that the grant committed in the last hour, from the agent receipt of each journal record. A command that came from an approved proposal does not count, because the person reviewed it. No new counter file exists, so there is nothing to reset or forge outside the book. A proposal that left the queue after its 7 days of retention counts as a direct commit only inside the same hour, which cannot occur.
2. **Owner check with the existing authenticator.** `MacOwnerCheck` calls `LocalDeviceAuthenticator` with the device owner policy (Touch ID, Apple Watch, or the Mac password). A Mac with no password passes, because the system has no credential to ask for. The check does not replace the privacy cover: an inactive app shows the cover as before, and only the change from hidden to shown needs the check.
3. **A tag before the bytes.** A signed file is the 32 bytes of HMAC-SHA256 followed by the JSON bytes. The tag covers a purpose string and the bytes: `grants` for the grant file and the proposal identifier for a proposal file, so a signed proposal copied under another name fails. `NativeAutomationSeal` in the application module holds the calculation and gets the key from a closure; `NativeAutomationKeychain` in the integrations module supplies the key from the data-protection Keychain (generic password, after first unlock, this device only, not synchronized). The store keeps the seal optional: the Mac app always passes one; the Shortcuts grant file on iOS, where no other process can write the app container, and the development command-line tool pass none.
4. **File protection by volume capability.** `NativeBookDirectory` sets and verifies the complete-until-first-authentication class on each platform, and skips a Mac volume that does not report `volumeSupportsFileProtection`.

## Limits

- Owner decision of 2026-12-04 (second batch): the grant file holds an 8-byte generation number under the tag, and the Keychain holds the number of the last written file. A read refuses a file with a smaller number, so the grant file from before a revocation is refused. The file is written before the Keychain number, so a stop between the two steps leaves a file that is still accepted. A read that finds a larger number stores it in the Keychain, so the next written file gets a new number and two files never share one. A read takes the Keychain number before the file. When the Keychain number cannot be read, the file gives no access and takes no change. A proposal file has no generation number: an earlier signed proposal can return to the queue, where it still needs the person.
- The tag does not stop a process that can read the Keychain items of the app.
- One proposal file with a wrong tag makes the queue unavailable and stops each agent write until the file is removed. This is the earlier behavior for an unreadable file, and a test holds it. A grant file with a wrong tag gives no access, and the next token or revocation replaces it with a new signed file, so its earlier grants end. After a lost Keychain key the person makes a new token and removes the old proposal files.
- A second owner check does not start while one is open.
- The usage time file of a grant and the staged import files have no tag.
- A debug build that runs with the Mac test book variable skips the owner check and uses a fixed test key, so the desktop UI tests of an ad-hoc build can run.
- The Keychain path of the key needs a build with a signing team; the package tests use a fixed key.

## Device removal

The fourth decision is not in this change. `revoke-removed-sync-devices` already holds a reviewed design for a new kit and key at a removal, and the owner parked it on 2026-11-15: a removed device on the same Apple Account can fork the rotation chain, so the construction needs a trusted order or anchor first. A new kit and epoch without that anchor would repeat version 1 of that design, which failed its security review.
