## 1. Agent write limit

- [x] 1.1 Send a write of an edit grant to review when the grant passes 100 entities in one hour. Test: 100 entities commit, the next call is a proposal, and a call one hour later commits.
- [x] 1.2 State the hourly total in the agent guidance, the level text of the Mac page, and the documents.

## 2. Owner check

- [x] 2.1 Ask for Touch ID or the Mac password before Show book, Show recovery kit, and Make token (two pages).
- [x] 2.2 Run the desktop UI tests that use these controls.
- [ ] 2.3 Operate the three controls in a release-configuration build and observe the system prompt, a cancel, and a pass. Done in part on 2026-12-04 in a signed debug build with no test book variable: "Show book" and "Make token" showed the prompt, passed after an answer, and did nothing after a cancel. Open: "Show recovery kit" and the release configuration.

## 3. Signed files

- [x] 3.1 Sign and verify the grant file and the proposal files with a key from a closure. Test: a changed, copied, or unsigned file is refused.
- [x] 3.2 Supply the key from the data-protection Keychain in the Mac app.
- [x] 3.3 In a build with a signing team, make a token in the app and read the book from the agent-mode process, so that both processes use one Keychain key.

## 4. File protection

- [x] 4.1 Set and verify the file protection class of the store files on a Mac volume that supports it. Test: an unprotected store file is repaired.

## 5. Acceptance

- [x] 5.1 Build the Mac target and review the final diff with an independent reviewer.
