# Design

## Context

A dashboard layout holds blocks that are identified by their kind (`service-models`: Dashboard block identity). The Overview mockup (`docs/design/mockups/root-screens.html`) defines six compact tiles in `OV_TILES`. DESIGN.md section 4 states what each tile answers and how it behaves. See proposal.md for the motivation.

## Goals / Non-Goals

**Goals:** make each tile its own block kind, state the new default arrangement, and fix the public test boundary for the later implementation.

**Non-Goals:** the calculations behind the tile figures, the tile screens, the detail routes, the Customize screen, and any stored layout. Those follow in later slices.

## Decisions

- Each tile is one block kind, not a variant of an existing block. Customize then treats a tile like any other block: it can be added, hidden, and reordered alone. A layout still holds at most one block per kind.
- Mockup ids map to kinds as follows.

  | Mockup id (`OV_TILES`) | Tile | Kind |
  | --- | --- | --- |
  | `week` | Week spending | `weekSpending` (new) |
  | `spending` | Top spending | `topSpending` (new) |
  | `growth` | Net worth change | `netWorthChange` (new) |
  | `liabilities` | Liabilities | `liabilities` (new) |
  | `assets` | Assets | `assets` (new) |
  | `goal` | Goal | `goals` (existing) |

  The goal tile reuses `goals`, because the first goal's progress is the compact form of the Goals block and the block table has one goals position. The existing `debt` kind stays the Debt block; the Liabilities tile does not replace it, because the tile shows the trend of what is owed and the Debt block lists the debts. The enum then has seventeen kinds.
- The default arrangement is: cash flow, week spending, top spending, net worth change, liabilities, assets, goals, accounts, upcoming payments, categories, context, insights. The tiles follow Cash flow and show two in a row. Capital, plans, budget, subscriptions, and debt are optional blocks and are not in the default arrangement.
- At larger text sizes the tiles use one column. This is a presentation rule and does not change the layout order.
- In hidden mode a tile keeps its column and ring tracks and shows no figure, share, direction, or category name.
- An empty period keeps the blocks whose values do not come from its records: accounts, upcoming payments, context, net worth change, assets, goals, and debt. Week spending and top spending show their empty states. The rule is in DESIGN.md section 4; this change does not add a requirement for it.
- Pre-release policy: the default arrangement replaces the old one directly. No stored layout is migrated.

## Public test boundary

The `DashboardBlockKind` enum and the dashboard layout constructor in VeyrandiCore, tested with Swift Testing in `ExperienceRecordsTests`. The tests use the kind names and the construction result only; no private state is read.

## Risks / Trade-offs

- A person with a saved layout would not see the tiles. Mitigation: no layout is stored before the first publication, so the new default applies.
- Reusing `goals` for the goal tile means a person cannot show both a goal tile and a larger Goals block. Mitigation: the compact tile is the Overview form; a later change can add a kind if a larger block is needed.
