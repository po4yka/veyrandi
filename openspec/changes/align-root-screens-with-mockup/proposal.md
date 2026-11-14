## Why

A visual comparison of the five native root screens with `docs/design/mockups/root-screens.html` found
differences that show on every root:

- The Hide amounts symbol shows the next action (a crossed-out eye while amounts show). The mockup handoff
  shows the state: an open eye while amounts show.
- The collapsed inline title is cut off ("Transacti…"). The mockup hides the space avatar after the large title
  scrolls away, so the inline title has the room.
- The period stepper is in a different place on each root: beside the space Menu on Overview, inside the lead
  card on Analytics, and absent on Transactions. Its month name is long ("September 2026"); the mockup uses
  "Sep 2026". DESIGN.md section 5 requires a period stepper on Transactions.
- Transactions, Planning, and Capital show create and manage buttons in their lists (Select, Filters, Calendar,
  Trash, Import statement, Export these records, Set a budget, New cash budget, New subscription, New repeating
  payment, New goal, New investment holding, New asset, New debt, New liability, Save snapshot, Growth scenario,
  Add account, Reorder accounts). The mockup keeps these commands in More and keeps the lists for content.

## What Changes

- The Hide amounts symbol shows the state: `eye` while amounts show, `eye.slash` while they are hidden. The label
  stays the action.
- The space avatar leaves the navigation bar while the space Menu is out of view, and it comes back with the Menu.
- One period stepper sits beside the space Menu on Overview, Transactions, and Analytics. A month reads "Sep 2026".
  Transactions gets a month: it scopes the record list and its summary while Search is off and no date filter is
  set.
- Transactions, Planning, and Capital move their create and manage buttons into More. A block with no content
  is absent.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: Root toolbar, Hide amounts controls, More menu; new requirements for the root period stepper and
  for root lists without command buttons.

## Impact

- `Sources/VeyrandiUI/Shell`, `Chrome`: symbol, avatar, More menu items, Transactions month state.
- `Sources/VeyrandiUI/Destinations`: Transactions, Planning, Capital, Analytics roots.
- `Sources/VeyrandiUI/Overview`, `Analytics`, `Finance`, `Capital`, `Planning`: the period stepper and the moved
  commands.
- `Tests/VeyrandiShellTests`, `UITests`: tests that read the symbol or tap a moved command.
- No data, permission, or storage change.
