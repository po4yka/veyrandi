## Context

Hidden same-currency account choices have indistinguishable generic labels. Selecting one silently can approve the wrong account's facts. Existing accepted source and explicit Hide amounts action provide the boundary.

## Goals / Non-Goals

Require deliberate reveal for ambiguous account selection, review and generation. Preserve selected unit IDs, original prepared facts, consent, history and accepted money. No financial, provider, history or archive schema change.

## Decisions

NativeAnalysisAccountDisclosure captures the full accepted read basis and identifies active units sharing a currency. The UI disables those hidden choices and offers Show account details. Session review requires the same source basis as service preparation; generation requires matching prepared source and current disclosure. Reveal only uses ShellState.setAmountsHidden(false), without generating or granting consent. All callers adopt required disclosure parameters directly.

## Risks / Trade-offs

A UI disclosure value grants no financial authority; existing service source reads and authorization remain mandatory. Controlled-model public/native fixtures prove policy, not live model generation. One-account and distinct-currency contexts remain usable while hidden.

## Validation

Historical public red/green plus native two-EUR-account scenario are retained separately from the fresh Main candidate. Root runs public selectors and fresh SDK/native checks after reconstruction. No compatibility overload or weakened identity assertion.

## Visible rejection after source changes

Keep the exact prepared/disclosure basis comparison. Separate busy/no-request checks from a rejected current source. Same-authority generation mismatches report staleReview; store, principal or access mismatches report accessChanged. A mismatched prepared candidate during Review is not published. Generation rejection retains the original prepared request and retained history. Existing Ask AI failure presentation provides feedback without copy changes or new authorization.

The regression fixture accepts real Core account commands, then publishes that accepted read through the controlled repository boundary. The model remains a controlled independent boundary. No Persistence dependency or new schema is needed.
