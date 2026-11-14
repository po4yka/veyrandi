## 1. Toolbar

- [ ] 1.1 Show the amounts state with the symbol: `eye` while shown, `eye.slash` while hidden. Verify: `RootDestinationTests` pass; `ShellPrivacyTests` reads the new symbols.
- [ ] 1.2 Remove the avatar from the navigation bar while the space Menu is out of view. Verify: a Simulator screenshot of scrolled Transactions shows the full inline title.

## 2. Period stepper

- [ ] 2.1 Read a month as "Sep 2026" on Overview and Analytics, and move the Analytics stepper beside the space Menu. Verify: the iOS Simulator build passes; Simulator screenshots of Overview and Analytics.
- [ ] 2.2 Add the Transactions month: state, stepper with data bounds, scoped results, and the empty month. Verify: `NativeTransactionQuery` tests for the month scope pass; a Simulator screenshot of Transactions.

## 3. Root lists

- [ ] 3.1 Move the Transactions commands into More. Verify: Simulator screenshot; the affected UI tests use the More helper.
- [ ] 3.2 Move the Planning commands into More and leave empty blocks out. Verify: Simulator screenshot.
- [ ] 3.3 Move the Capital commands into More and leave empty blocks out. Verify: Simulator screenshot.

## 4. Check

- [ ] 4.1 Run the iOS Simulator build, `swift test` for the shell tests, and a selected set of UI tests. Verify: record the commands and results.
