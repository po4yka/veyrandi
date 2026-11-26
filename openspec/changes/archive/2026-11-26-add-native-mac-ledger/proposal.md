# First native Mac ledger

## Why

A Mac user can run the finance engine today through the CLI. A native window will make the same local book operations available with the keyboard and pointer.

## What Changes

- Add a sandboxed macOS 26 application and a shared Xcode scheme.
- Create one personal bank account, show its current balance, enter expenses, and reopen the journal after launch.
- Share the book across windows and protect financial content when the app is inactive or the user hides it.

## Capabilities

### New Capabilities

### Modified Capabilities

- `app-shell` gains a native desktop window for local account setup, overview and expense entry.

## Impact

The Mac target uses the existing ledger commands and SwiftData repository. The local version uses its own container. Cloud sync, distribution and mobile extensions are outside this change.
