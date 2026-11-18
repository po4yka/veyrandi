# Evidence

Date: 2026-11-18. Revision: the working tree of this change on `claude/left-integrations-5e6d73`.

## Checks

| Command | Result |
| --- | --- |
| `swift build` | exit 0 |
| `swift test --filter "NativeConversation\|NativeNotificationBudget\|FX"` | exit 0: each test of the five test runs passed |
| `./tools/openspec.sh validate close-rate-ask-ai-notification-leftovers --strict --no-interactive` | one requirement-length advice for a requirement whose text moved without a new rule; no error |

## External requests

Both were read-only GET requests with the client name `rate-format-check/1.0`, no key and no user data.

1. `https://www.federalreserve.gov/releases/h10/current/`: HTTP 200. The page announces the retirement of the Data Download Program and names FRED and a manual XML archive. See design.md.
2. Fiscal Data `rates_of_exchange` with `filter=record_calendar_month:in:(03,06,09,12),record_calendar_day:lte:29`: HTTP 200, `total-count` 0. No record date is inside a quarter-end month before day 30, so the snapshot rule (newest record date, then all rows of that date) reads a full table. Limits: the filter does not cover 30 March and 30 December, and one request cannot prove that the filter itself matches rows.

## Gaps

- No run on a device or the Simulator. The pending requests of the system are read only on a device; the lending rule is tested as a pure function.
- Two centers that replace at the same moment can read the same free requests.
