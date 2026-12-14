## Why

The Mac app shows one account balance, an expense journal, and an expense form. The iPhone and iPad app has five destinations and the full financial scope. The owner decided on 2026-12-14 that the Mac app gets its own interface with the conventions of macOS, not the iPhone screens in a window, and that the two apps have one look and feel.

## What Changes

This change covers steps 1 to 4 of the order of work in [DESIGN.md section 17](../../../docs/design/spec/17-mac.md#stage-boundary). Overview with its blocks, Planning, Capital, Analytics, capture, and the system surfaces each get a later change, after the owner selects a prototype variant and the list of Mac features.

- Select the window design with a SwiftUI prototype (step 1).
- Move the elements that carry the identity (colors, fonts, the amount text, category marks, the light, and the veil) and the book session into one module that both apps use (step 2).
- Give the Mac app a window with a sidebar, a content area, and an inspector, a complete menu bar, a Settings window, and Undo (step 3).
- Replace Journal with Transactions: a table with sorting, search, and a selection of more than one record, and entry and editing of Expense, Income, Transfer, and Refund records (step 4).
- **BREAKING** for the development app: Add takes ⌘N as on iPad, and New Window moves to ⌥⌘N. The sync panel and the agent access panel move into the Settings window. Journal goes away.
- Keep the Mac views in the Mac target. The Mac target still does not import `VeyrandiUI`.

No requirement below is built, except where a current capability already states it.

## Capabilities

### New Capabilities

- `mac-interface`: the window structure, the commands, the Transactions table, the entry form, Undo, the Settings window, the surface layers, and the module boundary of the native Mac app.

### Modified Capabilities

- `app-shell`: the requirements "Native Mac local ledger", "Mac ledger audit guarantees", and "Mac financial date display" name Transactions in place of the journal. Their guarantees do not change.

These Mac requirements stay in force with no change, and the new window must meet them: "Mac window ownership and privacy" and "Mac owner check" of `app-shell`; "Review queue on the Mac" of `agent-access`; "The person reviews an import on the Mac" and "The Mac offers history import during setup" of `agent-history-import`.

## Impact

- `Mac/`, `MacUITests/`, and `Tests/VeyrandiMacTests/`: new views, and the removal of the views that the new window replaces.
- `Package.swift` and `project.yml`: one new shared module, linked by `VeyrandiUI` and by the Mac target.
- `Sources/VeyrandiUI/`: the shared elements and the book session move out; the iPhone and iPad screens keep their behavior.
- `tools/swift_rules.py` and `tools/color_tokens.py`: the `mac-ui-import` rule stays, the view rules read the new module, and the color set path follows the color sets.
- `README.md`, `docs/testing.md`, F-087, the application structure document, and the `macos-readiness` skill name the current shortcuts and Journal.
- No change to stored data, to the sync format, or to a dependency.
