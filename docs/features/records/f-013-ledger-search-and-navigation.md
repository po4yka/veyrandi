# F-013 — Ledger search and navigation

Status: In the app.

## Purpose

Find a record, inspect its context, and select records for review. Search must work with the same account, category, and date meanings as the ledger.

## Scope

- Search notes, merchant names, payees, categories, subcategories, tags, and amounts (DESIGN.md §6).
- Combine account, type, date, currency, amount, and planned-state filters.
- Browse sorted records by day and period, with a calendar or list view.
- Show recent searches and allow them to be removed.
- Expose no record to the system search. It can find only the names of accounts and goals ([F-085](../experience/f-085-system-entry-search.md)).

## Acceptance

- Combined filters return the expected records and state the selected period and result count.
- Selecting a result opens its details without losing the search context.
- No-result and unavailable data states provide a clear explanation and retain a visible in-app search path.

## Dependencies and decisions

Depends on ledger storage, labels, dates, and privacy settings. Search matches amounts as DESIGN.md §6 defines, and hidden mode turns amount matching off. Decide search indexing in the app and the calendar display. Shared results must obey access rights.
