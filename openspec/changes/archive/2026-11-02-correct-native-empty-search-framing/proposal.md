## Why

The original Russian largest phone chrome method failed while looking for the empty Transactions row during active landscape Search. The native keyboard leaves only10points of List viewport and the lazy empty row follows three existing commands, so the immediate visible-row assumption does not hold.

## What Changes

- Apply the owner's explicit approval, “Разрешить этот порядок проверок”, to move the unchanged empty-result assertion after the existing single native Close.
- Use the existing bounded root reveal for the exact empty row, retain original screen/AX, and keep every original assertion and both poses.
- Keep the active Search, keyboard, hidden Menu and native Close assertions before Close. Do not add Return, keyboard dismissal, query input, another Close or a new timeout.
- Keep active empty Search readability with its keyboard explicitly unverified; this fixture correction is not a product or SDK fix.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. Production, canonical Search and financial contracts are unchanged. This is an explicitly approved test-oracle ordering correction; `skip_specs` applies. The active root-header design is clarified for this exception.

## Impact

Only `UITests/ShellIPadTests.swift`, this bounded fixture record, and the design/tasks/evidence clarification in `fix-native-root-header-composition`. Preserve Main's Title changes, other fixtures, Duo work, icon assets and every unrelated path. No new dependency, production change, graph change or native launch is part of application.
