## Context
Fresh integration baseline mainb002157a. Actual native hierarchy audit-corrected-positive-1-attachments/C836…txt shows two accepted Overview rows labeled Account, EUR, Amounts are hidden. Both routes use NativeAccountRow in Finance/NativeAccountList.swift. The existing account-unit projection on main supplies NativeAccountUnitLabel, which checks exact scoped identity and uses all accepted book.units including retained inactive records.

## Goals / Non-Goals
Make hidden row and destination identity distinct without revealing names or amounts. Keep visible names, the existing currency caption, calculation/amount styles and navigation authority. Do not address large-value shrinking in this slice.

## Decisions
Hidden row names use Account ordinal plus ISO from the full accepted book, never filtered rows. Hide the separate ISO caption only when that hidden label already contains ISO. Visible row text remains original name with its current separate currency caption. Hidden detail title uses the same checked unit label; visible title stays Account. Invalid display references use Unavailable and never infer another account. No new formatter or authority contract.

## Validation
The actual two-row AX duplication is native failure evidence; new installed test remains pending. Portable regression uses two accepted setup commands for EUR500/EUR100 and checks labels/identity/balances unchanged. Native Hide -> choose exact Account2 -> detail2 -> back/show -> exact oldname/100 and Account1/500; relaunch retains both balances. Preserve parent Overview caption foreground through narrow integration hunks.
