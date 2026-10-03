# J-064 — Review an AI budget allocation

Status: Planned.

## Goal and linked features

Turn an optional suggestion into a reviewed spending plan. Features: F-030–F-034, F-050, F-076, F-100–F-102.

## Preconditions

The user has selected a period, eligible accounts, and categories. Expected income, actual funding, prior assignments, and commitments remain separate. External AI processing is optional and requires its own consent.

## Main path

1. Choose the period and data scope. Review what can leave the device, the usage terms, and a manual alternative.
2. Request a proposal. Show the source period, assumptions, proposed category amounts, and explanation without changing assignments.
3. Compare the proposal with available funds and existing obligations. Edit, reject, or keep individual amounts.
4. Preview the full resulting plan and explicitly accept valid assignments. Show any moved allocation and the resulting unassigned pool.

## Result

Only reviewed, valid assignments enter the plan. The original transactions and income records remain unchanged; promised income does not become actual available cash.

## Recovery and alternatives

Denied consent, offline processing, timeout, quota exhaustion, cancellation, and late responses preserve the current plan. A proposal above available funds or with missing categories requires correction before acceptance. The user can enter the same plan manually. A retry must not apply an earlier proposal again.

## Decisions

Core owns exact funding capacity and shared funding identity. AI creates a versioned proposal; the user selects items and confirms the ordinary command with current access/versions. F-166 owns saved history and [analysis architecture](../../architecture/ai-and-insights.md) owns consent. Provider task eligibility is conditional; AI cannot fund accounts or perform external actions.
