# Tasks

## 1. Isolated Keychain round trip

- [x] 1.1 Add `roundTripItemsStayOutOfTheDefaultKeychain` (macOS) with the current store option, and run the suite with `HOME` set to an empty folder and in the Simulator unit lane. Observe red.
- [x] 1.2 Replace `dataProtection:` with the macOS file Keychain initializer, add the temporary Keychain helper, scope the round-trip tests to macOS and keep the Keychain-free tests on both platforms. Check: the suite with the normal `HOME`, with an empty `HOME` and in the Simulator unit lane.

## 2. Docs

- [x] 2.1 Describe the isolated round trip in `docs/currency-rate-integrations.md` and `docs/testing.md`. TDD not applicable: documentation.

## 3. Finish

- [x] 3.1 Run `./tools/check.sh`, the Simulator unit lane and strict OpenSpec validation of this change.
