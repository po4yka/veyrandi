# Tasks

## 1. Crypto and storage

- [ ] 1.1 Confirm the X-Wing HPKE suite and the key types against the iOS 27 and macOS 26 SDK interfaces, and record the exact type names in design.md; verify with a package build
- [ ] 1.2 Add HPKE seal and open for a member grant and the member-key proof to the sync crypto, with HKDF info labels for each use of the link secret and the kit; verify with new tests for a round trip, a wrong private key, a changed info string and a forged proof
- [ ] 1.3 Store the member private key in the device-only Keychain and delete it when the book leaves the device; verify with the macOS Keychain round-trip test

## 2. Member key publication and confirmation

- [ ] 2.1 Get the owner decision on one invitation for one device (design decision 4) and record it in design.md
- [ ] 2.2 Publish the member key record after a join and at each sync while it is absent; verify with a sharing test on the test cloud
- [ ] 2.3 On the owner sync, check the proof, seal the current epochs with HPKE, remove the secret-opened keys and mark the invitation confirmed; verify the scenarios "Key rotation after confirmation" and "Substituted public key"
- [ ] 2.4 Delete the link secret on the member device when the first HPKE grant opens, and refuse a join with a confirmed invitation; verify the scenarios "Old link after confirmation" and "Join before the owner syncs"
- [ ] 2.5 Update "Selected shared-book design" in docs/architecture/security-and-recovery.md; verify with tools/check-specs.sh and the documentation lint

## 3. Rotation and removal

- [ ] 3.1 Seal each new epoch for confirmed member keys in rotate and refreshKeys; verify the current rotation, removal and interruption tests with member keys

## 4. Universal link

- [ ] 4.1 Get the domain from the owner; the owner publishes the apple-app-site-association file
- [ ] 4.2 Build and parse the https link, add the associated-domains entitlement to the app targets, and stop accepting veyrandi://join; verify the two "Invitation link form" scenarios with unit tests of the link model and one UI test of the join sheet
- [ ] 4.3 Observe one invitation between two iCloud accounts on devices; record the evidence

## Workflow follow-up

- Archive the change after the two-account observation.
