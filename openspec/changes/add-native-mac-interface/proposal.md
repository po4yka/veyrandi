## Why

The Mac app shows one account balance, an expense journal, and an expense form. The iPhone and iPad app has five destinations and the full financial scope. The owner decided on 2026-12-14 that the Mac app gets its own interface with the conventions of macOS, not the iPhone screens in a window, and that the two apps have one look and feel.

## What Changes

- Give the Mac app a window with a sidebar, a content area, and an inspector, a complete menu bar, a Settings window, and Undo.
- Give the Mac app the five destinations of the iPhone app with the same financial results: Overview, Transactions, Planning, Capital, and Analytics.
- Show records in a table with sorting, search, and a selection of more than one record. Add and edit Expense, Income, Transfer, and Refund records in the inspector.
- Move the visual elements that carry the identity (colors, fonts, the amount text, chart marks, category marks, the light, and the veil) and the book session into one module that both apps use.
- **BREAKING** for the development app: New Record takes ⌘N, and New Window moves to ⌥⌘N. The sync and agent access panels move into the Settings window.
- Keep the Mac views in the Mac target. The Mac target still does not import the module of the iPhone and iPad screens.

[DESIGN.md section 17](../../../docs/design/spec/17-mac.md) owns the design rules. This change is planned work: no requirement below is built, except where the app-shell capability already states it for the Mac ledger.

## Capabilities

### New Capabilities

- `mac-interface`: the window structure, the commands, the tables, the entry form, the visual identity, and the module boundary of the native Mac app.

### Modified Capabilities

None. The Mac requirements of `app-shell` (the local ledger, window ownership and privacy, the audit guarantees, the financial date display, and the owner check) stay in force without a change.

## Impact

- `Mac/`, `MacUITests/`, and `Tests/VeyrandiMacTests/`: new views, and the removal of the views that the new window replaces.
- `Package.swift` and `project.yml`: one new shared module, linked by the iOS interface module and by the Mac target.
- `Sources/VeyrandiUI/`: the shared elements and the book session move out; the iPhone and iPad screens keep their behavior.
- `tools/swift_rules.py`: the `mac-ui-import` rule stays, and the view rules read the new module.
- No change to stored data, to the sync format, or to a dependency. A new protected resource, such as Continuity Camera or a menu bar item, needs its own privacy review in the task that adds it.
