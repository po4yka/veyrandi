# J-110 — Choose an AI route without silent fallback

Status: Planned.

## Goal and linked features

Choose an AI route without silent fallback. Features: F-076, F-089, F-160, F-180–F-188, F-190–F-195.

## Preconditions

The user can use ordinary reports. Optional AI profiles may be unconfigured or unavailable.

## Main path

1. Choose a task and compare available routes, capabilities, active accounts, data recipients, and payment basis.
2. Select local-only or a named eligible external route. Review task compatibility and the selected data scope.
3. If required, review payload and cost/plan permission, then start one visible run.
4. On an unavailable route or limit, inspect the reason and explicitly choose an alternative or return to reports.

## Result

The run retains the chosen recipient and funding basis. An unavailable local or plan route cannot create a paid request.

## Recovery and alternatives

Deny external consent without losing reports. Refresh an expired capability or authorization through its own setup flow. Do not resend a conversation to another provider automatically.

## Decisions

Provider eligibility, capabilities, allowed fallback sets, and cost disclosure need implementation contracts.
