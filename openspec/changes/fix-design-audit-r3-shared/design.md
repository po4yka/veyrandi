# Design

## Context

The findings R3B-01, R3B-02, R3B-09, R3B-13, R3B-14, R3B-16, R3B-17, and R3B-22 are in `plans/design-audit-2026-10-15-round3.md`. DESIGN.md decides: section 3 and 4 (a space has its own data and dashboards; a block has a version for a mode, or none when it has nothing true to show), section 6 (capture), section 11 (text and sheets), section 12 (spaces and members), and section 13 (states).

## Decisions

- One derived model per scope. `D` holds the derived data of the open scope. In Personal with the demo ledger it is the fixture. In a space that holds records of its own, or in Personal after setup, `recSpaceD` derives it from that space's records only, and every Personal builder reads it without a second code path. `recScopeD` swaps it at render when the scope changes. `rederive` keeps it current after a write.
- A shared space shows the blocks that its records can fill: Cash flow, Week, Top spending, Accounts, and Categories. Upcoming payments, Context, Insight, Net worth, Liabilities, Assets, and Goal need plans, debts, snapshots, or goals that a space does not have in this preview, so they are absent (DESIGN.md section 4). Customize stays Personal only: layout per space is not persisted yet.
- Analytics of such a space keeps its lead, the week comparison, the category breakdown, and the Cash flow and Categories reports. The facts, the story, the places, and the trips are Personal reports.
- The seeded space Family follows the pattern of the other seeded rows: its name, its account, and its member name show in the app language. Its records join the session ledger the first time the space is read, so the existing tests that count the ledger of Personal and Home are unaffected.
- An author is a member id on the record (`by`). A row of a shared space ends its line with the author ("· Anna", "· You"); the record page has an "Added by" row. A private space shows no author.
- A sheet that holds a few rows keeps its content height through the existing fit rule (R2F-27). Voice, the receipt picker and crop, and the analysis run use it; the review and the form stay large.
- Capital: one account is its own total, so the total shows from two accounts. The toolbar holds the one Add account action.

## Risks

Other lanes edit the same HTML file. Edits stay inside the code of these flows, the fixture row of Family, and one CSS rule. Browser layout is checked with the render harness under `motion=reduced`; native checks are unrun.
