# Design

## Federal Reserve source: removed

Evidence, read on 2026-11-18 with one read-only GET of `https://www.federalreserve.gov/releases/h10/current/` (client name `rate-format-check/1.0`, no key, no user data; HTTP 200, 86470 bytes):

- The page says that the Build Your Package function is retired, that the preformatted data packages are retired on 31 March 2027, and that the Data Download Program page is removed on 1 July 2027.
- The page names two replacements. FRED of the Federal Reserve Bank of St. Louis: its documented API needs a key. An XML archive, `/releases/h10/data/FRB_h10_xml.zip`, "for users who wish to manually download" the data: a ZIP file for manual use, which Foundation cannot read without a new dependency.
- The earlier session got an empty body from `Output.aspx` for three request forms.

No current public source without a key is offered for automated reads, so the adapter cannot be confirmed. It had no production caller. Removal is the smaller risk: an adapter that parses a format that nobody saw is a defect for its first caller. The weekly HTML table of the release page was not chosen: it is a page for people, with no format contract.

## Count rule for digits in a reply

The old rule accepted each whole number of at most four digits before a count word, so "1200 charges" stated an amount. The new rule compares the number with a bound from the request context. The model sees only the context, so a true count cannot be above it.

- Records, payments, purchases, charges, items, merchants, times: the records, subscriptions and planned payments of the context.
- Categories: the categories of the context, or the named spending values when they are more. Accounts: the accounts, or the balance values when they are more. Subscriptions, budgets, plans: their lists.
- Days, weeks, months, years, hours: the span from the first date to the last date of the context (the two periods, the record dates, the budget periods, the charge dates).
- "3 of 5 records": the first number is not above the second; the second is a count.

Harmless forms that now pass: a year of four digits inside the years of the context dates, when no count word follows or a year word follows ("2026 года"); a day from 1 to 31 on each side of its month name; a Russian number ending ("3-х", "1-го").

Residual gap, accepted: a number that is not above its bound can still be an amount ("2 charges" where 2 is an amount), and an amount equal to a year of the context passes as that year. The first needs an amount of a few units and the second an exact match; both are much smaller than the old gap. "goal" left the unit list, because the context holds no goals.

## Notification budget: lending

The centers replace their requests at different times and no coordinator exists, so a center decides with what it can read: the pending requests of the other centers.

- Only the upcoming-due, purchase and warranty centers lend and borrow (56 requests). The daily logging reminder and the budget warnings add a request without a replacement step, so their 8 requests stay reserved. The total stays at 64.
- A borrower leaves each owner what it holds, plus a reserve of a quarter of the share while the owner is below its share. An owner whose need grows takes the reserve at once; the borrower sees the larger number at its next replacement and gives back more. No center removes a request of another center. That option was rejected: the due center keeps a record of fire times, and a request that another center removed would stay in that record as fired.
- Priority: a center borrows only when no center of higher importance is at its share, because that center can need the same requests. The upcoming-due center can always borrow.
- The result is a pure function of the pending counts, so it is deterministic.

Known limit: two centers that replace at the same moment can both read the same free requests. The system then keeps the 64 requests that fire first.
