# Design

## Context

See proposal.md. The audit report rows are E1 to E4. The owner decision is: where the specification and the code with its tests disagree, or where both allow a bad result, choose the better rule for each case, change the other side, and record the reason.

## Decisions

- E1, rule chosen: read the table in force on the financial date. The other option was to widen the cutoff of a dated source to the bank day, as the UTC-stamped sources do. That option gives a caller in Los Angeles on 4 October the official rate of 5 October, a rate that is not in force on the financial date, and it makes the result of a calculation depend on the hour of the read. A dated source can answer a dated request, so the read asks for the financial date and keeps the rule "no row after the financial date". The UTC-stamped sources keep their wider cutoff, because they cannot answer for an earlier day with the same request. The code and the specification changed; the scenario "Next-day dated table" stays true when the dated read also has no earlier row.
- E1, place: `FXRateService.read`, because only the service knows the financial date. The follow-up of the adapter (`nextDayFollowUp`) compares with the retrieval day in UTC and stays as it is: it serves a direct caller of the adapter, and the requirement "Next-day publication keeps the rate in force" describes it. The extra read uses the shared fetch of the service, so two callers share it, and a failure of it keeps the latest table as the result, because that table is good evidence and must reach the cache (`FXLatestInForceTests.aFailedExtraReadKeepsTheLatestTable`).
- E1, live path: `NativeCentralBankRates.latest` already reads `.date(day)` when no row of the latest table is on or before the local day. It needs no change.
- E3, rule chosen: clamp a single date as a range is clamped. A date after the retrieval day in UTC has no table yet, and some providers reject it. The newest table on or before the last day that can exist is the correct answer for a caller ahead of UTC. The other option, to reject the date in the service, would make the read fail for half of the world each morning.
- E4: the Federal Reserve page "Download" of the Data Download Program publishes the link "Direct download for automated systems" as `Output.aspx?rel=H10&series=…&lastobs=&from=01/01/2024&to=12/31/2024&filetype=csv&label=include&layout=seriescolumn`. The code sent ISO dates and `type=package`. Three read-only requests to the endpoint (ISO dates, month/day/year dates with `type=package`, and the published form) each returned status 200 with an empty body to a command-line client, so a live request could not confirm the result. The published link is the evidence. The H.10 release page announces that the Data Download Program page is removed on 1 July 2027; a later change must select another source.
- E2: one read-only request for the newest 400 rows of the Fiscal Data dataset returned record dates 2026-09-30 (169 rows), 2026-06-30 (174 rows) and 2026-03-31 only. A second request with the filter `record_calendar_month:in:(01,02,04,05,07,08,10,11)` returned a total count of 0. No amendment row with its own record date exists in a month that is not a quarter end, so the newest record date is one complete table. The code does not change. A day in a quarter-end month that is not the last day was not checked.
- Public test boundaries: `FXRateService.read` and `FXProviderClient.fetch`.

## Risks / Trade-offs

A latest read for a caller behind the bank day costs one more request. The Federal Reserve adapter has no live evidence and has no production caller.
