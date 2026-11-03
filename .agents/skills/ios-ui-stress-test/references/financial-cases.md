# Financial display cases

Read this reference only for a financial screen. Select cases from its approved
contract; this list does not define finance rules, accepted input, or release scope.
Use synthetic records. Keep precomputed display fixtures separate from calculated
results and identify their expected meaning.

## Values and labels

| Surface | Candidate case | Required distinction to inspect |
| --- | --- | --- |
| Account or amount | Valid zero, negative value, largest accepted amount, long account name, equal names with different IDs | Exact value, direction, currency, account identity |
| Amount input | Locale decimal/group separators, pasted value, empty field, excess fraction digits | Validated input and preserved draft; no silent substitution |
| Updating figure | Digit-count change, sign change, changed reporting currency | Final value available to actions and accessibility during motion |
| Cash flow | Only income, only expense, valid zero, missing rate, one time point | Recorded movement, difference, missing basis, insufficient trend data |
| Budget | Overspending, negative remainder, incomplete allocation | Exact residual and state; a bounded graphic must not conceal the value |
| Category or flow chart | Long labels, small branches, similar colors, many categories | Exact detail, selected records, accessible relationships |
| Context | Mixed currencies, absent cover/map, empty linked records | Original values, conversion basis, actual versus planned cost |
| Insight | Missing input, unsupported geography, stale source, long localized statement | Estimate, unavailable result, period and comparison basis |

Amounts, dates, and compared figures need their full meaning. If a compact summary
is part of the design, retain an exact-value route. A width problem is not a reason
to change rounding, remove the currency, or replace a missing rate with a number.

For labels and imported text, use realistic compound names, diacritics, CJK, RTL
with numbers, complete emoji sequences, one-character names, and optional blank
fields. Add a Russian full name with a patronymic or a double surname, a
two-letter name, leading, trailing, or double spaces, a newline pasted into a
one-line field, and a 2,000-character paste at its validation boundary. Check
identical labels with different identities. For counts, use the plural forms in
[Russian review](../../ios-localization/references/review-and-testing.md). Use reserved example
domains for synthetic addresses. Match supported locales; exploratory unsupported
locales remain probes, not claims of localization support.

## Collections, time, and recovery

Use empty, one-item, and plausible large histories. For a paged list, add exactly
one page and one page plus one item. Mix different row lengths,
optional fields, statuses, and tag counts. Check stable selection while records
update. Measure slow scrolling when needed; fixture size alone proves no defect.

For due events, select applicable month-end, leap-day, near-midnight, timezone,
and daylight-saving cases. Put several events on one day. Keep trial deadline,
access expiry, scheduled payment, confirmed payment, and monthly average distinct.
Date fixtures follow the approved recurrence and timezone rules.

| Boundary | Candidate state | Inspect |
| --- | --- | --- |
| Capture review | Missing currency, uncertain total, possible duplicate, several drafts | Source, correction, per-item exclusion, alternate input route |
| Save or AI changes | No changes, partial result, conflict after review, cancellation | Actual saved/unresolved records, fresh authority, preserved work |
| Shared space | Read-only or revoked access, pending edit, switch during loading | Correct scope, permitted actions, recoverable draft, data isolation |
| Remote input | Offline, stale rate, provider failure, denied permission | Honest availability and allowed local alternatives |
| Private display | Hidden amount with chart, derived fact, speech, or share preview | Consistent sensitive-data treatment under the privacy contract |

An AI proposal is not a saved record. A fulfilled task is not proof that every
change applied. Inspect the real result and retain unresolved work. Simulated
partial outcomes test presentation only; they do not prove transaction atomicity.

Use the existing [accessibility](../../ios-accessibility/SKILL.md),
[privacy](../../ios-privacy/SKILL.md), and
[validation](../../ios-build-test/SKILL.md) procedures for environment coverage.
Include RTL, large text, and iPad resizing when they affect the selected fields.
Keep finance aggregation in its domain boundary; rendering a fixture does not
validate that aggregation.
