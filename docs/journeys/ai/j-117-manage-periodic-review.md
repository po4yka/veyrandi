# J-117 — Enable and pause a periodic AI review

Status: Planned.

## Goal and linked features

Enable and pause a periodic AI review. Features: F-066, F-076, F-160–F-167, F-195.

## Preconditions

The user has a valid selected route and can generate the same review manually.

## Main path

1. Choose cadence, data scope, route, recipients, cost allowance, and lock-safe notification wording.
2. Review and enable the bounded policy. Show the next intended review and platform execution limits.
3. When permitted execution completes, inspect cutoff, coverage, validated findings, and actual run status.
4. Pause or revoke the policy and remove pending local triggers; preserve prior results under the chosen retention rule.

## Result

The app distinguishes scheduled, generated, and notified reviews. A blocked run cannot silently select another route.

## Recovery and alternatives

Expired consent, access, or budget produces an explicit blocked status. Denied notifications leave in-app results usable. Missed execution offers manual generation without promising background delivery or creating duplicates.

## Decisions

Scheduling uses best-effort device execution, a fixed cutoff and policy/period identity. Coalesce missed periods into the latest eligible run; offer manual generation. F-166/F-167 own history, privacy and scope/allowance controls. No operator scheduler or guaranteed delivery is available.
